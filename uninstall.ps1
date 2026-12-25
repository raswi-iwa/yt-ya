# yt-ya Windows PowerShell uninstaller
$ErrorActionPreference = "Stop"
$InstallDir = Join-Path $env:LOCALAPPDATA "yt-ya"
$Target = Join-Path $InstallDir "yt-ya.ps1"
$SourceLine = '. "$env:LOCALAPPDATA\yt-ya\yt-ya.ps1"'

if (Test-Path $Target) {
    Remove-Item -LiteralPath $Target -Force
}
if (Test-Path $PROFILE) {
    $content = Get-Content -LiteralPath $PROFILE
    $content = $content | Where-Object { $_ -ne $SourceLine -and $_ -ne "# yt-ya helpers" }
    Set-Content -LiteralPath $PROFILE -Value $content
}
Write-Host "Removed yt-ya PowerShell integration. Restart PowerShell to finish."
