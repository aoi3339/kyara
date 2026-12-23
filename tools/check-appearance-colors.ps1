$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/appearance-colors')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=500;height=1000;deviceScaleFactor=1;mobile=$true}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($hair in @('original','medium','wave','long','long_straight')){foreach($outfit in @('original','modern','layered')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",hairStyle:"'+$hair+'",outfitStyle:"'+$outfit+'",makeHairColor:"pink",garmentColor:"sage"};goMakeStep(8);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>setTimeout(r,100)))')
  Check "$hair $outfit garment layer contains only body" '(()=>{const e=document.querySelector("#appearance-selection-sample [data-color-layer=garmentColor]");return !!e&&e.querySelectorAll("img").length===1&&e.querySelector("img").src.includes("body_")})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out ("$hair-$outfit.png")),[Convert]::FromBase64String($shot.data))
 }}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' appearance checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}