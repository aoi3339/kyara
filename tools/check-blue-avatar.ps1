param([switch]$Http)
$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/blue-avatar')
if($Http){$prefix=$prefix.Replace('qa-output/blue-avatar','qa-output/blue-avatar-http')}
Invoke-Expression $prefix
function Wait-Art {
 $null=Eval-JS 'Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode()))'
 $null=Eval-JS 'new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
}
function Read-FacePixels {
 $null=Eval-JS '(()=>{const p=document.querySelector("#character-preview");p.hidden=false;p.dataset.silhouette="false";p.dataset.mode="face";p.closest(".make-editor").dataset.selectionOnly="false";return new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))})()'
 $a=Eval-JS '(()=>{const a=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect();return{x:a.x,y:a.y,width:a.width,height:a.height}})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
 $js='(async()=>{const i=new Image();i.src="data:image/png;base64,'+$shot.data+'";await i.decode();const c=document.createElement("canvas");c.width=i.width;c.height=i.height;const ctx=c.getContext("2d");ctx.drawImage(i,0,0);const a='+($a|ConvertTo-Json -Compress)+';const read=([x,y])=>[...ctx.getImageData(Math.round(a.x+x*a.width/1024),Math.round(a.y+y*a.height/1536),1,1).data];return{skin:[[590,320],[555,350],[515,445],[515,490],[420,460],[620,460],[350,450],[685,455],[440,410],[598,410],[515,545],[525,550]].map(read),hair:[[500,180],[620,180],[300,420]].map(read)}})()'
 return Eval-JS $js
}
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $url=if($Http){'http://127.0.0.1:8765/app/index.html#make'}else{([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make'}
 $null=Call-CDP 'Page.navigate' @{url=$url}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraBlueMasks!=="undefined"'){break}}
 $null=Eval-JS 'localStorage.removeItem(STORAGE_KEY);state={...defaults,notes:[]};makeDraft={...state};makeDraftsByType={};render()'
 $items=@('cute','b','almond','blue','arch','wave','iceblue','layered','indigo','flower')
 for($i=0;$i-lt$items.Count;$i++){
  Check ('Choose blue avatar step '+$i) ('goMakeStep('+$i+');(()=>{const b=document.querySelector("[data-make-value='+$items[$i]+']");if(!b||b.disabled)return false;b.click();return b.getAttribute("aria-pressed")==="true"})()')
 }
 Wait-Art
 Check 'Independent hair, clothing and ornament source parts' '(()=>{const f=document.querySelector("#character-preview");return ["head_braided","body_layered","ornament_botanical"].every(n=>!!f.querySelector("img[src*=\"cute_b_01_"+n+"\"]")) && !f.querySelector("img[src*=designs]")})()'
 Check 'Adopted blue appearance preserves source hair/clothes; only iris tinted' '[...document.querySelectorAll("#character-preview [data-color-layer]")].every(l=>l.dataset.colorLayer==="irisColor") && document.querySelectorAll("#character-preview [data-color-layer=irisColor]").length===1'
 Check 'No clean underlay exposed' '![...document.images].some(i=>/underlay|layer_face/.test(i.src))'
 Check 'Blue choices enter fragrance rules' 'KyaraFragrance.recommend(makeDraft)[0].evidence.some(e=>e.key==="makeHairColor"&&e.id==="iceblue")'
 $null=Eval-JS 'goMakeStep(10)';Wait-Art;Screenshot 'blue-complete-desktop' 1440
 $null=Eval-JS 'document.querySelector("#make-finish").click()'
 Check 'Save stores the selected individual IDs' '(()=>{const s=JSON.parse(localStorage.getItem(STORAGE_KEY));return s.avatarStatus==="created"&&s.hairStyle==="wave"&&s.makeHairColor==="iceblue"&&s.outfitStyle==="layered"&&s.ornament==="flower"})()'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof makeDraft!=="undefined"'){break}}
 Wait-Art
 Check 'Reload preserves selected blue appearance' 'state.hairStyle==="wave"&&state.makeHairColor==="iceblue"&&state.eyeShape==="almond"&&state.eyebrow==="arch"&&state.garmentColor==="indigo"'
 $null=Eval-JS 'location.hash="#room";render()'
 Check 'ROOM keeps hair, costume and ornament' '(()=>{const r=document.querySelector("[data-view=room] [data-avatar]");return ["head_braided","body_layered","ornament_botanical"].every(n=>!!r.querySelector("img[src*=\"cute_b_01_"+n+"\"]"))})()'
 $null=Eval-JS 'location.hash="#diagnosis";render()'
 Check 'Diagnosis uses blue appearance and all three recipes' 'document.querySelectorAll(".fragrance-card").length===3 && KyaraFragrance.recommend(state).some(r=>r.evidence.some(e=>e.id==="iceblue"))'
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=844;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'location.hash="#make";goMakeStep(6);document.querySelector(".make-editor").scrollIntoView({block:"start"})';Wait-Art
 $baseline=Read-FacePixels
 foreach($color in @('brown','black','charcoal','flax','auburn','silver')){
  $null=Eval-JS ('document.querySelector("[data-make-value='+$color+']").click()');Wait-Art
  $pixels=Read-FacePixels
  if(($pixels.skin|ConvertTo-Json -Compress)-ne($baseline.skin|ConvertTo-Json -Compress)){throw ("Skin, eyes or collar changed with braided hair: $color "+(@{baseline=$baseline;actual=$pixels}|ConvertTo-Json -Depth 8 -Compress))};$checks.Add("Braided $color preserves twelve face/eye/collar samples")
  if(($pixels.hair|ConvertTo-Json -Compress)-eq($baseline.hair|ConvertTo-Json -Compress)){throw "Braided hair did not change: $color"};$checks.Add("Braided $color changes hair")
 }
 $null=Eval-JS 'document.querySelector("[data-make-value=black]").click()';Wait-Art
 Check 'Changing braided hair color creates an isolated hair layer' 'makeDraft.makeHairColor==="black"&&!!document.querySelector("#character-preview [data-color-layer=makeHairColor]")&&!!document.querySelector("#character-preview img[src*=body_layered]")'
 Screenshot 'blue-black-hair-mobile' 390
 $null=Eval-JS 'goMakeStep(6);document.querySelector("[data-make-value=iceblue]").click();goMakeStep(7);document.querySelector("[data-make-value=original]").click()';Wait-Art
 Check 'Braided hair combines with original costume' '!!document.querySelector("#character-preview img[src*=head_braided]")&&!!document.querySelector("#character-preview img[src*=cute_b_body_original]")&&!document.querySelector("#character-preview img[src*=body_layered]")'
 Screenshot 'blue-hair-original-costume' 390
 $null=Eval-JS 'goMakeStep(7);document.querySelector("[data-make-value=layered]").click();goMakeStep(9);document.querySelector("[data-make-value=none]").click()';Wait-Art
 Check 'Ornament removes independently' '!document.querySelector("#character-preview img[src*=ornament]")&&!!document.querySelector("#character-preview img[src*=head_braided]")'
 Screenshot 'blue-no-ornament' 390
 $null=Eval-JS 'goMakeStep(9);document.querySelector("[data-make-value=flower]").click();goMakeStep(5);document.querySelector("[data-make-value=original]").click()';Wait-Art
 Check 'Layered costume combines with original hair' '!!document.querySelector("#character-preview img[src*=head_original]")&&!!document.querySelector("#character-preview img[src*=body_layered]")'
 Screenshot 'blue-costume-original-hair' 390
 $null=Eval-JS 'goMakeStep(5);document.querySelector("[data-make-value=wave]").click();goMakeStep(2)';Wait-Art
 Screenshot 'blue-face-mobile' 390
 foreach($width in @(320,390,1440)){
  $null=Eval-JS 'goMakeStep(10)';Screenshot ('blue-complete-'+$width) $width
  Check ('Responsive viewport '+$width) ('document.documentElement.scrollWidth<='+($width+1))
 }
 Check 'Unsupported styles reject blue customization IDs' 'validateState({...state,avatarType:"anime_a"}).hairStyle==="original"&&validateState({...state,avatarType:"anime_a"}).makeHairColor==="brown"'
 Check 'No silent reset for unsupported store poses' 'KyaraMake.makeArt(state,"hold","enjoy")===null'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")};$checks.Add('No browser exceptions')
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),(@{checks=$checks.ToArray()}|ConvertTo-Json -Depth 5),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS: '+$checks.Count+' blue-avatar checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
