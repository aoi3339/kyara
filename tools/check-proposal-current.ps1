$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/proposal-current')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=([Uri](Join-Path $root 'proposal/index.html')).AbsoluteUri}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete"'){break}}
  Check "proposal does not overflow at $width" 'document.documentElement.scrollWidth<=innerWidth+1'
  Check "proposal retains its sections and tables at $width" '!!document.querySelector("#proposal-00")&&!!document.querySelector("#proposal-04 table")&&!!document.querySelector("#proposal-05")&&!!document.querySelector("#proposal-07")'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "proposal-$width.png"),[Convert]::FromBase64String($shot.data))
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' proposal viewport checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
