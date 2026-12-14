$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output/frontend'
[void][IO.Directory]::CreateDirectory($out)
$chrome='C:/Program Files/Google/Chrome/Application/chrome.exe'
$profile=Join-Path $out 'chrome-profile'
$portFile=Join-Path $profile 'DevToolsActivePort'
if(Test-Path -LiteralPath $portFile){Remove-Item -LiteralPath $portFile}
$process=Start-Process -FilePath $chrome -ArgumentList @('--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--remote-debugging-port=0',('--user-data-dir="'+$profile+'"'),'about:blank') -WindowStyle Hidden -PassThru
$script:socket=$null
$script:sequence=0
$checks=[Collections.Generic.List[string]]::new()
$script:runtimeErrors=[Collections.Generic.List[string]]::new()
function Call-CDP($method,$parameters=@{}){
 $script:sequence++
 $id=$script:sequence
 $json=@{id=$id;method=$method;params=$parameters}|ConvertTo-Json -Depth 30 -Compress
 $bytes=[Text.Encoding]::UTF8.GetBytes($json)
 $cancel=[Threading.CancellationTokenSource]::new(20000)
 try{
  $script:socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$cancel.Token).GetAwaiter().GetResult()
  while($true){
   $stream=[IO.MemoryStream]::new()
   do{
    $buffer=New-Object byte[] 65536
    $received=$script:socket.ReceiveAsync([ArraySegment[byte]]::new($buffer),$cancel.Token).GetAwaiter().GetResult()
    $stream.Write($buffer,0,$received.Count)
   }while(-not $received.EndOfMessage)
   $message=[Text.Encoding]::UTF8.GetString($stream.ToArray())|ConvertFrom-Json
   $stream.Dispose()
   if($message.method -eq 'Runtime.exceptionThrown'){$script:runtimeErrors.Add(($message.params|ConvertTo-Json -Depth 12 -Compress))}
   if($message.id -eq $id){
    if($message.error){throw ($message.error|ConvertTo-Json)}
    return $message.result
   }
  }
 }finally{$cancel.Dispose()}
}
function Eval-JS([string]$expression){
 $r=Call-CDP 'Runtime.evaluate' @{expression=$expression;returnByValue=$true;awaitPromise=$true}
 if($r.exceptionDetails){throw ($r.exceptionDetails|ConvertTo-Json -Depth 12)}
 return $r.result.value
}
function Check([string]$name,[string]$expression){
 if(-not (Eval-JS $expression)){throw "FAIL: $name"}
 $checks.Add($name)
}
function Screenshot($name,$width){
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=($width -lt 800)}
 $null=Eval-JS 'new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 $r=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true}
 [IO.File]::WriteAllBytes((Join-Path $out "$name.png"),[Convert]::FromBase64String($r.data))
}
try{
 for($i=0;$i -lt 100 -and -not(Test-Path -LiteralPath $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0]
 $targets=Invoke-RestMethod "http://127.0.0.1:$port/json/list"
 $target=@($targets | Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new()
 $null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable'
 $null=Call-CDP 'Page.enable'
 $uri=([Uri](Join-Path $root 'app/index.html')).AbsoluteUri
 $null=Call-CDP 'Page.navigate' @{url=($uri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof renderAvatar==="function"'){break}}
 Check 'Separate style and type steps' 'KyaraMake.steps.length===11 && document.querySelectorAll("[data-make-key=style]").length===2'
 Check 'Manual expression and pose absent in MAKE' '!document.querySelector("[data-view=make] [data-key=expression]") && !document.querySelector("[data-view=make] [data-key=pose]") && !document.querySelector("[data-view=make] .avatar-expression")'
 Check 'All 24 images retained' '(async()=>{const ids=["cute_a","cute_b","anime_a","anime_b"];const states=["base","mouth_soft_smile","mouth_smile","eyes_closed","hold_perfume","enjoy_fragrance"];return (await Promise.all(ids.flatMap(id=>states.map(s=>new Promise(r=>{const i=new Image();i.onload=()=>r(i.naturalWidth===1024 && i.naturalHeight===1536);i.onerror=()=>r(false);i.src=`../assets/avatars/${id}_${s}.png`;}))))).every(Boolean)})()'
 Check 'Choose CUTE B through two steps' 'goMakeStep(0);document.querySelector("[data-make-value=cute]").click();document.querySelector("#make-next").click();document.querySelector("[data-make-value=b]").click();makeDraft.avatarType==="cute_b"'
 Check 'Draft does not overwrite saved appearance' '(()=>{const saved=localStorage.getItem(STORAGE_KEY);goMakeStep(3);document.querySelector("[data-make-value=jade]").click();return makeDraft.irisColor==="jade" && localStorage.getItem(STORAGE_KEY)===saved;})()'
 Check 'Previous step preserves choices' 'document.querySelector("#make-back").click();document.querySelector("#make-next").click();makeDraft.irisColor==="jade" && document.querySelector("[data-make-value=jade]").getAttribute("aria-pressed")==="true"'
 Check 'Missing assets remain explicit' 'goMakeStep(5);document.querySelector("[data-make-value=long]").disabled && document.querySelector("[data-make-value=wave]").disabled'
 Check 'Five approved prototype parts can be selected' 'goMakeStep(2);document.querySelector("[data-make-value=droop]").click();goMakeStep(4);document.querySelector("[data-make-value=arch]").click();goMakeStep(5);document.querySelector("[data-make-value=medium]").click();goMakeStep(7);document.querySelector("[data-make-value=modern]").click();goMakeStep(9);document.querySelector("[data-make-value=flower]").click();makeDraft.eyeShape==="droop" && makeDraft.eyebrow==="arch" && makeDraft.hairStyle==="medium" && makeDraft.outfitStyle==="modern" && makeDraft.ornament==="flower"'
 Screenshot 'make-prototype-all-parts' 1440
 Check 'Switching type and returning preserves draft' 'goMakeStep(1);document.querySelector("[data-make-value=a]").click();document.querySelector("[data-make-value=b]").click();makeDraft.hairStyle==="medium" && makeDraft.outfitStyle==="modern"'
 $null=Eval-JS 'makeDraft.hairStyle="original";makeDraft.outfitStyle="original";makeDraft.eyeShape="round";makeDraft.eyebrow="original";makeDraft.ornament="none";render()'
 Check 'Preview has independent color layers' 'makeDraft.makeHairColor="black";makeDraft.garmentColor="sage";render();document.querySelectorAll("#character-preview [data-color-layer]").length===3'
 Check 'Complete saves appearance IDs' 'goMakeStep(10);document.querySelector("#make-finish").click();state.avatarType==="cute_b" && state.irisColor==="jade" && JSON.parse(localStorage.getItem(STORAGE_KEY)).makeHairColor==="black" && !document.querySelector("#make-complete").hidden'
 Check 'Home and ROOM share completed appearance' '[...document.querySelectorAll("[data-avatar]")].every(el=>[...el.querySelectorAll("img")].some(image=>image.getAttribute("src").endsWith("cute_b_body_original.png")) && el.querySelectorAll("[data-color-layer]").length===3)'
 Check 'Invalid IDs are rejected' 'validateState({avatarType:"../../bad",irisColor:"<img>",makeHairColor:"unknown"}).irisColor==="brown"'
 Check 'Gift persists as ID' 'state.gift=true;save();JSON.parse(localStorage.getItem(STORAGE_KEY)).gift==="shown" && validateState({gift:true}).gift'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof state!=="undefined"'){break}}
 Check 'Reload restores completed appearance' 'state.avatarType==="cute_b" && makeDraft.irisColor==="jade" && state.makeHairColor==="black"'
 Check 'Almond eyes can be chosen and rendered with iris color' 'goMakeStep(2);document.querySelector("[data-make-value=almond]").click();makeDraft.eyeShape==="almond" && document.querySelector("[data-make-value=almond]").getAttribute("aria-pressed")==="true" && !!document.querySelector("#character-preview img[src*=eyes_almond]") && !!document.querySelector("#character-preview [data-color-layer=irisColor]")'
 Check 'Almond selection completes and reaches ROOM' 'goMakeStep(10);document.querySelector("#make-finish").click();state.eyeShape==="almond" && !!document.querySelector("#room-preview img[src*=eyes_almond]")'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof state!=="undefined"'){break}}
 Check 'Almond eyes persist after reload' 'state.eyeShape==="almond" && makeDraft.eyeShape==="almond" && !!document.querySelector("#character-preview img[src*=eyes_almond]")'
 $null=Eval-JS 'goMakeStep(2);document.querySelector("[data-preview-mode=face]").click();makeDraft.makeHairColor="brown";makeDraft.garmentColor="original";makeDraft.irisColor="brown";render()'
 Screenshot 'almond-eyes-face-brown' 390
 $null=Eval-JS 'makeDraft.irisColor="jade";render()'
 Screenshot 'almond-eyes-face-jade' 390
 Check 'Existing costume supports pose probe without losing selected head' '(()=>{const art=KyaraMake.makeArt({...makeDraft,hairStyle:"medium",outfitStyle:"original"},"hold","enjoy");return !!art && [...art.querySelectorAll("img")].some(i=>i.getAttribute("src").includes("head_medium")) && [...art.querySelectorAll("img")].some(i=>i.getAttribute("src").includes("body_hold_original"));})()'
 Check 'Unsupported costume pose refuses a silent reset' 'KyaraMake.makeArt({...makeDraft,outfitStyle:"modern"},"hold","enjoy")===null'
 foreach($route in @('home','make','room','diagnosis','workshop','booking')){
  $null=Eval-JS ("location.hash='$route';route(false)")
  Check "Visible route $route" ("document.querySelector('[data-view=$route]').hidden===false")
  foreach($width in @(1440,390,320)){
   $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=($width -lt 800)}
   Check "No overflow $route at $width" 'document.documentElement.scrollWidth<=innerWidth'
  }
 }
 $null=Eval-JS 'location.hash="make";route(false)'
 Check 'Face zoom changes only the preview' '(()=>{const saved=localStorage.getItem(STORAGE_KEY);document.querySelector("[data-preview-mode=face]").click();return document.querySelector("#character-preview").dataset.mode==="face" && document.querySelector("[data-preview-mode=face]").getAttribute("aria-pressed")==="true" && localStorage.getItem(STORAGE_KEY)===saved;})()'
 Check 'Face zoom keeps color layers aligned' '(()=>{const f=document.querySelector("#character-preview .avatar-stack");const a=f.querySelector("img").getBoundingClientRect();return [...f.querySelectorAll(".avatar-tint")].every(layer=>{const b=layer.getBoundingClientRect();return Math.abs(a.x-b.x)<1 && Math.abs(a.y-b.y)<1 && Math.abs(a.width-b.width)<1});})()'
 Screenshot 'make-cute-b-colors-face' 390
 $null=Eval-JS 'makeDraft.hairStyle="medium";makeDraft.outfitStyle="modern";makeDraft.eyeShape="droop";makeDraft.eyebrow="arch";makeDraft.ornament="flower";render()'
 Screenshot 'make-prototype-parts-colored' 390
 $null=Eval-JS 'makeDraft.makeHairColor="brown";makeDraft.garmentColor="original";makeDraft.irisColor="brown";render()'
 Screenshot 'make-prototype-parts-face' 390
 $null=Eval-JS 'makeDraft.hairStyle="original";makeDraft.outfitStyle="original";makeDraft.eyeShape="round";makeDraft.eyebrow="original";makeDraft.ornament="none";render()'
 Screenshot 'make-cute-b-original-face' 390
 Check 'Full body restores original scale' 'document.querySelector("[data-preview-mode=full]").click();document.querySelector("#character-preview").dataset.mode==="full" && getComputedStyle(document.querySelector("#character-preview .avatar-stack")).transform==="none"'
 Screenshot 'make-mobile' 390
 Screenshot 'make-desktop' 1440
 $null=Eval-JS 'location.hash="room";route(false)'
 Screenshot 'room-mobile' 390
 Check 'ROOM controls still save independently of MAKE draft' 'document.querySelector("[data-key=wall][data-value=sage]").click();state.wall==="sage" && makeDraft.avatarType==="cute_b"'
 Check 'Diagnosis still produces a result' 'document.querySelector("[name=scene][value=floral]").checked=true;document.querySelector("[name=mood][value=floral]").checked=true;document.querySelector("[name=time][value=floral]").checked=true;document.querySelector("#diagnosis-form").requestSubmit();state.scent==="floral" && !document.querySelector("#diagnosis-result").hidden'
 Check 'Four-note limit is preserved' 'state.notes=[];render();[...document.querySelectorAll("[data-note]")].slice(0,5).forEach(b=>b.click());state.notes.length===4'
 Check 'Booking remains a local demo through completion' 'location.hash="booking";route(false);document.querySelector("#booking-date").value=document.querySelector("#booking-date").min;document.querySelector("#booking-time").value="13:00";document.querySelector("#demo-consent").checked=true;document.querySelector("#booking-form").requestSubmit();document.querySelector("#finish-booking").click();!document.querySelector("#booking-complete").hidden && !localStorage.getItem(STORAGE_KEY).includes(document.querySelector("#booking-date").value)'
 Check 'No JavaScript exceptions' 'true'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),($checks|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
 Write-Output "PASS: $($checks.Count) browser checks; screenshots in qa-output/frontend"
}finally{
 if($script:socket){$script:socket.Dispose()}
 if($process -and -not $process.HasExited){Stop-Process -Id $process.Id}
}
