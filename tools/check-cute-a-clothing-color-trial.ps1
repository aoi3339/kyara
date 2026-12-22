$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-a-clothing-color-trial')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($outfit in @('original','modern','layered')){foreach($color in @('sage','indigo','rose','charcoal','sand')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",outfitStyle:"'+$outfit+'"};goMakeStep(10);(()=>{const f=document.querySelector("#character-preview .avatar-stack"),src=f.querySelector("[data-outfit-style]")||f.querySelector(":scope > img"),layer=document.createElement("div");layer.className="avatar-art avatar-tint";const i=src.cloneNode(true);layer.append(i);const svg=`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1536"><mask id="m"><path d="M425 785 L600 785 L620 880 L655 980 L730 1305 L290 1305 L365 980 L400 880 Z" fill="white"/><path d="M535 800 L620 800 L620 865 L700 1110 L630 1140 L580 875 Z" fill="black"/></mask><rect width="1024" height="1536" fill="white" mask="url(#m)"/></svg>`;layer.style.maskImage="url(\"data:image/svg+xml,"+encodeURIComponent(svg)+"\")";layer.style.webkitMaskImage=layer.style.maskImage;layer.style.maskSize="100% 100%";layer.style.filter=('+(@{sage='"grayscale(1) sepia(.35) saturate(1.4) hue-rotate(65deg) brightness(1.08)"';indigo='"grayscale(1) sepia(.4) saturate(1.8) hue-rotate(165deg) brightness(.8)"';rose='"grayscale(1) sepia(.4) saturate(1.3) hue-rotate(300deg) brightness(1.08)"';charcoal='"grayscale(1) brightness(.55)"';sand='"sepia(.25) brightness(1.18)"'}[$color])+');f.append(layer)})();document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$outfit-$color.png"),[Convert]::FromBase64String($shot.data))
 }}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output 'Captured 15 clothing color candidates; inspect alignment and colors before enabling.'
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
