$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/workshop-ui')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#workshop')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && document.querySelectorAll("#bottle-options button").length===3'){break}}
  Check "workshop layout $width" 'document.querySelectorAll(".workshop-step svg").length===3&&document.documentElement.scrollWidth<=innerWidth'
  Check "bottle selection $width" '(()=>{let b=document.querySelector("#bottle-options [data-value=drop]");b.click();return b.getAttribute("aria-pressed")==="true"&&state.bottle==="drop"&&memo().includes("\u3057\u305a\u304f")})()'
  Check "legacy bottle is preserved $width" '(()=>{state.bottle="leaf";save();render();return !document.querySelector("#bottle-legacy").hidden&&validateState(JSON.parse(localStorage.getItem(STORAGE_KEY))).bottle==="leaf"})()'
  Check "details and booking $width" '(()=>{let d=document.querySelector(".workshop-details");d.open=true;return d.open&&!!document.querySelector(".workshop-next a[href=\"#booking\"]")})()'
  $null=Eval-JS 'document.querySelector("#bottle-options [data-value=drop]").click();document.querySelector(".workshop-bottle").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "workshop-$width.png"),[Convert]::FromBase64String($shot.data))
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' workshop checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}