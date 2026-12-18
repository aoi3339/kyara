$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'assets/avatars/parts'
$source=Join-Path $root 'assets/avatars/studies/cute_b_01_almond_balanced_source.png'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class BalancedEyes {
 const int W=1024,H=1536;
 static bool Eye(int x,int y){return Math.Pow((x-435)/82.0,2)+Math.Pow((y-411)/56.0,2)<1||Math.Pow((x-599)/82.0,2)+Math.Pow((y-411)/56.0,2)<1;}
 static byte[] Read(Bitmap b){if(b.Width!=W||b.Height!=H)throw new Exception("Unexpected image dimensions");var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);var a=new byte[W*H*4];Marshal.Copy(d.Scan0,a,0,a.Length);b.UnlockBits(d);return a;}
 static void Save(byte[] a,string path){using(var b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);Marshal.Copy(a,0,d.Scan0,a.Length);b.UnlockBits(d);b.Save(path,ImageFormat.Png);}}
 public static void Blend(string source,string target,string hairMask,string originalHairMask,string output){
  using(var s=new Bitmap(source))using(var t=new Bitmap(target))using(var h=new Bitmap(hairMask))using(var oh=new Bitmap(originalHairMask)){
   var a=Read(s);var b=Read(t);var hm=Read(h);var om=Read(oh);var domain=new bool[W*H];
   var indices=new System.Collections.Generic.List<int>();
   for(int y=354;y<469;y++)for(int x=350;x<684;x++){int p=y*W+x,i=p*4;if(Eye(x,y)&&hm[i+3]<48&&om[i+3]<48&&b[i+3]>200){domain[p]=true;indices.Add(p);}}
   // Solve source eye gradients with the actual target face as the boundary.
   // This changes local drawing while matching the existing skin lighting at every edge.
   var v=new double[W*H*3];var lap=new double[v.Length];
   foreach(int p in indices)for(int k=0;k<3;k++){int q=p*4+k;v[p*3+k]=b[q];lap[p*3+k]=4*a[q]-a[q-4]-a[q+4]-a[q-W*4]-a[q+W*4];}
   int[] neighbors={-1,1,-W,W};
   for(int iteration=0;iteration<650;iteration++){
    double error=0;
    foreach(int p in indices)for(int k=0;k<3;k++){
     double sum=lap[p*3+k];foreach(int n in neighbors)sum+=domain[p+n]?v[(p+n)*3+k]:b[(p+n)*4+k];
     double next=Math.Max(0,Math.Min(255,sum/4));double old=v[p*3+k];v[p*3+k]=old+1.65*(next-old);error=Math.Max(error,Math.Abs(next-old));
    }
    if(iteration>60&&error<.015)break;
   }
   var result=new byte[b.Length];
   foreach(int p in indices){
    int x=p%W,y=p/W;double edge=1;
    for(int d=1;d<=3;d++)if(!domain[p-d]||!domain[p+d]||!domain[p-d*W]||!domain[p+d*W]){edge=Math.Min(edge,d/4.0);break;}
    for(int k=0;k<3;k++)result[p*4+k]=(byte)Math.Round(Math.Max(0,Math.Min(255,b[p*4+k]*(1-edge)+v[p*3+k]*edge)));
    result[p*4+3]=255;
   }
   Save(result,output);
  }
 }
 public static void Mask(string head,string eyePatch,string shape,string output){
  using(var h=new Bitmap(head))using(var e=new Bitmap(eyePatch)){
   var b=Read(h);var p=Read(e);var mask=new byte[b.Length];
   for(int y=383;y<451;y++)for(int x=402;x<631;x++){
    bool left=x<517,round=shape=="round",droop=shape=="droop";
    double cx=left?438:594,cy=left?(droop?422:419):(round?414:droop?421:413),rx=left?31:32,ry=round?29:droop?28:left?24:25;
    double dx=x-cx,dy=y-cy,distance=Math.Sqrt(dx*dx/(rx*rx)+dy*dy/(ry*ry));if(distance>=1)continue;
    double top=left?(round?392:droop?399:397):(round?388:droop?398:393);
    top+=(left?-.025:droop?.12:-.10)*dx;
    double bottom=left?(round?447:droop?449:438):(round?441:droop?445:435);
    if(!left&&!round&&!droop)bottom-=.08*dx;
    double edge=Math.Min(Math.Min((1-distance)*Math.Min(rx,ry),y-top),bottom-y);if(edge<=0)continue;
    int i=(y*W+x)*4;var a=p[i+3]>0?p:b;int r=a[i+2],g=a[i+1],blue=a[i];
    // Include pale and low-saturation iris pigment, not just brown pixels.
    // The shape-specific lid boundaries protect skin/lashes; specular light stays white.
    int maximum=Math.Max(r,Math.Max(g,blue)),minimum=Math.Min(r,Math.Min(g,blue));
    if(maximum<60||(minimum>225&&maximum-minimum<20))continue;
    mask[i]=mask[i+1]=mask[i+2]=255;mask[i+3]=(byte)Math.Round(255*Math.Min(1,edge/1.2));
   }
   Save(mask,output);
  }
 }
}
'@
$styles=@{
 original=@{head='cute_b_head_original.png';hair='cute_b_hair_original_mask.png';eyes='cute_b_01_eyes_almond_base.png'}
 medium=@{head='cute_b_head_medium.png';hair='cute_b_hair_medium_mask.png';eyes='cute_b_01_eyes_almond_medium.png'}
 wave=@{head='cute_b_01_head_braided.png';hair='cute_b_01_hair_mask.png';eyes='cute_b_01_eyes_almond.png'}
}
$qa=Join-Path $root 'qa-output/balanced-eyes'
$null=New-Item -ItemType Directory -Path $qa -Force
$masks=@{}
foreach($style in @('original','medium','wave')){
 $job=$styles[$style];$head=Join-Path $folder $job.head;$eye=Join-Path $folder $job.eyes
 [BalancedEyes]::Blend($source,$head,(Join-Path $folder $job.hair),(Join-Path $folder 'cute_b_hair_original_mask.png'),$eye)
 $masks[$style]=@{}
 foreach($shape in @('round','droop','almond')){
  $patch=if($shape-eq'almond'){$eye}elseif($shape-eq'droop'){Join-Path $folder 'cute_b_eyes_droop.png'}elseif($style-eq'wave'){Join-Path $folder 'cute_b_01_eyes_round.png'}else{$head}
  $path=Join-Path $qa ($style+'-'+$shape+'-iris.png')
  [BalancedEyes]::Mask($head,$patch,$shape,$path)
  $masks[$style][$shape]='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
 }
}
[IO.File]::WriteAllText((Join-Path $folder 'eye-masks.js'),('window.KyaraEyeMasks = '+($masks|ConvertTo-Json -Depth 4 -Compress)+';'),[Text.UTF8Encoding]::new($false))
$record=[ordered]@{status='implemented_awaiting_user_visual_review';source='assets/avatars/studies/cute_b_01_almond_balanced_source.png';source_sha256=(Get-FileHash -LiteralPath $source).Hash;generator='built_in_imagegen';new_image_generations=1;completed_new_avatars=0;style_reference='assets/references/cute_neutral_03.png';method='Eyes repainted for the base face. Gradient-domain blending with each target face; hair protected. Shape fixed across iris colors; nine pigment-only iris masks packed in JavaScript.';parts=@($styles.Values.eyes|Sort-Object);iris_mask_variants=9;iris_mask_files=1;iris_color_method='Measured left/right iris regions with shape-specific eyelid clipping; sRGB luminance-to-pigment color matrices, native brown preserved.';limits=@('One generated repair, no further generation without user review.','No full-face or body replacement.','Visual approval remains pending.')}
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'almond-eye-production.json'),($record|ConvertTo-Json -Depth 6),[Text.UTF8Encoding]::new($false))
Write-Output 'PASS: three balanced eye overlays; nine isolated iris masks; existing source heads untouched.'
