$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$folder=Join-Path $root 'assets/avatars/studies/cute-b-01'
$qa=Join-Path $root 'qa-output/material-study-01'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
public static class UnderlayComposite {
 static bool Polygon(int x,int y,int[,] p) {
  bool inside=false;int count=p.GetLength(0);
  for(int i=0,j=count-1;i<count;j=i++)if((p[i,1]>y)!=(p[j,1]>y)&&x<(double)(p[j,0]-p[i,0])*(y-p[i,1])/(p[j,1]-p[i,1])+p[i,0])inside=!inside;
  return inside;
 }
 static bool Ellipse(int x,int y,int cx,int cy,int rx,int ry){return Math.Pow((double)(x-cx)/rx,2)+Math.Pow((double)(y-cy)/ry,2)<=1;}
 static bool Skin(Color c){return c.A>100&&c.R>140&&c.R-c.B>5&&c.R-c.G>3;}
 public static double[] Build(Bitmap source,Bitmap repair,string folder) {
  int[,] face={{550,242},{604,290},{656,355},{704,417},{700,482},{652,522},{579,542},{453,542},{385,520},{339,478},{330,419},{375,376},{451,367},{495,319},{526,260}};
  int[,] collar={{486,535},{552,535},{570,557},{640,575},{674,610},{360,610},{398,578},{455,558},{486,549}};
  long restored=0,filled=0,faceCount=0,bodyCount=0;
  using(Bitmap result=new Bitmap(1024,1536,PixelFormat.Format32bppArgb))
  using(Bitmap keepMask=new Bitmap(1024,1536,PixelFormat.Format32bppArgb))
  using(Bitmap fillMask=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)) {
   for(int y=0;y<1536;y++)for(int x=0;x<1024;x++) {
    Color p=source.GetPixel(x,y),q=repair.GetPixel(x,y);
    bool hairColor=p.R>110&&p.B-p.R>8&&p.B-p.G>3;
    bool body=y>=610||(Polygon(x,y,collar)&&!hairColor);
    bool eye=Ellipse(x,y,435,416,43,30)||Ellipse(x,y,599,414,43,30);
    int diff=Math.Abs(p.R-q.R)+Math.Abs(p.G-q.G)+Math.Abs(p.B-q.B);
    // Preserve features, not the hair's cast-shadow boundary on the forehead/ears.
    double radial=Math.Sqrt(Math.Pow((x-516)/116.0,2)+Math.Pow((y-463)/74.0,2));
    double weight=Polygon(x,y,face)&&Skin(p)&&y>=409?Math.Max(0,Math.Min(1,(1-radial)/.22)):0;
    bool brow=(x>=390&&x<=478&&y>=320&&y<=345||x>=546&&x<=648&&y>=313&&y<=343)&&!Skin(p)&&!Skin(q)&&q.A>100&&diff<75;
    bool eyeFeature=eye&&!(hairColor&&Skin(q))&&diff<100;
    bool keep=body||eyeFeature||brow||weight>=1;
    if(keep){result.SetPixel(x,y,p);keepMask.SetPixel(x,y,Color.White);if(p.A>0)restored++;if(body&&p.A>0)bodyCount++;if((eyeFeature||brow||weight>=1)&&p.A>0)faceCount++;}
    else {
     Color c=q;
     if(weight>0)c=Color.FromArgb((int)Math.Round(q.A*(1-weight)+p.A*weight),(int)Math.Round(q.R*(1-weight)+p.R*weight),(int)Math.Round(q.G*(1-weight)+p.G*weight),(int)Math.Round(q.B*(1-weight)+p.B*weight));
     result.SetPixel(x,y,c);if(c.A>0){filled++;fillMask.SetPixel(x,y,Color.FromArgb((int)Math.Round(255*(1-weight)),255,255,255));}
    }
   }
   result.Save(System.IO.Path.Combine(folder,"cute_b_01_underlay_composite_trial.png"),ImageFormat.Png);
   keepMask.Save(System.IO.Path.Combine(folder,"mask_underlay_original_preserve.png"),ImageFormat.Png);
   fillMask.Save(System.IO.Path.Combine(folder,"mask_underlay_repair_fill.png"),ImageFormat.Png);
   using(Bitmap saved=new Bitmap(System.IO.Path.Combine(folder,"cute_b_01_underlay_composite_trial.png"))) {
    long changed=0,bodyChanged=0,eyeChanged=0;int max=0;
    for(int y=0;y<1536;y++)for(int x=0;x<1024;x++) {
     Color p=source.GetPixel(x,y),r=saved.GetPixel(x,y);if(p.A==0)continue;
     bool protectedPixel=keepMask.GetPixel(x,y).A>0;if(!protectedPixel)continue;
     int d=Math.Max(Math.Max(Math.Abs(p.R-r.R),Math.Abs(p.G-r.G)),Math.Max(Math.Abs(p.B-r.B),Math.Abs(p.A-r.A)));
     if(d>0){changed++;if(y>=610)bodyChanged++;if(Ellipse(x,y,435,416,43,30)||Ellipse(x,y,599,414,43,30))eyeChanged++;}max=Math.Max(max,d);
    }
    using(Bitmap restoredHair=new Bitmap(1024,1536,PixelFormat.Format32bppArgb)) {
     long extraPixels=0,originalChanges=0;
     for(int y=0;y<1536;y++)for(int x=0;x<1024;x++) {
      Color p=source.GetPixel(x,y),r=saved.GetPixel(x,y);
      // Demonstration of the original style only; not an independently cut hair part.
      Color c=p.A>0?p:r;restoredHair.SetPixel(x,y,c);
      if(p.A==0&&c.A>0)extraPixels++;
      if(p.A>0&&p.ToArgb()!=c.ToArgb())originalChanges++;
     }
     restoredHair.Save(System.IO.Path.Combine(folder,"cute_b_01_original_style_restore_trial.png"),ImageFormat.Png);
     return new double[]{restored,filled,faceCount,bodyCount,changed,bodyChanged,eyeChanged,max,extraPixels,originalChanges};
    }
   }
  }
 }
}
'@
$originalPath=Join-Path $root 'assets/avatars/designs/kyara_01_cute_b_iceblue.png'
$repairPath=Join-Path $folder 'cute_b_01_clean_underlay_review.png'
$beforeOriginal=(Get-FileHash $originalPath).Hash
$beforeRepair=(Get-FileHash $repairPath).Hash
$original=[Drawing.Bitmap]::new($originalPath);$repair=[Drawing.Bitmap]::new($repairPath)
try{
 $metrics=[UnderlayComposite]::Build($original,$repair,$folder)
 $composite=[Drawing.Bitmap]::new((Join-Path $folder 'cute_b_01_underlay_composite_trial.png'))
 try{
  foreach($bg in @(@('cream',248,245,238),@('dark',35,43,49))){
   $board=[Drawing.Bitmap]::new(1536,690);$g=[Drawing.Graphics]::FromImage($board);$font=[Drawing.Font]::new('Arial',17)
   try{
    $g.Clear([Drawing.Color]::FromArgb($bg[1],$bg[2],$bg[3]));$g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $brush=if($bg[0]-eq'dark'){[Drawing.Brushes]::White}else{[Drawing.Brushes]::Black}
    $g.DrawString('01 ORIGINAL',$font,$brush,16,10);$g.DrawString('APPROVED REPAIR SOURCE',$font,$brush,528,10);$g.DrawString('LOCAL COMPOSITE TRIAL',$font,$brush,1040,10)
    $sources=@($original,$repair,$composite)
    for($k=0;$k-lt3;$k++){$g.DrawImage($sources[$k],[Drawing.Rectangle]::new($k*512,50,512,630),[Drawing.Rectangle]::new(260,140,520,640),[Drawing.GraphicsUnit]::Pixel)}
    $board.Save((Join-Path $qa ('underlay-composite-'+$bg[0]+'.png')),[Drawing.Imaging.ImageFormat]::Png)
   }finally{$font.Dispose();$g.Dispose();$board.Dispose()}
  }
 }finally{$composite.Dispose()}
 $record=[ordered]@{status='partial_composite_trial_visual_review_required';date='2026-12-14';source='assets/avatars/designs/kyara_01_cute_b_iceblue.png';approved_repair='assets/avatars/studies/cute-b-01/cute_b_01_clean_underlay_review.png';output='assets/avatars/studies/cute-b-01/cute_b_01_underlay_composite_trial.png';generation_count=0;metrics=@{original_visible_pixels_preserved=$metrics[0];repair_or_blended_pixels_used=$metrics[1];protected_face_pixels=$metrics[2];protected_body_pixels=$metrics[3];protected_pixel_changes=$metrics[4];body_changes_below_y610=$metrics[5];protected_eye_pixel_changes=$metrics[6];max_protected_rgba_error=$metrics[7];original_style_restore_extra_pixels=$metrics[8];original_style_restore_changed_visible_pixels=$metrics[9]};quality=@{protected_pixel_identity_pass=($metrics[4]-eq0);protected_eye_pixel_identity_pass=($metrics[6]-eq0);original_body_below_y610_identity_pass=($metrics[5]-eq0);all_face_skin_and_brow_boundaries_verified=$false;clean_hair_removal_pass='manual_review_required';free_hair_or_ornament_swap=$false;production_ready=$false};limitations=@('Face core and retained eye/brow pixels are original; removed cast-shadow boundaries use repair source and feathering. Not all face pixels are identical.','Hair/ornament and shoulder hair-boundary pixels are deliberately removed, not counted as protected pixels.','Eyes/brows remain baked into the underlay; not a clean neutral face.','Original style restore uses original visible pixels, not an independent interchangeable hair asset.','No head/body resizing or additional image generation. No application integration.')}
 if((Get-FileHash $originalPath).Hash-ne$beforeOriginal-or(Get-FileHash $repairPath).Hash-ne$beforeRepair){throw 'Input images changed'}
 if($metrics[4]-ne0){throw 'Original protected pixels were not preserved'}
 [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'avatar-material-study/underlay-composite.json'),($record|ConvertTo-Json -Depth 12),[Text.UTF8Encoding]::new($false))
 Write-Output ($record|ConvertTo-Json -Depth 8)
}finally{$original.Dispose();$repair.Dispose()}
