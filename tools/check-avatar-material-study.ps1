$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output/material-study-01'
$parts=Join-Path $root 'assets/avatars/studies'
[void][IO.Directory]::CreateDirectory($out)
[void][IO.Directory]::CreateDirectory($parts)
$profile=Join-Path $out 'chrome-profile'
$portFile=Join-Path $profile 'DevToolsActivePort'
if(Test-Path -LiteralPath $portFile){Remove-Item -LiteralPath $portFile}
$sourcePath=Join-Path $root 'assets/avatars/designs/kyara_01_cute_b_iceblue.png'
$before=(Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash
$appBefore=@{};foreach($name in @('app/app.js','app/make.js','app/index.html','app/style.css')){$appBefore[$name]=(Get-FileHash (Join-Path $root $name)).Hash}
$process=Start-Process -FilePath 'C:/Program Files/Google/Chrome/Application/chrome.exe' -ArgumentList @('--headless=new','--disable-gpu','--allow-file-access-from-files','--no-first-run','--no-default-browser-check','--remote-debugging-port=0',('--user-data-dir="'+$profile+'"'),'about:blank') -WindowStyle Hidden -PassThru
$script:socket=$null;$script:sequence=0;$errors=[Collections.Generic.List[string]]::new();$checks=[Collections.Generic.List[string]]::new()
function CDP($method,$parameters=@{}){
 $script:sequence++;$id=$script:sequence
 $bytes=[Text.Encoding]::UTF8.GetBytes((@{id=$id;method=$method;params=$parameters}|ConvertTo-Json -Depth 20 -Compress))
 $cancel=[Threading.CancellationTokenSource]::new(30000)
 try{
  $script:socket.SendAsync([ArraySegment[byte]]::new($bytes),[Net.WebSockets.WebSocketMessageType]::Text,$true,$cancel.Token).GetAwaiter().GetResult()
  while($true){$stream=[IO.MemoryStream]::new();do{$buffer=New-Object byte[] 65536;$received=$script:socket.ReceiveAsync([ArraySegment[byte]]::new($buffer),$cancel.Token).GetAwaiter().GetResult();$stream.Write($buffer,0,$received.Count)}while(-not $received.EndOfMessage)
   $message=[Text.Encoding]::UTF8.GetString($stream.ToArray())|ConvertFrom-Json;$stream.Dispose()
   if($message.method -eq 'Runtime.exceptionThrown'){$errors.Add(($message.params|ConvertTo-Json -Depth 10 -Compress))}
   if($message.id -eq $id){if($message.error){throw ($message.error|ConvertTo-Json)};return $message.result}
  }
 }finally{$cancel.Dispose()}
}
function JS($expression){$r=CDP 'Runtime.evaluate' @{expression=$expression;returnByValue=$true;awaitPromise=$true};if($r.exceptionDetails){throw ($r.exceptionDetails|ConvertTo-Json -Depth 10)};return $r.result.value}
function Check($name,$expression){if(-not(JS $expression)){throw "FAIL: $name"};$checks.Add($name)}
function Snapshot($name,$width){$null=CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=($width -lt 650)};$null=JS 'new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))';$r=CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true};[IO.File]::WriteAllBytes((Join-Path $out ($name+'.png')),[Convert]::FromBase64String($r.data))}
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$targets=Invoke-RestMethod "http://127.0.0.1:$port/json/list";$target=@($targets|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=CDP 'Runtime.enable';$null=CDP 'Page.enable'
 $null=CDP 'Page.navigate' @{url=([Uri](Join-Path $PSScriptRoot 'avatar-material-study/index.html')).AbsoluteUri}
 for($i=0;$i -lt 200;$i++){Start-Sleep -Milliseconds 100;if(JS 'Boolean(window.study?.ready || window.studyError)'){break}}
 Check 'Local study loads source without API or generation' 'Boolean(window.study?.ready) && !window.studyError'
 Check 'Original reproduced by six visible layers' 'study.statistics.reconstructionPass'
 foreach($kind in @('hair','iris','cloth')){Check ($kind+' recolor changes pixels only in mask, alpha retained') ('study.statistics.'+$kind+'OutsideMaskChanges===0 && study.statistics.'+$kind+'AlphaChanges===0 && study.statistics.'+$kind+'ChangedPixels>0')}
 Snapshot 'review-original-desktop' 1200
 foreach($name in @(JS 'Object.keys(study.exportsByName)')){$data=JS ('study.exportsByName['+($name|ConvertTo-Json -Compress)+']');[IO.File]::WriteAllBytes((Join-Path $parts ('cute_b_01_'+$name+'.png')),[Convert]::FromBase64String(($data -split ',',2)[1]))}
 $null=JS 'document.querySelector("#background").value="dark";study.draw()';Snapshot 'review-dark' 1200
 $null=JS 'document.querySelector("#hair").value="silver";document.querySelector("#iris").value="jade";document.querySelector("#cloth").value="rose";study.draw()';Snapshot 'review-recolored' 1200
 $null=JS 'document.querySelector("#zoom").checked=true;study.draw()';Snapshot 'review-face-recolored' 1200
 $null=JS 'document.querySelector("#hair").value="black";study.draw()';Snapshot 'review-face-black-hair' 1200
 $null=JS 'document.querySelector("#hair").value="silver";study.draw()'
 $null=JS 'document.querySelector("#show-ornament").checked=false;study.draw()';Check 'Missing under-ornament pixels flagged' '!document.querySelector("#warning").hidden && !study.statistics.interchangeableOrnamentPass';Snapshot 'review-ornament-hole' 1200
 $null=JS 'document.querySelector("#show-hair").checked=false;study.draw()';Check 'Missing under-hair pixels flagged' '!document.querySelector("#warning").hidden && !study.statistics.interchangeableHairPass';Snapshot 'review-hair-holes' 1200
 $null=JS 'document.querySelector("#show-hair").checked=true;document.querySelector("#show-ornament").checked=true;document.querySelector("#zoom").checked=false;document.querySelector("#body").value="base";study.draw()';Snapshot 'review-body-swap-not-passed' 1200
 $null=JS 'document.querySelector("#body").value="original";document.querySelector("#hair").value="original";document.querySelector("#iris").value="original";document.querySelector("#cloth").value="original";document.querySelector("#background").value="cream";study.draw()'
 foreach($width in @(390,320)){Snapshot ('review-mobile-'+$width) $width;Check ('Viewport and content fit '+$width) ('innerWidth<='+($width+1)+' && document.documentElement.scrollWidth<='+($width+1))}
 $stats=JS 'study.statistics'
 $after=(Get-FileHash -LiteralPath $sourcePath -Algorithm SHA256).Hash
 if($before -ne $after){throw 'Source image changed'};$checks.Add('Source image hash unchanged')
 foreach($name in $appBefore.Keys){if($appBefore[$name] -ne (Get-FileHash (Join-Path $root $name)).Hash){throw "App changed: $name"}};$checks.Add('Production app files unchanged')
 if($errors.Count){throw ($errors -join "`n")};$checks.Add('No browser exceptions')
 $result=@{status='partial_technical_success_not_production_ready';source_sha256=$before;checks=$checks.ToArray();statistics=$stats;files=@(Get-ChildItem $parts -Filter 'cute_b_01_*.png' -File|ForEach-Object{@{name=$_.Name;sha256=(Get-FileHash $_.FullName).Hash}});quality_gates=@{reconstruction=$stats.reconstructionPass;mask_isolation=$true;visual_mask_quality='not_passed_hair_boundary_and_hidden_regions_need_repair';free_hair_swap=$false;free_ornament_swap=$false;full_outfit_swap=$false;store_compatibility=$false};scope='01 CUTE B only. Visible partitions are not interchangeable complete parts. No production app changes.'}
 [IO.File]::WriteAllText((Join-Path $parts 'cute_b_01_manifest.json'),($result|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),($result|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS '+$checks.Count+' technical checks; free interchange and store gates NOT PASSED.')
 Write-Output ($stats|ConvertTo-Json -Compress)
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
