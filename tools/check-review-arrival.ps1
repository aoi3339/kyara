$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/review-arrival')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
  $null=Eval-JS 'goMakeStep(9);document.querySelector("#make-next").click();new Promise(r=>setTimeout(r,1300))'
  Check "review arrival $width" '(()=>{let e=document.querySelector(".make-editor"),p=document.querySelector("#character-preview"),a=p.querySelector(".avatar-stack");let x=a.getBoundingClientRect(),v=p.querySelector(".preview-viewport").getBoundingClientRect();return makeStep===10&&e.classList.contains("review-arrival")&&!p.hidden&&document.documentElement.scrollWidth<=innerWidth&&x.top+x.height*80/1536>=v.top-2&&x.top+x.height*1440/1536<=v.bottom+2})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "review-$width.png"),[Convert]::FromBase64String($shot.data))
 }
 $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
 Check 'Reduced motion skips arrival animation' '(()=>{goMakeStep(9);goMakeStep(10);return !document.querySelector(".make-editor").classList.contains("review-arrival")})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' review arrival checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}