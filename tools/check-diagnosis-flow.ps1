$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/diagnosis-flow')
Invoke-Expression $prefix
try{
 for($i=0;$i -lt 100 -and -not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult();$null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=900;deviceScaleFactor=1;mobile=($width -lt 800)}
  $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#diagnosis')}
  for($i=0;$i -lt 100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraFragrance!=="undefined"'){break}}
  $null=Eval-JS 'state={...defaults,avatarStatus:"created",notes:[]};document.querySelector(".scent-adjust").open=false;render();window.scrollTo(0,0);new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))'
  Check "candidate step $width" 'document.querySelectorAll(".fragrance-card").length===3&&document.querySelector("#scent-note-section").hidden&&[...document.querySelectorAll(".fragrance-detail")].every(x=>!x.open)&&document.documentElement.scrollWidth<=innerWidth'
  $shot=Call-CDP 'Page.captureScreenshot' @{format='png'};[IO.File]::WriteAllBytes((Join-Path $out "diagnosis-$width.png"),[Convert]::FromBase64String($shot.data))
  Check "save and optional adjustment $width" '(()=>{document.querySelector("[data-select-recipe]").click();const d=document.querySelector(".scent-adjust");if(document.querySelector("#scent-note-section").hidden||d.open||document.querySelector("#scent-continue").hidden||state.notes.length!==4)return false;d.open=true;let b=[...document.querySelectorAll("#scent-options button")].find(x=>x.getAttribute("aria-pressed")==="true");b.click();return state.notes.length===3&&d.open})()'
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors -join "`n")}
 Write-Output ('PASS: '+$checks.Count+' diagnosis flow checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process -and -not $process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}