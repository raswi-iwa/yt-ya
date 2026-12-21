# yt-ya v2.1.0 - Windows PowerShell integration
$script:YT_YA_VERSION = "2.1.0"

function Test-YtYaDependencies {
    $missing = @()
    foreach ($name in @("mpv", "yt-dlp")) {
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

function Invoke-YtYa {
    param(
        [Parameter(Mandatory = $true)][ValidateSet("yt", "ya")][string]$Mode,
        [Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms
    )

    $query = ($SearchTerms -join " ").Trim()
    if ([string]::IsNullOrWhiteSpace($query)) {
        Write-Error "Usage: $Mode <search terms>"
        return
    }
    if (-not (Test-YtYaDependencies)) { return }

    $fzf = Get-Command fzf -ErrorAction SilentlyContinue
    if (-not $fzf) {
        if ($Mode -eq "ya") {
            & mpv --no-video -- "ytdl://ytsearch:$query"
        } else {
            & mpv -- "ytdl://ytsearch:$query"
        }
        return
    }

    $rows = @(& yt-dlp --flat-playlist --no-warnings --print "%(title)s`t%(duration_string)s`t%(channel)s`t%(id)s" "ytsearch10:$query")
    if ($LASTEXITCODE -ne 0) {
        Write-Error "yt-ya: search failed. Check your connection or update yt-dlp."
        return
    }
    if ($rows.Count -eq 0) {
        Write-Error "yt-ya: no results found for: $query"
        return
    }

    $selected = $rows | & fzf --delimiter "`t" --with-nth "1,2,3" --layout reverse --border --height "80%" --prompt "$Mode> " --header "Select a result (Esc to cancel)"
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace(($selected -join ""))) {
        return
    }

    $parts = ($selected -join "`n") -split "`t"
    $videoId = $parts[-1].Trim()
    if ([string]::IsNullOrWhiteSpace($videoId)) {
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

function yt {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms)
    Invoke-YtYa -Mode yt -SearchTerms $SearchTerms
}

function ya {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$SearchTerms)
    Invoke-YtYa -Mode ya -SearchTerms $SearchTerms
}

function yt-ya {
    param([string]$Command)
    switch ($Command) {
        { $_ -in "--version", "-v" } { "yt-ya $script:YT_YA_VERSION"; break }
        { $_ -in "--help", "-h" } {
            @"
yt-ya - minimal YouTube search and MPV playback

Usage:
  yt <search terms>       Search and play video
  ya <search terms>       Search and play audio only
  yt-ya --help            Show help
  yt-ya --version         Show version

Required: mpv, yt-dlp
Optional: fzf (interactive result selection)
Without fzf, direct MPV/yt-dlp playback is used.
This project does not download media.
"@
            break
        }
        default { Write-Error "Usage: yt-ya --help | --version" }
    }
}
