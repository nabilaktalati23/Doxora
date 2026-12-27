<#
.SYNOPSIS
  Compares the access code in backend\.env with the one pasted from Render, by
  fingerprint only. Nothing secret is printed.

.DESCRIPTION
  Run it in your own PowerShell window:   .\tools\token_fingerprint.ps1
  It asks you to paste the value of ASSISTANT_ACCESS_TOKEN as shown in the Render
  dashboard (the typing is hidden). It then prints, for both values: the length, a
  short SHA-256 fingerprint, and whether the value has spaces or quotes around it,
  and says whether they are identical.
#>
$ErrorActionPreference = 'Stop'
$envFile = Join-Path $PSScriptRoot '..\backend\.env'
$local = $null
foreach ($line in Get-Content $envFile) {
    if ($line -match '^ASSISTANT_ACCESS_TOKEN=(.*)$') { $local = $Matches[1] }
}
if ($null -eq $local) { throw 'ASSISTANT_ACCESS_TOKEN is not in backend\.env.' }

if ($env:DOXORA_FP_CHECK) {
    $remote = $env:DOXORA_FP_CHECK   # for automated self-tests only
} else {
    $secure = Read-Host 'Paste the Render value of ASSISTANT_ACCESS_TOKEN (hidden)' -AsSecureString
    $remote = [Runtime.InteropServices.Marshal]::PtrToStringUni(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
}

function Describe([string]$name, [string]$v) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $fp = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($v))[0..5] | ForEach-Object { $_.ToString('x2') })
    $quoted = $v.Length -gt 0 -and ($v[0] -in '"', "'" -or $v[$v.Length - 1] -in '"', "'")
    '{0,-8} length {1,3} | sha256[:12] {2} | spaces around: {3} | quotes around: {4}' -f `
        $name, $v.Length, $fp, ($v -ne $v.Trim()), $quoted
}
Describe 'backend' $local
Describe 'Render' $remote
if ($local -ceq $remote) { 'IDENTICAL: Render holds the same value as backend\.env.' }
elseif ($local -ceq $remote.Trim().Trim('"').Trim("'")) { 'DIFFERENT only by spaces or quotes around the value: paste it again without them.' }
else { 'DIFFERENT: the value in Render is not the one in backend\.env.' }
