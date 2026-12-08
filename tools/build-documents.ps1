$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$source = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'document-content.json') | ConvertFrom-Json
$template = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'document-layout.template')
function Convert-Html([string]$contentValue) {
    return $contentValue.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}
foreach ($document in $source.documents) {
    $sections = @()
    $toc = @()
    $sectionIndex = 0
    foreach ($section in $document.sections) {
        $sectionIndex++
        $sectionNumber = if ($section.number) { $section.number } else { '{0:D2}' -f $sectionIndex }
        $titleText = Convert-Html $section.title
        $sections += '<section class="section" id="' + $section.id + '"><header><span class="number">' + $sectionNumber + '</span><h2>' + $titleText + '</h2></header>' + $section.html + '</section>'
        $toc += '<a href="#' + $section.id + '">' + $titleText + '</a>'
    }
    $prefix = if ($document.folder) { '../' } else { './' }
    $values = @{
        title = (Convert-Html $document.title)
        lead = (Convert-Html $document.lead)
        number = $document.number
        prefix = $prefix
        toc = ($toc -join '')
        sections = ($sections -join [char]10)
    }
    $html = $template
    foreach ($key in $values.Keys) { $html = $html.Replace(('{{' + $key + '}}'), [string]$values[$key]) }
    $outputFolder = if ($document.folder) { Join-Path $repoRoot $document.folder } else { $repoRoot }
    [IO.Directory]::CreateDirectory($outputFolder) | Out-Null
    [IO.File]::WriteAllText((Join-Path $outputFolder 'index.html'), $html, [Text.UTF8Encoding]::new($false))
}
Write-Output ('Rebuilt ' + $source.documents.Count + ' HTML files; Figma backup and app unchanged.')
