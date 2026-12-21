$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class CheckCuteAHairBases {
 static byte[] Read(Bitmap image){var rect=new Rectangle(0,0,image.Width,image.Height);var d=image.LockBits(rect,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);var a=new byte[image.Width*image.Height*4];Marshal.Copy(d.Scan0,a,0,a.Length);image.UnlockBits(d);return a;}
 public static void Check(string source,string output){using(var s=new Bitmap(source))using(var o=new Bitmap(output)){
  if(s.Width!=1024||s.Height!=1536||o.Width!=s.Width||o.Height!=s.Height)throw new Exception("Unexpected dimensions");
  var a=Read(s);var b=Read(o);if(b[3]!=0)throw new Exception("Background is not transparent");int visible=0;
  for(int i=0;i<b.Length;i+=4)if(b[i+3]!=0){visible++;for(int c=0;c<3;c++)if(a[i+c]!=b[i+c])throw new Exception("Foreground color changed");}
  if(visible<100000)throw new Exception("Character is unexpectedly missing");
 }}
}
'@
foreach($length in @('medium','long')){
 $source=Join-Path $root "assets/avatars/studies/cute_a_${length}_hair_straight_approved_source.png"
 $output=Join-Path $root "assets/avatars/parts/cute_a_${length}_straight_base.png"
 [CheckCuteAHairBases]::Check($source,$output)
 Write-Output "PASS: $length background transparent; visible foreground colors unchanged"
}
