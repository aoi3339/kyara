$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/atelier-prototype')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#atelier')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
  Check "empty atelier $width" '(()=>{state={...defaults,notes:[]};render();return !document.querySelector("#atelier-empty").hidden&&document.querySelector("#atelier-experience").hidden})()'
  $null=Eval-JS 'state={...defaults,avatarStatus:"created",avatarType:"cute_b",eyeShape:"droop",notes:[]};render();Promise.all([...document.querySelectorAll(".atelier-traveler img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
  Check "saved avatar $width" '(()=>{let v=document.querySelector("#atelier-experience"),a=v.querySelector(".avatar-stack");return !v.hidden&&!!a.querySelector("img[src*=eyes_droop]")&&document.documentElement.scrollWidth<=innerWidth&&!!v.querySelector("a[href=\"#diagnosis\"]")})()'
  Check "pause and resume $width" '(()=>{const b=document.querySelector("#atelier-motion-toggle"),s=document.querySelector(".atelier-stage");b.click();if(!s.classList.contains("is-paused")||b.getAttribute("aria-pressed")!=="true")return false;b.click();return !s.classList.contains("is-paused")})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "atelier-$width.png"),[Convert]::FromBase64String($shot.data))
 }
 $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
 $null=Eval-JS 'new Promise(r=>setTimeout(r,100))'
 Check 'Reduced motion stops movement' 'document.querySelector("#atelier-motion-toggle").hidden&&getComputedStyle(document.querySelector(".atelier-traveler")).animationName==="none"'
 Check 'Reduced motion disables heading reveal' 'getComputedStyle(document.querySelector("[data-view=atelier] .view-header h1")).animationName==="none"'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' atelier checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}