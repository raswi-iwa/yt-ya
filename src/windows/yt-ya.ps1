
# yt-ya v2.3.1 - Windows PowerShell integration

$script:YT_YA_VERSION = "2.3.1"
$script:YT_YA_PREVIEW_SECONDS = 15
$script:YT_YA_INSTALL_PATH = $PSCommandPath

$script:YT_YA_REPOSITORY = "raswi-iwa/yt-ya"
$script:YT_YA_API_URL = "https://api.github.com/repos/$($script:YT_YA_REPOSITORY)/releases/latest"

if ($env:YT_YA_PREVIEW_SECONDS -match '^\d+$') {
    $script:YT_YA_PREVIEW_SECONDS = [int]$env:YT_YA_PREVIEW_SECONDS
}

# --------------------------------------------------
# Update configuration
# --------------------------------------------------

function Get-YtYaCachePath {
    $base = $env:LOCALAPPDATA

    if ([string]::IsNullOrWhiteSpace($base)) {
        $base = $env:TEMP
    }

    $directory = Join-Path $base "yt-ya"

    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Force -Path $directory | Out-Null
    }

    return (Join-Path $directory "update-cache.json")
}

function Get-YtYaCachedRelease {
    $cachePath = Get-YtYaCachePath

    if (-not (Test-Path -LiteralPath $cachePath)) {
        return $null
    }

    try {
        return Get-Content -LiteralPath $cachePath -Raw |
            ConvertFrom-Json
    }
    catch {
        return $null
    }
}

function Save-YtYaReleaseCache {
    param(
        [Parameter(Mandatory = $true)]
        $Release,

        [switch]$Notified
    )

    $cachePath = Get-YtYaCachePath
    $previous = Get-YtYaCachedRelease

    $lastNotifiedAt = $null

    if ($Notified) {
        $lastNotifiedAt = (Get-Date).ToUniversalTime().ToString("o")
    }
    elseif ($previous -and $previous.Version -eq $Release.Version) {
        $lastNotifiedAt = $previous.LastNotifiedAt
    }

    $cache = [ordered]@{
        Version        = $Release.Version
        Tag            = $Release.Tag
        CheckedAt      = (Get-Date).ToUniversalTime().ToString("o")
        LastNotifiedAt = $lastNotifiedAt
    }

    $cache | ConvertTo-Json |
        Set-Content -LiteralPath $cachePath -Encoding UTF8
}

# --------------------------------------------------
# GitHub release lookup
# --------------------------------------------------

function Get-YtYaLatestRelease {
    param(
        [switch]$Refresh
    )

    if (-not $Refresh) {
        $cached = Get-YtYaCachedRelease

        if ($cached -and $cached.CheckedAt) {
            try {
                $checkedAt = [DateTimeOffset]::Parse(
                    [string]$cached.CheckedAt
                )

                $age = ([DateTimeOffset]::UtcNow - $checkedAt).TotalHours

                if (
                    $age -lt 24 -and
                    $cached.Version -match '^\d+\.\d+\.\d+$'
                ) {
                    return [PSCustomObject]@{
                        Version = [string]$cached.Version
                        Tag = [string]$cached.Tag
                    }
                }
            }
            catch {
                # Invalid cache: perform a fresh lookup.
            }
        }
    }

    try {
        $headers = @{
            "User-Agent" = "yt-ya-updater"
            "Accept" = "application/vnd.github+json"
        }

        $release = Invoke-RestMethod `
            -Uri $script:YT_YA_API_URL `
            -Headers $headers `
            -Method Get `
            -TimeoutSec 8 `
            -ErrorAction Stop

        if ($release.draft -or $release.prerelease) {
            throw "The latest GitHub release is not stable."
        }

        $tag = [string]$release.tag_name

        if ($tag -notmatch '^v?(\d+\.\d+\.\d+)$') {
            throw "Invalid release version: $tag"
        }

        $version = $Matches[1]

        $result = [PSCustomObject]@{
            Version = $version
            Tag = $tag
        }

        Save-YtYaReleaseCache -Release $result

        return $result
    }
    catch {
        Write-Warning "yt-ya: unable to check GitHub updates: $($_.Exception.Message)"
        return $null
    }
}

# --------------------------------------------------
# Update notification
# --------------------------------------------------

function Test-YtYaUpdateNotification {
    $latest = Get-YtYaLatestRelease

    if (-not $latest) {
        return
    }

    try {
        $currentVersion = [version]$script:YT_YA_VERSION
        $latestVersion = [version]$latest.Version
    }
    catch {
        return
    }

    if ($latestVersion -le $currentVersion) {
        return
    }

    $cached = Get-YtYaCachedRelease
    $shouldNotify = $true

    if ($cached -and $cached.LastNotifiedAt) {
        try {
            $lastNotified = [DateTimeOffset]::Parse(
                [string]$cached.LastNotifiedAt
            )

            if (
                ([DateTimeOffset]::UtcNow - $lastNotified).TotalHours -lt 24
            ) {
                $shouldNotify = $false
            }
        }
        catch {
            # Invalid notification timestamp: notify again.
        }
    }

    if ($shouldNotify) {
        Write-Host ""
        Write-Host "yt-ya: update available!" -ForegroundColor Yellow
        Write-Host "  Installed: $script:YT_YA_VERSION"
        Write-Host "  Latest:    $($latest.Version)"
        Write-Host "  Run: yt-ya --update"
        Write-Host ""

        Save-YtYaReleaseCache -Release $latest -Notified
    }
}

# --------------------------------------------------
# Check for updates manually
# --------------------------------------------------

function Invoke-YtYaCheckUpdate {
    Write-Host "yt-ya: checking for updates..."

    $latest = Get-YtYaLatestRelease -Refresh

    if (-not $latest) {
        Write-Error "yt-ya: could not retrieve the latest stable release."
        return
    }

    try {
        $currentVersion = [version]$script:YT_YA_VERSION
        $latestVersion = [version]$latest.Version
    }
    catch {
        Write-Error "yt-ya: invalid version information."
        return
    }

    Write-Host ""
    Write-Host "Installed version: $script:YT_YA_VERSION"
    Write-Host "Latest version:    $($latest.Version)"

    if ($latestVersion -gt $currentVersion) {
        Write-Host ""
        Write-Host "An update is available." -ForegroundColor Yellow
        Write-Host "Run: yt-ya --update"
    }
    else {
        Write-Host ""
        Write-Host "yt-ya is up to date." -ForegroundColor Green
    }
}

# --------------------------------------------------
# Update installation
# --------------------------------------------------

function Invoke-YtYaUpdate {
    $installPath = $script:YT_YA_INSTALL_PATH

    if (
        [string]::IsNullOrWhiteSpace($installPath) -or
        -not (Test-Path -LiteralPath $installPath -PathType Leaf)
    ) {
        Write-Error "yt-ya: cannot locate the installed script. Reinstall yt-ya first."
        return
    }

    Write-Host "yt-ya: checking the latest stable release..."

    $latest = Get-YtYaLatestRelease -Refresh

    if (-not $latest) {
        Write-Error "yt-ya: update check failed."
        return
    }

    try {
        $currentVersion = [version]$script:YT_YA_VERSION
        $latestVersion = [version]$latest.Version
    }
    catch {
        Write-Error "yt-ya: invalid version information."
        return
    }

    if ($latestVersion -le $currentVersion) {
        Write-Host "yt-ya $script:YT_YA_VERSION is already up to date." -ForegroundColor Green
        return
    }

    Write-Host "yt-ya: updating $script:YT_YA_VERSION -> $($latest.Version)"

    $tempRoot = Join-Path $env:TEMP (
        "yt-ya-update-" + [Guid]::NewGuid().ToString("N")
    )

    $archive = Join-Path $tempRoot "source.zip"
    $extractDir = Join-Path $tempRoot "extracted"
    $stagedFile = Join-Path (
        Split-Path -Parent $installPath
    ) (
        "yt-ya-update-" + [Guid]::NewGuid().ToString("N") + ".ps1"
    )

    $backupPath = "$installPath.bak.$(Get-Date -Format yyyyMMdd-HHmmss)"

    $replacementStarted = $false

    try {
        New-Item -ItemType Directory -Force -Path $tempRoot |
            Out-Null

        $archiveUrl = "https://github.com/$($script:YT_YA_REPOSITORY)/archive/refs/tags/$($latest.Tag).zip"

        Write-Host "yt-ya: downloading release archive..."

        Invoke-WebRequest `
            -Uri $archiveUrl `
            -OutFile $archive `
            -UseBasicParsing `
            -TimeoutSec 60 `
            -ErrorAction Stop

        if (
            -not (Test-Path -LiteralPath $archive) -or
            (Get-Item -LiteralPath $archive).Length -eq 0
        ) {
            throw "Downloaded archive is empty."
        }

        Write-Host "yt-ya: extracting archive..."

        Expand-Archive `
            -LiteralPath $archive `
            -DestinationPath $extractDir `
            -Force

        $sourceFile = Get-ChildItem `
            -LiteralPath $extractDir `
            -Filter "yt-ya.ps1" `
            -File `
            -Recurse |
            Where-Object {
                $_.FullName -match '[\\/]src[\\/]windows[\\/]yt-ya\.ps1$'
            } |
            Select-Object -First 1

        if (-not $sourceFile) {
            throw "Windows integration file was not found in the release archive."
        }

        $sourceContent = Get-Content `
            -LiteralPath $sourceFile.FullName `
            -Raw

        if (
            $sourceContent -notmatch
            '\$script:YT_YA_VERSION\s*=\s*"(\d+\.\d+\.\d+)"'
        ) {
            throw "Downloaded script has no valid version declaration."
        }

        $downloadedVersion = $Matches[1]

        if ($downloadedVersion -ne $latest.Version) {
            throw "Version mismatch: expected $($latest.Version), got $downloadedVersion."
        }

        # Parse the script without executing it.
        $null = [scriptblock]::Create($sourceContent)

        Write-Host "yt-ya: validating downloaded script..."

        Copy-Item `
            -LiteralPath $sourceFile.FullName `
            -Destination $stagedFile `
            -Force

        $stagedHash = (Get-FileHash -LiteralPath $stagedFile -Algorithm SHA256).Hash

        if ([string]::IsNullOrWhiteSpace($stagedHash)) {
            throw "Unable to validate downloaded file."
        }

        # Preserve the currently installed file.
        Copy-Item `
            -LiteralPath $installPath `
            -Destination $backupPath `
            -Force

        Write-Host "yt-ya: backup created: $backupPath"

        $replacementStarted = $true

        Copy-Item `
            -LiteralPath $stagedFile `
            -Destination $installPath `
            -Force

        $installedContent = Get-Content `
            -LiteralPath $installPath `
            -Raw

        if (
            $installedContent -notmatch
            '\$script:YT_YA_VERSION\s*=\s*"(\d+\.\d+\.\d+)"'
        ) {
            throw "Installed file failed version validation."
        }

        if ($Matches[1] -ne $latest.Version) {
            throw "Installed version does not match the downloaded release."
        }

        $installedHash = (Get-FileHash -LiteralPath $installPath -Algorithm SHA256).Hash

        if ($installedHash -ne $stagedHash) {
            throw "Installed file hash does not match the validated download."
        }

        Write-Host ""
        Write-Host "yt-ya successfully updated to $($latest.Version)." -ForegroundColor Green
        Write-Host "Backup: $backupPath"
        Write-Host ""
        Write-Host "Restart PowerShell or run:"
        Write-Host "  . `$PROFILE"
        Write-Host ""
        Write-Host "The current session still has the previously loaded functions."
    }
    catch {
        Write-Error "yt-ya: update failed: $($_.Exception.Message)"

        if (
            $replacementStarted -and
            (Test-Path -LiteralPath $backupPath)
        ) {
            try {
                Copy-Item `
                    -LiteralPath $backupPath `
                    -Destination $installPath `
                    -Force

                Write-Warning "yt-ya: previous installation restored."
            }
            catch {
                Write-Error "yt-ya: automatic rollback failed. Backup is available at: $backupPath"
            }
        }
    }
    finally {
        if (Test-Path -LiteralPath $stagedFile) {
            Remove-Item -LiteralPath $stagedFile -Force -ErrorAction SilentlyContinue
        }

        if (Test-Path -LiteralPath $tempRoot) {
            Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# --------------------------------------------------
# Requirements
# --------------------------------------------------

function Test-YtYaDependencies {
    param([switch]$Download)

    $required = if ($Download) {
        @("yt-dlp", "ffmpeg")
    } else {
        @("mpv", "yt-dlp")
    }

    $missing = @()

    foreach ($name in $required) {
        if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
            $missing += $name
        }
    }

    if ($missing.Count -gt 0) {
        Write-Error "yt-ya: missing required command(s): $($missing -join ', '). Install them and reopen PowerShell."
        return $false
    }

    return $true
}

# --------------------------------------------------
# Thumbnail preview helper
# --------------------------------------------------

function New-YtYaPreviewHelper {
    $previewDir = Join-Path $env:TEMP "yt-ya-preview-$PID"

    New-Item -ItemType Directory -Force -Path $previewDir | Out-Null

    $previewScript = Join-Path $previewDir "preview.ps1"

    $helperContent = @'
param(
    [Parameter(Mandatory = $true)]
    [string]$VideoId
)

if ($VideoId -notmatch '^[A-Za-z0-9_-]{11}$') {
    exit 0
}

$previewDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$imagePath = Join-Path $previewDir "$VideoId.jpg"

$curl = Get-Command curl.exe -ErrorAction SilentlyContinue
$chafa = Get-Command chafa -ErrorAction SilentlyContinue

if (-not $curl) {
    Write-Output "curl.exe is not available."
    exit 0
}

if (-not $chafa) {
    Write-Output "Chafa is not installed or not in PATH."
    exit 0
}

if (-not (Test-Path -LiteralPath $imagePath)) {
    $thumbnailUrls = @(
        "https://i.ytimg.com/vi/$VideoId/maxresdefault.jpg",
        "https://i.ytimg.com/vi/$VideoId/hqdefault.jpg"
    )

    $downloaded = $false

    foreach ($thumbnailUrl in $thumbnailUrls) {
        if (Test-Path -LiteralPath $imagePath) {
            Remove-Item -LiteralPath $imagePath -Force -ErrorAction SilentlyContinue
        }

        & $curl.Source `
            --location `
            --silent `
            --show-error `
            --fail `
            --output $imagePath `
            $thumbnailUrl 2>$null

        if (
            $LASTEXITCODE -eq 0 -and
            (Test-Path -LiteralPath $imagePath) -and
            (Get-Item -LiteralPath $imagePath).Length -gt 0
        ) {
            $downloaded = $true
            break
        }
    }

    if (-not $downloaded) {
        Remove-Item -LiteralPath $imagePath -Force -ErrorAction SilentlyContinue
        Write-Output "Thumbnail unavailable."
        exit 0
    }
}

& $chafa.Source `
    --format sixels `
    --size 60x24 `
    $imagePath

exit 0
'@

    Set-Content -LiteralPath $previewScript -Value $helperContent -Encoding UTF8

    return @{
        Directory = $previewDir
        Script = $previewScript
    }
}

function Remove-YtYaPreviewHelper {
    param([string]$Directory)

    if ($Directory -and (Test-Path -LiteralPath $Directory)) {
        Remove-Item -LiteralPath $Directory -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# --------------------------------------------------
# Download audio
# --------------------------------------------------

function Invoke-YtYaDownload {
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$SearchTerms
    )

    $query = ($SearchTerms -join " ").Trim()

    if ([string]::IsNullOrWhiteSpace($query)) {
        Write-Error "Usage: ya --download <search terms|URL>"
        return
    }

    if (-not (Test-YtYaDependencies -Download)) {
        return
    }

    $music = [Environment]::GetFolderPath('MyMusic')

    if ([string]::IsNullOrWhiteSpace($music)) {
        $music = Join-Path $HOME 'Music'
    }

    $outputDir = if ($env:YT_YA_DOWNLOAD_DIR) {
        $env:YT_YA_DOWNLOAD_DIR
    } else {
        Join-Path $music 'yt-ya'
    }

    New-Item -ItemType Directory -Force -Path $outputDir | Out-Null

    $target = $null

    if ($query -match '^https?://') {
        $target = $query
    } else {
        $fzf = Get-Command fzf -ErrorAction SilentlyContinue

        if ($fzf) {
            $rows = @(
                & yt-dlp --flat-playlist --no-warnings --print "%(title)s`t%(duration_string)s`t%(channel)s`t%(view_count)s`t%(id)s" "ytsearch10:$query"
            )

            if ($LASTEXITCODE -ne 0) {
                Write-Error 'yt-ya: search failed. Check your connection or update yt-dlp.'
                return
            }

            if ($rows.Count -eq 0) {
                Write-Error "yt-ya: no results found for: $query"
                return
            }

            $preview = New-YtYaPreviewHelper
            $previewDir = $preview.Directory

            $previewCommand = 'powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "' +
                $preview.Script + '" "{5}"'

            try {
                $selected = $rows | & fzf `
                    --delimiter "`t" `
                    --with-nth "1,2,3,4" `
                    --layout reverse `
                    --border `
                    --height "80%" `
                    --prompt 'download> ' `
                    --header 'Select audio to download (Esc to cancel)' `
                    --preview $previewCommand `
                    --preview-window "right:60%:wrap"

                if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ''))) {
                    return
                }
            }
            finally {
                Remove-YtYaPreviewHelper -Directory $previewDir
            }

            $parts = ($selected -join "`n") -split "`t"
            $videoId = $parts[-1].Trim()

            if ($videoId -notmatch '^[A-Za-z0-9_-]{11}$') {
                Write-Error 'yt-ya: could not read selected video ID.'
                return
            }

            $target = "https://www.youtube.com/watch?v=$videoId"
        } else {
            $target = "ytsearch1:$query"
        }
    }

    Write-Host "yt-ya: downloading audio as MP3 to $outputDir"

    & yt-dlp `
        --no-warnings `
        --extract-audio `
        --audio-format mp3 `
        --audio-quality 0 `
        --embed-metadata `
        --output (Join-Path $outputDir '%(title)s.%(ext)s') `
        -- $target
}

# --------------------------------------------------
# Search and playback
# --------------------------------------------------

function Invoke-YtYa {
    param(
        [Parameter(Mandatory = $true)]
        [ValidateSet("yt", "ya")]
        [string]$Mode,

        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$SearchTerms
    )

    # Handle download mode before search and update notification.
    if (
        $Mode -eq 'ya' -and
        $SearchTerms.Count -gt 0 -and
        $SearchTerms[0] -in @('-d', '--download')
    ) {
        $downloadTerms = @()

        if ($SearchTerms.Count -gt 1) {
            $downloadTerms = $SearchTerms[1..($SearchTerms.Count - 1)]
        }

        Invoke-YtYaDownload -SearchTerms $downloadTerms
        return
    }

    $query = ($SearchTerms -join " ").Trim()

    if ([string]::IsNullOrWhiteSpace($query)) {
        Write-Error "Usage: $Mode <search terms>"
        return
    }

    # Background update check uses a 24-hour cache.
    Test-YtYaUpdateNotification

    if (-not (Test-YtYaDependencies)) {
        return
    }

    $fzf = Get-Command fzf -ErrorAction SilentlyContinue

    if (-not $fzf) {
        if ($Mode -eq "ya") {
            & mpv --no-video -- "ytdl://ytsearch:$query"
        } else {
            & mpv -- "ytdl://ytsearch:$query"
        }

        return
    }

    $rows = @(
        & yt-dlp --flat-playlist --no-warnings --print "%(title)s`t%(duration_string)s`t%(channel)s`t%(view_count)s`t%(id)s" "ytsearch10:$query"
    )

    if ($LASTEXITCODE -ne 0) {
        Write-Error "yt-ya: search failed. Check your connection or update yt-dlp."
        return
    }

    if ($rows.Count -eq 0) {
        Write-Error "yt-ya: no results found for: $query"
        return
    }

    $preview = New-YtYaPreviewHelper
    $previewDir = $preview.Directory

    $previewCommand = 'powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "' +
        $preview.Script + '" "{5}"'

    $previewFlag = if ($Mode -eq 'ya') {
        '--no-video'
    } else {
        ''
    }

    $previewBind = 'ctrl-p:execute(mpv --force-window --length=' +
        $script:YT_YA_PREVIEW_SECONDS +
        ' ' + $previewFlag +
        ' -- "https://www.youtube.com/watch?v={5}")'

    try {
        $selected = $rows | & fzf `
            --delimiter "`t" `
            --with-nth "1,2,3,4" `
            --layout reverse `
            --border `
            --height "80%" `
            --prompt "$Mode> " `
            --header "Enter: play | Ctrl-P: $($script:YT_YA_PREVIEW_SECONDS)s preview | Esc: cancel" `
            --preview $previewCommand `
            --preview-window "right:60%:wrap" `
            --bind $previewBind

        if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ""))) {
            return
        }

        $parts = ($selected -join "`n") -split "`t"
        $videoId = $parts[-1].Trim()

        if ($videoId -notmatch '^[A-Za-z0-9_-]{11}$') {
            Write-Error "yt-ya: could not read the selected video ID."
            return
        }

        $url = "https://www.youtube.com/watch?v=$videoId"

        if ($Mode -eq "ya") {
            & mpv --no-video -- $url
        } else {
            & mpv -- $url
        }
    }
    finally {
        Remove-YtYaPreviewHelper -Directory $previewDir
    }
}

# --------------------------------------------------
# Public commands
# --------------------------------------------------

function yt {
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$SearchTerms
    )

    Invoke-YtYa -Mode yt -SearchTerms $SearchTerms
}

function ya {
    param(
        [switch]$d,
        [switch]$download,

        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$SearchTerms
    )

    if ($d -or $download) {
        Invoke-YtYa -Mode ya -SearchTerms (@('--download') + $SearchTerms)
        return
    }

    Invoke-YtYa -Mode ya -SearchTerms $SearchTerms
}

function yt-ya {
    param(
        [Parameter(Position = 0)]
        [string]$Command
    )

    switch ($Command) {
        { $_ -in "--version", "-v" } {
            "yt-ya $script:YT_YA_VERSION"
            break
        }

        { $_ -in "--check-update", "-c" } {
            Invoke-YtYaCheckUpdate
            break
        }

        { $_ -in "--update", "-u" } {
            Invoke-YtYaUpdate
            break
        }

        { $_ -in "--help", "-h" } {
@"
yt-ya - minimal YouTube search, playback, and audio download

Usage:
  yt <search terms>             Search and play video
  ya <search terms>             Search and play audio only
  ya -d <search terms|URL>      Download audio as MP3
  ya --download <terms|URL>     Download audio as MP3

Updater:
  yt-ya --check-update          Check latest stable release
  yt-ya --update                Download and install update

General:
  yt-ya --help                  Show help
  yt-ya --version               Show version

Playback requires: mpv, yt-dlp
Download requires: yt-dlp, ffmpeg
Optional: fzf, chafa, curl.exe

In fzf:
  Enter     Play selected result
  Ctrl-P    Play a preview
  Esc       Cancel

Thumbnail preview uses Chafa Sixel graphics (Windows Terminal required).
Set YT_YA_PREVIEW_SECONDS to change preview duration.
Default download directory: Music\yt-ya
Set YT_YA_DOWNLOAD_DIR to change it.

Update notifications:
  Automatically checks at most once every 24 hours.
  Updates are never installed automatically.
"@
            break
        }

        default {
            Write-Error "Usage: yt-ya --help | --version | --check-update | --update"
        }
    }
}
