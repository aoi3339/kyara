$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/booking-entry')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#home')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && !!document.querySelector(".hero-actions")'){break}}
  Check "home actions $width" '(()=>{let a=document.querySelector(".hero-actions");return a.querySelector("a[href=\"#make\"]")&&a.querySelector("a[href=\"#booking\"]")&&document.documentElement.scrollWidth<=innerWidth})()'
  $null=Eval-JS 'document.querySelector(".hero-actions a[href=\"#booking\"]").click();new Promise(r=>setTimeout(r,100))'
  Check "booking without avatar $width" '(()=>{let v=document.querySelector("[data-view=booking]");return !v.hidden&&!document.querySelector("#booking-form").hidden&&!!document.querySelector(".booking-intro a[href=\"#make\"]")&&document.documentElement.scrollWidth<=innerWidth})()'
  Check "booking form shortcut $width" '(()=>{document.querySelector("#booking-go-form").click();return document.activeElement.id==="booking-date"})()'
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' booking entry checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}