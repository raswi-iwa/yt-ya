# yt-ya v2.3.0 - Windows PowerShell integration
$script:YT_YA_VERSION = "2.3.0"
$script:YT_YA_PREVIEW_SECONDS = if ($env:YT_YA_PREVIEW_SECONDS) { $env:YT_YA_PREVIEW_SECONDS } else { 15 }

function Test-YtYaDependencies {
    param([switch]$Download)
    $required = if ($Download) { @("yt-dlp", "ffmpeg") } else { @("mpv", "yt-dlp") }
    $missing = @()
    foreach ($name in $required) {
        if (-not (Get-Command $name -ErrorAction SilentlyContinue)) { $missing += $name }
    }
    if ($missing.Count -gt 0) {
        Write-Error "yt-ya: missing required command(s): $($missing -join ', '). Install them and reopen PowerShell."
        return $false
    }
    return $true
}

function Invoke-YtYaDownload {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms)
    $query = ($SearchTerms -join " ").Trim()
    if ([string]::IsNullOrWhiteSpace($query)) { Write-Error "Usage: ya --download <search terms|URL>"; return }
    if (-not (Test-YtYaDependencies -Download)) { return }

    $music = [Environment]::GetFolderPath('MyMusic')
    if ([string]::IsNullOrWhiteSpace($music)) { $music = Join-Path $HOME 'Music' }
    $outputDir = if ($env:YT_YA_DOWNLOAD_DIR) { $env:YT_YA_DOWNLOAD_DIR } else { Join-Path $music 'yt-ya' }
    New-Item -ItemType Directory -Force -Path $outputDir | Out-Null

    $target = $null
    if ($query -match '^https?://') {
        $target = $query
    } else {
        $fzf = Get-Command fzf -ErrorAction SilentlyContinue
        if ($fzf) {
            $rows = @(& yt-dlp --flat-playlist --no-warnings --print "%(title)s`t%(duration_string)s`t%(channel)s`t%(view_count)s`t%(id)s" "ytsearch10:$query")
            if ($LASTEXITCODE -ne 0) { Write-Error 'yt-ya: search failed. Check your connection or update yt-dlp.'; return }
            if ($rows.Count -eq 0) { Write-Error "yt-ya: no results found for: $query"; return }
            $selected = $rows | & fzf --delimiter "`t" --with-nth "1,2,3,4" --layout reverse --border --height "80%" --prompt 'download> ' --header 'Select audio to download (Esc to cancel)'
            if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ''))) { return }
            $parts = ($selected -join "`n") -split "`t"
            $videoId = $parts[-1].Trim()
            if ([string]::IsNullOrWhiteSpace($videoId)) { Write-Error 'yt-ya: could not read selected video ID.'; return }
            $target = "https://www.youtube.com/watch?v=$videoId"
        } else {
            $target = "ytsearch1:$query"
        }
    }

    Write-Host "yt-ya: downloading audio as MP3 to $outputDir"
    & yt-dlp --no-warnings --extract-audio --audio-format mp3 --audio-quality 0 --embed-metadata --output (Join-Path $outputDir '%(title)s.%(ext)s') -- $target
}

function Invoke-YtYa {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("yt", "ya")][string]$Mode,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms
    )
    if ($Mode -eq 'ya' -and $SearchTerms.Count -gt 0 -and $SearchTerms[0] -in @('-d', '--download')) {
        $downloadTerms = @()
        if ($SearchTerms.Count -gt 1) { $downloadTerms = $SearchTerms[1..($SearchTerms.Count - 1)] }
        Invoke-YtYaDownload -SearchTerms $downloadTerms
        return
    }
    $query = ($SearchTerms -join " ").Trim()
    if ([string]::IsNullOrWhiteSpace($query)) { Write-Error "Usage: $Mode <search terms>"; return }
    if (-not (Test-YtYaDependencies)) { return }

    $fzf = Get-Command fzf -ErrorAction SilentlyContinue
    if (-not $fzf) {
        if ($Mode -eq "ya") { & mpv --no-video -- "ytdl://ytsearch:$query" }
        else { & mpv -- "ytdl://ytsearch:$query" }
        return
    }

    $rows = @(& yt-dlp --flat-playlist --no-warnings --print "%(title)s`t%(duration_string)s`t%(channel)s`t%(view_count)s`t%(id)s" "ytsearch10:$query")
    if ($LASTEXITCODE -ne 0) { Write-Error "yt-ya: search failed. Check your connection or update yt-dlp."; return }
    if ($rows.Count -eq 0) { Write-Error "yt-ya: no results found for: $query"; return }
    $selected = $rows | & fzf --delimiter "`t" --with-nth "1,2,3,4" --layout reverse --border --height "80%" --prompt "$Mode> " --header "Enter: play | Ctrl-P: $($script:YT_YA_PREVIEW_SECONDS)s preview | Esc: cancel" --bind "ctrl-p:execute(mpv --force-window --length=$($script:YT_YA_PREVIEW_SECONDS) $(if ($Mode -eq 'ya') { '--no-video' }) -- https://www.youtube.com/watch?v={5})"
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ""))) { return }
    $parts = ($selected -join "`n") -split "`t"
    $videoId = $parts[-1].Trim()
    if ([string]::IsNullOrWhiteSpace($videoId)) { Write-Error "yt-ya: could not read the selected video ID."; return }
    $url = "https://www.youtube.com/watch?v=$videoId"
    if ($Mode -eq "ya") { & mpv --no-video -- $url } else { & mpv -- $url }
}

function yt { param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms) Invoke-YtYa -Mode yt -SearchTerms $SearchTerms }
function ya { param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms) Invoke-YtYa -Mode ya -SearchTerms $SearchTerms }

function yt-ya {
    param([string]$Command)
    switch ($Command) {
        { $_ -in "--version", "-v" } { "yt-ya $script:YT_YA_VERSION"; break }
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
Optional: fzf (interactive result selection)
In fzf, Ctrl-P plays a 15-second preview. Set YT_YA_PREVIEW_SECONDS to change it.
Default download directory: Music\\yt-ya
Set YT_YA_DOWNLOAD_DIR to change it.
"@
            break
        }
        default { Write-Error "Usage: yt-ya --help | --version" }
    }
}
