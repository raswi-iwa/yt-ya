
# yt-ya v2.3.0 - Linux Bash integration

_YT_YA_VERSION="2.3.0"
_YT_YA_PREVIEW_SECONDS="${YT_YA_PREVIEW_SECONDS:-15}"

# --------------------------------------------------
# Requirements
# --------------------------------------------------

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

# --------------------------------------------------
# Kitty Graphics Cleanup
# --------------------------------------------------

_yt_ya_clear_thumbnail() {
    if [[ -n "${KITTY_WINDOW_ID:-}" && -w /dev/tty ]]; then
        printf '\033_Ga=d,d=A\033\\' > /dev/tty
    fi
}

# --------------------------------------------------
# FZF Thumbnail Preview
# --------------------------------------------------

_YT_YA_THUMBNAIL_PREVIEW='
    video_id={5}

    if ! command -v chafa >/dev/null 2>&1 ||
       ! command -v curl >/dev/null 2>&1; then
        echo "Thumbnail membutuhkan chafa dan curl."
        exit 0
    fi

    img=$(mktemp) || exit 1
    found=0

    for quality in maxresdefault sddefault hqdefault mqdefault default; do
        url="https://i.ytimg.com/vi/${video_id}/${quality}.jpg"

        if curl -fsSL --max-time 10 "$url" -o "$img" 2>/dev/null; then
            chafa --format kitty \
                --size="${FZF_PREVIEW_COLUMNS:-70}x${FZF_PREVIEW_LINES:-25}" \
                "$img"
            found=1
            break
        fi
    done

    if ((found == 0)); then
        echo "Thumbnail tidak tersedia."
    fi

    rm -f -- "$img"
'

# --------------------------------------------------
# Download MP3
# --------------------------------------------------

_yt_ya_download() {
    local query="$*"
    local tmp selected video_id target output_dir fzf_status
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
            --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(view_count)s\t%(id)s' \
            "ytsearch10:$query" >"$tmp"; then
            rm -f -- "$tmp"
            printf 'yt-ya: search failed. Check your connection or update yt-dlp.\n' >&2
            return 1
        fi

        mapfile -t results <"$tmp"
        rm -f -- "$tmp"

        if ((${#results[@]} == 0)); then
            printf 'yt-ya: no results found for: %s\n' "$query" >&2
            return 1
        fi

        selected="$(
            printf '%s\n' "${results[@]}" |
            fzf --delimiter=$'\t' --with-nth=1,2,3,4 \
                --layout=reverse --border --height=80% \
                --prompt="download> " \
                --header="Enter: download MP3 | Esc: cancel" \
                --preview="bash -c '$_YT_YA_THUMBNAIL_PREVIEW'" \
                --preview-window='right:45%:wrap'
        )"

        fzf_status=$?
        _yt_ya_clear_thumbnail

        if ((fzf_status != 0)) || [[ -z "$selected" ]]; then
            return 130
        fi

        video_id="${selected##*$'\t'}"

        if [[ -z "$video_id" ]]; then
            printf 'yt-ya: could not read selected video ID.\n' >&2
            return 1
        fi

        target="https://www.youtube.com/watch?v=$video_id"

    else
        target="ytsearch1:$query"
    fi

    printf 'yt-ya: downloading audio as MP3 to %s\n' "$output_dir"

    yt-dlp --no-warnings \
        --extract-audio \
        --audio-format mp3 \
        --audio-quality 0 \
        --embed-metadata \
        --output "$output_dir/%(title)s.%(ext)s" \
        -- "$target"
}

# --------------------------------------------------
# Search and Playback
# --------------------------------------------------

_yt_ya_play() {
    local mode="$1"
    shift

    local query="$*"
    local tmp selected video_id fzf_status preview_flag=""
    local -a results=()

    if [[ "$mode" == "ya" &&
        ( "${1:-}" == "-d" || "${1:-}" == "--download" ) ]]; then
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
        --print $'%(title)s\t%(duration_string)s\t%(channel)s\t%(view_count)s\t%(id)s' \
        "ytsearch10:$query" >"$tmp"; then
        rm -f -- "$tmp"
        printf 'yt-ya: search failed. Check your connection or update yt-dlp.\n' >&2
        return 1
    fi

    mapfile -t results <"$tmp"
    rm -f -- "$tmp"

    if ((${#results[@]} == 0)); then
        printf 'yt-ya: no results found for: %s\n' "$query" >&2
        return 1
    fi

    [[ "$mode" == "ya" ]] && preview_flag="--no-video"

    selected="$(
        printf '%s\n' "${results[@]}" |
        fzf --delimiter=$'\t' --with-nth=1,2,3,4 \
            --layout=reverse --border --height=80% \
            --prompt="${mode}> " \
            --header="Enter: play | Ctrl-P: ${_YT_YA_PREVIEW_SECONDS}s preview | Esc: cancel" \
            --preview="bash -c '$_YT_YA_THUMBNAIL_PREVIEW'" \
            --preview-window='right:45%:wrap' \
            --bind="ctrl-p:execute(mpv --force-window --length=${_YT_YA_PREVIEW_SECONDS} ${preview_flag} -- 'https://www.youtube.com/watch?v={5}')"
    )"

    fzf_status=$?
    _yt_ya_clear_thumbnail

    if ((fzf_status != 0)) || [[ -z "$selected" ]]; then
        return 130
    fi

    video_id="${selected##*$'\t'}"

    if [[ -z "$video_id" ]]; then
        printf 'yt-ya: could not read selected video ID.\n' >&2
        return 1
    fi

    if [[ "$mode" == "ya" ]]; then
        mpv --no-video -- "https://www.youtube.com/watch?v=$video_id"
    else
        mpv -- "https://www.youtube.com/watch?v=$video_id"
    fi
}

# --------------------------------------------------
# Public Commands
# --------------------------------------------------

yt() {
    _yt_ya_play yt "$@"
}

ya() {
    _yt_ya_play ya "$@"
}

yt-ya() {
    case "${1:-}" in
        --version|-v)
            printf 'yt-ya %s\n' "$_YT_YA_VERSION"
            ;;

        --help|-h)
            cat <<'EOF'
yt-ya v2.3.0

Usage:
  yt <search terms>          Search and play video
  ya <search terms>          Search and play audio
  ya -d <search terms|URL>   Download audio as MP3
  ya --download <query|URL>  Download audio as MP3

Interactive controls:
  Enter     Play selected result
  Ctrl-P    Preview for configured duration
  Esc       Cancel

Dependencies:
  Required:
    mpv
    yt-dlp

  Optional:
    fzf       Interactive search
    chafa     Thumbnail preview
    curl      Download thumbnails
    ffmpeg    MP3 download

Environment:
  YT_YA_PREVIEW_SECONDS      Preview duration (default: 15)
  YT_YA_DOWNLOAD_DIR         MP3 download directory
EOF
            ;;

        *)
            printf 'Usage: yt-ya --help | --version\n' >&2
            return 2
            ;;
    esac
}
