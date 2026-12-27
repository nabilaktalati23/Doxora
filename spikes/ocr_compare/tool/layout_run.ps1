<#
.SYNOPSIS
  Runs Tesseract 5 on a folder of pictures inside the measuring container
  (image `doxora-tess-bench`, Debian's tesseract-ocr) and writes .txt and .hocr.

.EXAMPLE
  .\layout_run.ps1 -Pictures ..\_work\structured\png -Out ..\_work\structured\ocr_base --psm 3
#>
param(
    [Parameter(Mandatory = $true)][string]$Pictures,
    [Parameter(Mandatory = $true)][string]$Out,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$Extra
)
$ErrorActionPreference = 'Stop'
$pic = (Resolve-Path $Pictures).Path
New-Item -ItemType Directory -Force $Out | Out-Null
$outPath = (Resolve-Path $Out).Path
$tessdata = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\mobile\android\app\src\main\assets\tessdata')).Path
docker run --rm `
    -v "${pic}:/in:ro" -v "${outPath}:/out" -v "${tessdata}:/tessdata:ro" `
    -v "${PSScriptRoot}:/tool:ro" -e FORCE_LANGS=$env:FORCE_LANGS `
    doxora-tess-bench sh /tool/layout_run.sh /in /out @Extra
