$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1')).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/hair-color-study')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0]
 $target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new()
 $null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1100;height=800;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState === "complete" && typeof hairSampleMask === "function"'){break}}
 $js=@'
(async()=>{
 const ns='http://www.w3.org/2000/svg',svg=document.createElementNS(ns,'svg'),defs=document.createElementNS(ns,'defs'),filter=document.createElementNS(ns,'filter'),matrix=document.createElementNS(ns,'feColorMatrix');
 svg.setAttribute('width','0');svg.setAttribute('height','0');filter.id='study-black';filter.setAttribute('color-interpolation-filters','sRGB');matrix.setAttribute('type','matrix');matrix.setAttribute('values',[...[62,68,80].flatMap(c=>[.2126*c/115,.7152*c/115,.0722*c/115,0,0]),0,0,0,1,0].join(' '));filter.append(matrix);defs.append(filter);svg.append(defs);
 const choices=[['\u30d6\u30e9\u30a6\u30f3','saturate(.75) brightness(1.05)'],['\u30bb\u30fc\u30b8\u30b0\u30ea\u30fc\u30f3','grayscale(1) sepia(.35) saturate(1.05) hue-rotate(65deg) brightness(1.23) contrast(.87)'],['\u58a8\u7070','grayscale(1) brightness(.85) contrast(.9)'],['\u4e9c\u9ebb','sepia(.3) brightness(1.18) saturate(.65)'],['\u8d64\u8336','hue-rotate(-20deg) saturate(1.05) brightness(1.05)'],['\u304f\u3059\u307f\u30d4\u30f3\u30af','grayscale(1) sepia(.32) saturate(1.15) hue-rotate(300deg) brightness(1.27) contrast(.82)'],['\u30a2\u30a4\u30b9\u30d6\u30eb\u30fc','grayscale(1) sepia(.3) saturate(1.3) hue-rotate(165deg) brightness(1.25) contrast(.88)'],['\u8584\u7d2b','grayscale(1) sepia(.42) saturate(1.55) hue-rotate(220deg) brightness(1.25) contrast(.85)']];
 const style=document.createElement('style');style.textContent='*{box-sizing:border-box}body{margin:0;background:#e4ede6;color:#253b32;font-family:Meiryo,sans-serif}.sheet{padding:24px 32px}h1{font-size:22px;margin:0 0 6px}p{font-size:13px;margin:0 0 18px}.grid{display:grid;grid-template-columns:repeat(4,1fr);gap:14px}.card{background:#f8f6f0;border-radius:12px;padding:10px;text-align:center}.pic{height:245px;overflow:hidden;position:relative;background:#ece9e1;border-radius:8px}.pic img{position:absolute;width:430px;max-width:none;height:auto;left:50%;top:-15px;transform:translateX(-50%)}.label{font-size:16px;padding:10px 0 4px}';
 const sheet=document.createElement('main');sheet.className='sheet';const h=document.createElement('h1');h.textContent='\u9aea\u8272\u306e\u898b\u672c\uff08\u30b7\u30e7\u30fc\u30c8\uff09';const p=document.createElement('p');p.textContent='\u63a1\u7528\u6e08\u307f\u30a2\u30d0\u30bf\u30fc\u3092\u53c2\u8003\u306b\u3057\u305f\u8272\u306e\u8a66\u4f5c';const grid=document.createElement('div');grid.className='grid';
 for(const [label,color] of choices){const card=document.createElement('div'),pic=document.createElement('div'),img=document.createElement('img'),caption=document.createElement('div');card.className='card';pic.className='pic';caption.className='label';caption.textContent=label;img.src='../assets/avatars/base/cute_a_base.png';img.style.maskImage=hairSampleMask('cute_a','original');img.style.filter=color;pic.append(img);card.append(pic,caption);grid.append(card)}
 sheet.append(h,p,grid);document.body.replaceChildren(svg,style,sheet);await Promise.all([...document.images].map(i=>i.decode()));return true;
})()
'@
 $null=Eval-JS $js
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
 $path=Join-Path $out 'cute-a-short-hair-colors-purple.png';[IO.File]::WriteAllBytes($path,[Convert]::FromBase64String($shot.data));Write-Output $path
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}

