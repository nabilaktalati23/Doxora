<#
  Reads the prepared pictures (prep.py) the way the app does: the page with the final
  settings, its foot strip, and, for the Arabic pages, the reading with the Latin letters
  forbidden. Spike only.
    .\run_prepped.ps1 -Set real/photo_prep
  <Set> is a folder of ..\_work; results go to <folder>_ocr, _strips_ocr, _bl_ocr.
#>
param([Parameter(Mandatory = $true)][string]$Set)
$ErrorActionPreference = 'Stop'
$work = (Resolve-Path (Join-Path $PSScriptRoot '..\_work')).Path
$base = Join-Path $work ($Set -replace '/', '\')
$latin = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz'
& (Join-Path $PSScriptRoot 'layout_run.ps1') -Pictures $base -Out "${base}_ocr" --dpi 200 -c textord_noise_rejrows=0
& (Join-Path $PSScriptRoot 'layout_run.ps1') -Pictures "${base}_strips" -Out "${base}_strips_ocr" --dpi 200 --psm 6
if (Test-Path "${base}_ar") {
    & (Join-Path $PSScriptRoot 'layout_run.ps1') -Pictures "${base}_ar" -Out "${base}_bl_ocr" --dpi 200 -c textord_noise_rejrows=0 -c "tessedit_char_blacklist=$latin"
}
