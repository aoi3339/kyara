$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/hair-only-samples')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=680;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($type in @('cute_a','cute_b')){
  foreach($color in @('brown','lavender')){
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",hairStyle:"original",makeHairColor:"'+$color+'",eyeShape:"almond",irisColor:"blue",eyebrow:"arch"};goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   Check ("$type $color displays only short hair") ('(()=>{const s=document.querySelector("#appearance-selection-sample"),i=s.querySelector("img.hair-only-image");return !!i&&i.naturalWidth>0&&i.src.includes("'+$type+'_short_hair_sample.png")&&!s.querySelector(".wig-stand,[data-eye-shape],[data-eyebrow],[data-color-layer=irisColor]")&&'+$(if($color -eq 'brown'){'i.style.filter==="none"'}else{'i.style.filter.includes("220deg")'})+'})()')
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "$type-short-$color.png"),[Convert]::FromBase64String($shot.data))
  }
 }
 foreach($style in @('long','long_straight')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",hairStyle:"'+$style+'",makeHairColor:"brown"};goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$style has no stand") '!document.querySelector("#appearance-selection-sample .wig-stand") && !!document.querySelector("#appearance-selection-sample img[src*=long_]")'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "cute-b-$style.png"),[Convert]::FromBase64String($shot.data))
 }
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"original",makeHairColor:"lavender",ornament:"flower"};goMakeStep(9);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Flower remains visible with short hair' '!!document.querySelector("#appearance-selection-sample .hair-only-ornament")'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'cute-b-short-flower.png'),[Convert]::FromBase64String($shot.data))
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' hair-only sample checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
