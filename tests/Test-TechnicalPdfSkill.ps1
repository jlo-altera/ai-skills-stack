$ErrorActionPreference = 'Stop'

function Assert-Match($Value, $Pattern, $Message) {
    if ($Value -cnotmatch $Pattern) { throw $Message }
}

function Invoke-Checked($Tool, $Arguments) {
    $result = & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Tool exited with code $LASTEXITCODE." }
    return ($result -join "`n")
}

$root = Split-Path -Parent $PSScriptRoot
$skill = Join-Path $root 'skills/technical-pdf-generation'
$entry = Join-Path $skill 'SKILL.md'
$source = Get-Content -Raw -Encoding UTF8 $entry
Assert-Match $source '\A---\r?\nname: technical-pdf-generation\r?\ndescription: [^\r\n]{1,1024}\r?\n---\r?\n' 'Expected a discoverable skill with compact name and description frontmatter.'
if (($source -split '\r?\n').Count -gt 500) { throw 'Keep SKILL.md under 500 lines.' }
Assert-Match $source 'technical PDFs' 'Skill description should signal technical PDF generation.'
$readme = Join-Path $root 'README.md'
Assert-Match (Get-Content -Raw -Encoding UTF8 $readme) '\]\(skills/technical-pdf-generation/SKILL\.md\)' 'README must index the skill.'
Assert-Match $source '\]\(references/visualization\.md\)' 'Link the optional visualization profile from SKILL.md.'
Assert-Match $source '\]\(references/production\.md\)' 'Link the production reference from SKILL.md.'
foreach ($file in @($readme, $entry) + @(Get-ChildItem (Join-Path $skill 'references') -Filter '*.md' | ForEach-Object FullName)) {
    $markdown = Get-Content -Raw -Encoding UTF8 $file
    foreach ($link in [regex]::Matches($markdown, '\]\(([^)]+)\)')) {
        $target = $link.Groups[1].Value
        if ($target -match '^(https?://|#)') { continue }
        $path = Join-Path (Split-Path -Parent $file) ($target -split '#', 2)[0]
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Broken relative link in ${file}: $target" }
    }
}
Write-Output 'Skill metadata, README discovery, and relative links passed.'

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('technical-pdf-smoke-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    $example = Join-Path $skill 'examples/batch-throughput.typ'
    $pdf = Join-Path $tmp 'batch-throughput.pdf'
    Invoke-Checked typst @('compile', '--pdf-standard', '1.7', $example, $pdf) | Out-Null
    if (-not (Test-Path -LiteralPath $pdf -PathType Leaf)) { throw 'Expected a generated PDF.' }

    $info = Invoke-Checked pdfinfo @($pdf)
    Assert-Match $info '(?m)^Pages:\s+1\s*$' 'Expected a one-page smoke PDF.'
    Assert-Match $info '(?m)^Page size:\s+612 x 792 pts\b' 'Expected US Letter dimensions.'
    Assert-Match $info '(?m)^Tagged:\s+yes\s*$' 'Expected tagged PDF output.'
    $text = (Invoke-Checked pdftotext @('-layout', $pdf, '-')) -replace '\s+', ' '
    Assert-Match $text "Finding a batch pipeline['\u2019]s bottleneck" 'Expected selectable title text.'
    Assert-Match $text '80 records/min' 'Expected the worked bottleneck result.'
    Assert-Match $text 'not an observed throughput' 'Expected the distinction between model and measurement.'
    $structure = Invoke-Checked pdfinfo @('-struct-text', $pdf)
    Assert-Match $structure 'Figure \["Records flow from input through validation' 'Expected a tagged figure with alternative text.'
    foreach ($mode in @('color', 'gray')) {
        $prefix = Join-Path $tmp ("page-" + $mode)
        $argsForRender = @('-r', '150', '-png', '-singlefile')
        if ($mode -eq 'gray') { $argsForRender += '-gray' }
        Invoke-Checked pdftoppm ($argsForRender + @($pdf, $prefix)) | Out-Null
        $preview = Get-Item -LiteralPath "${prefix}.png"
        if ($preview.Length -le 8) { throw "Missing or empty $mode preview." }
    }
    Write-Output 'Typst smoke PDF passed: one Letter page, expected text and figure alt text, color and grayscale rendering.'
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
