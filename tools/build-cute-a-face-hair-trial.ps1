$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class CuteAFaceHairTrial {
 public static void Build(string source,string target){
  using(var img=new Bitmap(source))using(var mask=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)){
   for(int y=270;y<540;y++)for(int x=330;x<705;x++){
    double l=Math.Pow((x-438)/68.0,2)+Math.Pow((y-418)/50.0,2),r=Math.Pow((x-595)/68.0,2)+Math.Pow((y-418)/50.0,2);
    if(l<1.15||r<1.15)continue;
    if(y>=335&&y<=375&&((x>=380&&x<=480)||(x>=550&&x<=645)))continue;
    var p=img.GetPixel(x,y);if(p.A<180||p.R-p.G<40)continue;
    int alpha=Math.Max(0,Math.Min(255,(235-p.R)*255/22));
    if(alpha>0)mask.SetPixel(x,y,Color.FromArgb(alpha,255,255,255));
   }
   mask.Save(target,ImageFormat.Png);
  }
 }
}
'@
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output/cute-a-face-hair-trial';[void][IO.Directory]::CreateDirectory($out)
foreach($style in @('original','medium_straight','long_straight')){
 $source=if($style -eq 'original'){'assets/avatars/base/cute_a_base.png'}elseif($style -eq 'medium_straight'){'assets/avatars/parts/cute_a_medium_straight_base.png'}else{'assets/avatars/parts/cute_a_long_straight_base.png'}
 [CuteAFaceHairTrial]::Build((Join-Path $root $source),(Join-Path $out "$style-mask.png"))
}
