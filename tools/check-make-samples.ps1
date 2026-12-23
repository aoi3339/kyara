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
  foreach($type in @('cute_a','cute_b')){
   foreach($step in @(2,3,4,5,6,7,8,9)){
    $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'"};goMakeStep('+$step+');document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
    $js='(()=>{let e=document.querySelector("#eye-selection-sample,#appearance-selection-sample"),p=document.querySelector("#character-preview");return !!e&&p.hidden&&e.getBoundingClientRect().width>0&&e.querySelector("img")?.naturalWidth>0&&document.documentElement.scrollWidth<=innerWidth})()'
    Check ("sample $width $type step $step") $js
    if($step-in@(2,3,5,6,7,8,9)){$shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "$width-$type-$step.png"),[Convert]::FromBase64String($shot.data))}
   }
  }
 }
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 Check 'Glints appear on chosen control and confirmation without scrolling' '(()=>{makeDraft={...defaults,avatarType:"cute_a"};goMakeStep(2);let b=document.querySelector("[data-make-value=droop]");b.click();if(!b.querySelector(".selection-sparkle")||!document.querySelector("#eye-selection-sample .selection-sparkle"))return false;const n=document.querySelector("#make-next"),y=window.scrollY;n.click();return !!n.querySelector(".selection-sparkle")&&makeStep===2&&window.scrollY===y})()'
 $null=Eval-JS 'new Promise(r=>setTimeout(r,900))'
 Check 'Confirmation advances to next step' 'makeStep===3'
 Check 'Each appearance sample glints when its option is selected' '(()=>{for(const step of [2,3,4,5,6,7,8,9]){makeDraft={...defaults,avatarType:"cute_a"};goMakeStep(step);const b=[...document.querySelectorAll("[data-make-key]")].find(x=>!x.hidden&&!x.disabled);if(!b)return false;b.click();if(!b.querySelector(".selection-sparkle")||!document.querySelector("#eye-selection-sample .selection-sparkle,#appearance-selection-sample .selection-sparkle"))return false}return true})()'
 Check 'Color choices show swatches and update the selected option' '(()=>{makeDraft={...defaults,avatarType:"cute_a"};goMakeStep(3);const row=document.querySelector(".color-choices"),b=row?.querySelector("[data-make-value=jade]");if(!b||getComputedStyle(b,"::before").backgroundColor==="rgba(0, 0, 0, 0)")return false;b.click();return b.getAttribute("aria-pressed")==="true"&&makeDraft.irisColor==="jade"})()'
 Check 'Catalog initially shows one example' '(()=>{const c=document.querySelector(".make-catalog");return !c.open&&c.querySelectorAll(".catalog-card").length===1&&c.querySelector(".catalog-card img").src.includes("kyara_01_cute_b_iceblue.png")})()'
 Check 'Blue character instructions live in catalog without a separate guide' '(()=>{const c=document.querySelector(".catalog-card .catalog-availability");return !document.querySelector(".make-blue-guide")&&c.textContent.includes("Type B")&&c.textContent.includes("\u30a2\u30a4\u30b9\u30d6\u30eb\u30fc")&&c.textContent.includes("\u82b1\u98fe\u308a")})()'
 $null=Eval-JS 'document.querySelector(".make-catalog").open=true'
 Check 'Catalog example opens with approved image and matching title' '(()=>{const c=document.querySelector(".catalog-card");return c.querySelector("img").src.includes("kyara_01_cute_b_iceblue.png")&&c.querySelector("h3").textContent.includes("TYPE B")&&c.querySelector("h3").textContent.includes("\u30a2\u30a4\u30b9\u30d6\u30eb\u30fc")})()'
 Check 'Catalog navigation shows seven examples and returns to first' '(()=>{const n=document.querySelectorAll(".catalog-navigation button"),i=document.querySelector(".catalog-card img"),seen=new Set([i.src]);for(let j=0;j<6;j++){n[1].click();seen.add(i.src)}if(seen.size!==7||!n[1].disabled)return false;for(let j=0;j<6;j++)n[0].click();return n[0].disabled&&i.src.includes("kyara_01_cute_b_iceblue.png")})()'
 $null=Eval-JS 'document.querySelector(".make-catalog").scrollIntoView({block:"start"});document.querySelector(".catalog-card img").decode()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'catalog-mobile.png'),[Convert]::FromBase64String($shot.data))
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1280;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Eval-JS 'document.querySelector(".make-catalog").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 Check 'Open catalog fits desktop viewport' 'document.documentElement.scrollWidth<=innerWidth'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'catalog-desktop.png'),[Convert]::FromBase64String($shot.data))
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'document.querySelector(".make-catalog").open=false'
 Check 'Hair length guidance is shown' '(()=>{goMakeStep(5);return document.querySelector("#make-options-note").textContent.includes("\u9aea\u578b\u306e\u30b5\u30f3\u30d7\u30eb\u306f\u9577\u3055\u306e\u76ee\u5b89\u3067\u3059")})()'
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_a",eyeShape:"almond",irisColor:"amber",eyebrow:"arch"};goMakeStep(5);document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Hair sample excludes face, brows and iris overlays' '(()=>{const s=document.querySelector("#appearance-selection-sample");return !s.querySelector(".hair-silhouette,[data-eye-shape],[data-eyebrow],[data-color-layer=irisColor]")&&!!s.querySelector(".hair-only-image")})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'hair-cute-a-amber.png'),[Convert]::FromBase64String($shot.data))
 foreach($type in @('cute_a','cute_b')){
  $screens=@()
  foreach($variant in @('round','almond')){
   $color=if($variant-eq'round'){'brown'}else{'blue'};$brow=if($variant-eq'round'){'original'}else{'arch'}
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",eyeShape:"'+$variant+'",irisColor:"'+$color+'",eyebrow:"'+$brow+'"};goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   $rect=Eval-JS '(()=>{const r=document.querySelector("#appearance-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}}
   $screens+= $shot.data
  }
  if($screens[0]-ne$screens[1]){throw "Hair sample changes with face selections: $type"};$checks.Add("Hair sample is unchanged by eye, iris and brow choices: $type")
 }
 Check 'Hair lengths filter styles without changing saved appearance' '(()=>{makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(5);const saved=localStorage.getItem(STORAGE_KEY);document.querySelector("[data-hair-length=long]").click();return !document.querySelector("[data-make-value=long_halfup]").hidden&&document.querySelector("[data-make-value=long_halfup]").disabled&&document.querySelector("[data-make-value=wave]").hidden&&document.querySelector("#make-next").disabled&&makeDraft.hairStyle==="original"&&localStorage.getItem(STORAGE_KEY)===saved})()'
 Check 'Choosing an available medium style restores next' '(()=>{document.querySelector("[data-hair-length=medium]").click();const b=document.querySelector("[data-make-value=wave]");if(b.hidden||b.disabled)return false;b.click();return makeDraft.hairStyle==="wave"&&!document.querySelector("#make-next").disabled})()'
 foreach($length in @('medium','long')){
  $id="${length}_straight"
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",eyeShape:"almond",irisColor:"blue",eyebrow:"arch"};goMakeStep(5);document.querySelector("[data-hair-length='+$length+']").click();document.querySelector("[data-make-value='+$id+']").click();document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("CUTE A $length hair can be chosen") ('makeDraft.hairStyle==="'+$id+'" && !document.querySelector("#make-next").disabled && !!document.querySelector("#appearance-selection-sample img[src*='+$length+'_straight_base]")')
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "hair-cute-a-$length.png"),[Convert]::FromBase64String($shot.data))
  $null=Eval-JS 'goMakeStep(10);previewMode="face";render();document.querySelector("#character-preview").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out "hair-cute-a-$length-review.png"),[Convert]::FromBase64String($shot.data))
  Check ("CUTE A $length hair saves") ('(()=>{document.querySelector("#make-finish").click();return JSON.parse(localStorage.getItem(STORAGE_KEY)).hairStyle==="'+$id+'"&&!!document.querySelector("[data-view=room] img[src*='+$length+'_straight_base]")})()')
  $screens=@()
  foreach($variant in @('round','almond')){
   $color=if($variant-eq'round'){'brown'}else{'blue'};$brow=if($variant-eq'round'){'original'}else{'arch'}
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_a",hairStyle:"'+$id+'",eyeShape:"'+$variant+'",irisColor:"'+$color+'",eyebrow:"'+$brow+'"};goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   $rect=Eval-JS '(()=>{const r=document.querySelector("#appearance-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}};$screens+=$shot.data
  }
  if($screens[0]-ne$screens[1]){throw "CUTE A $length hair sample changes with face choices"};$checks.Add("CUTE A $length hair sample excludes face choices")
 }
 Check 'CUTE A medium and long retain eye, iris and brow combinations' '(()=>{for(const h of ["medium_straight","long_straight"])for(const e of ["round","droop","almond"])for(const i of ["brown","amber","jade","blue","violet","gray"])for(const b of ["original","arch","flat"]){const d={...defaults,avatarType:"cute_a",hairStyle:h,eyeShape:e,irisColor:i,eyebrow:b},v=validateState(d),node=document.createElement("div");if(v.hairStyle!==h||v.eyeShape!==e||v.irisColor!==i||v.eyebrow!==b)return false;renderAvatar(node,v);if(!node.querySelector("img[src*=straight_base]")||!node.querySelector("img[data-eyebrow="+b+"]")||(e!=="round"&&!node.querySelector("img[data-eye-shape="+e+"]"))||(i!=="brown"&&!node.querySelector("[data-color-layer=irisColor]")))return false}return true})()'
 $null=Call-CDP 'Page.reload' @{}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 Check 'CUTE A long hair persists after reload' 'state.avatarType==="cute_a"&&state.hairStyle==="long_straight"&&!!document.querySelector("[data-view=room] img[src*=long_straight_base]")'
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
 $null=Eval-JS 'makeDraft.hairStyle="original";makeDraft.makeHairColor="lavender";makeDraft.ornament="none";goMakeStep(6);Promise.all([...document.querySelectorAll("#make-scroll img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Lavender hair sample uses the chosen tint' '(()=>{let s=document.querySelector("#appearance-selection-sample .hair-only-image");return !!s&&s.style.filter.includes("220deg")})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'lavender-hair-sample.png'),[Convert]::FromBase64String($shot.data))
 Check 'Review shows color without silhouette controls' '(()=>{goMakeStep(10);return document.querySelector("#character-preview").dataset.silhouette==="false"&&!document.querySelector("[data-review-display]")})()'
 Check 'Review edit previews and confirms only selected item' '(async()=>{makeDraft={...defaults,avatarType:"cute_b",irisColor:"blue",eyebrow:"flat"};makeBuiltStep=-1;goMakeStep(10);document.querySelector("[data-review-edit=eyeShape]").click();if(makeStep!==2||!document.querySelector("#eye-selection-sample")||!reviewEditSnapshot)return false;document.querySelector("[data-make-value=droop]").click();document.querySelector("#make-next").click();await new Promise(r=>setTimeout(r,900));return makeStep===10&&makeDraft.eyeShape==="droop"&&makeDraft.irisColor==="blue"&&makeDraft.eyebrow==="flat"})()'
 Check 'Cancel restores previous draft and type drafts' '(()=>{document.querySelector("[data-review-edit=type]").click();document.querySelector("[data-make-value=a]").click();document.querySelector("#make-back").click();return makeStep===10&&makeDraft.avatarType==="cute_b"&&makeDraft.eyeShape==="droop"&&makeDraft.irisColor==="blue"})()'
 Check 'Reset is present at every make step' '(()=>{for(let i=1;i<KyaraMake.steps.length;i++){goMakeStep(i);const b=document.querySelector("#make-reset");if(!b||b.getClientRects().length===0||b.disabled)return false}return true})()'
 Check 'Reset while editing cancels the edit and preserves saved data' '(()=>{goMakeStep(10);document.querySelector("[data-review-edit=irisColor]").click();const saved=localStorage.getItem(STORAGE_KEY),old=window.confirm;window.confirm=()=>true;document.querySelector("#make-reset").click();window.confirm=old;return makeStep===1&&reviewEditSnapshot===null&&makeDraft.avatarType==="cute_a"&&localStorage.getItem(STORAGE_KEY)===saved})()'
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",eyeShape:"droop"};makeBuiltStep=-1;goMakeStep(10)'
 Check 'Reset confirmation preserves saved data and resets draft only' '(()=>{const old=window.confirm,saved=localStorage.getItem(STORAGE_KEY);window.confirm=()=>false;document.querySelector("#make-reset").click();if(makeDraft.avatarType!=="cute_b"||makeStep!==10){window.confirm=old;return false}window.confirm=()=>true;document.querySelector("#make-reset").click();window.confirm=old;return makeStep===1&&makeDraft.avatarType==="cute_a"&&makeDraft.eyeShape===KyaraMake.defaults.eyeShape&&localStorage.getItem(STORAGE_KEY)===saved})()'
 Check 'Approved blue design appears only for its complete combination' '(()=>{makeDraft={...defaults,avatarType:"cute_b",eyeShape:"almond",irisColor:"blue",eyebrow:"arch",hairStyle:"wave",makeHairColor:"iceblue",outfitStyle:"layered",garmentColor:"indigo",ornament:"flower"};goMakeStep(10);let p=document.querySelector("#character-preview");if(!p.querySelector("img[data-approved-design=\"01\"]"))return false;makeDraft.irisColor="jade";render();if(p.querySelector("img[data-approved-design]"))return false;makeDraft.irisColor="blue";goMakeStep(5);return !document.querySelector("#appearance-selection-sample img[data-approved-design]")})()'
 Check 'Approved blue design persists in the room' '(()=>{goMakeStep(10);document.querySelector("#make-finish").click();return !!document.querySelector("[data-view=room] img[data-approved-design=\"01\"]")})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")}
 Write-Output ('PASS: '+$checks.Count+' sample and review checks.')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
