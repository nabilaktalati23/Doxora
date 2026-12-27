<#
.SYNOPSIS
  Builds the Doxora Release APK for delivery, pointed at the hosted assistant service.

.DESCRIPTION
  The address of the service is given here and nowhere else:
    .\tools\build_release.ps1 -AssistantUrl https://doxora-assistant.onrender.com

  It refuses an address that is not HTTPS or that is a private one (192.168.x.x, 10.x.x.x,
  localhost...), so a delivered app can never point at a computer on a desk.

  The Gemini key is NEVER given to the build: it lives only on the server. The access
  code of the service is left out too, unless -BakeAccessToken is given: then it is read
  from backend\.env on this computer (never printed) and built into the app, so the
  person who gets the APK has nothing to type. Without the switch the code is typed once
  on the phone (assistant menu > Server address).

  After the build the compiled app is searched for a private address and for the Gemini
  key (and, without -BakeAccessToken, for the access code); the build fails if one is
  found. With the switch it also fails if the code did not get in.

  The result is delivery\Doxora-<version>.apk with its SHA-256.
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$AssistantUrl,
    [switch]$BakeAccessToken,
    [string]$OutDir = (Join-Path $PSScriptRoot '..\delivery')
)

$ErrorActionPreference = 'Stop'
$root = Resolve-Path (Join-Path $PSScriptRoot '..')
$mobile = Join-Path $root 'mobile'

# ---- the address -------------------------------------------------------------
$uri = $null
if (-not [Uri]::TryCreate($AssistantUrl.Trim(), [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -ne 'https') {
    throw "The address must be an absolute HTTPS address (https://...), not '$AssistantUrl'."
}
if ($uri.UserInfo) { throw 'The address must not contain a user name or a password.' }
$hostName = $uri.Host.ToLowerInvariant()
$private = ($hostName -eq 'localhost') -or $hostName.EndsWith('.local') -or
    ($hostName -match '^(10\.|127\.|192\.168\.|169\.254\.|172\.(1[6-9]|2[0-9]|3[01])\.)')
if ($private) { throw "'$hostName' is a private address: a delivered app cannot reach it from another network." }
$url = $uri.GetLeftPart([UriPartial]::Authority)

# ---- the access code (only when asked, read here and never printed) -----------
$envFile = Join-Path $root 'backend\.env'
$secrets = @{}
if (Test-Path $envFile) {
    foreach ($line in Get-Content $envFile) {
        if ($line -match '^(GEMINI_API_KEY|ASSISTANT_ACCESS_TOKEN)=(.{8,})$') {
            $secrets[$Matches[1]] = $Matches[2].Trim().Trim('"').Trim("'")
        }
    }
}
$defines = @("--dart-define=ASSISTANT_URL=$url")
if ($BakeAccessToken) {
    if (-not $secrets.ContainsKey('ASSISTANT_ACCESS_TOKEN')) { throw 'ASSISTANT_ACCESS_TOKEN is not in backend\.env.' }
    $defines += "--dart-define=ASSISTANT_TOKEN=$($secrets['ASSISTANT_ACCESS_TOKEN'])"
}

# ---- the build ---------------------------------------------------------------
Push-Location $mobile
try {
    flutter build apk --release --target-platform android-arm64 @defines
    if ($LASTEXITCODE -ne 0) { throw 'flutter build failed.' }
} finally {
    Pop-Location
}
$built = Join-Path $mobile 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $built)) { throw "No APK at $built" }

# ---- what is inside ----------------------------------------------------------
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($built)
try {
    $entry = $zip.GetEntry('lib/arm64-v8a/libapp.so')
    $stream = $entry.Open()
    $memory = New-Object IO.MemoryStream
    $stream.CopyTo($memory)
    $stream.Dispose()
    $text = [Text.Encoding]::GetEncoding('ISO-8859-1').GetString($memory.ToArray())
} finally {
    $zip.Dispose()
}
if (-not $text.Contains($url)) { throw "The built app does not contain the address $url." }
$ip = [regex]::Match($text, '(192\.168|10\.\d{1,3}|172\.(1[6-9]|2\d|3[01]))\.\d{1,3}\.\d{1,3}(:\d+)?')
if ($ip.Success) { throw "The built app contains a private address: $($ip.Value)" }
foreach ($name in $secrets.Keys) {
    $inside = $text.Contains($secrets[$name])
    if ($name -eq 'GEMINI_API_KEY' -and $inside) { throw 'The built app contains the Gemini key.' }
    if ($name -eq 'ASSISTANT_ACCESS_TOKEN') {
        if ($inside -and -not $BakeAccessToken) { throw 'The built app contains the access code.' }
        if (-not $inside -and $BakeAccessToken) { throw 'The access code did not get into the built app.' }
    }
}

# ---- the delivery ------------------------------------------------------------
$version = ((Select-String -Path (Join-Path $mobile 'pubspec.yaml') -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value -split '\+')[0]
New-Item -ItemType Directory -Force $OutDir | Out-Null
$target = Join-Path (Resolve-Path $OutDir) "Doxora-$version.apk"
Copy-Item $built $target -Force
$hash = (Get-FileHash $target -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash *Doxora-$version.apk" | Set-Content -Encoding ascii "$target.sha256"
Write-Host ''
Write-Host "APK:    $target"
Write-Host "Size:   $((Get-Item $target).Length) bytes"
Write-Host "SHA256: $hash"
$codeNote = if ($BakeAccessToken) { 'access code built in' } else { 'no access code inside' }
Write-Host "Server: $url (no private address, no Gemini key; $codeNote)"
