param([switch]$Verify,[ValidateSet('original','arch')][string]$Eyebrow='original')
$ErrorActionPreference='Stop'
$helper=[IO.File]::ReadAllText((Join-Path $PSScriptRoot 'check-avatar-frontend.ps1'),[Text.Encoding]::UTF8).Replace("`r`n","`n")
$marker=$helper.IndexOf("try{`n for(")
if($marker-lt0){throw 'Browser helper boundary not found'}
$prefix=$helper.Substring(0,$marker).Replace('$PSScriptRoot',("'"+$PSScriptRoot.Replace("'","''")+"'")).Replace('qa-output/frontend','qa-output/iris-color-audit')
Invoke-Expression $prefix
if($Eyebrow -eq 'arch'){$out=Join-Path $root 'qa-output/iris-color-audit-arch';[void][IO.Directory]::CreateDirectory($out)}
$cases=[Collections.Generic.List[object]]::new()
try{
 for($i=0;$i-lt100-and-not(Test-Path $portFile);$i++){Start-Sleep -Milliseconds 100}
 $port=[IO.File]::ReadAllLines($portFile)[0];$target=@((Invoke-RestMethod "http://127.0.0.1:$port/json/list")|Where-Object type -eq 'page')[0]
 $script:socket=[Net.WebSockets.ClientWebSocket]::new();$null=$script:socket.ConnectAsync([Uri]$target.webSocketDebuggerUrl,[Threading.CancellationToken]::None).GetAwaiter().GetResult()
 $null=Call-CDP 'Runtime.enable';$null=Call-CDP 'Page.enable'
 $null=Call-CDP 'Page.navigate' @{url=(([Uri](Join-Path $root 'app/index.html')).AbsoluteUri+'#make')}
 for($i=0;$i-lt100;$i++){Start-Sleep -Milliseconds 100;if(Eval-JS 'document.readyState==="complete" && typeof KyaraEyeMasks!=="undefined"'){break}}
 $null=Call-CDP 'Emulation.setDeviceMetricsOverride' @{width=390;height=1000;deviceScaleFactor=1;mobile=$true}
 foreach($shape in @('round','droop','almond')){foreach($style in @('original','medium','wave')){
  $null=Eval-JS ('makeDraft={...defaults,avatarType:"cute_b",eyeShape:"'+$shape+'",hairStyle:"'+$style+'",makeHairColor:"'+$(if($style-eq'wave'){'iceblue'}else{'brown'})+'"};goMakeStep(3);document.querySelector(".make-editor").scrollIntoView({block:"start"})')
  $null=Eval-JS ('makeDraft.eyebrow="'+$Eyebrow+'";render()')
  foreach($color in @('brown','amber','jade','blue','violet','gray')){
   $null=Eval-JS ('document.querySelector("[data-make-value='+$color+']").click();document.querySelector("#character-preview").dataset.silhouette="false";Promise.all([...document.querySelectorAll("#character-preview img")].map(i=>i.decode())).then(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))')
   $geometry=Eval-JS '(()=>{const a=document.querySelector("#character-preview .avatar-stack").getBoundingClientRect();return{x:a.x,y:a.y,width:a.width,height:a.height}})()'
   $shot=Call-CDP 'Page.captureScreenshot' @{format='png';captureBeyondViewport=$false}
   [IO.File]::WriteAllBytes((Join-Path $out ($shape+'-'+$style+'-'+$color+'.png')),[Convert]::FromBase64String($shot.data))
   $js='(async()=>{const i=new Image();i.src="data:image/png;base64,'+$shot.data+'";await i.decode();const c=document.createElement("canvas");c.width=i.width;c.height=i.height;const ctx=c.getContext("2d");ctx.drawImage(i,0,0);const a='+($geometry|ConvertTo-Json -Compress)+';const eyes=[[435,421],[599,420]].map(([cx,cy])=>{let rgb=[0,0,0],n=0;for(let y=Math.ceil(a.y+(cy-15)*a.height/1536);y<a.y+(cy+15)*a.height/1536;y++)for(let x=Math.ceil(a.x+(cx-16)*a.width/1024);x<a.x+(cx+16)*a.width/1024;x++){const sx=(x-a.x)*1024/a.width,sy=(y-a.y)*1536/a.height;if(((sx-cx)/16)**2+((sy-cy)/15)**2>1)continue;const p=ctx.getImageData(x,y,1,1).data,mx=Math.max(...p.slice(0,3)),mn=Math.min(...p.slice(0,3));if(mx<45||mn>225)continue;for(let k=0;k<3;k++)rgb[k]+=p[k];n++;}rgb=rgb.map(v=>v/n);const [r,g,b]=rgb.map(v=>v/255),mx=Math.max(r,g,b),mn=Math.min(r,g,b),d=mx-mn,l=(mx+mn)/2;let h=d===0?0:mx===r?60*(((g-b)/d+6)%6):mx===g?60*((b-r)/d+2):60*((r-g)/d+4);return{rgb:rgb.map(Math.round),hue:h,saturation:d===0?0:d/(1-Math.abs(2*l-1)),lightness:l,samples:n}});return eyes})()'
   $eyes=Eval-JS $js
   $ok=$true
   foreach($eye in $eyes){$h=$eye.hue;$s=$eye.saturation;$l=$eye.lightness;$match=switch($color){brown{($h-ge0-and$h-le42-and$s-gt.1)}amber{($h-ge28-and$h-le58-and$s-gt.2)}jade{($h-ge75-and$h-le160-and$s-gt.12)}blue{($h-ge185-and$h-le245-and$s-gt.12)}violet{($h-ge245-and$h-le310-and$s-gt.1)}gray{($s-lt.08)}};if(-not$match){$ok=$false}}
   $cases.Add(@{shape=$shape;style=$style;color=$color;eyes=$eyes;pass=$ok})
  }
 }}
 $report=@{scope='Actual screenshot color samples from both irises: 3 eye shapes x 3 hairstyles x 6 color selections. Broad color-name hue/saturation ranges, not exact uniform RGB.';cases=$cases.ToArray();failures=@($cases|Where-Object{-not$_.pass})}
 [IO.File]::WriteAllText((Join-Path $out 'results.json'),($report|ConvertTo-Json -Depth 10),[Text.UTF8Encoding]::new($false))
 foreach($case in $cases|Where-Object{-not$_.pass}){Write-Output ('MISMATCH '+$case.shape+' '+$case.style+' '+$case.color+' '+(($case.eyes|ForEach-Object{'H'+[Math]::Round($_.hue,1)+' S'+[Math]::Round($_.saturation,2)})-join' / '))}
 Write-Output ('Audited '+$cases.Count+' combinations; mismatches: '+$report.failures.Count)
 if($Verify-and$report.failures.Count){throw 'Displayed iris colors do not match selection names'}
 if($script:runtimeErrors.Count){throw ($script:runtimeErrors-join"`n")}
}finally{if($script:socket){$script:socket.Dispose()};if($process-and-not$process.HasExited){Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue}}
