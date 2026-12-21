# yt-ya v2.1.0 - macOS Zsh integration
_YT_YA_VERSION="2.1.0"

_yt_ya_requirements() {
    local missing=()
    (( $+commands[mpv] )) || missing+=(mpv)
    (( $+commands[yt-dlp] )) || missing+=(yt-dlp)
    if (( ${#missing[@]} )); then
        print -u2 -- "yt-ya: missing required command(s): ${missing[*]}"
        return 127
    fi
}

_yt_ya_play() {
    local mode="$1"; shift
    local query="$*"
    local tmp selected video_id status
    local -a results

    if [[ -z "$query" ]]; then
        print -u2 -- "Usage: $mode <search terms>"
        return 2
    fi
    _yt_ya_requirements || return $?

    if (( ! $+commands[fzf] )); then
        if [[ "$mode" == "ya" ]]; then
            command mpv --no-video -- "ytdl://ytsearch:$query"
        else
            command mpv -- "ytdl://ytsearch:$query"
        fi
        return $?
    fi

    tmp="$(command mktemp)" || return 1
    if ! command yt-dlp --flat-playlist --no-warnings \
        --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(id)s' \
        "ytsearch10:$query" >| "$tmp"; then
        command rm -f -- "$tmp"
        print -u2 -- "yt-ya: search failed. Check your connection or update yt-dlp."
        return 1
    fi
    results=("${(@f)$(<"$tmp")}")
    command rm -f -- "$tmp"

    if (( ${#results[@]} == 0 )) || [[ -z "${results[1]}" ]]; then
        print -u2 -- "yt-ya: no results found for: $query"
        return 1
    fi

    selected="$(printf '%s\n' "${results[@]}" |
        command fzf --delimiter=$'\t' --with-nth=1,2,3 \
            --layout=reverse --border --height=80% \
            --prompt="${mode}> " \
            --header='Select a result (Esc to cancel)')"
    status=$?
    if (( status != 0 )) || [[ -z "$selected" ]]; then
        return 130
    fi

    video_id="${selected##*$'\t'}"
    if [[ -z "$video_id" ]]; then
        print -u2 -- "yt-ya: could not read the selected video ID."
        return 1
    fi
    if [[ "$mode" == "ya" ]]; then
        command mpv --no-video -- "https://www.youtube.com/watch?v=$video_id"
    else
        command mpv -- "https://www.youtube.com/watch?v=$video_id"
    fi
}

yt() { _yt_ya_play yt "$@"; }
ya() { _yt_ya_play ya "$@"; }

yt-ya() {
    case "${1:-}" in
        --help|-h)
            print -- "yt-ya - YouTube search and MPV playback"
            print -- "Usage: yt <query> | ya <query> | yt-ya --version"
            print -- "Required: mpv, yt-dlp; optional: fzf"
            print -- "No download feature is included."
            ;;
        --version|-v) print -- "yt-ya ${_YT_YA_VERSION}" ;;
        *) print -u2 -- "Usage: yt-ya --help | --version"; return 2 ;;
    esac
}
