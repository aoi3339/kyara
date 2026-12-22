$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/home-showcase')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.addScriptToEvaluateOnNewDocument' @{source='window.setInterval=(fn)=>{window.showcaseTick=fn;return 1};'}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#home')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof showcaseTick==="function"'){break}}
 Check 'Seven CUTE design files are present' '(async()=>{const a=KyaraCatalog.filter(x=>x.style==="CUTE");return a.length===7&&(await Promise.all(a.map(x=>new Promise(r=>{let i=new Image();i.onload=()=>r(true);i.onerror=()=>r(false);i.src="../assets/avatars/designs/"+x.file})))).every(Boolean)})()'
 foreach($width in @(390,680,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 600)}
  Check "Home layout fits viewport at $width" '(()=>{let a=document.querySelector(".hero-showcase"),i=a.querySelector(".is-visible"),r=a.getBoundingClientRect();return r.width>0&&i.naturalWidth>0&&document.documentElement.scrollWidth<=innerWidth})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "home-$width.png"),[Convert]::FromBase64String($shot.data))
 }
 Check 'Three home cards link to their matching pages' '(async()=>{for(const route of ["make","diagnosis","workshop"]){location.hash="home";await new Promise(r=>setTimeout(r,30));const a=document.querySelector(`.home-step>a[href="#${route}"]`);if(!a)return false;a.click();await new Promise(r=>setTimeout(r,30));if(document.querySelector(`[data-view="${route}"]`).hidden)return false}location.hash="home";await new Promise(r=>setTimeout(r,30));return true})()'
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=900;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'document.querySelector(".home-step").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'home-steps-mobile.png'),[Convert]::FromBase64String($shot.data))
 Check 'Showcase advances to the next CUTE design' '(async()=>{let before=document.querySelector(".hero-showcase-image.is-visible").src;await showcaseTick();return document.querySelector(".hero-showcase-image.is-visible").src!==before})()'
 Check 'Pause stops the slideshow and resume restarts it' '(async()=>{const b=document.querySelector("#hero-slideshow-toggle"),before=document.querySelector(".hero-showcase-image.is-visible").src;b.click();await showcaseTick();if(document.querySelector(".hero-showcase-image.is-visible").src!==before||b.getAttribute("aria-pressed")!=="true")return false;b.click();await showcaseTick();return document.querySelector(".hero-showcase-image.is-visible").src!==before})()'
 $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
 $null=Eval-JS 'new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 Check 'Reduced motion stops image switching' '(async()=>{const before=document.querySelector(".hero-showcase-image.is-visible").src;await showcaseTick();return document.querySelector(".hero-showcase-image.is-visible").src===before&&document.querySelector("#hero-slideshow-toggle").hidden})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' home showcase checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
