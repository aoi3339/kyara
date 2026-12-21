$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/fragrance')
Invoke-Expression $prefix
function Reload-App {
 $null=Call-CDP 'Page.reload'
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraFragrance!=="undefined" && document.querySelector("#make-controls").children.length>0'){break}}
}
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$targets=Invoke-RestMethod "http://127.0.0.1:$port/json/list";$target=@($targets|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#diagnosis')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraFragrance!=="undefined"'){break}}
 $null=Eval-JS 'localStorage.removeItem(STORAGE_KEY)';Reload-App
 Check 'Uncreated avatar receives MAKE invitation, not default-avatar diagnosis' 'state.avatarStatus==="draft" && !document.querySelector("#diagnosis-empty").hidden && document.querySelector("#diagnosis-experience").hidden && document.querySelectorAll("[data-select-recipe]").length===0'
 Screenshot 'uncreated-mobile' 390
 Check 'WS list is exactly the supplied twelve IDs' 'notes.map(n=>n[0]).join(",")==="bergamot,lemon,grapefruit,lavender,muguet,rose,assam,cassis,magnolia,musk,amber,sandal" && notes.filter(n=>n[2]==="トップ").length===3 && notes.filter(n=>n[2]==="ミドル").length===6 && notes.filter(n=>n[2]==="ラスト").length===3'
 Check 'All three approved candidates contain one top, two middle and one base' 'KyaraFragrance.recipes.length===3 && KyaraFragrance.recipes.every(r=>new Set(r.notes).size===4 && ["トップ","ミドル","ラスト"].map(g=>r.notes.filter(id=>notes.find(n=>n[0]===id)?.[2]===g).length).join(",")==="1,2,1")'
 Check 'No question-only diagnosis remains' '!document.querySelector("#diagnosis-form") && !document.querySelector("[name=scene]")'
 Check 'Known avatar fixtures yield three distinct expected first choices' '(()=>{const base={...KyaraMake.defaults,avatarType:"cute_b"};return KyaraFragrance.recommend({...base,makeHairColor:"lavender",irisColor:"blue"})[0].recipe.id==="clear-floral" && KyaraFragrance.recommend({...base,makeHairColor:"charcoal",irisColor:"jade",outfitStyle:"modern"})[0].recipe.id==="calm-fresh" && KyaraFragrance.recommend({...base,makeHairColor:"auburn",irisColor:"amber",garmentColor:"sand",hairStyle:"medium"})[0].recipe.id==="warm-floral";})()'
 Check 'Same appearance always gives identical scores, order and reasons' '(()=>{const a={...KyaraMake.defaults,makeHairColor:"lavender"},expected=JSON.stringify(KyaraFragrance.recommend(a));return Array.from({length:30},()=>JSON.stringify(KyaraFragrance.recommend(a))).every(r=>r===expected);})()'
 Check 'Tie has a fixed, declared fallback order' 'KyaraFragrance.recommend({garmentColor:"rose"}).map(r=>r.recipe.id).join(",")==="clear-floral,warm-floral,calm-fresh"'
 Check 'Every contributing field can change actual candidate scores' 'Object.entries(KyaraFragrance.rules).every(([field,rule])=>Object.keys(rule.options).every(value=>{const base=KyaraFragrance.recommend({}).sort((a,b)=>a.index-b.index).map(r=>r.score).join(","),changed=KyaraFragrance.recommend({[field]:value}).sort((a,b)=>a.index-b.index).map(r=>r.score).join(",");return base!==changed;}))'
 Check 'Model and Type are not fragrance predictors' '(()=>{const a={...KyaraMake.defaults,makeHairColor:"lavender"};return JSON.stringify(KyaraFragrance.recommend({...a,avatarType:"cute_a"}))===JSON.stringify(KyaraFragrance.recommend({...a,avatarType:"anime_b"}));})()'
 Check 'Create avatar through MAKE and obtain matching proposal and reasons' '(()=>{goMakeStep(1);document.querySelector("[data-make-value=b]").click();goMakeStep(6);document.querySelector("[data-make-value=lavender]").click();goMakeStep(3);document.querySelector("[data-make-value=blue]").click();goMakeStep(10);document.querySelector("#make-finish").click();return state.avatarStatus==="created" && document.querySelector("#fragrance-candidates").firstElementChild.dataset.recipe==="clear-floral" && document.querySelector(".fragrance-reason").textContent.includes("薄紫") && document.querySelector("#diagnosis-empty").hidden;})()'
 Check 'Recommendation reasons refer only to selected IDs' 'KyaraFragrance.recommend(state).every(r=>r.evidence.every(e=>state[e.key]===e.id))'
 Check 'Save candidate and exact four WS notes' 'document.querySelector("[data-select-recipe=clear-floral]").click();state.scent==="clear-floral" && state.notes.join(",")==="bergamot,muguet,magnolia,musk" && !document.querySelector("#scent-continue").hidden'
 Check 'Saved result is bound to all saved appearance IDs and rule version' '(()=>{const saved=JSON.parse(localStorage.getItem(STORAGE_KEY));return saved.scentModel===KyaraFragrance.version && saved.scentAvatar.length===appearanceFields.length && appearanceFields.every((k,i)=>saved[k]===saved.scentAvatar[i]);})()'
 Reload-App
 Check 'Reload restores avatar, selected candidate, reasons and notes' 'state.avatarStatus==="created" && state.scent==="clear-floral" && state.makeHairColor==="lavender" && state.notes.length===4 && document.querySelector("[data-select-recipe=clear-floral]").getAttribute("aria-pressed")==="true"'
 Check 'ROOM and workshop share the selected candidate' 'document.querySelector("#room-scent").textContent.includes("透明感のある花の香り") && document.querySelector("#workshop-memo").textContent.includes("ミュゲ（すずらん）") && document.querySelector("#workshop-memo").textContent.includes("マグノリア")'
 Check 'Manually changing notes preserves appearance and proposed recipe' '(()=>{const before=appearanceFields.map(k=>state[k]).join(",");document.querySelector("[data-note=bergamot]").click();document.querySelector("[data-note=lemon]").click();return state.notes.includes("lemon") && !state.notes.includes("bergamot") && state.scent==="clear-floral" && appearanceFields.map(k=>state[k]).join(",")===before;})()'
 Check 'Booking confirmation includes proposal and adjusted note selection' '(()=>{location.hash="booking";route(false);document.querySelector("#booking-date").value=document.querySelector("#booking-date").min;document.querySelector("#booking-time").value="13:00";document.querySelector("#demo-consent").checked=true;document.querySelector("#booking-form").requestSubmit();return !document.querySelector("#booking-review").hidden && document.querySelector("#review-content").textContent.includes("透明感のある花の香り") && bookingDraft.memo.includes("店頭で試したい香料：レモン");})()'
 Check 'Saving edited avatar invalidates old result and ranks new appearance' '(()=>{goMakeStep(6);document.querySelector("[data-make-value=auburn]").click();goMakeStep(3);document.querySelector("[data-make-value=amber]").click();goMakeStep(8);document.querySelector("[data-make-value=sand]").click();goMakeStep(10);document.querySelector("#make-finish").click();return state.scent===null && bookingDraft===null && document.querySelector("#booking-review").hidden && document.querySelector("#fragrance-candidates").firstElementChild.dataset.recipe==="warm-floral" && !document.querySelector("#workshop-memo").textContent.includes("透明感のある花の香り");})()'
 Check 'User may select an alternative without altering avatar' '(()=>{const before=appearanceFields.map(k=>state[k]).join(",");document.querySelector("[data-select-recipe=calm-fresh]").click();return state.scent==="calm-fresh" && state.notes.join(",")==="grapefruit,lavender,assam,sandal" && appearanceFields.map(k=>state[k]).join(",")===before;})()'
 Check 'Mismatched source snapshot and outdated model cannot restore old result' '(()=>{const saved=JSON.parse(localStorage.getItem(STORAGE_KEY));return validateState({...saved,scentAvatar:[]}).scent===null && validateState({...saved,scentModel:"obsolete"}).scent===null && validateState({...saved,makeHairColor:"lavender"}).scent===null;})()'
 Check 'Legacy data retains appearance and room but not obsolete diagnosis' '(()=>{const legacy=validateState({avatarType:"cute_b",makeHairColor:"black",wall:"rose",scent:"floral",notes:["jasmine","muguet","vanilla"]});return legacy.avatarType==="cute_b" && legacy.makeHairColor==="charcoal" && legacy.wall==="rose" && legacy.avatarStatus==="draft" && legacy.scent===null && legacy.notes.join(",")==="muguet";})()'
 Check 'Untrusted values cannot become recipe or note markup' '(()=>{const bad=validateState({avatarStatus:"created",avatarType:"<img>",scent:"__proto__",notes:["<svg>","constructor","lemon","lemon"]});return bad.avatarType==="cute_a" && bad.scent===null && bad.notes.join(",")==="lemon" && !document.querySelector("#fragrance-candidates script");})()'
 Check 'Storage failure leaves the current experience usable' '(()=>{const original=Storage.prototype.setItem;try{Storage.prototype.setItem=()=>{throw new Error("Simulated blocked storage")};document.querySelector("[data-select-recipe=warm-floral]").click();return state.scent==="warm-floral" && document.querySelector("#save-status").textContent.includes("利用できません");}finally{Storage.prototype.setItem=original;}})()'
 $null=Eval-JS 'save();location.hash="diagnosis";route(false)'
 foreach($width in @(1440,390,320)){
  Screenshot ('diagnosis-'+$width) $width
  Check "Diagnosis has no overflow at $width" ('innerWidth<='+($width+1)+' && document.documentElement.scrollWidth<='+($width+1))
 }
 Check 'No automatic HTTP requests' 'performance.getEntriesByType("resource").every(r=>!/^https?:/.test(r.name))'
 Check 'Demo banner and no personal data fields remain' 'document.querySelector(".demo-band").textContent.includes("架空") && document.querySelector(".footer").textContent.includes("架空") && !document.querySelector("input[type=email],input[type=tel],input[type=password]")'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")};$checks.Add('No JavaScript exceptions')
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),($checks|ConvertTo-Json),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS: '+$checks.Count+' avatar-fragrance browser checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id}}
