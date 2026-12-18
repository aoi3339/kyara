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
if (@(Get-ChildItem -LiteralPath $folder -Recurse -Filter '*.png' -File).Count -ne $records.Count) { throw 'Image count changed' }
$studyManifest = Get-Content -LiteralPath (Join-Path $folder 'studies/cute_b_01_manifest.json') -Raw | ConvertFrom-Json
foreach ($entry in $studyManifest.files) {
    if ((Get-FileHash -LiteralPath (Join-Path $folder ('studies/'+$entry.name))).Hash -ne $entry.sha256) { throw "Study manifest mismatch: $($entry.name)" }
}
Write-Output "PASS: 4 flat folders; all $($records.Count) PNG files retained byte-for-byte; study manifest resolves."
