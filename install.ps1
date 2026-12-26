
# yt-ya v2.3.1 Windows PowerShell installer

$ErrorActionPreference = "Stop"
$Version = "2.3.1"

$ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$Source = Join-Path $ProjectRoot "src\windows\yt-ya.ps1"

$InstallDir = Join-Path $env:LOCALAPPDATA "yt-ya"
$Target = Join-Path $InstallDir "yt-ya.ps1"
$ProfilePath = $PROFILE

if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
    throw "Source file not found: $Source"
}

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

if (Test-Path -LiteralPath $Target) {
    $SourceHash = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
    $TargetHash = (Get-FileHash -LiteralPath $Target -Algorithm SHA256).Hash

    if ($SourceHash -ne $TargetHash) {
        $Backup = "$Target.bak.$(Get-Date -Format yyyyMMdd-HHmmss)"
        Copy-Item -LiteralPath $Target -Destination $Backup
        Write-Host "Backup created: $Backup"
    }
}

Copy-Item -LiteralPath $Source -Destination $Target -Force

$ProfileDir = Split-Path -Parent $ProfilePath

if (-not (Test-Path -LiteralPath $ProfileDir)) {
    New-Item -ItemType Directory -Force -Path $ProfileDir | Out-Null
}

if (-not (Test-Path -LiteralPath $ProfilePath)) {
    New-Item -ItemType File -Force -Path $ProfilePath | Out-Null
}

$SourceLine = '. "$env:LOCALAPPDATA\yt-ya\yt-ya.ps1"'
$ProfileText = Get-Content -LiteralPath $ProfilePath -Raw

if ($ProfileText -notlike "*$SourceLine*") {
    Add-Content -LiteralPath $ProfilePath -Value "`r`n# yt-ya helpers`r`n$SourceLine"
}

Write-Host "Installed yt-ya $Version to: $Target"
Write-Host "PowerShell profile checked: $ProfilePath"
Write-Host "Restart PowerShell or run: . `$PROFILE"
Write-Host "Playback requires MPV and yt-dlp."
Write-Host "Audio downloads require yt-dlp and FFmpeg."
Write-Host "fzf is optional; make sure executables are on PATH."
