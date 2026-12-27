<#
.SYNOPSIS
  Rebuilds mobile/third_party/pdfium_dart from the upstream package and the
  patch, and checks that the copy in the repository is exactly that.

.DESCRIPTION
  1. Downloads pdfium_dart $Version from pub.dev and stops unless the archive's
     SHA-256 is the pinned one.
  2. Extracts it and applies mobile/third_party/pdfium_dart.patch with `git apply`.
  3. Compares the result with mobile/third_party/pdfium_dart, file by file
     (line endings ignored). Exit code 0 means they are the same.
  With -Write the copy in the repository is replaced by the result instead.
  The global Pub cache is never touched.

  Run it from anywhere:  powershell -NoProfile -File tools/vendor-pdfium-dart.ps1
#>
param([switch]$Write)

$ErrorActionPreference = 'Stop'
$Version = '0.4.4'
$ArchiveSha256 = 'b8cfc581c0267075f7052d803a46bbc05c7b3ced8537f432060366edd61679aa'
$Url = "https://pub.dev/api/archives/pdfium_dart-$Version.tar.gz"

$Repo = Split-Path -Parent $PSScriptRoot
$Vendored = Join-Path $Repo 'mobile/third_party/pdfium_dart'
$Patch = Join-Path $Repo 'mobile/third_party/pdfium_dart.patch'

$Work = Join-Path ([IO.Path]::GetTempPath()) ("pdfium_dart_" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Work | Out-Null
try {
    $archive = Join-Path $Work "pdfium_dart-$Version.tar.gz"
    Invoke-WebRequest -Uri $Url -OutFile $archive -UseBasicParsing
    $actual = (Get-FileHash -Algorithm SHA256 -Path $archive).Hash.ToLowerInvariant()
    if ($actual -ne $ArchiveSha256) {
        throw "SHA-256 of the upstream archive is $actual, expected $ArchiveSha256. Nothing was changed."
    }
    Write-Host "upstream archive verified: $actual"

    $built = Join-Path $Work 'pkg'
    New-Item -ItemType Directory -Path $built | Out-Null
    # Windows' own tar: a GNU tar from Git would read "C:" as a remote host.
    $tar = Join-Path $env:SystemRoot 'System32/tar.exe'
    if (-not (Test-Path $tar)) { $tar = 'tar' }
    & $tar -xzf $archive -C $built
    if ($LASTEXITCODE -ne 0) { throw 'tar could not extract the archive' }

    Push-Location $built
    try {
        git apply --whitespace=nowarn $Patch
        if ($LASTEXITCODE -ne 0) { throw 'the patch does not apply to the upstream package' }
    } finally { Pop-Location }
    Write-Host 'patch applied'

    if ($Write) {
        if (Test-Path $Vendored) { Remove-Item -Recurse -Force $Vendored }
        Copy-Item -Recurse $built $Vendored
        Write-Host "written: $Vendored"
        exit 0
    }

    function Get-Map($root) {
        $map = @{}
        Get-ChildItem -Recurse -File $root | ForEach-Object {
            $rel = $_.FullName.Substring($root.Length).TrimStart('\', '/').Replace('\', '/')
            $text = [IO.File]::ReadAllText($_.FullName).Replace("`r`n", "`n")
            $bytes = [Text.Encoding]::UTF8.GetBytes($text)
            $sha = [Security.Cryptography.SHA256]::Create()
            $map[$rel] = [BitConverter]::ToString($sha.ComputeHash($bytes))
        }
        $map
    }
    $expected = Get-Map $built
    $found = Get-Map $Vendored
    $differences = @()
    foreach ($k in $expected.Keys) {
        if (-not $found.ContainsKey($k)) { $differences += "missing in the repository: $k" }
        elseif ($found[$k] -ne $expected[$k]) { $differences += "different: $k" }
    }
    foreach ($k in $found.Keys) {
        if (-not $expected.ContainsKey($k)) { $differences += "not in upstream plus patch: $k" }
    }
    if ($differences.Count -gt 0) {
        $differences | ForEach-Object { Write-Host $_ }
        throw 'mobile/third_party/pdfium_dart is not upstream plus the patch'
    }
    Write-Host "mobile/third_party/pdfium_dart is exactly pdfium_dart $Version plus the patch ($($expected.Count) files)."
} finally {
    Remove-Item -Recurse -Force $Work -ErrorAction SilentlyContinue
}
