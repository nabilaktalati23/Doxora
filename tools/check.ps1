<#
.SYNOPSIS
    Runs the standard Doxora verification for mobile/ and backend/ (roadmap section 9.3).

.DESCRIPTION
    Mobile:  flutter pub get, dart format check, flutter analyze, flutter test, flutter build apk --debug.
    Backend: ruff format --check, ruff check, pytest.

    The backend is checked only as far as it exists. With no Python code, no installed ruff or pytest, or no tests,
    a step is reported as SKIP with its reason. Nothing is installed, created or invented. SKIP is not PASS.
    -Strict turns every SKIP that was not requested into a failure, for release checks.

    The script does not rewrite source files. flutter pub get may refresh .dart_tool and generated plugin files,
    as in the standard verification. The exit code is 0 when no step failed and 1 otherwise.

.PARAMETER Mobile
    Check only mobile/. Without -Mobile and -Backend, both are checked.

.PARAMETER Backend
    Check only backend/.

.PARAMETER SkipBuild
    Skip flutter build apk --debug. A clean build takes about 15 minutes; later builds are faster.

.PARAMETER Strict
    Fail on any SKIP that was not requested with -SkipBuild.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File tools\check.ps1 -SkipBuild
#>
[CmdletBinding()]
param(
    [switch]$Mobile,
    [switch]$Backend,
    [switch]$SkipBuild,
    [switch]$Strict
)

Set-StrictMode -Version 2.0

$root = Split-Path -Parent $PSScriptRoot
$mobileDir = Join-Path $root 'mobile'
$backendDir = Join-Path $root 'backend'
$runMobile = $Mobile -or -not $Backend
$runBackend = $Backend -or -not $Mobile

$results = New-Object System.Collections.ArrayList
$script:lastStepOk = $false

function Add-Result {
    param([string]$Name, [string]$Status, [string]$Detail, [double]$Seconds, [bool]$Requested = $false)
    [void]$results.Add([pscustomobject]@{
            Name      = $Name
            Status    = $Status
            Detail    = $Detail
            Seconds   = $Seconds
            Requested = $Requested
        })
}

function Add-Skip {
    param([string]$Name, [string]$Reason, [bool]$Requested = $false)
    Write-Host ''
    Write-Host ('--- {0} ---' -f $Name)
    Write-Host ('SKIP: {0}' -f $Reason)
    Add-Result -Name $Name -Status 'SKIP' -Detail $Reason -Seconds 0 -Requested $Requested
}

function Invoke-Step {
    param([string]$Name, [string]$WorkDir, [scriptblock]$Command)
    Write-Host ''
    Write-Host ('--- {0} ---' -f $Name)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $code = 1
    Push-Location $WorkDir
    try {
        $global:LASTEXITCODE = 0
        & $Command | Out-Host
        $code = $LASTEXITCODE
    }
    catch {
        Write-Host $_.Exception.Message
        $code = 1
    }
    finally {
        Pop-Location
    }
    $sw.Stop()
    $script:lastStepOk = ($code -eq 0)
    $status = 'PASS'
    if ($code -ne 0) { $status = 'FAIL' }
    Add-Result -Name $Name -Status $status -Detail ('exit {0}' -f $code) -Seconds $sw.Elapsed.TotalSeconds
}

function Test-PythonModule {
    param([string]$Python, [string]$Module)
    $global:LASTEXITCODE = 0
    & $Python -c ("import importlib.util, sys; sys.exit(0 if importlib.util.find_spec('{0}') else 1)" -f $Module)
    return ($LASTEXITCODE -eq 0)
}

$total = [Diagnostics.Stopwatch]::StartNew()
Write-Host ('Doxora check, repository: {0}' -f $root)

if ($runMobile) {
    Write-Host ''
    Write-Host '=== mobile ==='
    $mobileSteps = @(
        'mobile: dart format (check only)',
        'mobile: flutter analyze',
        'mobile: flutter test'
    )
    if (-not (Test-Path (Join-Path $mobileDir 'pubspec.yaml'))) {
        Add-Result -Name 'mobile: pubspec.yaml' -Status 'FAIL' -Detail 'mobile/pubspec.yaml not found' -Seconds 0
    }
    elseif (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        Add-Result -Name 'mobile: flutter on PATH' -Status 'FAIL' -Detail 'flutter was not found on PATH' -Seconds 0
    }
    else {
        Invoke-Step 'mobile: flutter pub get' $mobileDir { flutter pub get }
        $pubGetOk = $script:lastStepOk
        if ($pubGetOk) {
            Invoke-Step 'mobile: dart format (check only)' $mobileDir { dart format --output=none --set-exit-if-changed lib test tool }  # not third_party/: other people's code, kept as it is
            Invoke-Step 'mobile: flutter analyze' $mobileDir { flutter analyze }
            Invoke-Step 'mobile: flutter test' $mobileDir { flutter test }
        }
        else {
            foreach ($step in $mobileSteps) { Add-Skip $step 'flutter pub get failed' }
        }
        if ($SkipBuild) {
            Add-Skip 'mobile: flutter build apk --debug' 'not run, -SkipBuild was given' $true
        }
        elseif ($pubGetOk) {
            Invoke-Step 'mobile: flutter build apk --debug' $mobileDir { flutter build apk --debug }
        }
        else {
            Add-Skip 'mobile: flutter build apk --debug' 'flutter pub get failed'
        }
    }
}

if ($runBackend) {
    Write-Host ''
    Write-Host '=== backend ==='
    $sourceFiles = @()
    foreach ($dir in 'app', 'tests') {
        $path = Join-Path $backendDir $dir
        if (Test-Path $path) {
            $sourceFiles += @(Get-ChildItem -Path $path -Recurse -Filter '*.py' -File |
                    Where-Object { $_.FullName -notmatch '[\\/](__pycache__|\.ruff_cache|\.pytest_cache)[\\/]' })
        }
    }
    if (Test-Path $backendDir) {
        $sourceFiles += @(Get-ChildItem -Path $backendDir -Filter '*.py' -File)
    }
    $codeFiles = @($sourceFiles | Where-Object { $_.Length -gt 0 })
    $testFiles = @($codeFiles | Where-Object { $_.Name -like 'test_*.py' -or $_.Name -like '*_test.py' })

    $python = $null
    $venvPython = Join-Path $backendDir '.venv\Scripts\python.exe'
    if (Test-Path $venvPython) { $python = $venvPython }
    else {
        foreach ($candidate in 'python', 'py') {
            $found = Get-Command $candidate -ErrorAction SilentlyContinue
            if ($found) { $python = $found.Source; break }
        }
    }

    $noCode = ('no Python code yet ({0} .py files, all empty)' -f $sourceFiles.Count)
    if ($codeFiles.Count -eq 0) {
        Add-Skip 'backend: ruff format --check' $noCode
        Add-Skip 'backend: ruff check' $noCode
        Add-Skip 'backend: pytest' $noCode
    }
    elseif (-not $python) {
        Add-Result -Name 'backend: Python interpreter' -Status 'FAIL' -Detail 'backend has code but no Python was found' -Seconds 0
    }
    else {
        if (Test-PythonModule $python 'ruff') {
            Invoke-Step 'backend: ruff format --check' $backendDir { & $python -m ruff format --check . }
            Invoke-Step 'backend: ruff check' $backendDir { & $python -m ruff check . }
        }
        else {
            Add-Skip 'backend: ruff format --check' 'ruff is not installed in the backend environment'
            Add-Skip 'backend: ruff check' 'ruff is not installed in the backend environment'
        }
        if ($testFiles.Count -eq 0) {
            Add-Skip 'backend: pytest' 'no tests yet'
        }
        elseif (Test-PythonModule $python 'pytest') {
            Invoke-Step 'backend: pytest' $backendDir { & $python -m pytest }
        }
        else {
            Add-Skip 'backend: pytest' 'pytest is not installed in the backend environment'
        }
    }
}

$total.Stop()
$failed = @($results | Where-Object { $_.Status -eq 'FAIL' })
$skipped = @($results | Where-Object { $_.Status -eq 'SKIP' })
$strictFailures = @()
if ($Strict) { $strictFailures = @($skipped | Where-Object { -not $_.Requested }) }

Write-Host ''
Write-Host '=== summary ==='
foreach ($r in $results) {
    $color = 'Green'
    if ($r.Status -eq 'FAIL') { $color = 'Red' }
    elseif ($r.Status -eq 'SKIP') { $color = 'Yellow' }
    Write-Host ('{0,-5} {1,-40} {2,7:N1} s  {3}' -f $r.Status, $r.Name, $r.Seconds, $r.Detail) -ForegroundColor $color
}
Write-Host ''
Write-Host ('{0} passed, {1} failed, {2} skipped, {3:N1} s total. SKIP is not PASS.' -f @($results | Where-Object { $_.Status -eq 'PASS' }).Count, $failed.Count, $skipped.Count, $total.Elapsed.TotalSeconds)

if ($failed.Count -gt 0) {
    Write-Host 'RESULT: FAIL' -ForegroundColor Red
    exit 1
}
if ($strictFailures.Count -gt 0) {
    Write-Host ('RESULT: FAIL (-Strict: {0} skipped step(s) that were not requested)' -f $strictFailures.Count) -ForegroundColor Red
    exit 1
}
Write-Host 'RESULT: OK' -ForegroundColor Green
exit 0
