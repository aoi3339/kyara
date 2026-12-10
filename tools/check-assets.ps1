# Verify the asset organization against SHA256 values captured before moving.
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$records = @'
"Source","Destination","SHA256"
"assets/avatars/masters/cute_male_01_氷青髪の蒼玉貴公子.png.png","assets/references/cute_male_01.png","4B94C9E773E799A6D41B9FD105D07A894896F4D7D68C4BB167590C5FB7A7A42E"
"assets/avatars/masters/cute_male_02_氷青髪の花飾り姫.png","assets/references/cute_female_02.png","3A46F290E5F1B645C216D7A6B5B5DA03633A2F868C8695FB7C9075AF3C888BDA"
"assets/avatars/masters/cute_neutral_03_氷青髪の月影の使者.png.png","assets/references/cute_neutral_03.png","79D3178D9BF1B16F74A82227AB7B327BAA5981CFABB6BD2ACCCB98D01730FA00"
"assets/avatars/masters/キュートとアニメのキャラクタータイプ比較.png","assets/references/parts/avatar_base_selection_4types.png","181123F09E8C00373577D634F08641D13BD0FAA9015F6585D274001804597C32"
"assets/avatars/masters/目の形バリエーションデザインシート.png","assets/references/parts/avatar_eyes_selection_3types.png","A4CE1121296081E274530230923BD345FD696738EB12986E57BC78A80B67AD44"
"assets/avatars/masters/優雅な目元選びのアトリエ.png","assets/references/ui_eyes_anime_a.png","7C1EE191F3FF4F0018BF808E6990DBEDEE89C0383BD4300604EE70ABAB4CF3BA"
"assets/avatars/masters/INIMUの目元カスタマイズ画面.png","assets/references/ui_eyes_cute_b.png","3A51995E1821533B206226865ABC801D8CDB731779069650A4AB50E39B44D853"
"assets/avatars/masters/没案/キュートとアニメのキャラクター選択画面.png","assets/archive/avatar_selection_screen_cute_anime.png","9BD59936C81A1C01E3601AE47B16A0A6A4DE0B5B9F64B803888B9AE64C5FE0CF"
"assets/avatars/masters/没案/キュート＆アニメ キャラクター選択ガイド.png","assets/archive/avatar_selection_guide_cute_anime.png","19F2335E48007805ECE1B3265B98BAE04A95E6D4D97B4BCA100BD93B2BDE9B82"
"assets/avatars/eyebrows/優しい表情の三種の眉トリプティク.png","assets/references/parts/avatar_eyebrows_anime_a.png","A8F9160E594BD303E7C3F0103583B0285893577F24ECE42B3E3DF62BAE71B088"
"assets/avatars/eyebrows/三種の眉を比べる優雅なアニメ肖像.png","assets/archive/avatar_eyebrows_anime_b.png","4F021BA63F5B7EFFDAB0D08C11FB18E1912B833DE6A08557969A5E71CBBE715B"
"","assets/references/parts/avatar_eyebrows_anime_b.png","F71E6FFDAC899F141C5184D6D01EBF67770766E6926D1415F4E0DE8830ADA67D"
'@ | ConvertFrom-Csv
foreach ($record in $records) {
    $destination = Join-Path $repoRoot $record.Destination
    if ($record.Source -and (Test-Path -LiteralPath (Join-Path $repoRoot $record.Source))) { throw "Old source still exists: $($record.Source)" }
    if (-not (Test-Path -LiteralPath $destination -PathType Leaf)) { throw "Missing: $destination" }
    if ((Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash -ne $record.SHA256) { throw "Changed image bytes: $destination" }
    $bytes = [IO.File]::ReadAllBytes($destination)
    if ([BitConverter]::ToString($bytes[0..7]) -ne '89-50-4E-47-0D-0A-1A-0A') { throw "Not PNG: $destination" }
}
$folders = @('references', 'references/parts', 'archive')
foreach ($folder in $folders) {
    if (-not (Test-Path -LiteralPath (Join-Path $repoRoot ('assets/' + $folder)) -PathType Container)) { throw "Missing directory: $folder" }
}
$images = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot 'assets') -Recurse -File | Where-Object { $_.Extension -match '^\.(png|jpe?g|gif|webp|svg|avif|bmp|ico)$' })
foreach ($image in $images) {
    if ($image.BaseName -cnotmatch '^[a-zA-Z0-9_]+$') { throw "Invalid image filename: $($image.Name)" }
}
Write-Output "PASS: $($records.Count) stored PNGs retain their original SHA256 and PNG signatures; 3 required directories exist; $($images.Count) image filenames are valid."