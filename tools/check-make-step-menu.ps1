$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/make-step-menu')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && !!document.querySelector("#make-step-list button")'){break}}
  Check "future items disabled $width" '(()=>{const b=[...document.querySelectorAll("#make-step-list button")];return b.length>2&&b[1].disabled})()'
  Check "three medium options and old saved style preserved $width" '(()=>{makeDraft={...defaults,avatarType:"cute_b",hairStyle:"medium"};makeBuiltStep=-1;goMakeStep(5);document.querySelector("[data-hair-length=medium]").click();const buttons=[...document.querySelectorAll("[data-make-key=hairStyle]")].filter(b=>!b.hidden);const safe=validateState({...defaults,avatarType:"cute_b",hairStyle:"medium"});return buttons.length===3&&!buttons.some(b=>b.dataset.makeValue==="medium")&&safe.hairStyle==="medium"&&makeDraft.hairStyle==="medium"&&!!document.querySelector("#make-options-note").textContent;})()'
  $null=Eval-JS 'makeDraft={...defaults};makeBuiltStep=-1;makeFurthestStep=1;goMakeStep(1)'
  Check "preview stays compact and clear of next action $width" '(()=>{const p=document.querySelector("#make-preview-open").getBoundingClientRect(),n=document.querySelector("#make-next").getBoundingClientRect(),h=document.querySelector(".make-navigation-heading").getBoundingClientRect();return p.width<100&&p.height>=44&&p.right<=h.right+1&&p.bottom<=n.top&&document.documentElement.scrollWidth<=innerWidth})()'
  Check "preview shows draft and returns to step $width" '(()=>{const before=JSON.stringify(makeDraft),step=makeStep,stored=localStorage.getItem(STORAGE_KEY);document.querySelector("#make-preview-open").click();const d=document.querySelector("#make-preview-dialog"),shown=d.open&&!!d.querySelector(".avatar-stack img");document.querySelector("#make-preview-close").click();return shown&&!d.open&&makeStep===step&&JSON.stringify(makeDraft)===before&&localStorage.getItem(STORAGE_KEY)===stored})()'
  Check "close by clicking outside $width" '(()=>{const m=document.querySelector("#make-step-menu");m.open=true;document.querySelector("#make-step-title").click();return !m.open})()'
  Check "close current item $width" '(()=>{const m=document.querySelector("#make-step-menu");m.open=true;m.querySelector("[aria-current=step]").click();return !m.open&&makeStep===1})()'
  Check "close with escape $width" '(()=>{const m=document.querySelector("#make-step-menu");m.open=true;document.dispatchEvent(new KeyboardEvent("keydown",{key:"Escape",bubbles:true}));return !m.open&&document.activeElement.id==="make-progress-text"})()'
  Check "open previous item $width" '(()=>{goMakeStep(3);document.querySelector("#make-step-menu").open=true;document.querySelectorAll("#make-step-list button")[1].click();return makeStep===2&&reviewEditSnapshot.returnStep===3&&!document.querySelector("#make-step-menu").open})()'
  Check "cancel restores selection and position $width" '(()=>{const before=makeDraft.eyeShape;document.querySelector("[data-make-key=eyeShape]:not([aria-pressed=true])").click();document.querySelector("#make-back").click();return makeStep===3&&makeDraft.eyeShape===before&&reviewEditSnapshot===null})()'
  Check "apply returns to original item $width" '(()=>{document.querySelectorAll("#make-step-list button")[1].click();const b=document.querySelector("[data-make-key=eyeShape]:not([aria-pressed=true])");const v=b.dataset.makeValue;b.click();document.querySelector("#make-next").click();return makeStep===3&&makeDraft.eyeShape===v&&reviewEditSnapshot===null})()'
  Check "reset clears progress $width" '(()=>{const old=window.confirm;window.confirm=()=>true;document.querySelector("#make-reset").click();window.confirm=old;return makeStep===1&&makeFurthestStep===1&&document.querySelectorAll("#make-step-list button")[1].disabled})()'
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' make step menu checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
