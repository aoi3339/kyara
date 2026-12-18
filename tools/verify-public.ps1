$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$issues = [System.Collections.Generic.List[string]]::new()
$pages = @(Get-ChildItem -LiteralPath $repoRoot -Filter '*.html' -Recurse -File | Where-Object {
    $_.FullName -notmatch '[\\/](reference|qa-output|\.git)[\\/]'
})
$pageIds = @{}
foreach ($page in $pages) {
    $html = Get-Content -Raw -Encoding UTF8 -LiteralPath $page.FullName
    $ids = @([regex]::Matches($html, '\bid\s*=\s*["'']([^"'']+)["'']') | ForEach-Object { $_.Groups[1].Value })
    $pageIds[$page.FullName] = $ids
    if (@($ids | Select-Object -Unique).Count -ne $ids.Count) { $issues.Add("Duplicate ID: $($page.Name)") }
    foreach ($required in @('lang="ja"', 'name="viewport"', '<title>', '<main', '<h1')) {
        if (-not $html.Contains($required)) { $issues.Add("Missing $required in $($page.FullName)") }
    }
}
$linkCount = 0
foreach ($page in $pages) {
    $html = Get-Content -Raw -Encoding UTF8 -LiteralPath $page.FullName
    foreach ($match in [regex]::Matches($html, '\b(?:href|src)\s*=\s*["'']([^"'']*)["'']')) {
        $link = $match.Groups[1].Value
        if ($link -match '^(?:[a-z][a-z0-9+.-]*:|//)') { continue }
        $linkCount++
        $parts = $link -split '#', 2
        $relativePath = [uri]::UnescapeDataString(($parts[0] -split '\?', 2)[0])
        if ($relativePath.StartsWith('/')) { $issues.Add("Absolute path: $link") }
        $target = if ($relativePath) { [IO.Path]::GetFullPath((Join-Path $page.DirectoryName $relativePath)) } else { $page.FullName }
        if (Test-Path -LiteralPath $target -PathType Container) { $target = Join-Path $target 'index.html' }
        if (-not $target.StartsWith($repoRoot + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) -or -not (Test-Path -LiteralPath $target)) {
            $issues.Add("Broken path: $($page.Name) -> $link")
            continue
        }
        if ($target -match '[\\/]reference[\\/]') { $issues.Add("Private reference linked: $link") }
        if ($parts.Count -eq 2 -and $parts[1] -and $pageIds.ContainsKey($target)) {
            $isRoute = $target -eq (Join-Path $repoRoot 'app/index.html') -and $parts[1] -in @('home','make','room','diagnosis','workshop','booking','main')
            if (-not $isRoute -and $parts[1] -notin $pageIds[$target]) { $issues.Add("Broken fragment: $link") }
        }
    }
    if ($html -match '<(?:script|img)\b[^>]*\bsrc\s*=\s*["'']https?://') { $issues.Add("External runtime resource: $($page.Name)") }
}
$app = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $repoRoot 'app/index.html')
if ([regex]::Matches($app, '実在企業の公式サービスとは関係ありません').Count -lt 2) { $issues.Add('Missing app disclaimers') }
if ($app -match 'type="(?:email|tel|text)"|<textarea') { $issues.Add('Unexpected personal input') }
$js = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $repoRoot 'app/app.js')
if ($js -match '\b(fetch|XMLHttpRequest|WebSocket|sendBeacon)\b') { $issues.Add('Unexpected application network API') }
git -C $repoRoot check-ignore --quiet -- reference/
if ($LASTEXITCODE -ne 0) { $issues.Add('reference/ is not ignored') }
$trackedReference = git -C $repoRoot ls-files -- reference
if ($trackedReference) { $issues.Add('reference/ is tracked') }
Write-Output "HTML pages: $($pages.Count); local links checked: $linkCount"
if ($issues.Count) { $issues | Write-Output; exit 1 }
Write-Output 'PASS'
