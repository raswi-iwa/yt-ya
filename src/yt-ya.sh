# yt-ya v2.0.0
# Source this file from ~/.bashrc.

_YT_YA_VERSION="2.0.0"

_yt_ya_requirements() {
    local missing=()
    command -v mpv >/dev/null 2>&1 || missing+=("mpv")
    command -v yt-dlp >/dev/null 2>&1 || missing+=("yt-dlp")

    if ((${#missing[@]})); then
        printf 'yt-ya: missing required command(s): %s\n' "${missing[*]}" >&2
        return 127
    fi
}

_yt_ya_play() {
    local mode="$1"
    shift
    local query="$*"
    local tmp selected video_id
    local -a results=()

    if [[ -z "$query" ]]; then
        printf 'Usage: %s <search terms>\n' "$mode" >&2
        return 2
    fi

    _yt_ya_requirements || return $?

    # Keep the original one-command playback behavior when fzf is unavailable.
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

    selected="$(
        printf '%s\n' "${results[@]}" |
            fzf --delimiter=$'\t' --with-nth=1,2,3 \
                --layout=reverse --border --height=80% \
                --prompt="${mode}> " \
                --header='Select a result (Esc to cancel)'
    )"
    local fzf_status=$?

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

# Search and play video.
yt() {
    _yt_ya_play yt "$@"
}

# Search and play audio only.
ya() {
    _yt_ya_play ya "$@"
}

# Small command-line help/version entry point.
yt-ya() {
    case "${1:-}" in
        --help|-h)
            cat <<'HELP'
yt-ya - minimal YouTube search and MPV playback helpers

Usage:
  yt <search terms>       Search and play video
  ya <search terms>       Search and play audio only
  yt-ya --help            Show this help
  yt-ya --version         Show version

Dependencies:
  Required: mpv, yt-dlp
  Optional: fzf (interactive result selection)

Without fzf, yt and ya retain direct yt-dlp/MPV playback behavior.
This tool does not download media.
HELP
            ;;
        --version|-v)
            printf 'yt-ya %s\n' "$_YT_YA_VERSION"
            ;;
        *)
            printf 'Usage: yt-ya --help | --version\n' >&2
            return 2
            ;;
    esac
}
