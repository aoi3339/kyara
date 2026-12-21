$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/face-hair-visual')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($type in @('cute_a','cute_b')){foreach($shape in @('round','droop','almond')){foreach($color in @('brown','jade','blue','violet','gray','amber')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",eyeShape:"'+$shape+'",irisColor:"'+$color+'"};goMakeStep(3);Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$type $shape $color renders color sample") '(()=>{const s=document.querySelector("#eye-selection-sample");return s&&[...s.querySelectorAll("img")].every(i=>i.naturalWidth>0)&&(makeDraft.irisColor==="brown"||!!s.querySelector("[data-color-layer=irisColor]"))})()'
  if($color -in @('jade','blue')){$rect=Eval-JS '(()=>{const r=document.querySelector("#eye-selection-sample").getBoundingClientRect();return{x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()';$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$type-$shape-$color.png"),[Convert]::FromBase64String($shot.data))}
 }}}
 foreach($hair in @('original','medium','wave','long','long_straight')){foreach($shape in @('round','droop','almond')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",eyeShape:"'+$shape+'",hairStyle:"'+$hair+'",makeHairColor:"iceblue",irisColor:"amber"};goMakeStep(10);previewMode="face";render();document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$hair $shape renders colored face") '(()=>{const p=document.querySelector("#character-preview");return p.querySelectorAll("img").length>0&&[...p.querySelectorAll("img")].every(i=>i.naturalWidth>0)})()'
  $rect=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return{x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()';$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "hair-$hair-$shape.png"),[Convert]::FromBase64String($shot.data))
 }}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' face and hair render checks; visual review required')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
