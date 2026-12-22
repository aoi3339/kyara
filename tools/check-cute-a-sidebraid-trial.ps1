$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-a-sidebraid-trial')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($eyes in @('round','droop','almond')){foreach($color in @('brown','iceblue')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",eyeShape:"'+$eyes+'",makeHairColor:"'+$color+'",eyebrow:"arch",ornament:"pin"};goMakeStep(10);document.querySelector("#character-preview").dataset.mode="face";(()=>{const f=document.querySelector("#character-preview .avatar-stack"),base=f.querySelector(":scope > img"),t=f.querySelector("[data-color-layer=makeHairColor]"),i=document.createElement("img");i.src="../assets/avatars/studies/cute_a_short_sidebraid_compatible_trial.png";i.style.maskImage="radial-gradient(ellipse 8% 7% at 68% 20%, black 45%, transparent 100%)";i.style.webkitMaskImage=i.style.maskImage;base.after(i);if(t){const c=i.cloneNode();c.style.filter=t.style.filter;t.after(c)}})();document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$eyes-$color.png"),[Convert]::FromBase64String($shot.data))
 }}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output 'Captured 6 candidate combinations; inspect alignment before enabling.'
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
