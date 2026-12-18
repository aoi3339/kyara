$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1')).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/iris-light-preview')
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 $null=Eval-JS 'makeDraft={...defaults,avatarType:"cute_b",eyeShape:"almond",irisColor:"blue",eyebrow:"arch",hairStyle:"wave",makeHairColor:"iceblue",outfitStyle:"layered",garmentColor:"indigo",ornament:"flower"};goMakeStep(10);previewMode="face";render();document.querySelector(".make-editor").scrollIntoView({block:"start"});Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))'
 $geometry=Eval-JS '(()=>{let a=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect();return{x:a.x,y:a.y,width:a.width,height:a.height}})()'
 $before=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
 $null=Eval-JS '(()=>{let rgb=[126,140,178];let values=[...rgb.flatMap(c=>[.2126*c/115,.7152*c/115,.0722*c/115,0,0]),0,0,0,1,0].join(" ");document.querySelector("#kyara-iris-blue feColorMatrix").setAttribute("values",values);return new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))})()'
 $after=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
 [IO.File]::WriteAllBytes((Join-Path $out 'before-screen.png'),[Convert]::FromBase64String($before.data))
 [IO.File]::WriteAllBytes((Join-Path $out 'candidate-screen.png'),[Convert]::FromBase64String($after.data))
 $json=$geometry|ConvertTo-Json -Compress
 $refData=[Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root 'assets/avatars/designs/kyara_01_cute_b_iceblue.png')))
 $js='(async()=>{const data=["'+$before.data+'","'+$after.data+'"];const ims=await Promise.all(data.map(async d=>{let i=new Image();i.src="data:image/png;base64,"+d;await i.decode();return i}));let ref=new Image();ref.src="../assets/avatars/designs/kyara_01_cute_b_iceblue.png";await ref.decode();let c=document.createElement("canvas");c.width=1050;c.height=200;let g=c.getContext("2d");g.fillStyle="#f7f5ef";g.fillRect(0,0,c.width,c.height);g.font="17px sans-serif";g.fillStyle="#303b35";["Reference design","Current blue","Lighter blue proposal"].forEach((s,i)=>g.fillText(s,i*350+15,25));g.drawImage(ref,350,365,330,120,10,42,330,120);let a='+$json+';let x=a.x+350*a.width/1024,y=a.y+365*a.height/1536,w=330*a.width/1024,h=120*a.height/1536;ims.forEach((im,i)=>g.drawImage(im,x,y,w,h,360+i*350,42,330,120));return c.toDataURL("image/png").split(",")[1]})()'
 $js=$js.Replace('../assets/avatars/designs/kyara_01_cute_b_iceblue.png',('data:image/png;base64,'+$refData))
 $result=Eval-JS $js
 [IO.File]::WriteAllBytes((Join-Path $out 'blue-comparison.png'),[Convert]::FromBase64String($result))
 Write-Output 'PASS: created reference/current/lighter proposal from existing design and live preview; no application changes.'
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
