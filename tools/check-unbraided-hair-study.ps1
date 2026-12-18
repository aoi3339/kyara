$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output/unbraided-hair-study'
[void][IO.Directory]::CreateDirectory($out)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class HairStudy {
 public static void Create(string originalPath,string editPath,string outputPath) {
  using(var original=new Bitmap(originalPath))using(var edit=new Bitmap(editPath))using(var result=new Bitmap(original.Width,original.Height,PixelFormat.Format32bppArgb)){
   for(int y=0;y<original.Height;y++)for(int x=0;x<original.Width;x++){
    var a=original.GetPixel(x,y); var b=edit.GetPixel(x,y);
    double dx=(x-695.0)/92.0,dy=(y-260.0)/143.0;
    double d=Math.Sqrt(dx*dx+dy*dy);double t=Math.Max(0,Math.Min(1,(1-d)/.22));t=t*t*(3-2*t)*Math.Max(0,Math.Min(1,(a.A-200)/55.0));
    result.SetPixel(x,y,Color.FromArgb(a.A,(int)Math.Round(a.R*(1-t)+b.R*t),(int)Math.Round(a.G*(1-t)+b.G*t),(int)Math.Round(a.B*(1-t)+b.B*t)));
   }
   result.Save(outputPath,ImageFormat.Png);
  }
 }
}
'@
[HairStudy]::Create((Join-Path $root 'assets/avatars/base/cute_b_base.png'),(Join-Path $root 'assets/avatars/studies/cute_b_short_unbraided_approved.png'),(Join-Path $out 'short-local-blend.png'))
Write-Output 'Saved local blend study for visual inspection; this is not a production asset.'
