$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'assets/avatars/parts'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class NaturalArchBrows {
 const int W=1024,H=1536;
 static double Smooth(double t){t=Math.Max(0,Math.Min(1,t));return t*t*(3-2*t);}
 public static void Build(string source,string destination){
  using(var image=new Bitmap(source))using(var result=new Bitmap(W,H,PixelFormat.Format32bppArgb)){
   var rectangle=new Rectangle(0,0,W,H);
   var data=image.LockBits(rectangle,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
   var pixels=new byte[W*H*4];Marshal.Copy(data.Scan0,pixels,0,pixels.Length);image.UnlockBits(data);
   var output=new byte[pixels.Length];
   for(int y=292;y<354;y++)for(int x=374;x<661;x++){
    bool left=x<516;double start=left?374:536,end=left?491:661,peak=left?421:604;
    double horizontal=Smooth((x-start)/17)*Smooth((end-x)/17);
    double vertical=Smooth((y-292)/14.0)*Smooth((354-y)/14.0);
    double lift=7.5*Math.Exp(-Math.Pow((x-peak)/24.0,2)/2)*horizontal*vertical*Math.Exp(-Math.Pow((y-328)/22.0,4));
    if(lift<.001)continue;
    // A continuous, local deformation of this exact head: no donor skin or hair.
    // Bilinear subpixel sampling and zero displacement at every boundary avoid seams.
    double sy=y+lift;int row=(int)Math.Floor(sy),i=(y*W+x)*4,a=(row*W+x)*4,b=a+W*4;
    double fraction=sy-row;
    for(int c=0;c<4;c++)output[i+c]=(byte)Math.Round(pixels[a+c]*(1-fraction)+pixels[b+c]*fraction);
   }
   data=result.LockBits(rectangle,ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);
   Marshal.Copy(output,0,data.Scan0,output.Length);result.UnlockBits(data);
   result.Save(destination,ImageFormat.Png);
  }
 }
}
'@
$heads=@{original='cute_b_head_original.png';medium='cute_b_head_medium.png';wave='cute_b_01_head_braided.png'}
foreach($style in @('original','medium','wave')){
 [NaturalArchBrows]::Build((Join-Path $folder $heads[$style]),(Join-Path $folder "cute_b_01_brows_arch_$style.png"))
}
$manifestPath=Join-Path $folder 'blue-manifest.json'
$manifest=Get-Content -LiteralPath $manifestPath -Encoding UTF8 -Raw | ConvertFrom-Json
$manifest.files=@(Get-ChildItem -LiteralPath $folder -Filter 'cute_b_01_*.png' | ForEach-Object {@{file=$_.Name;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash}})
$manifest.counts.processed_png_files=$manifest.files.Count
$manifest.counts.customization_parts=$manifest.files.Count-3
$manifest | Add-Member -NotePropertyName arch_brow_method -NotePropertyValue 'Three head-specific seamless local deformations; 7.5 px maximum arch lift, subpixel sampling, no change below y=353. Basic brows and all iris assets retained.' -Force
$manifest | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $manifestPath -Encoding UTF8
Write-Output 'Built three arch overlays from existing heads; no image generation.'
