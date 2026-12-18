$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-material-study.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'"))
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$targets=Invoke-RestMethod "http://127.0.0.1:$port/json/list";$target=@($targets|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=CDP 'Runtime.enable';$null=CDP 'Page.enable'
 $null=CDP 'Page.navigate' @{url=([Uri](Join-Path $PSScriptRoot 'avatar-material-study/safe-preview.html')).AbsoluteUri}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(JS 'Boolean(window.safePreview) && document.querySelector("#fallback").complete'){break}}
 Check 'First frame uses complete adopted avatar' '!document.querySelector("#fallback").hidden && document.querySelector("#fallback").naturalWidth===1024 && document.querySelector("#preview").hidden'
 Check 'Invalid recipe rejected' '(async()=>!(await safePreview.render("clean")) && !safePreview.state.pending && safePreview.state.displayed==="original")()'
 Check 'Completed original render loads' '(async()=>await safePreview.render("original") && !document.querySelector("#preview").hidden && document.querySelector("#fallback").hidden)()'
 # Hold both decodes to inspect the visible frame while the underlay is loading.
 $null=JS 'window.frameBefore=document.querySelector("#preview").toDataURL();window.savedDecode=HTMLImageElement.prototype.decode;window.release=[];HTMLImageElement.prototype.decode=function(){const image=this;return new Promise((resolve,reject)=>release.push(()=>savedDecode.call(image).then(resolve,reject)));};window.pendingRender=safePreview.render("composite");true;'
 Check 'Loading retains last completed frame' 'safePreview.state.pending && release.length===2 && document.querySelector("#preview").toDataURL()===frameBefore && !document.querySelector("#preview").hidden'
 Check 'Underlay never becomes a DOM image' '[...document.images].length===1 && !document.images[0].src.includes("underlay")'
 Check 'Completed composite swaps after all decodes' '(async()=>{release.forEach(fn=>fn());const result=await pendingRender;HTMLImageElement.prototype.decode=savedDecode;return result && safePreview.state.displayed==="composite" && !safePreview.state.pending;})()'
 Snapshot 'safe-preview-desktop' 1200
 # Compare the actual visible canvas to an independent complete layer stack.
 Check 'Visible composite equals complete offscreen stack' '(async()=>{const urls=["../../assets/avatars/studies/cute-b-01/cute_b_01_underlay_composite_trial.png","../../assets/avatars/designs/kyara_01_cute_b_iceblue.png"];const expected=document.createElement("canvas");expected.width=1024;expected.height=1536;for(const url of urls){const i=new Image();i.src=url;await i.decode();expected.getContext("2d").drawImage(i,0,0);}return expected.toDataURL()===document.querySelector("#preview").toDataURL();})()'
 Check 'Decode failure retains completed frame' '(async()=>{const before=document.querySelector("#preview").toDataURL();HTMLImageElement.prototype.decode=()=>Promise.reject(new Error("Simulated decode failure"));const result=await safePreview.render("original");HTMLImageElement.prototype.decode=savedDecode;return !result && safePreview.state.error && !safePreview.state.pending && safePreview.state.displayed==="composite" && document.querySelector("#preview").toDataURL()===before;})()'
 # An older request completing late must not overwrite a newer choice.
 Check 'Late request cannot replace newer selection' '(async()=>{let releaseOld;HTMLImageElement.prototype.decode=function(){const image=this;return new Promise(resolve=>{releaseOld=()=>savedDecode.call(image).then(resolve);});};const old=safePreview.render("original");HTMLImageElement.prototype.decode=savedDecode;const latest=await safePreview.render("composite");releaseOld();const stale=await old;return latest && !stale && safePreview.state.displayed==="composite" && !safePreview.state.pending;})()'
 $null=JS 'document.querySelector("#dark").click();document.querySelector("#zoom").click()';Snapshot 'safe-preview-face-dark' 1200
 $null=JS 'document.querySelector("#zoom").click()'
 foreach($width in @(390,320)){Snapshot ('safe-preview-mobile-'+$width) $width;Check ('Viewport fits '+$width) ('innerWidth<='+($width+1)+' && document.documentElement.scrollWidth<='+($width+1))}
 foreach($name in $appBefore.Keys){if($appBefore[$name]-ne(Get-FileHash (Join-Path $root $name)).Hash){throw "App changed: $name"}};$checks.Add('Production app hashes unchanged')
 if($errors.Count){throw ($errors-join"`n")};$checks.Add('No browser exceptions')
 $result=@{checks=$checks.ToArray();status='completed_frame_display_pass_only_not_interchangeable_parts_or_production_integration';generation_count=0;screenshots='qa-output/material-study-01/safe-preview-*'}
 [IO.File]::WriteAllText((Join-Path $out 'safe-preview-results.json'),($result|ConvertTo-Json -Depth 8),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS '+$checks.Count+' safe-preview checks.')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
