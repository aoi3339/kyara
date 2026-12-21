$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-b-eye-comparison')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=800;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($shape in @('round','droop')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",eyeShape:"'+$shape+'",irisColor:"brown"};goMakeStep(2);Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  $rect=Eval-JS '(()=>{const r=document.querySelector("#eye-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=2}}
  [IO.File]::WriteAllBytes((Join-Path $out "$shape.png"),[Convert]::FromBase64String($shot.data))
 }
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
Add-Type -AssemblyName System.Drawing
$canvas=[Drawing.Bitmap]::new(1200,310)
$g=[Drawing.Graphics]::FromImage($canvas)
try{
 $g.Clear([Drawing.Color]::FromArgb(246,244,238))
 $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
 $font=[Drawing.Font]::new('Yu Gothic UI',16)
 $brush=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(45,68,57))
 foreach($item in @(@('round','ROUND (current)',0),@('droop','DROOP (current)',1),@('cool','COOL (draft)',2))){
  $x=20+400*$item[2];$g.DrawString($item[1],$font,$brush,$x,18)
  $path=if($item[0] -eq 'cool'){Join-Path $root 'assets/avatars/studies/cute_b_cool_open_preview.png'}else{Join-Path $out ($item[0]+'.png')}
  $img=[Drawing.Image]::FromFile($path)
  try{
   $dest=[Drawing.Rectangle]::new($x,65,360,200)
   if($item[0] -eq 'cool'){$src=[Drawing.Rectangle]::new(335,320,370,205);$g.DrawImage($img,$dest,$src,[Drawing.GraphicsUnit]::Pixel)}else{$g.DrawImage($img,$dest)}
  }finally{$img.Dispose()}
 }
 $canvas.Save((Join-Path $out 'comparison.png'),[Drawing.Imaging.ImageFormat]::Png)
}finally{$g.Dispose();$canvas.Dispose();if($font){$font.Dispose()};if($brush){$brush.Dispose()}}
Write-Output "Current eye samples saved to $out"
