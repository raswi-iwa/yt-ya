# yt-ya v2.3.0 - macOS Zsh integration
_YT_YA_VERSION="2.3.0"
_YT_YA_PREVIEW_SECONDS="${YT_YA_PREVIEW_SECONDS:-15}"

_yt_ya_requirements() {
    local missing=()
    (( $+commands[mpv] )) || missing+=(mpv)
    (( $+commands[yt-dlp] )) || missing+=(yt-dlp)
    if (( ${#missing[@]} )); then
        print -u2 -- "yt-ya: missing required command(s): ${missing[*]}"
        return 127
    fi
}

_yt_ya_download() {
    local query="$*" tmp selected video_id target output_dir
    local -a results
    if [[ -z "$query" ]]; then
        print -u2 -- 'Usage: ya --download <search terms|URL>'
        return 2
    fi
    (( $+commands[yt-dlp] )) || { print -u2 -- 'yt-ya: download requires yt-dlp.'; return 127; }
    (( $+commands[ffmpeg] )) || { print -u2 -- 'yt-ya: download requires ffmpeg.'; return 127; }

    output_dir="${YT_YA_DOWNLOAD_DIR:-$HOME/Music/yt-ya}"
    command mkdir -p -- "$output_dir" || return 1
    if [[ "$query" == http://* || "$query" == https://* ]]; then
        target="$query"
    elif (( $+commands[fzf] )); then
        tmp="$(command mktemp)" || return 1
        if ! command yt-dlp --flat-playlist --no-warnings \
            --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(view_count)s\t%(id)s' \
            "ytsearch10:$query" >| "$tmp"; then
            command rm -f -- "$tmp"
            print -u2 -- 'yt-ya: search failed. Check your connection or update yt-dlp.'
            return 1
        fi
        results=("${(@f)$(<"$tmp")}")
        command rm -f -- "$tmp"
        if (( ${#results[@]} == 0 )) || [[ -z "${results[1]}" ]]; then
            print -u2 -- "yt-ya: no results found for: $query"
            return 1
        fi
        selected="$(printf '%s\n' "${results[@]}" | command fzf --delimiter=$'\t' --with-nth=1,2,3,4 \
            --layout=reverse --border --height=80% --prompt='download> ' \
            --header='Select audio to download (Esc to cancel)')"
        [[ -n "$selected" ]] || return 130
        video_id="${selected##*$'\t'}"
        [[ -n "$video_id" ]] || { print -u2 -- 'yt-ya: could not read selected video ID.'; return 1; }
        target="https://www.youtube.com/watch?v=$video_id"
    else
        target="ytsearch1:$query"
    fi
    print -- "yt-ya: downloading audio as MP3 to $output_dir"
    command yt-dlp --no-warnings --extract-audio --audio-format mp3 --audio-quality 0 \
        --embed-metadata --output "$output_dir/%(title)s.%(ext)s" -- "$target"
}

_yt_ya_play() {
    local mode="$1"; shift
    local query="$*"
    local tmp selected video_id fzf_status preview_flag=""
    local -a results

    if [[ "$mode" == ya && ( "${1:-}" == -d || "${1:-}" == --download ) ]]; then
        shift
        _yt_ya_download "$@"
        return $?
    fi
    if [[ -z "$query" ]]; then
        print -u2 -- "Usage: $mode <search terms>"
        return 2
    fi
    _yt_ya_requirements || return $?

    if (( ! $+commands[fzf] )); then
        if [[ "$mode" == ya ]]; then
            command mpv --no-video -- "ytdl://ytsearch:$query"
        else
            command mpv -- "ytdl://ytsearch:$query"
        fi
        return $?
    fi

    tmp="$(command mktemp)" || return 1
    if ! command yt-dlp --flat-playlist --no-warnings \
        --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(view_count)s\t%(id)s' \
        "ytsearch10:$query" >| "$tmp"; then
        command rm -f -- "$tmp"
        print -u2 -- 'yt-ya: search failed. Check your connection or update yt-dlp.'
        return 1
    fi
    results=("${(@f)$(<"$tmp")}")
    command rm -f -- "$tmp"

    if (( ${#results[@]} == 0 )) || [[ -z "${results[1]}" ]]; then
        print -u2 -- "yt-ya: no results found for: $query"
        return 1
    fi

    [[ "$mode" == ya ]] && preview_flag="--no-video"
    selected="$(printf '%s\n' "${results[@]}" |
        command fzf --delimiter=$'\t' --with-nth=1,2,3,4 \
            --layout=reverse --border --height=80% \
            --prompt="${mode}> " \
            --header="Enter: play | Ctrl-P: ${_YT_YA_PREVIEW_SECONDS}s preview | Esc: cancel" \
            --bind="ctrl-p:execute(mpv --force-window --length=${_YT_YA_PREVIEW_SECONDS} ${preview_flag} -- 'https://www.youtube.com/watch?v={5}')")"
    fzf_status=$?
    if (( fzf_status != 0 )) || [[ -z "$selected" ]]; then
        return 130
    fi
    video_id="${selected##*$'\t'}"
    [[ -n "$video_id" ]] || { print -u2 -- 'yt-ya: could not read selected video ID.'; return 1; }
    if [[ "$mode" == ya ]]; then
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
            print -- 'yt-ya - YouTube search, playback, and audio download'
            print -- 'Usage: yt <query> | ya <query> | ya -d <query|URL> | yt-ya --version'
            print -- 'Playback requires mpv and yt-dlp; download requires yt-dlp and ffmpeg.'
            print -- 'Optional: fzf. Ctrl-P previews 15 seconds; set YT_YA_PREVIEW_SECONDS to change it.'
            print -- 'Default download directory: ~/Music/yt-ya'
            ;;
        --version|-v) print -- "yt-ya ${_YT_YA_VERSION}" ;;
        *) print -u2 -- 'Usage: yt-ya --help | --version'; return 2 ;;
    esac
}
