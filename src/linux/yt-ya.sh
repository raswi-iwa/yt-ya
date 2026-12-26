
# yt-ya v2.3.1 - Linux Bash integration

_YT_YA_VERSION="2.3.1"
_YT_YA_PREVIEW_SECONDS="${YT_YA_PREVIEW_SECONDS:-15}"
_YT_YA_REPOSITORY="raswi-iwa/yt-ya"
_YT_YA_API_URL="https://api.github.com/repos/${_YT_YA_REPOSITORY}/releases/latest"

_YT_YA_INSTALL_PATH="$(
    cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null &&
    printf '%s/%s\n' "$(pwd -P)" "$(basename -- "${BASH_SOURCE[0]}")"
)"

# --------------------------------------------------
# Update Cache
# --------------------------------------------------

_yt_ya_cache_path() {
    local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/yt-ya"

    mkdir -p -- "$cache_dir" || return 1
    printf '%s/update-cache.tsv\n' "$cache_dir"
}

_yt_ya_save_cache() {
    local checked_at="$1"
    local version="$2"
    local tag="$3"
    local notified_at="${4:-0}"
    local cache_file tmp

    cache_file="$(_yt_ya_cache_path)" || return 1
    tmp="$(mktemp "${cache_file}.XXXXXX")" || return 1

    printf '%s\t%s\t%s\t%s\n' \
        "$checked_at" "$version" "$tag" "$notified_at" >"$tmp" || {
        rm -f -- "$tmp"
        return 1
    }

    chmod 600 "$tmp"
    mv -f -- "$tmp" "$cache_file"
}

# --------------------------------------------------
# Version Comparison
# --------------------------------------------------

_yt_ya_version_gt() {
    python3 -c '
import sys

def parse(version):
    return tuple(int(part) for part in version.split("."))

try:
    sys.exit(0 if parse(sys.argv[1]) > parse(sys.argv[2]) else 1)
except (ValueError, IndexError):
    sys.exit(1)
' "$1" "$2"
}

# --------------------------------------------------
# Latest Stable Release
# --------------------------------------------------

_yt_ya_get_latest_release() {
    local force="${1:-0}"
    local cache_file now checked_at cached_version cached_tag notified_at
    local response parsed

    _YT_YA_LATEST_VERSION=""
    _YT_YA_LATEST_TAG=""

    cache_file="$(_yt_ya_cache_path)" || return 1
    now="$(date +%s)"

    if [[ "$force" != "1" && -f "$cache_file" ]]; then
        IFS=$'\t' read -r \
            checked_at cached_version cached_tag notified_at <"$cache_file"

        if [[ "$checked_at" =~ ^[0-9]+$ &&
              "$cached_version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ &&
              "$cached_tag" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ &&
              "$notified_at" =~ ^[0-9]+$ ]] &&
           ((now >= checked_at && now - checked_at < 86400)); then

            _YT_YA_LATEST_VERSION="$cached_version"
            _YT_YA_LATEST_TAG="$cached_tag"
            _YT_YA_LAST_NOTIFIED="$notified_at"
            return 0
        fi
    fi

    if ! command -v curl >/dev/null 2>&1; then
        printf 'yt-ya: update check requires curl.\n' >&2
        return 1
    fi

    if ! command -v python3 >/dev/null 2>&1; then
        printf 'yt-ya: update check requires python3.\n' >&2
        return 1
    fi

    response="$(curl -fsSL \
        --connect-timeout 3 \
        --max-time 8 \
        -H 'Accept: application/vnd.github+json' \
        -H 'X-GitHub-Api-Version: 2022-11-28' \
        "$_YT_YA_API_URL" 2>/dev/null)" || {
        printf 'yt-ya: could not check GitHub releases.\n' >&2
        return 1
    }

    parsed="$(
        python3 -c '
import json
import re
import sys

try:
    release = json.load(sys.stdin)

    if release.get("draft") or release.get("prerelease"):
        raise ValueError("Not a stable release")

    tag = release.get("tag_name", "")
    match = re.fullmatch(r"v?(\d+\.\d+\.\d+)", tag)

    if not match:
        raise ValueError("Invalid release tag")

    print(match.group(1) + "\t" + tag)

except Exception as error:
    print("Invalid GitHub release: " + str(error), file=sys.stderr)
    sys.exit(1)
' <<<"$response"
    )" || {
        printf 'yt-ya: GitHub returned an invalid release.\n' >&2
        return 1
    }

    IFS=$'\t' read -r _YT_YA_LATEST_VERSION _YT_YA_LATEST_TAG <<<"$parsed"

    if [[ ! "$_YT_YA_LATEST_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ||
          ! "$_YT_YA_LATEST_TAG" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        printf 'yt-ya: invalid release information.\n' >&2
        return 1
    fi

    notified_at=0

    if [[ -f "$cache_file" ]]; then
        IFS=$'\t' read -r \
            checked_at cached_version cached_tag notified_at <"$cache_file"

        if [[ "$cached_version" != "$_YT_YA_LATEST_VERSION" ]]; then
            notified_at=0
        fi

        [[ "$notified_at" =~ ^[0-9]+$ ]] || notified_at=0
    fi

    _YT_YA_LAST_NOTIFIED="$notified_at"

    _yt_ya_save_cache \
        "$now" \
        "$_YT_YA_LATEST_VERSION" \
        "$_YT_YA_LATEST_TAG" \
        "$notified_at"
}

# --------------------------------------------------
# Automatic Update Notification
# --------------------------------------------------

_yt_ya_check_update_notification() {
    local now

    _yt_ya_get_latest_release || return 0

    if ! _yt_ya_version_gt \
        "$_YT_YA_LATEST_VERSION" "$_YT_YA_VERSION"; then
        return 0
    fi

    now="$(date +%s)"

    if [[ "${_YT_YA_LAST_NOTIFIED:-0}" =~ ^[0-9]+$ ]] &&
       ((now >= _YT_YA_LAST_NOTIFIED)) &&
       ((now - _YT_YA_LAST_NOTIFIED < 86400)); then
        return 0
    fi

    printf '\n'
    printf 'yt-ya: update available: %s -> %s\n' \
        "$_YT_YA_VERSION" "$_YT_YA_LATEST_VERSION" >&2
    printf 'Run: yt-ya --check-update\n' >&2
    printf 'Install manually with: yt-ya --update\n\n' >&2

    _yt_ya_save_cache \
        "$now" \
        "$_YT_YA_LATEST_VERSION" \
        "$_YT_YA_LATEST_TAG" \
        "$now"
}
# --------------------------------------------------
# Manual Update Check
# --------------------------------------------------

_yt_ya_check_update() {
    printf 'yt-ya: checking for updates...\n\n'

    _yt_ya_get_latest_release 1 || return 1

    printf 'Installed version: %s\n' "$_YT_YA_VERSION"
    printf 'Latest version:    %s\n\n' "$_YT_YA_LATEST_VERSION"

    if _yt_ya_version_gt "$_YT_YA_LATEST_VERSION" "$_YT_YA_VERSION"; then
        printf 'Update available!\n'
        printf 'Run: yt-ya --update\n'
    else
        printf 'yt-ya is up to date.\n'
    fi
}

# --------------------------------------------------
# Manual Update Installation
# --------------------------------------------------

_yt_ya_update() {
    local archive_url archive entry temp_dir staged backup
    local now expected_version actual_version

    if [[ ! -f "$_YT_YA_INSTALL_PATH" ]]; then
        printf 'yt-ya: cannot locate installed script:\n%s\n' \
            "$_YT_YA_INSTALL_PATH" >&2
        return 1
    fi

    for dependency in curl python3 unzip; do
        if ! command -v "$dependency" >/dev/null 2>&1; then
            printf 'yt-ya: update requires %s.\n' "$dependency" >&2
            return 127
        fi
    done

    printf 'yt-ya: checking latest stable release...\n'

    _yt_ya_get_latest_release 1 || return 1

    expected_version="$_YT_YA_LATEST_VERSION"

    printf 'Installed version: %s\n' "$_YT_YA_VERSION"
    printf 'Latest version:    %s\n\n' "$expected_version"

    if ! _yt_ya_version_gt "$expected_version" "$_YT_YA_VERSION"; then
        printf 'yt-ya is already up to date.\n'
        return 0
    fi

    temp_dir="$(mktemp -d)" || return 1
    staged=""

    archive="$temp_dir/source.zip"
    archive_url="https://github.com/${_YT_YA_REPOSITORY}/archive/refs/tags/${_YT_YA_LATEST_TAG}.zip"

    printf 'yt-ya: downloading %s...\n' "$_YT_YA_LATEST_TAG"

    if ! curl -fL \
        --connect-timeout 5 \
        --max-time 120 \
        "$archive_url" \
        -o "$archive"; then
        printf 'yt-ya: download failed.\n' >&2
        rm -rf -- "$temp_dir"
        return 1
    fi

    entry="$(
        unzip -Z1 "$archive" |
        grep -E '^yt-ya-[^/]+/src/linux/yt-ya\.sh$' |
        head -n 1
    )"

    if [[ -z "$entry" ]]; then
        printf 'yt-ya: Linux source file not found in release archive.\n' >&2
        rm -rf -- "$temp_dir"
        return 1
    fi

    staged="$(mktemp "${_YT_YA_INSTALL_PATH}.update.XXXXXX")" || {
        rm -rf -- "$temp_dir"
        return 1
    }

    if ! unzip -p "$archive" "$entry" >"$staged"; then
        printf 'yt-ya: could not extract update.\n' >&2
        rm -f -- "$staged"
        rm -rf -- "$temp_dir"
        return 1
    fi

    actual_version="$(
        sed -n 's/^_YT_YA_VERSION="\([0-9.]*\)"$/\1/p' "$staged" |
        head -n 1
    )"

    if [[ "$actual_version" != "$expected_version" ]]; then
        printf 'yt-ya: downloaded version does not match release tag.\n' >&2
        rm -f -- "$staged"
        rm -rf -- "$temp_dir"
        return 1
    fi

    if ! bash -n "$staged"; then
        printf 'yt-ya: downloaded script contains syntax errors.\n' >&2
        rm -f -- "$staged"
        rm -rf -- "$temp_dir"
        return 1
    fi

    chmod --reference="$_YT_YA_INSTALL_PATH" "$staged" 2>/dev/null ||
        chmod 644 "$staged"

    backup="${_YT_YA_INSTALL_PATH}.backup.$(date +%Y%m%d-%H%M%S).$$"

    if ! cp -p -- "$_YT_YA_INSTALL_PATH" "$backup"; then
        printf 'yt-ya: could not create backup.\n' >&2
        rm -f -- "$staged"
        rm -rf -- "$temp_dir"
        return 1
    fi

    printf 'yt-ya: backup created:\n%s\n' "$backup"

    if ! mv -f -- "$staged" "$_YT_YA_INSTALL_PATH"; then
        printf 'yt-ya: installation failed. Restoring backup...\n' >&2

        if cp -p -- "$backup" "$_YT_YA_INSTALL_PATH"; then
            printf 'yt-ya: previous version restored.\n' >&2
        else
            printf 'yt-ya: rollback failed. Backup remains at:\n%s\n' \
                "$backup" >&2
        fi

        rm -f -- "$staged"
        rm -rf -- "$temp_dir"
        return 1
    fi
    if ! bash -n "$_YT_YA_INSTALL_PATH" ||
       ! grep -Fqx "_YT_YA_VERSION=\"$expected_version\"" \
            "$_YT_YA_INSTALL_PATH"; then

        printf 'yt-ya: post-install validation failed. Rolling back...\n' >&2

        if cp -p -- "$backup" "$_YT_YA_INSTALL_PATH"; then
            printf 'yt-ya: previous version restored.\n' >&2
        else
            printf 'yt-ya: rollback failed. Backup remains at:\n%s\n' \
                "$backup" >&2
        fi

        rm -rf -- "$temp_dir"
        return 1
    fi

    rm -rf -- "$temp_dir"

    printf '\n'
    printf 'yt-ya successfully updated to %s.\n' "$expected_version"
    printf 'Backup: %s\n' "$backup"
    printf 'Reload the script in your shell:\n'
    printf '  source "%s"\n' "$_YT_YA_INSTALL_PATH"
}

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

    # Automatic update check, cached for 24 hours.
    _yt_ya_check_update_notification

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
yt-ya v2.3.1

Usage:
  yt <search terms>             Search and play video
  ya <search terms>             Search and play audio
  ya -d <search terms|URL>      Download audio as MP3
  ya --download <terms|URL>     Download audio as MP3

Updater:
  yt-ya --check-update          Check latest stable release
  yt-ya --update                Download and install update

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
    python3   Update checking
    unzip     Update installation

Environment:
  YT_YA_PREVIEW_SECONDS      Preview duration (default: 15)
  YT_YA_DOWNLOAD_DIR         MP3 download directory

Update notifications:
  Automatically checks at most once every 24 hours.
  Updates are never installed automatically.
EOF
            ;;

        --check-update)
            _yt_ya_check_update
            ;;

        --update)
            _yt_ya_update
            ;;

        *)
            printf 'Usage: yt-ya --help | --version | --check-update | --update\n' >&2
            return 2
            ;;
    esac
}
