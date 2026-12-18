$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'qa-output/material-study-01'
[void][IO.Directory]::CreateDirectory($out)
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class UnderlayCompare {
 public static double[] Eye(Bitmap a,Bitmap b,int cx,int cy) {
  double best=double.MaxValue;int bx=0,by=0;
  for(int dy=-10;dy<=10;dy++)for(int dx=-10;dx<=10;dx++) {
   double error=0;int n=0;
   for(int y=cy-22;y<=cy+22;y+=2)for(int x=cx-26;x<=cx+26;x+=2) {
    Color p=a.GetPixel(x,y),q=b.GetPixel(x+dx,y+dy);
    error+=(p.R-q.R)*(p.R-q.R)+(p.G-q.G)*(p.G-q.G)+(p.B-q.B)*(p.B-q.B);n+=3;
   }
   error=Math.Sqrt(error/n);if(error<best){best=error;bx=dx;by=dy;}
  }
  return new double[]{bx,by,best};
 }
 public static double[] Body(Bitmap a,Bitmap b) {
  long visible=0,changed=0;double total=0;
  for(int y=615;y<1536;y++)for(int x=0;x<1024;x++) {
   Color p=a.GetPixel(x,y),q=b.GetPixel(x,y);if(p.A<128)continue;
   visible++;int d=Math.Abs(p.R-q.R)+Math.Abs(p.G-q.G)+Math.Abs(p.B-q.B)+Math.Abs(p.A-q.A);
   total+=d;if(d>4)changed++;
  }
  return new double[]{visible,changed,changed*100.0/visible,total/(visible*4)};
 }
}
'@
$sourcePath=Join-Path $root 'assets/avatars/designs/kyara_01_cute_b_iceblue.png'
$repairPath=Join-Path $root 'assets/avatars/studies/cute-b-01/cute_b_01_clean_underlay_review.png'
$source=[Drawing.Bitmap]::new($sourcePath);$repair=[Drawing.Bitmap]::new($repairPath)
try{
 if($source.Width-ne1024-or$source.Height-ne1536-or$repair.Width-ne1024-or$repair.Height-ne1536){throw 'Unexpected canvas dimensions'}
 $left=[UnderlayCompare]::Eye($source,$repair,435,416);$right=[UnderlayCompare]::Eye($source,$repair,599,414)
 $body=[UnderlayCompare]::Body($source,$repair)
 $board=[Drawing.Bitmap]::new(1024,610);$g=[Drawing.Graphics]::FromImage($board)
 try{
  $g.Clear([Drawing.Color]::FromArgb(248,245,238));$g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $font=[Drawing.Font]::new('Arial',16)
  $g.DrawString('01 ORIGINAL',$font,[Drawing.Brushes]::Black,16,10)
  $g.DrawString('UNDERLAY REVIEW - NOT APPROVED',$font,[Drawing.Brushes]::Black,524,10)
  $g.DrawImage($source,[Drawing.Rectangle]::new(0,50,512,550),[Drawing.Rectangle]::new(230,90,600,645),[Drawing.GraphicsUnit]::Pixel)
  $g.DrawImage($repair,[Drawing.Rectangle]::new(512,50,512,550),[Drawing.Rectangle]::new(230,90,600,645),[Drawing.GraphicsUnit]::Pixel)
  $board.Save((Join-Path $out 'underlay-face-comparison.png'),[Drawing.Imaging.ImageFormat]::Png);$font.Dispose()
 }finally{$g.Dispose();$board.Dispose()}
 $result=[ordered]@{
  status='awaiting_user_review_not_production_ready';source='assets/avatars/designs/kyara_01_cute_b_iceblue.png';repair='assets/avatars/studies/cute-b-01/cute_b_01_clean_underlay_review.png';canvas=@{width=$repair.Width;height=$repair.Height};source_sha256=(Get-FileHash $sourcePath).Hash;repair_sha256=(Get-FileHash $repairPath).Hash
  eye_patch_registration_estimate=@{left=@{dx=$left[0];dy=$left[1];rgb_rmse=$left[2]};right=@{dx=$right[0];dy=$right[1];rgb_rmse=$right[2]};within_one_pixel=([Math]::Abs($left[0])-le1-and[Math]::Abs($left[1])-le1-and[Math]::Abs($right[0])-le1-and[Math]::Abs($right[1])-le1);method='RGB patch RMSE over +-10px; not an anatomical landmark measurement'}
  unedited_body_comparison=@{sampled_visible_pixels=$body[0];changed_pixels=$body[1];changed_percent=$body[2];mean_rgba_absolute_error=$body[3];raw_pixel_identity_pass=($body[1]-eq0)}
  transparency=@{corner_alpha=$repair.GetPixel(0,0).A;outside_left_alpha=$repair.GetPixel(100,400).A;outside_right_alpha=$repair.GetPixel(900,400).A}
  quality_gates=@{raw_whole_image_replacement=$false;source_visible_pixels_must_be_restored=$true;clean_underlay_anatomy='user_review_pending';interchangeable_parts_verified=$false;production_app_changed=$false}
  notes=@('One repair-source image only, not a new completed avatar.','Do not use the entire generated frame as original replacement. Keep original face and costume pixels and use repair only behind hidden regions after approval.','Eye patches are only a registration estimate; reconstruction and seams still need validation.','Hair-under-ornament and independent eyes/brows remain separate unresolved tasks.')
 }
 [IO.File]::WriteAllText((Join-Path $out 'underlay-comparison.json'),($result|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'avatar-material-study/underlay-comparison.json'),($result|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 $result|ConvertTo-Json -Depth 6
}finally{$source.Dispose();$repair.Dispose()}
