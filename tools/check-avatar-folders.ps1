$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$folder = Join-Path $root 'assets/avatars'
$records = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'avatar-image-inventory.json') -Raw | ConvertFrom-Json
$expected = @('base','designs','parts','studies')
$actual = @(Get-ChildItem -LiteralPath $folder -Directory | ForEach-Object Name | Sort-Object)
if (Compare-Object $expected $actual) { throw 'Unexpected avatar folders' }
foreach ($child in Get-ChildItem -LiteralPath $folder -Directory) {
    if (Get-ChildItem -LiteralPath $child.FullName -Directory) { throw "Nested folder: $($child.Name)" }
}
foreach ($record in $records) {
    $path = Join-Path $root $record.destination
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $record.sha256) { throw "Image changed: $($record.destination)" }
    if ($record.source -ne $record.destination -and (Test-Path -LiteralPath (Join-Path $root $record.source))) { throw "Old file remains: $($record.source)" }
}
$additional = Get-Content -LiteralPath (Join-Path $folder 'parts/blue-manifest.json') -Raw | ConvertFrom-Json
foreach ($entry in $additional.files) {
    if ((Get-FileHash -LiteralPath (Join-Path $folder ('parts/'+$entry.file))).Hash -ne $entry.sha256) { throw "Blue part changed: $($entry.file)" }
}
$eyeProduction = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'almond-eye-production.json') -Raw | ConvertFrom-Json
if ((Get-FileHash -LiteralPath (Join-Path $root $eyeProduction.source)).Hash -ne $eyeProduction.source_sha256) { throw 'Eye repaint source changed' }
$hairStudy = Join-Path $folder 'studies/cute_b_01_medium_unbraided_approved.png'
if (-not (Test-Path -LiteralPath $hairStudy)) { throw 'Approved unbraided hair study is missing' }
if ((Get-FileHash -LiteralPath $hairStudy).Hash -ne 'A793AF4861302FFB0E884E5686CCFA4AC65136123F9672594AB6D8A47AFB64F7') { throw 'Approved hair study changed' }
$shortStudy = Join-Path $folder 'studies/cute_b_short_unbraided_approved.png'
if ((Get-FileHash -LiteralPath $shortStudy).Hash -ne '2B69F10DBFD4ED9CEC04C3958D1188A64CFD73878FA2009FCD95BA385115CB64') { throw 'Approved short hair study changed' }
$blackStudy = Join-Path $folder 'studies/cute_b_short_blueblack_color_approved.png'
if ((Get-FileHash -LiteralPath $blackStudy).Hash -ne '0018349C1AC2AFF775325F268FFADCF94476B9FD981E11A60398778654997EB2') { throw 'Approved blue-black hair sample changed' }
if (@(Get-ChildItem -LiteralPath $folder -Recurse -Filter '*.png' -File).Count -ne ($records.Count+$additional.files.Count+4)) { throw 'Unexpected image count' }
$studyManifest = Get-Content -LiteralPath (Join-Path $folder 'studies/cute_b_01_manifest.json') -Raw | ConvertFrom-Json
foreach ($entry in $studyManifest.files) {
    if ((Get-FileHash -LiteralPath (Join-Path $folder ('studies/'+$entry.name))).Hash -ne $entry.sha256) { throw "Study manifest mismatch: $($entry.name)" }
}
Write-Output "PASS: 4 flat folders; original $($records.Count) PNG files retained byte-for-byte; $($additional.files.Count) new blue parts verified; study manifest resolves."
