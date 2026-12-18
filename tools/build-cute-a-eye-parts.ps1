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
public static class CuteAEyes {
 const int W=1024,H=1536;
 static bool Eye(int x,int y){return Math.Pow((x-435)/82.0,2)+Math.Pow((y-411)/56.0,2)<1||Math.Pow((x-599)/82.0,2)+Math.Pow((y-411)/56.0,2)<1;}
 static byte[] Read(Bitmap b){if(b.Width!=W||b.Height!=H)throw new Exception("Unexpected image dimensions");var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);var a=new byte[W*H*4];Marshal.Copy(d.Scan0,a,0,a.Length);b.UnlockBits(d);return a;}
 static void Save(byte[] a,string path){using(var b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);Marshal.Copy(a,0,d.Scan0,a.Length);b.UnlockBits(d);b.Save(path,ImageFormat.Png);}}
 public static void Blend(string source,string target,string hairMask,string originalHairMask,string output){
  using(var s=new Bitmap(source))using(var t=new Bitmap(target))using(var h=new Bitmap(hairMask))using(var oh=new Bitmap(originalHairMask)){
   var a=Read(s);var b=Read(t);var hm=Read(h);var om=Read(oh);var domain=new bool[W*H];
   var indices=new System.Collections.Generic.List<int>();
   for(int y=390;y<469;y++)for(int x=350;x<684;x++){int p=y*W+x,i=p*4;if(Eye(x,y)&&hm[i+3]<48&&om[i+3]<48&&b[i+3]>200){domain[p]=true;indices.Add(p);}}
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
   for(int y=406;y<466;y++)for(int x=410;x<628;x++){
    bool left=x<517,round=shape=="round",droop=shape=="droop";
    double cx=left?445:595,cy=435,rx=28,ry=29;
    double dx=x-cx,dy=y-cy,distance=Math.Sqrt(dx*dx/(rx*rx)+dy*dy/(ry*ry));if(distance>=1)continue;
    double top=410;

    double bottom=462;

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
$target=Join-Path $root 'assets/avatars/base/cute_a_base.png'
$hair=Join-Path $folder 'cute_b_hair_original_mask.png'
foreach($shape in @('droop','cool')){
 $source=Join-Path $root "assets/avatars/studies/cute_a_${shape}_approved_source.png"
 $output=Join-Path $folder "cute_a_eyes_${shape}.png"
 [CuteAEyes]::Blend($source,$target,$hair,$hair,$output)
}$qa=Join-Path $root 'qa-output/cute-a-eye-review'
$null=New-Item -ItemType Directory -Path $qa -Force
$masks=@{}
foreach($shape in @('round','droop','almond')){
 $patch=if($shape-eq'round'){$target}elseif($shape-eq'almond'){Join-Path $folder 'cute_a_eyes_cool.png'}else{Join-Path $folder 'cute_a_eyes_droop.png'}
 $path=Join-Path $qa "iris-mask-$shape.png"
 [CuteAEyes]::Mask($target,$patch,$shape,$path)
 $masks[$shape]='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes($path))
}
[IO.File]::WriteAllText((Join-Path $folder 'cute-a-eye-masks.js'),('window.KyaraCuteAEyeMasks = '+($masks|ConvertTo-Json -Compress)+';'),[Text.UTF8Encoding]::new($false))
