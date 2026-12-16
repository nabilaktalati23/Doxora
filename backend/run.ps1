param(
    [int]$Port = 8000,
    # Once, as administrator: lets the phone reach this computer on the Wi-Fi.
    [switch]$OpenFirewall
)

Set-Location $PSScriptRoot

if ($OpenFirewall) {
    New-NetFirewallRule -DisplayName "Doxora assistant ($Port)" -Direction Inbound `
        -Protocol TCP -LocalPort $Port -Action Allow -Profile Any | Out-Null
    Write-Host "Port $Port is open (Windows often calls a home Wi-Fi 'Public')."
}

if (-not (Test-Path ".env")) {
    Write-Warning "No .env file: copy .env.example to .env and set GEMINI_API_KEY."
}

& .\.venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port $Port
