$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1')).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/make-samples')
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=($width-lt800)}
  foreach($type in @('cute_a','cute_b','anime_a','anime_b')){
   foreach($step in @(2,3,4,5,6,7,8,9)){
    $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'"};goMakeStep('+$step+');document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
    $js='(()=>{let e=document.querySelector("#eye-selection-sample,#appearance-selection-sample"),p=document.querySelector("#character-preview");return !!e&&p.hidden&&e.getBoundingClientRect().width>0&&e.querySelector("img")?.naturalWidth>0&&document.documentElement.scrollWidth<=innerWidth})()'
    Check ("sample $width $type step $step") $js
    if($step-in@(2,5,7,9)){$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "$width-$type-$step.png"),[Convert]::FromBase64String($shot.data))}
   }
  }
 }
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 Check 'Catalog has 17 hints and keeps examples closed' '(()=>{const c=document.querySelector(".make-catalog");return !c.open&&c.querySelectorAll(".catalog-card").length===17&&c.querySelectorAll(".catalog-card details[open]").length===0&&c.querySelectorAll(".catalog-card img").length===0})()'
 Check 'Catalog clearly marks one available example and 16 pending' '(()=>{const c=[...document.querySelectorAll(".catalog-card")];return c.filter(x=>x.querySelector(".catalog-availability").textContent.includes("\u6e96\u5099\u4e2d")).length===16})()'
 $null=Eval-JS '(()=>{document.querySelector(".make-catalog").open=true;document.querySelector(".catalog-card details").open=true})()'
 $null=Eval-JS 'new Promise(r=>setTimeout(r,200))'
 Check 'Catalog example opens with approved image' '(()=>{const i=document.querySelector(".catalog-card img");return !!i&&i.src.includes("kyara_01_cute_b_iceblue.png")})()'
 $null=Eval-JS 'document.querySelector(".make-catalog").scrollIntoView({block:"start"});document.querySelector(".catalog-card img").decode()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'catalog-mobile.png'),[Convert]::FromBase64String($shot.data))
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1280;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Eval-JS 'document.querySelector(".make-catalog").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 Check 'Open catalog fits desktop viewport' 'document.documentElement.scrollWidth<=innerWidth'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'catalog-desktop.png'),[Convert]::FromBase64String($shot.data))
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'document.querySelector(".make-catalog").open=false'
 Check 'Hair length guidance is shown' '(()=>{goMakeStep(5);return document.querySelector("#make-options-note").textContent.includes("\u9aea\u578b\u306e\u30b5\u30f3\u30d7\u30eb\u306f\u9577\u3055\u306e\u76ee\u5b89\u3067\u3059")})()'
 Check 'Hair lengths filter styles without changing saved appearance' '(()=>{makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(5);const saved=localStorage.getItem(STORAGE_KEY);document.querySelector("[data-hair-length=long]").click();return !document.querySelector("[data-make-value=long_halfup]").hidden&&document.querySelector("[data-make-value=long_halfup]").disabled&&document.querySelector("[data-make-value=wave]").hidden&&document.querySelector("#make-next").disabled&&makeDraft.hairStyle==="original"&&localStorage.getItem(STORAGE_KEY)===saved})()'
 Check 'Choosing an available medium style restores next' '(()=>{document.querySelector("[data-hair-length=medium]").click();const b=document.querySelector("[data-make-value=wave]");if(b.hidden||b.disabled)return false;b.click();return makeDraft.hairStyle==="wave"&&!document.querySelector("#make-next").disabled})()'
 foreach($shape in @('round','droop','almond')){
  foreach($color in @('amber','jade','blue','violet','gray')){
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",eyeShape:"'+$shape+'",irisColor:"'+$color+'"};goMakeStep(3);document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   Check ("CUTE A $shape $color iris sample") ('(()=>{const s=document.querySelector("#eye-selection-sample [data-color-layer=irisColor]");return !!s&&s.style.filter.includes("kyara-iris-'+$color+'")&&KyaraMake.supported("irisColor","'+$color+'",makeDraft)})()')
   if($color-eq'blue'){$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "cute-a-$shape-blue.png"),[Convert]::FromBase64String($shot.data))}
  }
 }
 Check 'CUTE A iris color saves with its eye shape' '(()=>{goMakeStep(10);document.querySelector("#make-finish").click();const v=JSON.parse(localStorage.getItem(STORAGE_KEY));return v.avatarType==="cute_a"&&v.eyeShape==="almond"&&v.irisColor==="gray"&&!!document.querySelector("[data-view=room] [data-color-layer=irisColor]")})()'
 foreach($shape in @('round','droop','almond')){
  foreach($brow in @('original','arch','flat')){
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",eyeShape:"'+$shape+'",irisColor:"blue"};goMakeStep(4);document.querySelector("[data-make-value='+$brow+']").click();Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode()))')
   Check ("CUTE A $shape $brow keeps blue eyes") ('(()=>{const s=document.querySelector("#eye-selection-sample");return makeDraft.eyebrow==="'+$brow+'"&&!!s.querySelector("[data-color-layer=irisColor]")&&!!s.querySelector("img[data-eyebrow='+$brow+']")})()')
  }
 }
 Check 'Legacy rising brow falls back to basic' 'validateState({...defaults,avatarType:"cute_a",eyebrow:"up"}).eyebrow==="original"'
 Check 'Only three brow choices appear' '(()=>{goMakeStep(4);return document.querySelectorAll("[data-make-key=eyebrow]").length===3&&!document.querySelector("[data-make-value=up]")})()'
 Check 'CUTE A flat brow persists in room' '(()=>{goMakeStep(4);document.querySelector("[data-make-value=flat]").click();goMakeStep(10);document.querySelector("#make-finish").click();const v=JSON.parse(localStorage.getItem(STORAGE_KEY));return v.eyebrow==="flat"&&!!document.querySelector("[data-view=room] img[data-eyebrow=flat]")})()'
 foreach($shape in @('droop','almond')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",eyeShape:"'+$shape+'"};goMakeStep(2);Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode()))')
  Check ("CUTE A $shape sample uses the approved eye overlay") ('(()=>{let s=document.querySelector("#eye-selection-sample img[data-eye-shape='+$shape+']");return !!s&&s.naturalWidth===1024&&KyaraMake.supported("eyeShape","'+$shape+'",makeDraft)})()')
  Check ("CUTE A $shape saves and appears in room") ('(()=>{goMakeStep(10);document.querySelector("#make-finish").click();return state.eyeShape==="'+$shape+'"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).eyeShape==="'+$shape+'"&&!!document.querySelector("[data-view=room] img[data-eye-shape='+$shape+']")})()')
 }
 $null=Call-CDP 'Page.reload' @{}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 Check 'CUTE A cool persists after reload' 'state.avatarType==="cute_a"&&state.eyeShape==="almond"&&!!document.querySelector("[data-view=room] img[data-eye-shape=almond]")'
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"wave",makeHairColor:"iceblue",ornament:"flower"};goMakeStep(9);document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Accessory preview retains the chosen hair and flower' '(()=>{let s=document.querySelector("#appearance-selection-sample");return !!s.querySelector("img[src*=head_braided]")&&!!s.querySelector("img[src*=ornament_botanical]")})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'blue-hair-flower.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS 'makeDraft.hairStyle="original";makeDraft.makeHairColor="black";makeDraft.ornament="none";goMakeStep(6);Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Black hair sample uses the accepted cool tint' '(()=>{let s=document.querySelector("#appearance-selection-sample [data-color-layer=makeHairColor]");return !!s&&s.style.filter.includes("kyara-hair-black")})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'black-hair-sample.png'),[Convert]::FromBase64String($shot.data))
 Check 'Review visibility switch does not alter selection' '(()=>{goMakeStep(10);let v=JSON.stringify(makeDraft),p=document.querySelector("#character-preview");document.querySelector("[data-review-display=silhouette]").click();if(p.dataset.silhouette!=="true")return false;document.querySelector("[data-review-display=color]").click();return p.dataset.silhouette==="false" && JSON.stringify(makeDraft)===v})()'
 Check 'Approved blue design appears only for its complete combination' '(()=>{makeDraft={...defaults,avatarType:"cute_b",eyeShape:"almond",irisColor:"blue",eyebrow:"arch",hairStyle:"wave",makeHairColor:"iceblue",outfitStyle:"layered",garmentColor:"indigo",ornament:"flower"};goMakeStep(10);let p=document.querySelector("#character-preview");if(!p.querySelector("img[data-approved-design=\"01\"]"))return false;makeDraft.irisColor="jade";render();if(p.querySelector("img[data-approved-design]"))return false;makeDraft.irisColor="blue";goMakeStep(5);return !document.querySelector("#appearance-selection-sample img[data-approved-design]")})()'
 Check 'Approved blue design persists in the room' '(()=>{goMakeStep(10);document.querySelector("#make-finish").click();return !!document.querySelector("[data-view=room] img[data-approved-design=\"01\"]")})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")}
 Write-Output ('PASS: '+$checks.Count+' sample and review checks.')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
