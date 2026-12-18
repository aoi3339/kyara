param([Parameter(Mandatory=$true)][string]$GeneratedRoot,[string]$AlmondSource)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class MakePrototype {
 public static void Export(Bitmap source,string path,string mode,Bitmap original) {
  using(Bitmap result=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)) {
   for(int y=0;y<1536;y++)for(int x=0;x<1024;x++) {
    bool keep=mode=="clothmask";double fade=1;
    if(mode=="body") keep=y>=545 && !(y<590 && (x<365||x>660));
    if(mode=="head") keep=y<660;
    if(mode=="eyes") {keep=x>=355&&x<685&&y>=360&&y<465;fade=Math.Min(1,Math.Min(Math.Min(x-355,684-x),Math.Min(y-360,464-y))/6.0);}
    if(mode=="brows") {keep=(x>=375&&x<485||x>=555&&x<665)&&y>=305&&y<355;fade=Math.Min(1,Math.Min(y-305,354-y)/6.0);}
    if(mode=="ornament") {keep=x>=640&&x<765&&y>=245&&y<355;fade=Math.Min(1,Math.Min(Math.Min(x-640,764-x),Math.Min(y-245,354-y))/6.0);}
    if(!keep)continue;
    Color c=source.GetPixel(x,y);
    if(mode=="ornament") {
      Color old=original.GetPixel(x,y);
      fade*=Math.Max(0,Math.Min(1,Math.Min(c.R-old.R-20,c.G-old.G-20)/35.0));
    }
    if(mode=="clothmask") {
      if(y<730||y>1190||x<230||x>800)continue;
      double a=Math.Max(0,Math.Min(1,(220-c.R)/25.0));
      a*=Math.Max(0,Math.Min(1,(48-(c.G-c.B))/12.0));
      a*=Math.Max(0,Math.Min(1,((c.R-c.G)-3)/8.0));
      result.SetPixel(x,y,Color.FromArgb((int)(c.A*a),255,255,255));continue;
    }
    result.SetPixel(x,y,Color.FromArgb((int)(c.A*Math.Max(0,fade)),c.R,c.G,c.B));
   }
    result.Save(path,ImageFormat.Png);
  }
 }
}
'@
$root=Split-Path -Parent $PSScriptRoot
$output=Join-Path $root 'assets/avatars/parts'
$raw=Join-Path $root 'qa-output/make-prototype/sources'
[void][IO.Directory]::CreateDirectory($output)
[void][IO.Directory]::CreateDirectory($raw)
$sources=@{
 eyes='exec-c40bb6de-881a-42c5-883c-d02a83768520.png';
 brows='exec-a21c7115-94bb-4d0c-aeb4-34054cf6042b.png';
 hair='exec-594c8fbd-40fb-41a6-a9f8-c0071e247b6a.png';
 outfit='exec-f2c74ddf-b4f6-459f-9681-67af908d0414.png';
 ornament='exec-33920965-54d5-49e5-8604-ff2e39d68bf4.png'
}
$records=@()
foreach($id in $sources.Keys){
 $source=Join-Path $GeneratedRoot $sources[$id]
 $target=Join-Path $raw ($id+'.png')
 if(-not(Test-Path -LiteralPath $target)){Copy-Item -LiteralPath $source -Destination $target}
 $records+=@{id=$id;source_filename=$sources[$id];sha256=(Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash}
}
$jobs=@(
 @('original','head','cute_b_head_original.png'),
 @('original','body','cute_b_body_original.png'),
 @('hold','body','cute_b_body_hold_original.png'),
 @('hair','head','cute_b_head_medium.png'),
 @('outfit','body','cute_b_body_modern.png'),
 @('original','clothmask','cute_b_body_original_mask.png'),
 @('outfit','clothmask','cute_b_body_modern_mask.png'),
 @('eyes','eyes','cute_b_eyes_droop.png'),
 @('brows','brows','cute_b_brows_arch.png'),
 @('ornament','ornament','cute_b_ornament_flower.png')
)
if($AlmondSource){
 $target=Join-Path $raw 'eyes_almond.png'
 if(-not(Test-Path -LiteralPath $target)){Copy-Item -LiteralPath $AlmondSource -Destination $target}
}
if(Test-Path -LiteralPath (Join-Path $raw 'eyes_almond.png')){
 $jobs+=,@('eyes_almond','eyes','cute_b_eyes_almond.png')
 $records+=@{id='eyes_almond';source_filename=if($AlmondSource){Split-Path -Leaf $AlmondSource}else{'eyes_almond.png'};sha256=(Get-FileHash -LiteralPath (Join-Path $raw 'eyes_almond.png') -Algorithm SHA256).Hash}
}
$original=[Drawing.Bitmap]::new((Join-Path $root 'assets/avatars/base/cute_b_base.png'))
foreach($job in $jobs){
 $source=if($job[0] -eq 'original'){Join-Path $root 'assets/avatars/base/cute_b_base.png'}elseif($job[0] -eq 'hold'){Join-Path $root 'assets/avatars/base/cute_b_hold_perfume.png'}else{Join-Path $raw ($job[0]+'.png')}
 $bitmap=[Drawing.Bitmap]::new($source)
 try{
  if($bitmap.Width -ne 1024 -or $bitmap.Height -ne 1536){throw 'Unexpected image dimensions'}
  [MakePrototype]::Export($bitmap,(Join-Path $output $job[2]),$job[1],$original)
 }finally{$bitmap.Dispose()}
}
$original.Dispose()
$masks=@{}
foreach($id in @('original','modern')){$masks[$id]='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $output ('cute_b_body_'+$id+'_mask.png'))))}
[IO.File]::WriteAllText((Join-Path $output 'masks.js'),('window.KyaraMakeMasks = '+($masks|ConvertTo-Json -Compress)+';'),[Text.UTF8Encoding]::new($false))
[IO.File]::WriteAllText((Join-Path $raw '../sources.json'),($records|ConvertTo-Json -Depth 5),[Text.UTF8Encoding]::new($false))
Write-Output ('Exported '+$jobs.Count+' prototype PNG files. Original assets retained.')
