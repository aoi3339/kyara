$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class WaveHairRefinement {
 public static void Build(string maskPath,string[] sources,string target) {
  using(var mask=new Bitmap(maskPath)) using(var result=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)) {
   using(var g=Graphics.FromImage(result))g.DrawImageUnscaled(mask,0,0);
   using(var composite=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)) {
    using(var g=Graphics.FromImage(composite))foreach(var path in sources)using(var img=new Bitmap(path))g.DrawImageUnscaled(img,0,0);
    for(int y=240;y<505;y++)for(int x=325;x<710;x++) {
     double left=Math.Pow((x-438)/65.0,2)+Math.Pow((y-418)/45.0,2);
     double right=Math.Pow((x-596)/65.0,2)+Math.Pow((y-418)/45.0,2);
     if(left<1||right<1)continue;
     if(y>=375 && x>385 && x<650)continue;
     Color p=composite.GetPixel(x,y);
     if(p.A>180 && p.B-p.G>0) {
      int alpha=Math.Max(0,Math.Min(255,(p.B-p.R+12)*255/16));
      if(alpha>result.GetPixel(x,y).A)result.SetPixel(x,y,Color.FromArgb(alpha,255,255,255));
     }
    }
   }
   result.Save(target,ImageFormat.Png);
  }
 }
}
'@
$parts=Join-Path (Split-Path -Parent $PSScriptRoot) 'assets/avatars/parts'
$sources=@('cute_b_01_head_braided.png','cute_b_01_eyes_round.png','cute_b_01_brows_original.png')|ForEach-Object {Join-Path $parts $_}
[WaveHairRefinement]::Build((Join-Path $parts 'cute_b_01_hair_mask.png'),$sources,(Join-Path $parts 'cute_b_01_hair_mask_refined_trial.png'))
