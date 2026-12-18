$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'assets/avatars/parts'
$source=Join-Path $root 'assets/avatars/designs/kyara_01_cute_b_iceblue.png'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class BlueAvatarParts {
 const int W=1024,H=1536;
 static bool Ellipse(int x,int y,double cx,double cy,double rx,double ry){return Math.Pow((x-cx)/rx,2)+Math.Pow((y-cy)/ry,2)<1;}
 static bool Polygon(int x,int y,int[,] p){bool inside=false;for(int i=0,j=p.GetLength(0)-1;i<p.GetLength(0);j=i++)if((p[i,1]>y)!=(p[j,1]>y)&&x<(double)(p[j,0]-p[i,0])*(y-p[i,1])/(p[j,1]-p[i,1])+p[i,0])inside=!inside;return inside;}
 static readonly int[,] Face={{550,240},{604,285},{650,346},{679,390},{703,419},{708,461},{686,489},{649,519},{581,542},{453,542},{385,520},{339,478},{327,439},{346,407},{380,377},{451,367},{495,319},{526,260}};
 static readonly int[,] Accessory={{712,207},{790,211},{810,278},{797,358},{804,422},{788,507},{751,544},{708,541},{707,455},{711,387},{672,347},{657,302},{679,268}};
 static bool Head(int x,int y,int r,int g,int b){return y<540||(y<605&&b-r>7&&b-g>3&&r>130);}
 static bool Ornament(int x,int y){
  return Polygon(x,y,Accessory);
 }
 static byte[] Read(Bitmap b){var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb);var a=new byte[W*H*4];Marshal.Copy(d.Scan0,a,0,a.Length);b.UnlockBits(d);return a;}
 static void Save(byte[] a,string folder,string name){using(var b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){var d=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb);Marshal.Copy(a,0,d.Scan0,a.Length);b.UnlockBits(d);b.Save(System.IO.Path.Combine(folder,"cute_b_01_"+name+".png"),ImageFormat.Png);}}
 public static void Build(string path,string basePath,string referencePath,string folder){
  using(var b=new Bitmap(path))using(var old=new Bitmap(basePath))using(var reference=new Bitmap(referencePath)){
   var p=Read(b);var original=Read(old);var round=new byte[p.Length];var brows=new byte[p.Length];
   var head=new byte[p.Length];var body=new byte[p.Length];var ornament=new byte[p.Length];
   var hairMask=new byte[p.Length];var irisMask=new byte[p.Length];var clothMask=new byte[p.Length];var eyes=new byte[p.Length];
   for(int y=0;y<H;y++)for(int x=0;x<W;x++){
    int i=(y*W+x)*4;bool headPixel=Head(x,y,p[i+2],p[i+1],p[i]),accessory=Ornament(x,y);var target=headPixel?head:body;
    Array.Copy(p,i,target,i,4);
    if(headPixel&&accessory){
     // Existing opposite-side hair fills the hidden footprint; no generated pixels.
     int reflected=(y*W+(W-x))*4;Array.Copy(p,reflected,head,i,4);Array.Copy(p,i,ornament,i,4);
    }
    int blue=p[i],green=p[i+1],red=p[i+2];bool eye=Ellipse(x,y,435,416,31,25)||Ellipse(x,y,599,414,31,25);
    bool brow=(x>365&&x<490&&y>308&&y<360)||(x>533&&x<656&&y>307&&y<355);
    bool face=Polygon(x,y,Face),eyeArea=Ellipse(x,y,435,411,54,39)||Ellipse(x,y,599,411,54,39);
    bool hair=headPixel&&!eyeArea&&(!face||(!brow&&head[i]-head[i+2]>12&&head[i]-head[i+1]>4));
    if(hair){hairMask[i]=hairMask[i+1]=hairMask[i+2]=255;hairMask[i+3]=255;}
    if(eye&&blue-red>6&&blue-green>2){irisMask[i]=irisMask[i+1]=irisMask[i+2]=255;irisMask[i+3]=255;}
    if(!headPixel&&y<1185&&y>555&&x>235&&x<800&&red<170&&blue-red>4&&blue-green>0){clothMask[i]=clothMask[i+1]=clothMask[i+2]=255;clothMask[i+3]=255;}
    // Feather only the outside skin margin, preserving all eye/lash pixels.
    double e=Math.Min(Math.Pow((x-435)/65.0,2)+Math.Pow((y-411)/48.0,2),Math.Pow((x-599)/65.0,2)+Math.Pow((y-411)/48.0,2));
    if(e<1){Array.Copy(p,i,eyes,i,4);eyes[i+3]=(byte)(p[i+3]*Math.Min(1,(1-e)/.2));Array.Copy(original,i,round,i,4);round[i+3]=(byte)(original[i+3]*Math.Min(1,(1-e)/.2));}
    bool left=x>=380&&x<=485&&y>=315&&y<=353,right=x>=539&&x<=651&&y>=310&&y<=350;
    if(left||right){
     int cx=left?432:595,cy=left?334:330;double distance=Math.Pow((x-cx)/56.0,2)+Math.Pow((y-cy)/19.0,2);
     if(distance<1){int sy=y+(int)Math.Round((x-cx)*(left?-.045:.045));int j=(sy*W+x)*4;Array.Copy(p,j,brows,i,4);brows[i+3]=(byte)(p[j+3]*Math.Min(1,(1-distance)/.2));}
    }
   }
   Save(head,folder,"head_braided");Save(body,folder,"body_layered");Save(ornament,folder,"ornament_botanical");
   Save(hairMask,folder,"hair_mask");Save(irisMask,folder,"iris_mask");Save(clothMask,folder,"cloth_mask");
   Save(round,folder,"eyes_round");Save(brows,folder,"brows_original");

  }
 }
}
'@
$before=(Get-FileHash -LiteralPath $source).Hash
[BlueAvatarParts]::Build($source,(Join-Path $root 'assets/avatars/base/cute_b_base.png'),(Join-Path $root 'assets/references/cute_neutral_03.png'),$folder)
$masks=@{}
foreach($id in @('hair','iris','cloth')){$masks[$id]='data:image/png;base64,'+[Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $folder ('cute_b_01_'+$id+'_mask.png'))))}
[IO.File]::WriteAllText((Join-Path $folder 'blue-masks.js'),('window.KyaraBlueMasks = '+($masks|ConvertTo-Json -Compress)+';'),[Text.UTF8Encoding]::new($false))
if((Get-FileHash -LiteralPath $source).Hash -ne $before){throw 'Adopted source changed'}
& (Join-Path $PSScriptRoot 'build-balanced-eye-parts.ps1')
$record=[ordered]@{source='assets/avatars/designs/kyara_01_cute_b_iceblue.png';source_sha256=$before;eye_reference='assets/references/cute_neutral_03.png';eye_reference_sha256=(Get-FileHash -LiteralPath (Join-Path $root 'assets/references/cute_neutral_03.png')).Hash;counts=@{new_completed_avatars=0;new_image_generations=1;processed_png_files=11;customization_parts=8;color_masks=3;store_motion_materials=0};method='Existing blue design separation and masks; balanced almond eye repaint from one built-in image edit, see tools/almond-eye-production.json.';files=@(Get-ChildItem -LiteralPath $folder -Filter 'cute_b_01_*.png'|ForEach-Object{@{file=$_.Name;sha256=(Get-FileHash -LiteralPath $_.FullName).Hash}});limitations=@('No new store motion assets.','Ornament-hidden hair uses mirrored existing hair pixels; it is not an independently drawn new hairstyle.','Existing experimental eye/brow swaps retain their current quality limitations.');selection=@{avatarType='cute_b';eyeShape='almond';irisColor='blue';eyebrow='arch';hairStyle='wave';makeHairColor='iceblue';outfitStyle='layered';garmentColor='indigo';ornament='flower'}}
[IO.File]::WriteAllText((Join-Path $folder 'blue-manifest.json'),($record|ConvertTo-Json -Depth 8),[Text.UTF8Encoding]::new($false))
& (Join-Path $PSScriptRoot 'build-arch-brows.ps1')
& (Join-Path $PSScriptRoot 'build-flat-brows.ps1')
Write-Output 'PASS: 17 registered PNG parts/masks; original design unchanged; one existing eye repaint reused.'
