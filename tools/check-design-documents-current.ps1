$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/design-documents-current')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($file in @('sitemap','wireframe','design-guideline')){foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=([Uri](Join-Path $root "$file/index.html")).AbsoluteUri}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete"'){break}}
  Check "$file $width no page overflow" 'document.documentElement.scrollWidth<=innerWidth+1'
  Check "$file $width has shared style and navigation" '[...document.querySelectorAll("link")].some(e=>e.getAttribute("href").includes("documents.css"))&&!!document.querySelector("main h1")&&[...document.querySelectorAll("a")].some(e=>e.getAttribute("href").includes("app/index.html"))'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "$file-$width.png"),[Convert]::FromBase64String($shot.data))
 }}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' document viewport checks; review screenshots')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
