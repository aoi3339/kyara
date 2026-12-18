$ErrorActionPreference='Stop'
# Reuse the existing local CDP helpers, not its study-specific test body.
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-material-study.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'"))
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$targets=Invoke-RestMethod "http://127.0.0.1:$port/json/list";$target=@($targets|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=CDP 'Runtime.enable';$null=CDP 'Page.enable'
 $null=CDP 'Page.navigate' @{url=([Uri](Join-Path $PSScriptRoot 'avatar-material-study/composite.html')).AbsoluteUri}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(JS 'document.readyState==="complete" && [...document.images].every(i=>i.complete && i.naturalWidth===1024)'){break}}
 Check 'Original and composite images load' '[...document.images].length===2 && [...document.images].every(i=>i.complete && i.naturalWidth===1024 && i.naturalHeight===1536)'
 Snapshot 'partial-composite-desktop' 1200
 $null=JS 'document.querySelector("#dark").click();document.querySelector("#zoom").click()';Snapshot 'partial-composite-face-dark' 1200
 foreach($mode in @('restored','mask')){
  $null=JS ('document.querySelector("#mode").value="'+$mode+'";document.querySelector("#mode").dispatchEvent(new Event("change"));new Promise(r=>{const i=document.querySelector("#result");if(i.complete)r();else i.onload=r;})')
  Check ($mode+' image loaded') 'document.querySelector("#result").complete && document.querySelector("#result").naturalWidth===1024'
  Snapshot ('partial-composite-'+$mode) 1200
 }
 $null=JS 'document.querySelector("#mode").value="clean";document.querySelector("#mode").dispatchEvent(new Event("change"));document.querySelector("#dark").click();document.querySelector("#zoom").click();new Promise(r=>{const i=document.querySelector("#result");if(i.complete)r();else i.onload=r;})'
 foreach($width in @(390,320)){Snapshot ('partial-composite-mobile-'+$width) $width;Check ('Viewport fits '+$width) ('innerWidth<='+($width+1)+' && document.documentElement.scrollWidth<='+($width+1))}
 foreach($name in $appBefore.Keys){if($appBefore[$name]-ne(Get-FileHash (Join-Path $root $name)).Hash){throw "App changed: $name"}};$checks.Add('Production app hashes unchanged')
 if($errors.Count){throw ($errors-join"`n")};$checks.Add('No browser exceptions')
 $result=@{checks=$checks.ToArray();status='comparison_page_works_not_a_part_quality_pass';screenshots='qa-output/material-study-01/partial-composite-*'}
 [IO.File]::WriteAllText((Join-Path $out 'partial-composite-page-results.json'),($result|ConvertTo-Json -Depth 8),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS '+$checks.Count+' comparison-page checks.')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
