$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/hair-colors')
Invoke-Expression $prefix
$sourceHashes=@{};foreach($style in @('original','medium')){$sourceHashes[$style]=(Get-FileHash (Join-Path $root ('assets/avatars/parts/cute_b_head_'+$style+'.png'))).Hash}
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 # 画面遷移アニメーションの途中を比較しないよう、色の検証では動きを停止する。
 $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraHairMasks!=="undefined"'){break}}
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=844;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",eyeShape:"almond",irisColor:"jade",garmentColor:"rose"};goMakeStep(10);document.querySelector("[data-preview-mode=face]").click();document.querySelector(".make-editor").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 $cases=[Collections.Generic.List[object]]::new()
 foreach($style in @('original','medium')){
  foreach($color in @('brown','sage','charcoal','flax','auburn','pink','iceblue','lavender')){
   $null=Eval-JS ('makeDraft.hairStyle="'+$style+'";makeDraft.makeHairColor="'+$color+'";render();Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>setTimeout(r,100)))')
   $geometry=Eval-JS '(()=>{const stage=document.querySelector("#character-preview").getBoundingClientRect(),art=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect();return {clip:{x:stage.x,y:stage.y,width:stage.width,height:stage.height,scale:1},art:{x:art.x,y:art.y,width:art.width,height:art.height}};})()'
   $screenshot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
   [IO.File]::WriteAllBytes((Join-Path $out ($style+'-'+$color+'.png')),[Convert]::FromBase64String($screenshot.data))
   $js='(async()=>{const image=new Image();image.src="data:image/png;base64,'+$screenshot.data+'";await image.decode();const canvas=document.createElement("canvas");canvas.width=image.width;canvas.height=image.height;const c=canvas.getContext("2d");c.drawImage(image,0,0);const a='+($geometry.art|ConvertTo-Json -Compress)+';const read=([x,y])=>[...c.getImageData(Math.round(a.x+x*a.width/1024),Math.round(a.y+y*a.height/1536),1,1).data];return {skin:[[590,320],[555,350],[515,445],[515,490],[420,460],[620,460],[350,450],[700,450],[440,410],[598,410]].map(read),hair:[[500,180],[620,180],[300,420],[736,400]].map(read)};})()'
   $pixels=Eval-JS $js
   if($color-eq'brown'){$baseline=$pixels}
   else {
    if(($pixels.skin|ConvertTo-Json -Compress)-ne($baseline.skin|ConvertTo-Json -Compress)){throw "Skin or eye color changed: $style $color"};$checks.Add("$style $color preserves ten face/eye samples")
    if(($pixels.hair|ConvertTo-Json -Compress)-eq($baseline.hair|ConvertTo-Json -Compress)){throw "Hair did not change: $style $color"};$checks.Add("$style $color changes hair")
   }
   $cases.Add(@{style=$style;color=$color;pixels=$pixels})
  }
 }
 foreach($style in $sourceHashes.Keys){if($sourceHashes[$style]-ne(Get-FileHash (Join-Path $root ('assets/avatars/parts/cute_b_head_'+$style+'.png'))).Hash){throw 'Original head changed'}};$checks.Add('Original head images unchanged')
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")};$checks.Add('No JavaScript exceptions')
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),(@{checks=$checks.ToArray();cases=$cases.ToArray();scope='Two selectable CUTE B hairstyles, six existing colors; sampled skin/eyes, full visual review required.'}|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS: '+$checks.Count+' hair checks; twelve screenshots in qa-output/hair-colors')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id}}
