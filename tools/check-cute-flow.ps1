$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/cute-flow')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=680;height=900;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'CUTE type is first and navigation starts at one of ten' 'makeStep===1 && KyaraMake.steps[makeStep][0]==="type" && document.querySelector("#make-back").disabled && document.querySelector("#make-progress").max===10 && document.querySelector("#make-progress").value===1 && document.querySelectorAll("[data-make-key=type]").length===2'
 Check 'Only CUTE avatars and catalog examples are selectable' 'choices.avatarType.length===2 && choices.avatarType.every(x=>x[0].startsWith("cute_")) && document.querySelectorAll(".catalog-card").length===7 && [...document.querySelectorAll(".catalog-card h3")].every(x=>x.textContent.includes("CUTE"))'
 Check 'Legacy ANIME saved types become matching CUTE drafts' '(()=>{for(const x of ["a","b"]){let v=validateState({...defaults,avatarType:"anime_"+x,avatarStatus:"created"});if(v.avatarType!=="cute_"+x||v.avatarStatus!=="draft")return false}return true})()'
 foreach($type in @('cute_a','cute_b')){
  foreach($step in @(2,3,4)){
   $hair=if($type -eq 'cute_a'){'long_straight'}else{'wave'}
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"'+$type+'",hairStyle:"'+$hair+'",makeHairColor:"lavender",eyeShape:"almond",irisColor:"blue",eyebrow:"arch"};goMakeStep('+$step+');Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode()))')
   Check ("$type step $step uses brown base and keeps selected eye features") '(()=>{const s=document.querySelector("#eye-selection-sample");return !!s&&!s.querySelector("[data-color-layer=makeHairColor]")&&!!s.querySelector("[data-color-layer=irisColor]")&&makeDraft.makeHairColor==="lavender"&&makeDraft.irisColor==="blue"&&makeDraft.eyebrow==="arch"&&makeDraft.eyeShape==="almond"})()'
   $rect=Eval-JS '(()=>{const r=document.querySelector("#eye-selection-sample").getBoundingClientRect();return {x:r.x+scrollX,y:r.y+scrollY,width:r.width,height:r.height}})()'
   $a=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}}
   $null=Eval-JS 'makeDraft.makeHairColor="charcoal";render();Promise.all([...document.querySelectorAll("#eye-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
   $b=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$true;clip=@{x=$rect.x;y=$rect.y;width=$rect.width;height=$rect.height;scale=1}}
   if($a.data -ne $b.data){throw "$type eye sample changes with hair color at step $step"};$checks.Add("$type step $step image unchanged by hair color")
  }
 }
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"wave",makeHairColor:"flax"};goMakeStep(5);document.querySelector("#appearance-selection-sample").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#appearance-selection-sample img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 Check 'Braided medium preview uses wider view and retains the full hair mask' '(()=>{let s=document.querySelector("#appearance-selection-sample"),f=s.querySelector(".avatar-stack"),a=s.querySelector(".avatar-art:not(.avatar-tint)");return !!a&&f.style.maskImage===""&&a.style.maskImage.includes("data:image")&&Math.round(f.getBoundingClientRect().width/s.getBoundingClientRect().width*100)===125})()'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'cute-b-medium-hair.png'),[Convert]::FromBase64String($shot.data))
 Check 'Existing hair color survives returning from eye selection' '(()=>{goMakeStep(3);goMakeStep(6);return makeDraft.makeHairColor==="flax"&&document.querySelector("[data-make-value=flax]").getAttribute("aria-pressed")==="true"})()'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' CUTE flow checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
