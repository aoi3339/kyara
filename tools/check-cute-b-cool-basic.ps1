$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-b-cool-basic')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=680;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($type in @('cute_a','cute_b')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",eyeShape:"almond",irisColor:"gray"};goMakeStep(2);document.querySelector("#eye-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  $rect=Eval-JS '(()=>{let r=document.querySelector("#eye-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}};[IO.File]::WriteAllBytes((Join-Path $out "$type-cool.png"),[Convert]::FromBase64String($shot.data))
 }
 Check 'B cool eye uses the new source and preserves chosen iris' '!!document.querySelector("#eye-selection-sample img[src*=eyes_almond_cool_v2]") && !!document.querySelector("#eye-selection-sample [data-color-layer=irisColor]")'
 $null=Eval-JS 'makeDraft.irisColor="brown";render();Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $rect=Eval-JS '(()=>{let r=document.querySelector("#eye-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}};[IO.File]::WriteAllBytes((Join-Path $out 'cute_b-cool-brown.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS '(()=>{let f=document.querySelector("#eye-selection-sample .avatar-stack"),i=new Image();i.src="../assets/avatars/parts/cute_b_eyes_almond_cool_v2.png";f.replaceChildren(i);return i.decode()})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}};[IO.File]::WriteAllBytes((Join-Path $out 'cute_b-source-cool.png'),[Convert]::FromBase64String($shot.data))
 Check 'Basic long is selectable and uses its own sample' '(()=>{makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(5);document.querySelector("[data-hair-length=long]").click();const b=document.querySelector("[data-make-value=long]");if(b.disabled)return false;b.click();return makeDraft.hairStyle==="long"&&!!document.querySelector("#appearance-selection-sample img[src*=long_basic_sample]")})()'
 $null=Eval-JS 'document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'basic-long.png'),[Convert]::FromBase64String($shot.data))
 Check 'Basic long, cool eyes and color save together' '(()=>{makeDraft.eyeShape="almond";makeDraft.irisColor="blue";makeDraft.makeHairColor="lavender";goMakeStep(10);document.querySelector("#make-finish").click();const s=JSON.parse(localStorage.getItem(STORAGE_KEY));return s.hairStyle==="long"&&s.eyeShape==="almond"&&s.irisColor==="blue"&&s.makeHairColor==="lavender"})()'
 $null=Eval-JS 'Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'basic-long-review.png'),[Convert]::FromBase64String($shot.data))
 $null=Call-CDP 'Page.reload' @{}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Basic long and cool eyes persist after reload' 'state.hairStyle==="long"&&state.eyeShape==="almond"&&state.irisColor==="blue"&&!!document.querySelector("[data-view=room] img[src*=long_basic_base]")'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' cool eye and basic long checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
