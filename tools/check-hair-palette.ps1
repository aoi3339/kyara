$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1')).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/hair-color-check')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not (Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable';$null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=1200;height=1000;deviceScaleFactor=1;mobile=$false}
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Eight adopted colors are available' 'JSON.stringify(KyaraMake.options.makeHairColor.map(x=>x[0]))===JSON.stringify(["brown","sage","charcoal","flax","auburn","pink","iceblue","lavender"])'
 Check 'Old colors migrate to current choices' 'validateState({...defaults,avatarType:"cute_b",makeHairColor:"black"}).makeHairColor==="charcoal" && validateState({...defaults,avatarType:"cute_b",makeHairColor:"silver"}).makeHairColor==="lavender"'
 Check 'All types and supported hairstyles retain every color' '(()=>{for(const [t,hs] of [["cute_a",["original","medium_straight","long_straight"]],["cute_b",["original","medium","wave","long_straight"]]])for(const h of hs)for(const [c] of KyaraMake.options.makeHairColor){const v=validateState({...defaults,avatarType:t,hairStyle:h,makeHairColor:c});if(v.hairStyle!==h||v.makeHairColor!==c)return false;const n=document.createElement("div");renderAvatar(n,v);if(c!=="brown"&&!(t==="cute_b"&&h==="wave"&&c==="iceblue")&&!n.querySelector("[data-color-layer=makeHairColor]"))return false}return true})()'
 Check 'Each color can be selected and saved for each type' '(()=>{for(const t of ["cute_a","cute_b"])for(const [c] of KyaraMake.options.makeHairColor){makeDraft={...defaults,avatarType:t};goMakeStep(6);const b=document.querySelector(`[data-make-key="makeHairColor"][data-make-value="${c}"]`);if(!b||b.disabled)return false;b.click();if(makeDraft.makeHairColor!==c)return false;goMakeStep(10);document.querySelector("#make-finish").click();const s=JSON.parse(localStorage.getItem(STORAGE_KEY));if(s.avatarType!==t||s.makeHairColor!==c)return false}return true})()'
 $null=Call-CDP 'Page.reload' @{}
 for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraMake!=="undefined"'){break}}
 Check 'Last saved color survives reload' 'state.avatarType==="cute_b" && state.makeHairColor==="lavender" && !!document.querySelector("[data-view=room] [data-color-layer=makeHairColor]")'
 Check 'Every hair color contributes to a scent recommendation' 'KyaraMake.options.makeHairColor.every(([id])=>KyaraFragrance.recommend({...defaults,makeHairColor:id}).some(r=>r.evidence.some(e=>e.key==="makeHairColor"&&e.id===id)))'
 $js=@'
(async()=>{const style=document.createElement('style');style.textContent='body{margin:0;background:#e4ede6;font-family:Meiryo,sans-serif}.qa{position:fixed;inset:0;z-index:99999;background:#e4ede6;padding:15px;overflow:auto}.grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px}.card{min-width:0;background:#f8f6f0;text-align:center;border-radius:8px}.card p{margin:4px;font-size:14px}.box{width:100%;height:415px;display:flex;justify-content:center}.box .avatar{height:100%;width:auto}.box .avatar-stack{aspect-ratio:2/3}';document.head.append(style);const qa=document.createElement('main');qa.className='qa';const grid=document.createElement('div');grid.className='grid';qa.append(grid);document.body.append(qa);for(const [t,h] of [['cute_a','original'],['cute_a','medium_straight'],['cute_a','long_straight'],['cute_b','original'],['cute_b','medium'],['cute_b','wave']]){const card=document.createElement('div'),p=document.createElement('p'),box=document.createElement('div');card.className='card';box.className='box';p.textContent=t+' / '+h+' / lavender';renderAvatar(box,{...defaults,avatarType:t,hairStyle:h,makeHairColor:'lavender'});card.append(p,box);grid.append(card)}await Promise.all([...qa.querySelectorAll('img')].map(i=>i.decode()));return true})()
'@
 $null=Eval-JS $js
 $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false};[IO.File]::WriteAllBytes((Join-Path $out 'lavender-all-types.png'),[Convert]::FromBase64String($shot.data))
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' checks; '+(Join-Path $out 'lavender-all-types.png'))
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}

