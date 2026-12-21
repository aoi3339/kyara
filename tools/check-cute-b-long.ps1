$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-b-long')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=680;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'CUTE B can choose the long straight style' '(()=>{makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(5);document.querySelector("[data-hair-length=long]").click();const b=document.querySelector("[data-make-value=long_straight]");if(b.disabled)return false;b.click();return makeDraft.hairStyle==="long_straight"&&!document.querySelector("#make-next").disabled})()'
 Check 'Long selection uses the hair-only sample' '!!document.querySelector("#appearance-selection-sample img[src*=cute_b_long_straight_sample]")'
 $null=Eval-JS 'document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'long-selection.png'),[Convert]::FromBase64String($shot.data))
 Check 'All eight colors and face options survive validation' '(()=>{for(const [c] of KyaraMake.options.makeHairColor)for(const e of ["round","droop","almond"])for(const b of ["original","arch","flat"]){let v=validateState({...defaults,avatarType:"cute_b",hairStyle:"long_straight",makeHairColor:c,eyeShape:e,irisColor:"blue",eyebrow:b});if(v.hairStyle!=="long_straight"||v.makeHairColor!==c||v.eyeShape!==e||v.irisColor!=="blue"||v.eyebrow!==b)return false}return true})()'
 foreach($color in @('brown','charcoal','lavender')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",hairStyle:"long_straight",makeHairColor:"'+$color+'"};goMakeStep(10);document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "review-$color.png"),[Convert]::FromBase64String($shot.data))
 }
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"long_straight",makeHairColor:"pink",eyeShape:"almond",irisColor:"blue",eyebrow:"arch",outfitStyle:"modern",garmentColor:"rose",ornament:"flower"};goMakeStep(10);Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'review-combination.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS 'goMakeStep(9);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Hair accessory is retained on long sample' '!!document.querySelector("#appearance-selection-sample img[src*=ornament]")'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'long-accessory.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"long_straight",makeHairColor:"lavender"};goMakeStep(10)'
 Check 'Long style and selected color persist after saving' '(()=>{document.querySelector("#make-finish").click();let s=JSON.parse(localStorage.getItem(STORAGE_KEY));return s.avatarType==="cute_b"&&s.hairStyle==="long_straight"&&s.makeHairColor==="lavender"})()'
 $null=Call-CDP 'Page.reload' @{}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Long style and selected color persist after reload' 'state.avatarType==="cute_b"&&state.hairStyle==="long_straight"&&state.makeHairColor==="lavender"&&!!document.querySelector("[data-view=room] img[src*=cute_b_long_straight_base]")'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' CUTE B long checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
