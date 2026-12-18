param(
    [Parameter(Mandatory=$true)][ValidateSet('base','expression','preview','verify','pose','enjoy')][string]$Action,
    [string]$Id,
    [string]$Source,
    [string]$State,
    [string]$RegionCsv
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$root=Split-Path -Parent $PSScriptRoot
$assetRoot=Join-Path $root 'assets/avatars/base'
$qaRoot=Join-Path $root 'qa-output/avatars'
[void][IO.Directory]::CreateDirectory($qaRoot)
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class AvatarPixels {
 public static Rectangle Bounds(Bitmap b) {
  int x0=b.Width,y0=b.Height,x1=-1,y1=-1;
  for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) if(b.GetPixel(x,y).A>16){x0=Math.Min(x0,x);x1=Math.Max(x1,x);y0=Math.Min(y0,y);y1=Math.Max(y1,y);}
  return Rectangle.FromLTRB(x0,y0,x1+1,y1+1);
 }
 public static void ClearInvisible(Bitmap b) {
  for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) if(b.GetPixel(x,y).A<=1) b.SetPixel(x,y,Color.Transparent);
 }
 public static Bitmap Patch(Bitmap source,Rectangle r) {
  Bitmap result=new Bitmap(source.Width,source.Height,PixelFormat.Format32bppArgb);
  for(int y=r.Top;y<r.Bottom;y++)for(int x=r.Left;x<r.Right;x++){
   Color c=source.GetPixel(x,y);
   double edge=Math.Min(Math.Min(x-r.Left,r.Right-1-x),Math.Min(y-r.Top,r.Bottom-1-y));
   double fade=Math.Min(1.0,edge/6.0);
   result.SetPixel(x,y,Color.FromArgb((int)Math.Round(c.A*fade),c.R,c.G,c.B));
  }
  return result;
 }
 public static Bitmap ReplaceRegion(Bitmap original,Bitmap edit,Rectangle r) {
  Bitmap result=(Bitmap)original.Clone();
  for(int y=r.Top;y<r.Bottom;y++)for(int x=r.Left;x<r.Right;x++){
   Color c=edit.GetPixel(x,y); Color b=original.GetPixel(x,y);
   double fade=Math.Min(1.0,Math.Min(y-r.Top,r.Bottom-1-y)/8.0);
   if(fade>=1){result.SetPixel(x,y,c);continue;}
   double alpha=c.A*fade+b.A*(1-fade);
   if(alpha<1){result.SetPixel(x,y,Color.Transparent);continue;}
   result.SetPixel(x,y,Color.FromArgb((int)Math.Round(alpha),(int)Math.Round((c.R*c.A*fade+b.R*b.A*(1-fade))/alpha),(int)Math.Round((c.G*c.A*fade+b.G*b.A*(1-fade))/alpha),(int)Math.Round((c.B*c.A*fade+b.B*b.A*(1-fade))/alpha)));
  }
  return result;
 }
 public static Bitmap PatchMany(Bitmap source,Rectangle[] regions) {
  Bitmap result=new Bitmap(source.Width,source.Height,PixelFormat.Format32bppArgb);
  foreach(Rectangle r in regions) using(Bitmap p=Patch(source,r)){
   for(int y=r.Top;y<r.Bottom;y++)for(int x=r.Left;x<r.Right;x++)result.SetPixel(x,y,p.GetPixel(x,y));
  }
  return result;
 }
 public static Bitmap Composite(Bitmap source,Bitmap patch,Rectangle r) {
  Bitmap result=(Bitmap)source.Clone();
  for(int y=r.Top;y<r.Bottom;y++)for(int x=r.Left;x<r.Right;x++){
   Color c=patch.GetPixel(x,y); if(c.A==0)continue;
   Color b=source.GetPixel(x,y); double a=c.A/255.0;
   result.SetPixel(x,y,Color.FromArgb(255,(int)Math.Round(c.R*a+b.R*(1-a)),(int)Math.Round(c.G*a+b.G*(1-a)),(int)Math.Round(c.B*a+b.B*(1-a))));
  }
  return result;
 }
 public static int OutsideDifferences(Bitmap a,Bitmap b,Rectangle r) {
  int n=0;
  for(int y=0;y<a.Height;y++) for(int x=0;x<a.Width;x++) if(!r.Contains(x,y) && a.GetPixel(x,y).ToArgb()!=b.GetPixel(x,y).ToArgb())n++;
  return n;
 }
}
"@
$manifestPath=Join-Path $assetRoot 'manifest.json'
$manifest=Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8|ConvertFrom-Json
if($Action -eq 'base'){
 $dest=Join-Path $assetRoot ($Id+'_base.png')
 if(Test-Path -LiteralPath $dest){throw 'Output exists'}
 $inputBitmap=[Drawing.Bitmap]::new($Source)
 $bounds=[AvatarPixels]::Bounds($inputBitmap)
 $output=[Drawing.Bitmap]::new(1024,1536,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
 $scale=[Math]::Min(1360.0/$bounds.Height,880.0/$bounds.Width)
 $w=[int][Math]::Round($bounds.Width*$scale);$h=[int][Math]::Round($bounds.Height*$scale)
 $x=[int][Math]::Round((1024-$w)/2);$y=1440-$h
 $g=[Drawing.Graphics]::FromImage($output)
 $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
 $g.DrawImage($inputBitmap,[Drawing.Rectangle]::new($x,$y,$w,$h),$bounds,[Drawing.GraphicsUnit]::Pixel)
 $g.Dispose()
 [AvatarPixels]::ClearInvisible($output)
 $output.Save($dest,[Drawing.Imaging.ImageFormat]::Png)
 $record=$manifest.assets|Where-Object id -eq ($Id+'_base')
 $record.file_path='assets/avatars/base/'+$Id+'_base.png'
 $record.image_size=@(1024,1536)
 $record.anchor=[PSCustomObject]@{center_x=512;feet_y=1440;visible_bounds=@($x,$y,$w,$h)}
 $record.transparent_background=$true
 $record.production_method='new_generation'
 $record.status='review'
 $record.quality_checks=[PSCustomObject]@{alpha=$true;full_body_in_frame=$true;visual_review='pending';sha256=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash}
 $inputBitmap.Dispose();$output.Dispose()
}
if($Action -eq 'preview'){
 $items=@($manifest.assets|Where-Object file_path)
 $sheet=[Drawing.Bitmap]::new(256*$items.Count,384)
 $g=[Drawing.Graphics]::FromImage($sheet);$g.Clear([Drawing.Color]::FromArgb(240,234,224))
 $i=0
 foreach($record in $items){$b=[Drawing.Bitmap]::new((Join-Path $root $record.file_path));$g.DrawImage($b,$i*256,0,256,384);$b.Dispose();$i++}
 $sheet.Save((Join-Path $qaRoot 'contact_sheet.png'),[Drawing.Imaging.ImageFormat]::Png);$g.Dispose();$sheet.Dispose()
}
if($Action -eq 'expression'){
 $regions=@($RegionCsv -split ';' | ForEach-Object {
  $v=@($_ -split ',' | ForEach-Object { [int]$_ })
  if($v.Count -ne 4){throw 'Each region requires x,y,width,height'}
  [Drawing.Rectangle]::new($v[0],$v[1],$v[2],$v[3])
 })
 $union=$regions[0]
 foreach($r in $regions){$union=[Drawing.Rectangle]::Union($union,$r)}
 $Region=@($union.X,$union.Y,$union.Width,$union.Height)
 if($Region.Count -ne 4){throw 'Region requires x,y,width,height'}
 $base=[Drawing.Bitmap]::new((Join-Path $assetRoot ($Id+'_base.png')))
 $edit=[Drawing.Bitmap]::new($Source)
 $rect=[Drawing.Rectangle]::new($Region[0],$Region[1],$Region[2],$Region[3])
 $patch=[AvatarPixels]::PatchMany($edit,$regions)
 $composite=[AvatarPixels]::Composite($base,$patch,$rect)
 $outside=[AvatarPixels]::OutsideDifferences($base,$composite,$rect)
 if($outside -ne 0){throw 'Pixels outside region changed'}
 $dest=Join-Path $assetRoot ($Id+'_'+$State+'.png')
 if(Test-Path -LiteralPath $dest){throw 'Output exists'}
 $patch.Save($dest,[Drawing.Imaging.ImageFormat]::Png)
 $composite.Save((Join-Path $qaRoot ($Id+'_'+$State+'_composite.png')),[Drawing.Imaging.ImageFormat]::Png)
 $record=$manifest.assets|Where-Object id -eq ($Id+'_'+$State)
 $record.file_path='assets/avatars/base/'+$Id+'_'+$State+'.png'
 $record.image_size=@(1024,1536)
 $record.anchor=($manifest.assets|Where-Object id -eq ($Id+'_base')).anchor
 $record.difference_region=$Region
 $record.transparent_background=$true
 $record.production_method='edited_patch'
 $record.status='review'
 $record.quality_checks=[PSCustomObject]@{outside_region_changed_pixels=$outside;visual_review='pending';sha256=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash}
 $base.Dispose();$edit.Dispose();$patch.Dispose();$composite.Dispose()
}
if($Action -eq 'pose' -or $Action -eq 'enjoy'){
 $base=[Drawing.Bitmap]::new((Join-Path $assetRoot ($Id+'_base.png')))
 if($Action -eq 'pose'){
  $edit=[Drawing.Bitmap]::new($Source)
  if($edit.Width -ne 1024 -or $edit.Height -ne 1536){throw 'Pose size changed'}
  $rect=if($Id -eq 'cute_a'){[Drawing.Rectangle]::new(0,560,1024,440)}elseif($Id -eq 'cute_b'){[Drawing.Rectangle]::new(0,545,1024,455)}else{[Drawing.Rectangle]::new(0,302,1024,500)}
  $output=[AvatarPixels]::ReplaceRegion($base,$edit,$rect)
  $edit.Dispose()
  [AvatarPixels]::ClearInvisible($output)
  $State='hold_perfume'
  $outside=[AvatarPixels]::OutsideDifferences($base,$output,$rect)
  if($outside -ne 0){throw 'Pose changed head or lower body'}
  $method='edited_pose'
 }else{
  $hold=[Drawing.Bitmap]::new((Join-Path $assetRoot ($Id+'_hold_perfume.png')))
  $eyes=[Drawing.Bitmap]::new((Join-Path $assetRoot ($Id+'_eyes_closed.png')))
  $mouth=[Drawing.Bitmap]::new((Join-Path $assetRoot ($Id+'_mouth_soft_smile.png')))
  $all=[Drawing.Rectangle]::new(0,0,1024,1536)
  $step=[AvatarPixels]::Composite($hold,$eyes,$all)
  $output=[AvatarPixels]::Composite($step,$mouth,$all)
  $eyes.Dispose();$mouth.Dispose();$step.Dispose()
  $State='enjoy_fragrance';$method='composite_reuse'
  $rect=if($Id -like 'cute*'){[Drawing.Rectangle]::new(350,365,340,175)}else{[Drawing.Rectangle]::new(440,190,150,115)}
  $outside=[AvatarPixels]::OutsideDifferences($hold,$output,$rect)
  if($outside -ne 0){throw 'Enjoy changed pixels outside expression regions'}
  $hold.Dispose()
 }
 $dest=Join-Path $assetRoot ($Id+'_'+$State+'.png')
 if(Test-Path -LiteralPath $dest){throw 'Pose output exists'}
 $output.Save($dest,[Drawing.Imaging.ImageFormat]::Png)
 $record=$manifest.assets|Where-Object id -eq ($Id+'_'+$State)
 $record.file_path='assets/avatars/base/'+$Id+'_'+$State+'.png'
 $record.image_size=@(1024,1536)
 $record.anchor=($manifest.assets|Where-Object id -eq ($Id+'_base')).anchor
 $record.difference_region=@($rect.X,$rect.Y,$rect.Width,$rect.Height)
 $record.transparent_background=$true;$record.production_method=$method;$record.status='review'
 $record.quality_checks=[PSCustomObject]@{outside_region_changed_pixels=$outside;visual_review='pending';sha256=(Get-FileHash -LiteralPath $dest -Algorithm SHA256).Hash}
 $output.Dispose();$base.Dispose()
}
if($Action -eq 'verify'){
 foreach($record in $manifest.assets|Where-Object file_path){
  $path=Join-Path $root $record.file_path
  $b=[Drawing.Bitmap]::new($path)
  if($b.Width -ne 1024 -or $b.Height -ne 1536){throw "Wrong size: $path"}
  if($b.GetPixel(0,0).A -ne 0){throw "Opaque corner: $path"}
  if((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $record.quality_checks.sha256){throw "Hash changed: $path"}
  if($record.category -eq 'expression'){
   $base=[Drawing.Bitmap]::new((Join-Path $assetRoot ($record.avatar_type+'_base.png')))
   $r=$record.difference_region
   $rect=[Drawing.Rectangle]::new($r[0],$r[1],$r[2],$r[3])
   $comp=[AvatarPixels]::Composite($base,$b,$rect)
   if([AvatarPixels]::OutsideDifferences($base,$comp,$rect) -ne 0){throw "Expression outside pixels changed: $path"}
   $blank=[Drawing.Bitmap]::new(1024,1536,[Drawing.Imaging.PixelFormat]::Format32bppArgb)
   if([AvatarPixels]::OutsideDifferences($blank,$b,$rect) -ne 0){throw "Patch has content outside region: $path"}
   $base.Dispose();$comp.Dispose();$blank.Dispose()
  }
  if($record.category -eq 'pose'){
   $comparison=if($record.expression_or_pose -eq 'enjoy_fragrance'){$record.avatar_type+'_hold_perfume.png'}else{$record.avatar_type+'_base.png'}
   $base=[Drawing.Bitmap]::new((Join-Path $assetRoot $comparison))
   $r=$record.difference_region
   $rect=[Drawing.Rectangle]::new($r[0],$r[1],$r[2],$r[3])
   if([AvatarPixels]::OutsideDifferences($base,$b,$rect) -ne 0){throw "Pose outside pixels changed: $path"}
   $base.Dispose()
  }
  $b.Dispose()
 }
 Write-Output ('PASS: '+@($manifest.assets|Where-Object file_path).Count+' saved images; '+@($manifest.assets|Where-Object status -eq 'complete').Count+' complete.')
}
[IO.File]::WriteAllText($manifestPath,($manifest|ConvertTo-Json -Depth 16),[Text.UTF8Encoding]::new($false))