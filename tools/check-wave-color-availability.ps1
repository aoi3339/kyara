$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/wave-color-availability')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"original",makeHairColor:"pink"};goMakeStep(5);document.querySelector("[data-hair-length=medium]").click();document.querySelector("[data-make-key=hairStyle][data-make-value=wave]").click();goMakeStep(6)'
 Check 'Selecting wave chooses native ice blue' 'makeDraft.hairStyle==="wave"&&makeDraft.makeHairColor==="iceblue"'
 Check 'Unprepared colors are disabled and explained' 'document.querySelector("[data-make-key=makeHairColor][data-make-value=brown]").disabled&&!document.querySelector("[data-make-key=makeHairColor][data-make-value=iceblue]").disabled&&document.querySelector("#make-options-note").textContent.length>0'
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=844;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'document.querySelector("#make-step-title").scrollIntoView({block:"start"});new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out 'wave-color-mobile.png'),[Convert]::FromBase64String($shot.data))
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",hairStyle:"wave",makeHairColor:"brown"};goMakeStep(6);render()'
 Check 'Existing selection is retained and shown' 'makeDraft.makeHairColor==="brown"&&validateState(makeDraft).makeHairColor==="brown"&&!document.querySelector("[data-make-key=makeHairColor][data-make-value=brown]").disabled'
 $null=Eval-JS 'document.querySelector("[data-make-key=makeHairColor][data-make-value=iceblue]").click()'
 Check 'Old color cannot be newly selected after changing' 'makeDraft.makeHairColor==="iceblue"&&document.querySelector("[data-make-key=makeHairColor][data-make-value=brown]").disabled'
 $null=Eval-JS 'state=validateState({...defaults,avatarType:"cute_b",avatarStatus:"created",hairStyle:"wave",makeHairColor:"pink"});save()'
 $null=Call-CDP 'Page.reload'
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Previously saved wave color survives reload' 'state.hairStyle==="wave"&&state.makeHairColor==="pink"&&JSON.parse(localStorage.getItem(STORAGE_KEY)).makeHairColor==="pink"'
 $null=Eval-JS 'makeDraft={...state};goMakeStep(5);document.querySelector("[data-hair-length=medium]").click();document.querySelector("[data-make-key=hairStyle][data-make-value=wave]").click()'
 Check 'Reselecting existing wave does not change its saved color' 'makeDraft.hairStyle==="wave"&&makeDraft.makeHairColor==="pink"'
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_a",hairStyle:"original"};goMakeStep(6);render()'
 Check 'Other hair styles retain color selection' '!document.querySelector("[data-make-key=makeHairColor][data-make-value=pink]").disabled'
 Check 'Type A has one approved straight basic long' 'makeOptions("hairStyle").filter(([id])=>id==="long_straight").length===1&&!makeOptions("hairStyle").some(([id])=>id==="long")&&KyaraMake.supported("hairStyle","long_straight",makeDraft)'
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' wave color availability checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
