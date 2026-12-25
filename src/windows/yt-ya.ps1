# yt-ya v2.3.0 - Windows PowerShell integration

$script:YT_YA_VERSION = "2.3.0"
$script:YT_YA_PREVIEW_SECONDS = 15

if ($env:YT_YA_PREVIEW_SECONDS -match '^\d+$') {
    $script:YT_YA_PREVIEW_SECONDS = [int]$env:YT_YA_PREVIEW_SECONDS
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

            $selected = $rows | & fzf `
                --delimiter "`t" `
                --with-nth "1,2,3,4" `
                --layout reverse `
                --border `
                --height "80%" `
                --prompt 'download> ' `
                --header 'Select audio to download (Esc to cancel)'

            if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ''))) {
                return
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
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$SearchTerms
    )

    Invoke-YtYa -Mode ya -SearchTerms $SearchTerms
}

function yt-ya {
    param([string]$Command)

    switch ($Command) {
        { $_ -in "--version", "-v" } {
            "yt-ya $script:YT_YA_VERSION"
            break
        }

        { $_ -in "--help", "-h" } {
@"
yt-ya - minimal YouTube search, playback, and audio download

Usage:
  yt <search terms>             Search and play video
  ya <search terms>             Search and play audio only
  ya -d <search terms|URL>      Download audio as MP3
  ya --download <terms|URL>    Download audio as MP3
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
"@
            break
        }

        default {
            Write-Error "Usage: yt-ya --help | --version"
        }
    }
}
