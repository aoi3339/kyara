$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/birth-celebration')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=480;deviceScaleFactor=1;mobile=($width -lt 800)}
  Check "Reopening after scrolling starts the celebration at the top at $width" '(()=>{state.avatarStatus="draft";makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(10);const d=document.querySelector("#birth-dialog"),b=document.querySelector("#make-finish");b.click();d.scrollTop=d.scrollHeight;if(d.scrollTop<50)return false;d.close();window.scrollTo(0,document.documentElement.scrollHeight);state.avatarStatus="draft";b.click();const a=document.querySelector("#birth-avatar"),r=a.getBoundingClientRect(),dr=d.getBoundingClientRect();return d.scrollTop===0&&window.scrollY===0&&document.activeElement===document.querySelector("#birth-title")&&r.top>=dr.top&&r.bottom<=dr.bottom&&r.top>=0&&r.bottom<=innerHeight&&a.getAnimations().some(x=>x.playState==="running")})()'
  $null=Eval-JS 'document.querySelector("#birth-close").click()'
 }
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=800;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Eval-JS 'state.avatarStatus="draft";makeDraft={...defaults,avatarType:"cute_b",eyeShape:"almond",irisColor:"blue"};goMakeStep(10);document.querySelector("#make-finish").click();Promise.all([...document.querySelectorAll("#birth-avatar img")].map(i=>i.decode())).then(()=>{document.querySelectorAll("#birth-dialog *").forEach(e=>e.getAnimations().filter(a=>Number.isFinite(a.effect.getComputedTiming().endTime)).forEach(a=>a.finish()));return new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))})'
  Check "Celebration presents saved avatar at $width" '(()=>{const d=document.querySelector("#birth-dialog"),a=d.querySelector("#birth-avatar .avatar-stack"),r=d.getBoundingClientRect();return d.open&&d.dataset.celebration==="birth"&&!!a&&!!a.querySelector("[data-eye-shape=almond]")&&state.avatarType==="cute_b"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).irisColor==="blue"&&r.width<=innerWidth&&r.height<=innerHeight})()'
  Check "Scent preview matches recommendation without choosing it at $width" '(()=>{let r=KyaraFragrance.recommend(state)[0].recipe;return document.querySelector("#birth-scent-title").textContent===r.name&&r.notes.every(id=>document.querySelector("#birth-scent-notes").textContent.includes(KyaraFragrance.notes.find(n=>n[0]===id)[1]))&&state.scent===null})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "celebration-$width.png"),[Convert]::FromBase64String($shot.data))
  Check "Close returns to review at $width" 'document.querySelector("#birth-close").click();!document.querySelector("#birth-dialog").open&&makeStep===10'
 }
 foreach($pair in @(@('makeHairColor','lavender'),@('irisColor','jade'))){
  Check ("Changing $($pair[0]) uses the subtle celebration") ('(()=>{makeDraft.'+$pair[0]+'="'+$pair[1]+'";document.querySelector("#make-finish").click();const d=document.querySelector("#birth-dialog"),a=d.querySelector(".birth-avatar"),s=d.querySelector(".birth-sparkles span");return d.dataset.celebration==="update"&&state.'+$pair[0]+'==="'+$pair[1]+'"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).'+$pair[0]+'==="'+$pair[1]+'"&&getComputedStyle(a).animationName==="none"&&getComputedStyle(s).animationName==="update-sparkle"})()')
  $null=Eval-JS 'document.querySelector("#birth-close").click()'
 }
 Check 'Saving unchanged appearance has no new celebration' '(()=>{document.querySelector("#make-finish").click();const d=document.querySelector("#birth-dialog");return d.dataset.celebration==="unchanged"&&getComputedStyle(d.querySelector(".birth-sparkles span")).animationName==="none"})()'
 Check 'Birth replay works repeatedly without changing saved appearance' '(()=>{const saved=localStorage.getItem(STORAGE_KEY),d=document.querySelector("#birth-dialog"),b=document.querySelector("#birth-replay");b.click();if(d.dataset.celebration!=="birth"||getComputedStyle(d.querySelector(".birth-avatar")).animationName!=="birth-arrive")return false;d.querySelectorAll("*").forEach(e=>e.getAnimations().filter(a=>Number.isFinite(a.effect.getComputedTiming().endTime)).forEach(a=>a.finish()));b.click();return d.dataset.celebration==="birth"&&d.querySelector(".birth-avatar").getAnimations().some(a=>a.playState==="running")&&localStorage.getItem(STORAGE_KEY)===saved})()'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=480;deviceScaleFactor=1;mobile=($width -lt 800)}
  Check "Replay scrolls avatar into view before animation at $width" '(()=>{const d=document.querySelector("#birth-dialog"),b=document.querySelector("#birth-replay"),a=document.querySelector("#birth-avatar");d.scrollTop=d.scrollHeight;if(d.scrollTop<50)return false;b.click();const r=a.getBoundingClientRect(),dr=d.getBoundingClientRect();return d.scrollTop===0&&r.top>=dr.top&&r.bottom<=dr.bottom&&r.top>=0&&r.bottom<=innerHeight&&a.getAnimations().some(x=>x.playState==="running")})()'
 }
 $null=Eval-JS 'document.querySelector("#birth-close").click()'
 $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
 Check 'Reduced motion leaves avatar and buttons visible' '(()=>{document.querySelector("#make-finish").click();const a=document.querySelector("#birth-avatar"),b=document.querySelector("#birth-room");return getComputedStyle(a).animationName==="none"&&a.getBoundingClientRect().height>0&&b.getBoundingClientRect().height>0})()'
 Check 'Room action closes celebration and navigates' 'document.querySelector("#birth-room").click();!document.querySelector("#birth-dialog").open&&location.hash==="#room"'
 Check 'Scent action opens recommendations without selecting one' '(()=>{location.hash="#make";goMakeStep(10);document.querySelector("#make-finish").click();document.querySelector("#birth-scent-link").click();return !document.querySelector("#birth-dialog").open&&location.hash==="#diagnosis"&&state.scent===null})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' celebration checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
