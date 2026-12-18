param([switch]$FullBody)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$root=Split-Path -Parent $PSScriptRoot
$ids=@('cute_a','cute_b','anime_a','anime_b')
$states=if($FullBody){@('base','hold_perfume','enjoy_fragrance')}else{@('base','mouth_soft_smile','mouth_smile','eyes_closed')}
$cellHeight=if($FullBody){384}else{256}
$sheet=[Drawing.Bitmap]::new(256*$states.Count,$cellHeight*4)
$g=[Drawing.Graphics]::FromImage($sheet);$g.Clear([Drawing.Color]::FromArgb(242,236,226))
for($i=0;$i -lt 4;$i++){
 for($j=0;$j -lt $states.Count;$j++){
  $state=$states[$j]
  $relative=if($state -eq 'base' -or $FullBody){'assets/avatars/base/'+$ids[$i]+'_'+$state+'.png'}else{'qa-output/avatars/'+$ids[$i]+'_'+$state+'_composite.png'}
  $path=Join-Path $root $relative
  if(-not (Test-Path -LiteralPath $path)){continue}
  $b=[Drawing.Bitmap]::new($path)
  $rect=if($FullBody){[Drawing.Rectangle]::new(0,0,1024,1536)}elseif($i -lt 2){[Drawing.Rectangle]::new(340,330,350,240)}else{[Drawing.Rectangle]::new(420,180,195,135)}
  $g.DrawImage($b,[Drawing.Rectangle]::new($j*256,$i*$cellHeight,256,$cellHeight),$rect,[Drawing.GraphicsUnit]::Pixel)
  $b.Dispose()
 }
}
$name=if($FullBody){'pose_review.png'}else{'expression_review.png'}
$sheet.Save((Join-Path $root ('qa-output/avatars/'+$name)),[Drawing.Imaging.ImageFormat]::Png)
$g.Dispose();$sheet.Dispose()