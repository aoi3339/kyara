$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-a-sidebraid')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($eyes in @('round','droop','almond')){foreach($color in @('brown','sage','charcoal','flax','auburn','pink','iceblue','lavender')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",hairStyle:"short_sidebraid",eyeShape:"'+$eyes+'",makeHairColor:"'+$color+'",eyebrow:"arch",ornament:"none"};goMakeStep(10);document.querySelector("#character-preview").dataset.mode="face";document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$eyes $color side braid renders") '(()=>{const f=document.querySelector("#character-preview .avatar-stack");return !!f.querySelector("[data-hair-detail=sidebraid]")&&KyaraMake.supported("hairStyle","short_sidebraid",makeDraft)})()'
  $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$eyes-$color.png"),[Convert]::FromBase64String($shot.data))
 }}
 foreach($outfit in @('original','modern','layered')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",hairStyle:"short_sidebraid",outfitStyle:"'+$outfit+'"};goMakeStep(10);Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("side braid works with $outfit outfit") '!!document.querySelector("#character-preview [data-hair-detail=sidebraid]")'
 }
 $null=Eval-JS 'goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Hair-only sample uses side braid asset' '!!document.querySelector("#appearance-selection-sample .hair-only-image[src*=short_sidebraid]")'
 $r=Eval-JS '(()=>{const r=document.querySelector("#appearance-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()';$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out 'hair-sample.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS 'goMakeStep(10);document.querySelector("#make-finish").click()'
 Check 'Side braid saves' 'state.hairStyle==="short_sidebraid"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).hairStyle==="short_sidebraid"'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Side braid reloads in room' 'state.hairStyle==="short_sidebraid"&&!!document.querySelector("[data-view=room] [data-hair-detail=sidebraid]")'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' side braid checks; inspect screenshots for visual alignment')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
