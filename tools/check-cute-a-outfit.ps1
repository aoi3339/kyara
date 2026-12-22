$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-a-outfit')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($outfit in @('modern','layered')){foreach($hair in @('original','medium_straight','long_straight')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",hairStyle:"'+$hair+'",outfitStyle:"'+$outfit+'"};goMakeStep(10);document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$hair $outfit clothing renders") '(()=>{const a=document.querySelector("#character-preview img[data-outfit-style="+makeDraft.outfitStyle+"]");return a&&a.naturalWidth===1024&&KyaraMake.supported("outfitStyle",makeDraft.outfitStyle,makeDraft)})()'
  $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$outfit-$hair.png"),[Convert]::FromBase64String($shot.data))
 }}
 Check 'Outfit can be selected and saved' '(()=>{goMakeStep(7);const b=document.querySelector("[data-make-value=modern]");if(b.disabled)return false;b.click();goMakeStep(10);document.querySelector("#make-finish").click();return state.outfitStyle==="modern"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).outfitStyle==="modern"})()'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Outfit persists after reload and appears in room' 'state.avatarType==="cute_a"&&state.outfitStyle==="modern"&&!!document.querySelector("[data-view=room] img[data-outfit-style=modern]")'
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_a",hairStyle:"long_straight",outfitStyle:"layered",makeHairColor:"iceblue"};goMakeStep(10);document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Long hair tint is not clipped by clothing layer' '(()=>{let tint=document.querySelector("#character-preview [data-color-layer=makeHairColor] img");return !!tint&&!tint.style.clipPath})()'
 $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()';$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out 'layered-long-colored.png'),[Convert]::FromBase64String($shot.data))
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' outfit checks; inspect images for visual alignment')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
