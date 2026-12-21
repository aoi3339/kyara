$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-b-long-boundaries')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1024;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($type in @('cute_a','cute_b')){
  $hair=if($type -eq 'cute_a'){'long_straight'}else{'long_straight'}
  foreach($color in @('charcoal','pink','lavender')){
   $js='(async()=>{const d={...defaults,avatarType:"'+$type+'",hairStyle:"'+$hair+'",makeHairColor:"'+$color+'"};const old=document.querySelector("#qa-boundary");if(old)old.remove();const qa=document.createElement("div");qa.id="qa-boundary";qa.style.cssText="position:fixed;inset:0;background:#f7f5ef;z-index:99999";const box=document.createElement("div");box.style.cssText="width:600px;height:900px;margin:0 auto;";qa.append(box);document.body.append(qa);renderAvatar(box,d);await Promise.all([...box.querySelectorAll("img")].map(i=>i.decode()));return true})()'
   $null=Eval-JS $js
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
   [IO.File]::WriteAllBytes((Join-Path $out "$type-$color.png"),[Convert]::FromBase64String($shot.data))
  }
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output "Saved boundary screenshots to $out"
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}

