$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/hair-refinement-trial')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 $maskData=[Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root 'assets/avatars/parts/cute_b_01_hair_mask_refined_trial.png')));$null=Eval-JS ('KyaraBlueMasks.hair="data:image/png;base64,'+$maskData+'"');
 foreach($type in @('cute_b')){
  $styles=if($type -eq 'cute_a'){@('original','short_sidebraid','medium_straight','long_straight')}else{@('wave')}
  foreach($hair in $styles){foreach($color in @('brown','sage','charcoal','flax','auburn','pink','iceblue','lavender')){foreach($outfit in @('original')){
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",hairStyle:"'+$hair+'",outfitStyle:"'+$outfit+'",makeHairColor:"'+$color+'"};goMakeStep(10);previewMode="face";render();document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   Check "$type $hair $color $outfit assets load" '(()=>{const imgs=[...document.querySelectorAll("#character-preview img")];return imgs.length>0&&imgs.every(i=>i.complete&&i.naturalWidth>0)&&makeDraft.hairStyle===validateState(makeDraft).hairStyle})()'
   $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}}
   [IO.File]::WriteAllBytes((Join-Path $out "$type-$hair-$color-$outfit.png"),[Convert]::FromBase64String($shot.data))
  }}}
 }
 $maskData=[Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root 'assets/avatars/parts/cute_b_01_hair_mask_refined_trial.png')));$null=Eval-JS ('KyaraBlueMasks.hair="data:image/png;base64,'+$maskData+'"');
 foreach($type in @('cute_b')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",garmentColor:"indigo"};goMakeStep(7);document.querySelector("[data-make-value=coat]").click()')
  Check "$type coat restores supported clothing color" 'makeDraft.outfitStyle==="coat"&&makeDraft.garmentColor==="original"&&validateState(makeDraft).garmentColor==="original"'
  Check "$type coat disables unprepared clothing colors" 'KyaraMake.supported("garmentColor","original",makeDraft)&&!KyaraMake.supported("garmentColor","indigo",makeDraft)'
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' asset-load checks; screenshots require visual review')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
