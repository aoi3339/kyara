$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'assets/avatars/prototype'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class HairMasks {
 public static void BuildBodyOverlap(string targetPath) {
  using(var mask=new Bitmap(1024,1536,PixelFormat.Format32bppArgb))
  using(var g=Graphics.FromImage(mask)) {
   g.Clear(Color.Transparent);g.SmoothingMode=SmoothingMode.AntiAlias;
   g.FillPolygon(Brushes.White,new Point[]{new Point(480,535),new Point(551,535),new Point(567,568),new Point(608,579),new Point(650,608),new Point(690,660),new Point(340,660),new Point(376,611),new Point(416,581),new Point(463,565)});
   g.FillRectangle(Brushes.White,0,660,1024,876);
   mask.Save(targetPath,ImageFormat.Png);
  }
 }
 public static void Build(string sourcePath,string targetPath) {
  using(var source=new Bitmap(sourcePath))
  using(var mask=new Bitmap(1024,1536,PixelFormat.Format32bppArgb))
  using(var g=Graphics.FromImage(mask)) {
   g.Clear(Color.White);g.SmoothingMode=SmoothingMode.AntiAlias;
   // Trace the visible skin boundary, including the entire forehead and both ears.
   using(var face=new GraphicsPath()) {
    face.StartFigure();
    face.AddBezier(575,242,579,289,614,321,638,351);
    face.AddBezier(638,351,660,377,672,411,650,456);
    face.AddBezier(650,456,664,436,676,420,686,417);
    face.AddBezier(686,417,710,405,733,438,714,469);
    face.AddBezier(714,469,705,484,687,490,673,485);
    face.AddBezier(673,485,645,519,598,540,550,542);
    face.AddLine(550,542,481,542);
    face.AddBezier(481,542,432,534,395,515,377,485);
    face.AddBezier(377,485,355,491,334,470,331,448);
    face.AddBezier(331,448,326,425,340,411,352,416);
    face.AddLine(352,416,363,431);
    face.AddBezier(363,431,361,412,365,398,377,388);
    face.AddBezier(377,388,405,378,432,365,457,367);
    face.AddBezier(457,367,479,371,492,362,507,344);
    face.AddBezier(507,344,541,303,562,270,575,242);
    face.CloseFigure();
    g.CompositingMode=CompositingMode.SourceCopy;
    g.FillPath(Brushes.Transparent,face);
   }
   using(var collar=new GraphicsPath()) {
    collar.AddPolygon(new Point[]{new Point(480,535),new Point(551,535),new Point(567,568),new Point(608,579),new Point(650,608),new Point(690,660),new Point(340,660),new Point(376,611),new Point(416,581),new Point(463,565)});
    g.FillPath(Brushes.Transparent,collar);
   }
   // Eyebrow visible through the fringe stays its original color.
   using(var brow=new GraphicsPath())using(var pen=new Pen(Color.Transparent,5)) {
    brow.AddBezier(386,344,414,328,449,322,479,329);g.DrawPath(pen,brow);
   }
   g.FillRectangle(Brushes.Transparent,0,660,1024,876);
   // Keep the mask limited to source foreground; hidden RGB is not a hair region.
   var rect=new Rectangle(0,0,1024,1536);
   var a=source.LockBits(rect,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
   var b=mask.LockBits(rect,ImageLockMode.ReadWrite,PixelFormat.Format32bppArgb);
   try {
    byte[] pixels=new byte[a.Stride*1536],data=new byte[b.Stride*1536];Marshal.Copy(a.Scan0,pixels,0,pixels.Length);Marshal.Copy(b.Scan0,data,0,data.Length);
    for(int y=0;y<1536;y++)for(int x=0;x<1024;x++)if(pixels[y*a.Stride+x*4+3]==0)data[y*b.Stride+x*4+3]=0;
    Marshal.Copy(data,0,b.Scan0,data.Length);
   }finally{source.UnlockBits(a);mask.UnlockBits(b);}
   mask.Save(targetPath,ImageFormat.Png);
  }
 }
}
'@
$masks=@{}
foreach($style in @('original','medium')){
 $source=Join-Path $folder ('cute_b_head_'+$style+'.png')
 $target=Join-Path $folder ('cute_b_hair_'+$style+'_mask.png')
 [HairMasks]::Build($source,$target)
 $masks[$style]='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes($target))
}
$bodyTarget=Join-Path $folder 'cute_b_body_overlap_mask.png'
[HairMasks]::BuildBodyOverlap($bodyTarget)
$masks['body']='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes($bodyTarget))
[IO.File]::WriteAllText((Join-Path $folder 'hair-masks.js'),('window.KyaraHairMasks = '+($masks|ConvertTo-Json -Compress)+';'),[Text.UTF8Encoding]::new($false))
Write-Output 'Built two hair masks and one body-overlap mask; original avatar images unchanged.'
