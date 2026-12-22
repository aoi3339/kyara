$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-b-ornaments')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1000;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 foreach($ornament in @('cord','pearl')){foreach($hair in @('original','medium','wave','long','long_straight')){foreach($color in @('brown','iceblue')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",hairStyle:"'+$hair+'",makeHairColor:"'+$color+'",ornament:"'+$ornament+'"};goMakeStep(10);document.querySelector("#character-preview").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
  Check ("$hair $color $ornament renders") ('(()=>{const a=document.querySelector("#character-preview img.cute-b-'+$ornament+'-ornament");return !!a&&a.naturalWidth>0&&KyaraMake.supported("ornament","'+$ornament+'",makeDraft)})()')
  $r=Eval-JS '(()=>{const r=document.querySelector("#character-preview .preview-viewport").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$ornament-$hair-$color.png"),[Convert]::FromBase64String($shot.data))
  $null=Eval-JS 'goMakeStep(9);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"center"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
  $r=Eval-JS '(()=>{const r=document.querySelector("#appearance-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$r.x;y=$r.y;width=$r.width;height=$r.height;scale=2}};[IO.File]::WriteAllBytes((Join-Path $out "$ornament-$hair-$color-sample.png"),[Convert]::FromBase64String($shot.data))
 }}}
 Check 'Type B has three ornaments and none' 'makeOptions("ornament").map(x=>x[0]).join(",")==="none,flower,cord,pearl"'
 $null=Eval-JS 'goMakeStep(10);document.querySelector("#make-finish").click()'
 Check 'Pearl saves' 'state.ornament==="pearl"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).ornament==="pearl"'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Pearl reloads in room' 'state.ornament==="pearl"&&!!document.querySelector("[data-view=room] img.cute-b-pearl-ornament")'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' ornament checks; inspect screenshots for visual alignment')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
