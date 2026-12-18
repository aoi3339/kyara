param([ValidateSet('arch','flat')][string]$Brow='arch')
$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1')).Replace("`r`n","`n")
$prefix=$helper.Substring(0,$helper.IndexOf("try{`n for(")).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend',('qa-output/'+$Brow+'-brows'))
Invoke-Expression $prefix
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 foreach($width in @(390,1280)){
  $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=$width;height=1000;deviceScaleFactor=1;mobile=($width-lt800)}
  foreach($style in @('original','medium','wave')){foreach($shape in @('round','droop','almond')){
   $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",eyeShape:"'+$shape+'",hairStyle:"'+$style+'",irisColor:"gray",makeHairColor:"'+$(if($style-eq'wave'){'iceblue'}else{'brown'})+'"};goMakeStep(4);previewMode="face";render();document.querySelector(".make-editor").scrollIntoView({block:"start"})')
   $screens=@{}
   foreach($browOption in @('original',$Brow)){
    $null=Eval-JS ('(()=>{const b=document.querySelector("[data-make-value='+$browOption+']");if(!b||b.disabled)throw Error("brow unavailable");b.click()})();Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
    $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
    $screens[$browOption]=$shot.data
    [IO.File]::WriteAllBytes((Join-Path $out "$width-$style-$shape-$browOption.png"),[Convert]::FromBase64String($shot.data))
   }
   $js='(async()=>{const images=await Promise.all(["'+$screens.original+'","'+$screens[$Brow]+'"].map(async data=>{const i=new Image();i.src="data:image/png;base64,"+data;await i.decode();const c=document.createElement("canvas");c.width=i.width;c.height=i.height;const ctx=c.getContext("2d");ctx.drawImage(i,0,0);return ctx}));const a=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect();let brow=0,eyes=0;for(let y=Math.max(0,Math.ceil(a.y+280*a.height/1536));y<Math.min(1000,a.y+525*a.height/1536);y++)for(let x=Math.max(0,Math.ceil(a.x+350*a.width/1024));x<Math.min('+ $width +',a.x+690*a.width/1024);x++){const p=images[0].getImageData(x,y,1,1).data,q=images[1].getImageData(x,y,1,1).data;if(p.some((v,k)=>v!==q[k])){if((y-a.y)*1536/a.height>=375)eyes++;else brow++}}return {brow,eyes}})()'
   $difference=Eval-JS $js
   if($difference.brow -le 0 -or $difference.eyes -ne 0){throw "Unexpected brow/eye difference: $width $style $shape $($difference|ConvertTo-Json -Compress)"}
   $checks.Add("$width $style ${shape}: brows visibly change; eye region identical")
  }}
 }
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")}
 $checks | ConvertTo-Json | Set-Content (Join-Path $out 'checks.json') -Encoding UTF8
 Write-Output ('PASS: '+$checks.Count+' PC/mobile comparisons; eye region identical between basic/'+$Brow+'.')
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
