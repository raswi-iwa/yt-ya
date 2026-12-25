# yt-ya v2.2.0 - Linux Bash integration
_YT_YA_VERSION="2.2.0"

_yt_ya_requirements() {
    local missing=()
    command -v mpv >/dev/null 2>&1 || missing+=("mpv")
    command -v yt-dlp >/dev/null 2>&1 || missing+=("yt-dlp")
    if ((${#missing[@]})); then
        printf 'yt-ya: missing required command(s): %s\n' "${missing[*]}" >&2
        return 127
    fi
}

_yt_ya_download_requirements() {
    local missing=()
    command -v yt-dlp >/dev/null 2>&1 || missing+=("yt-dlp")
    command -v ffmpeg >/dev/null 2>&1 || missing+=("ffmpeg")
    if ((${#missing[@]})); then
        printf 'yt-ya: download requires: %s\n' "${missing[*]}" >&2
        return 127
    fi
}

_yt_ya_is_url() {
    [[ "$1" =~ ^https?:// ]]
}

_yt_ya_download() {
    local query="$*" tmp selected video_id target output_dir
    local -a results=()

    if [[ -z "$query" ]]; then
        printf 'Usage: ya --download <search terms|URL>\n' >&2
        return 2
    fi
    _yt_ya_download_requirements || return $?

    output_dir="${YT_YA_DOWNLOAD_DIR:-$HOME/Music/yt-ya}"
    mkdir -p -- "$output_dir" || {
        printf 'yt-ya: cannot create download directory: %s\n' "$output_dir" >&2
        return 1
    }

    if _yt_ya_is_url "$query"; then
        target="$query"
    elif command -v fzf >/dev/null 2>&1; then
        tmp="$(mktemp)" || return 1
        if ! yt-dlp --flat-playlist --no-warnings \
            --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(id)s' \
            "ytsearch10:$query" >"$tmp"; then
            rm -f -- "$tmp"
            printf 'yt-ya: search failed. Check your connection or update yt-dlp.\n' >&2
            return 1
        fi
        mapfile -t results <"$tmp"
        rm -f -- "$tmp"
        if ((${#results[@]} == 0)) || [[ -z "${results[0]}" ]]; then
            printf 'yt-ya: no results found for: %s\n' "$query" >&2
            return 1
        fi
        selected="$(printf '%s\n' "${results[@]}" | fzf --delimiter=$'\t' --with-nth=1,2,3 \
            --layout=reverse --border --height=80% --prompt='download> ' \
            --header='Select audio to download (Esc to cancel)')"
        if [[ -z "$selected" ]]; then
            return 130
        fi
        video_id="${selected##*$'\t'}"
        [[ -n "$video_id" ]] || { printf 'yt-ya: could not read selected video ID.\n' >&2; return 1; }
        target="https://www.youtube.com/watch?v=$video_id"
    else
        target="ytsearch1:$query"
    fi

    printf 'yt-ya: downloading audio as MP3 to %s\n' "$output_dir"
    yt-dlp --no-warnings --extract-audio --audio-format mp3 --audio-quality 0 \
        --embed-metadata --output "$output_dir/%(title)s.%(ext)s" -- "$target"
}

_yt_ya_play() {
    local mode="$1"; shift
    local query="$*" tmp selected video_id fzf_status
    local -a results=()

    if [[ "$mode" == "ya" && ( "${1:-}" == "-d" || "${1:-}" == "--download" ) ]]; then
        shift
        _yt_ya_download "$@"
        return $?
    fi
    if [[ -z "$query" ]]; then
        printf 'Usage: %s <search terms>\n' "$mode" >&2
        return 2
    fi
    _yt_ya_requirements || return $?

    if ! command -v fzf >/dev/null 2>&1; then
        if [[ "$mode" == "ya" ]]; then
            mpv --no-video -- "ytdl://ytsearch:$query"
        else
            mpv -- "ytdl://ytsearch:$query"
        fi
        return $?
    fi

    tmp="$(mktemp)" || return 1
    if ! yt-dlp --flat-playlist --no-warnings \
        --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(id)s' \
        "ytsearch10:$query" >"$tmp"; then
        rm -f -- "$tmp"
        printf 'yt-ya: search failed. Check your connection or update yt-dlp.\n' >&2
        return 1
    fi
    mapfile -t results <"$tmp"
    rm -f -- "$tmp"

    if ((${#results[@]} == 0)) || [[ -z "${results[0]}" ]]; then
        printf 'yt-ya: no results found for: %s\n' "$query" >&2
        return 1
    fi

    selected="$(printf '%s\n' "${results[@]}" |
        fzf --delimiter=$'\t' --with-nth=1,2,3 \
            --layout=reverse --border --height=80% \
            --prompt="${mode}> " \
            --header='Select a result (Esc to cancel)')"
    fzf_status=$?
    if ((fzf_status != 0)) || [[ -z "$selected" ]]; then
        return 130
    fi

    video_id="${selected##*$'\t'}"
    if [[ -z "$video_id" ]]; then
        printf 'yt-ya: could not read the selected video ID.\n' >&2
        return 1
    fi
    if [[ "$mode" == "ya" ]]; then
        mpv --no-video -- "https://www.youtube.com/watch?v=$video_id"
    else
        mpv -- "https://www.youtube.com/watch?v=$video_id"
    fi
}

yt() { _yt_ya_play yt "$@"; }
ya() { _yt_ya_play ya "$@"; }

yt-ya() {
    case "${1:-}" in
        --help|-h)
            cat <<'HELP'
yt-ya - minimal cross-platform YouTube search, playback, and audio download helpers

Usage:
  yt <search terms>             Search and play video
  ya <search terms>             Search and play audio only
  ya -d <search terms|URL>      Download audio as MP3
  ya --download <terms|URL>    Download audio as MP3
  yt-ya --help                  Show help
  yt-ya --version               Show version

Required for playback: mpv, yt-dlp
Required for download: yt-dlp, ffmpeg
Optional: fzf (interactive result selection)
Without fzf, playback uses direct MPV search; downloads use the first search result.
Default download directory: ~/Music/yt-ya
Override it with YT_YA_DOWNLOAD_DIR.
HELP
            ;;
        --version|-v) printf 'yt-ya %s\n' "$_YT_YA_VERSION" ;;
        *) printf 'Usage: yt-ya --help | --version\n' >&2; return 2 ;;
    esac
}
