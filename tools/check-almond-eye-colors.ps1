$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/almond-eye-colors')
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraBlueMasks!=="undefined"'){break}}
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 foreach($shape in @('almond','round','droop')){
 foreach($style in @('original','medium','wave')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",eyeShape:"'+$shape+'",hairStyle:"'+$style+'",makeHairColor:"'+$(if($style-eq'wave'){'iceblue'}else{'brown'})+'"};goMakeStep(3);document.querySelector(".make-editor").scrollIntoView({block:"start"})')
  foreach($color in @('blue','brown','amber','jade','violet','gray')){
   $null=Eval-JS ('document.querySelector("[data-make-value='+$color+']").click();Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   if($shape-eq'almond'){Check ($style+' '+$color+' uses balanced eye geometry') ('(()=>{const a=document.querySelector("#character-preview .avatar-art");return !a.querySelector("img[src$=\"/cute_b_eyes_almond.png\"]") && '+$(if($style-eq'wave'){'!!a.querySelector("img[src*=head_braided]")'}else{'!!a.querySelector("img[src*=cute_b_01_eyes_almond]")'})+'})()')}
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
   if($color-in@('blue','brown')){[IO.File]::WriteAllBytes((Join-Path $out ($shape+'-'+$style+'-'+$color+'.png')),[Convert]::FromBase64String($shot.data))}
   $null=Eval-JS ('(async()=>{const i=new Image();i.src="data:image/png;base64,'+$shot.data+'";await i.decode();const c=document.createElement("canvas");c.width=i.width;c.height=i.height;c.getContext("2d").drawImage(i,0,0);window.eyeCurrent=c;return true})()')
   if($color-eq'blue'){$null=Eval-JS 'window.eyeReference=eyeCurrent';continue}
   $stats=Eval-JS '(()=>{const r=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect(),a=eyeReference.getContext("2d").getImageData(0,0,eyeReference.width,eyeReference.height).data,b=eyeCurrent.getContext("2d").getImageData(0,0,eyeCurrent.width,eyeCurrent.height).data;let outside=0,inside=0,points=[];for(let y=Math.ceil(r.y+365*r.height/1536);y<r.y+457*r.height/1536;y++)for(let x=Math.ceil(r.x+350*r.width/1024);x<r.x+685*r.width/1024;x++){const sx=(x-r.x)*1024/r.width,sy=(y-r.y)*1536/r.height,i=(y*eyeCurrent.width+x)*4;if([0,1,2].some(k=>a[i+k]!==b[i+k])){const iris=(((sx-438)/40)**2+((sy-(makeDraft.eyeShape==="droop"?422:419))/34)**2<1)||(((sx-594)/40)**2+((sy-(makeDraft.eyeShape==="round"?414:makeDraft.eyeShape==="droop"?421:413))/34)**2<1);if(iris)inside++;else {outside++;if(points.length<6)points.push({sx,sy,a:[...a.slice(i,i+3)],b:[...b.slice(i,i+3)]});}}}return{outside,inside,points}})()'
   if($stats.outside-ne0){throw "Eye contour/skin changed: $style $color ($($stats.outside) pixels) $($stats.points|ConvertTo-Json -Compress)"};$checks.Add("$style $color preserves eye contour and surrounding skin")
   if($stats.inside-lt10){throw "Iris color did not change: $style $color"};$checks.Add("$style $color changes iris pixels")
  }
 }
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")};$checks.Add('No browser exceptions')
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),(@{checks=$checks.ToArray();scope='Three CUTE B hairstyles x three eye shapes x six iris colors. Screenshot eye-region comparison uses measured iris centers for each eye shape and excludes only their interpolation margin; outside pixels must match exactly.'}|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
 Write-Output ('PASS: '+$checks.Count+' almond-eye color checks')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
