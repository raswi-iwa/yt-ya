# yt-ya v2.2.0 Windows PowerShell installer
$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$InstallDir = Join-Path $env:LOCALAPPDATA "yt-ya"
$Target = Join-Path $InstallDir "yt-ya.ps1"
$ProfilePath = $PROFILE

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
if (Test-Path $Target) {
    $backup = "$Target.bak.$(Get-Date -Format yyyyMMdd-HHmmss)"
    Copy-Item -LiteralPath $Target -Destination $backup
    Write-Host "Backup created: $backup"
}
Copy-Item -LiteralPath (Join-Path $ProjectRoot "src\windows\yt-ya.ps1") -Destination $Target -Force

$ProfileDir = Split-Path -Parent $ProfilePath
if (-not (Test-Path $ProfileDir)) {
    New-Item -ItemType Directory -Force -Path $ProfileDir | Out-Null
}
if (-not (Test-Path $ProfilePath)) {
    New-Item -ItemType File -Force -Path $ProfilePath | Out-Null
}
$SourceLine = '. "$env:LOCALAPPDATA\yt-ya\yt-ya.ps1"'
$ProfileText = Get-Content -LiteralPath $ProfilePath -Raw
if ($ProfileText -notlike "*$SourceLine*") {
    Add-Content -LiteralPath $ProfilePath -Value "`r`n# yt-ya helpers`r`n$SourceLine"
}
Write-Host "Installed yt-ya 2.2.0 to $Target"
Write-Host "PowerShell profile checked: $ProfilePath"
Write-Host "Restart PowerShell or run: . `$PROFILE"
Write-Host "Playback requires MPV and yt-dlp. Audio downloads require yt-dlp and FFmpeg. fzf is optional; make sure executables are on PATH."
