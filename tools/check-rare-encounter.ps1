$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/rare-encounter')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=800;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof findRareDesign==="function"'){break}}
  Check "exact match only $width" '(()=>{const x={...defaults,...rareDesigns[0].match};return findRareDesign(x)?.id==="01"&&findRareDesign({...x,irisColor:"brown"})===null&&rareDesigns.length===7&&rareDesigns.filter(x=>x.match).length===1})()'
  Check "choose each option through controls $width" '(()=>{state={...defaults,notes:[]};makeDraft={...state};makeDraftsByType={};reviewEditSnapshot=null;makeBuiltStep=-1;const steps=[[1,"type","b"],[2,"eyeShape","almond"],[3,"irisColor","blue"],[4,"eyebrow","arch"],[5,"hairStyle","wave"],[6,"makeHairColor","iceblue"],[7,"outfitStyle","layered"],[8,"garmentColor","indigo"],[9,"ornament","flower"]];for(const [n,k,v] of steps){goMakeStep(n);if(k==="hairStyle")document.querySelector("[data-hair-length=medium]").click();const b=document.querySelector(`[data-make-key="${k}"][data-make-value="${v}"]`);if(!b||b.disabled||b.hidden)return false;b.click();if(makeValue(k)!==v)return false}goMakeStep(10);return findRareDesign(makeDraft)?.id==="01"&&!!document.querySelector("#character-preview [data-approved-design]")})()'
  Check "rare reveal and skip $width" '(()=>{state.avatarStatus="draft";makeDraft={...defaults,...rareDesigns[0].match};goMakeStep(10);document.querySelector("#make-finish").click();const d=document.querySelector("#birth-dialog"),i=document.querySelector("#rare-intro"),saved=localStorage.getItem(STORAGE_KEY);if(!d.open||d.dataset.rare!=="01"||i.hidden||!d.querySelector("[data-approved-design]"))return false;document.querySelector("#rare-skip").click();return i.hidden&&d.dataset.celebration==="birth"&&d.querySelector("#birth-title").textContent.includes("\u7279\u5225")&&localStorage.getItem(STORAGE_KEY)===saved})()'
  Check "rare replay $width" '(()=>{const d=document.querySelector("#birth-dialog");d.scrollTop=d.scrollHeight;document.querySelector("#birth-replay").click();return d.scrollTop===0&&!document.querySelector("#rare-intro").hidden})()'
  $null=Eval-JS 'document.querySelector("#birth-close").click()'
  Check "ordinary combination stays ordinary $width" '(()=>{state.avatarStatus="draft";makeDraft={...defaults,avatarType:"cute_b"};goMakeStep(10);document.querySelector("#make-finish").click();const d=document.querySelector("#birth-dialog");return !d.dataset.rare&&document.querySelector("#rare-intro").hidden&&d.dataset.celebration==="birth"})()'
  $null=Eval-JS 'document.querySelector("#birth-close").click()'
  $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@(@{name='prefers-reduced-motion';value='reduce'})}
  Check "reduced motion shows result immediately $width" '(()=>{state.avatarStatus="draft";makeDraft={...defaults,...rareDesigns[0].match};goMakeStep(10);document.querySelector("#make-finish").click();return document.querySelector("#rare-intro").hidden&&document.querySelector("#birth-title").textContent.includes("\u7279\u5225")})()'
  $null=Eval-JS 'document.querySelector("#birth-close").click()'
  $null=Call-CDP 'Emulation.setEmulatedMedia' @{features=@()}
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' rare encounter checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
