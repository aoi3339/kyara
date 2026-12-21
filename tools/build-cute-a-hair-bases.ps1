$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class CuteAHairBackground {
 public static void RemovePaper(string source,string output){
  using(var input=new Bitmap(source))using(var result=new Bitmap(input.Width,input.Height,PixelFormat.Format32bppArgb)){
   int w=input.Width,h=input.Height;if(w!=1024||h!=1536)throw new Exception("Unexpected image size");
   var rect=new Rectangle(0,0,w,h);var d=input.LockBits(rect,ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);
   byte[] pixels=new byte[w*h*4];Marshal.Copy(d.Scan0,pixels,0,pixels.Length);input.UnlockBits(d);
   bool[] seen=new bool[w*h];int[] queue=new int[w*h];int head=0,tail=0;
   Action<int> add=p=>{int i=p*4;if(!seen[p]&&pixels[i]>248&&pixels[i+1]>248&&pixels[i+2]>248){seen[p]=true;queue[tail++]=p;}};
   for(int x=0;x<w;x++){add(x);add((h-1)*w+x);}for(int y=0;y<h;y++){add(y*w);add(y*w+w-1);}
   while(head<tail){int p=queue[head++],x=p%w,y=p/w;if(x>0)add(p-1);if(x<w-1)add(p+1);if(y>0)add(p-w);if(y<h-1)add(p+w);}
   for(int p=0;p<w*h;p++)if(seen[p])pixels[p*4+3]=0;
   d=result.LockBits(rect,ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);Marshal.Copy(pixels,0,d.Scan0,pixels.Length);result.UnlockBits(d);result.Save(output,ImageFormat.Png);
  }
 }
}
'@
foreach($length in @('medium','long')){
 $source=Join-Path $root "assets/avatars/studies/cute_a_${length}_hair_straight_approved_source.png"
 $output=Join-Path $root "assets/avatars/parts/cute_a_${length}_straight_base.png"
 [CuteAHairBackground]::RemovePaper($source,$output)
}
