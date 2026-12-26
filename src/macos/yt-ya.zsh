
# yt-ya v2.3.1 - macOS Zsh integration

_YT_YA_VERSION="2.3.1"
_YT_YA_PREVIEW_SECONDS="${YT_YA_PREVIEW_SECONDS:-15}"
_YT_YA_REPOSITORY="raswi-iwa/yt-ya"
_YT_YA_API_URL="https://api.github.com/repos/${_YT_YA_REPOSITORY}/releases/latest"
_YT_YA_INSTALL_PATH="${${(%):-%x}:A}"
_YT_YA_LATEST_VERSION=""
_YT_YA_LATEST_TAG=""
_YT_YA_LAST_NOTIFIED=0

# ---------------------------------------------------------------------------
# Update cache
# ---------------------------------------------------------------------------

_yt_ya_cache_path() {
    local cache_dir="${XDG_CACHE_HOME:-$HOME/Library/Caches}/yt-ya"

    command mkdir -p -- "$cache_dir" || return 1
    print -r -- "$cache_dir/update-cache.tsv"
}

_yt_ya_save_cache() {
    local checked_at="$1"
    local version="$2"
    local tag="$3"
    local notified_at="${4:-0}"
    local cache_file tmp

    cache_file="$(_yt_ya_cache_path)" || return 1
    tmp="${cache_file}.tmp.$$"

    print -r -- "${checked_at}"$'\t'"${version}"$'\t'"${tag}"$'\t'"${notified_at}" >| "$tmp" || {
        command rm -f -- "$tmp"
        return 1
    }

    command mv -f -- "$tmp" "$cache_file"
}

# ---------------------------------------------------------------------------
# Version comparison
# ---------------------------------------------------------------------------

_yt_ya_version_gt() {
    command python3 -c '
import sys

def version(value):
    try:
        parts = tuple(int(x) for x in value.split("."))
        if len(parts) != 3:
            raise ValueError
        return parts
    except ValueError:
        raise SystemExit(2)

try:
    sys.exit(0 if version(sys.argv[1]) > version(sys.argv[2]) else 1)
except (ValueError, IndexError):
    sys.exit(2)
' "$1" "$2"
}

# ---------------------------------------------------------------------------
# GitHub release lookup
# ---------------------------------------------------------------------------

_yt_ya_get_latest_release() {
    local force="${1:-0}"
    local cache_file now checked_at cached_version cached_tag notified_at
    local response parsed

    _YT_YA_LATEST_VERSION=""
    _YT_YA_LATEST_TAG=""

    cache_file="$(_yt_ya_cache_path)" || return 1
    now="$(command date +%s)"

    # Use cached release information for 24 hours.
    if [[ "$force" != "1" && -f "$cache_file" ]]; then
        IFS=$'\t' read -r checked_at cached_version cached_tag notified_at < "$cache_file"

        if [[ "$checked_at" =~ '^[0-9]+$' &&
              "$cached_version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' &&
              "$cached_tag" =~ '^v?[0-9]+\.[0-9]+\.[0-9]+$' &&
              "$notified_at" =~ '^[0-9]+$' ]] &&
            (( now >= checked_at && now - checked_at < 86400 )); then

            _YT_YA_LATEST_VERSION="$cached_version"
            _YT_YA_LATEST_TAG="$cached_tag"
            _YT_YA_LAST_NOTIFIED="$notified_at"
            return 0
        fi
    fi

    (( $+commands[curl] )) || {
        print -u2 -- 'yt-ya: update checking requires curl.'
        return 1
    }

    (( $+commands[python3] )) || {
        print -u2 -- 'yt-ya: update checking requires python3.'
        return 1
    }

    response="$(command curl -fsSL \
        --connect-timeout 3 \
        --max-time 8 \
        -H 'Accept: application/vnd.github+json' \
        -H 'X-GitHub-Api-Version: 2022-11-28' \
        "$_YT_YA_API_URL" 2>/dev/null)" || {
        print -u2 -- 'yt-ya: could not check GitHub releases.'
        return 1
    }

    parsed="$(print -r -- "$response" | command python3 -c '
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
')" || {
        print -u2 -- 'yt-ya: GitHub returned an invalid release.'
        return 1
    }

    IFS=$'\t' read -r _YT_YA_LATEST_VERSION _YT_YA_LATEST_TAG <<< "$parsed"

    if [[ ! "$_YT_YA_LATEST_VERSION" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ||
          ! "$_YT_YA_LATEST_TAG" =~ '^v?[0-9]+\.[0-9]+\.[0-9]+$' ]]; then
        print -u2 -- 'yt-ya: invalid release information.'
        return 1
    fi

    notified_at=0

    if [[ -f "$cache_file" ]]; then
        IFS=$'\t' read -r checked_at cached_version cached_tag notified_at < "$cache_file"

        if [[ "$cached_version" != "$_YT_YA_LATEST_VERSION" ]]; then
            notified_at=0
        fi

        [[ "$notified_at" =~ '^[0-9]+$' ]] || notified_at=0
    fi

    _YT_YA_LAST_NOTIFIED="$notified_at"

    _yt_ya_save_cache "$now" \
        "$_YT_YA_LATEST_VERSION" \
        "$_YT_YA_LATEST_TAG" \
        "$notified_at"
}

# ---------------------------------------------------------------------------
# Automatic update notification
# ---------------------------------------------------------------------------

_yt_ya_check_update_notification() {
    local now

    _yt_ya_get_latest_release || return 0

    _yt_ya_version_gt "$_YT_YA_LATEST_VERSION" "$_YT_YA_VERSION" || return 0

    now="$(command date +%s)"

    if [[ "$_YT_YA_LAST_NOTIFIED" =~ '^[0-9]+$' ]] &&
        (( now - _YT_YA_LAST_NOTIFIED < 86400 )); then
        return 0
    fi

    print -u2 -- ''
    print -u2 -- "yt-ya: update available: ${_YT_YA_VERSION} -> ${_YT_YA_LATEST_VERSION}"
    print -u2 -- 'Run: yt-ya --check-update'
    print -u2 -- 'Install manually with: yt-ya --update'
    print -u2 -- ''

    _yt_ya_save_cache "$now" \
        "$_YT_YA_LATEST_VERSION" \
        "$_YT_YA_LATEST_TAG" \
        "$now"
}

# ---------------------------------------------------------------------------
# Manual update check
# ---------------------------------------------------------------------------

_yt_ya_check_update() {
    print -- 'yt-ya: checking for updates...'
    print -- ''

    _yt_ya_get_latest_release 1 || return 1

    print -- "Installed version: ${_YT_YA_VERSION}"
    print -- "Latest version:    ${_YT_YA_LATEST_VERSION}"
    print -- ''

    if _yt_ya_version_gt "$_YT_YA_LATEST_VERSION" "$_YT_YA_VERSION"; then
        print -- "Update available: ${_YT_YA_LATEST_TAG}"
        print -- 'Run: yt-ya --update'
    else
        print -- 'yt-ya is up to date.'
    fi
}

# ---------------------------------------------------------------------------
# Manual update installation
# ---------------------------------------------------------------------------

_yt_ya_update() {
    local install_path="$_YT_YA_INSTALL_PATH"
    local install_dir archive extract_dir staged backup member
    local latest_version latest_tag current_mode

    (( $+commands[curl] )) || {
        print -u2 -- 'yt-ya: update installation requires curl.'
        return 1
    }

    (( $+commands[python3] )) || {
        print -u2 -- 'yt-ya: update installation requires python3.'
        return 1
    }

    (( $+commands[unzip] )) || {
        print -u2 -- 'yt-ya: update installation requires unzip.'
        return 1
    }

    if [[ ! -f "$install_path" ]]; then
        print -u2 -- "yt-ya: installation file not found: $install_path"
        return 1
    fi

    print -- 'yt-ya: checking latest stable release...'

    _yt_ya_get_latest_release 1 || return 1

    latest_version="$_YT_YA_LATEST_VERSION"
    latest_tag="$_YT_YA_LATEST_TAG"

    if ! _yt_ya_version_gt "$latest_version" "$_YT_YA_VERSION"; then
        print -- "yt-ya: already up to date (${_YT_YA_VERSION})."
        return 0
    fi

    install_dir="${install_path:h}"

    extract_dir="$(command mktemp -d "${install_dir}/.yt-ya-update.XXXXXX")" || {
        print -u2 -- 'yt-ya: could not create temporary directory.'
        return 1
    }

    archive="$extract_dir/source.zip"
    staged="$extract_dir/yt-ya.zsh"
    backup="${install_path}.backup-${_YT_YA_VERSION}-$(command date +%Y%m%d%H%M%S)"

    print -- "yt-ya: downloading ${latest_tag}..."

    if ! command curl -fL \
        --connect-timeout 5 \
        --max-time 120 \
        "https://github.com/${_YT_YA_REPOSITORY}/archive/refs/tags/${latest_tag}.zip" \
        -o "$archive"; then
        print -u2 -- 'yt-ya: download failed.'
        command rm -rf -- "$extract_dir"
        return 1
    fi

    # Extract only the macOS integration file from the archive.
    if ! command python3 -c '
import sys
import zipfile

archive, destination = sys.argv[1:3]

try:
    with zipfile.ZipFile(archive) as source:
        matches = [
            name for name in source.namelist()
            if name.endswith("/src/macos/yt-ya.zsh")
        ]

        if len(matches) != 1:
            raise ValueError("Expected exactly one macOS source file")

        with source.open(matches[0]) as src, open(destination, "wb") as dst:
            dst.write(src.read())

except Exception as error:
    print("Extraction failed: " + str(error), file=sys.stderr)
    sys.exit(1)
' "$archive" "$staged"; then
        print -u2 -- 'yt-ya: could not extract macOS source.'
        command rm -rf -- "$extract_dir"
        return 1
    fi

    if ! command grep -Fq "_YT_YA_VERSION=\"${latest_version}\"" "$staged"; then
        print -u2 -- 'yt-ya: downloaded file has an unexpected version.'
        command rm -rf -- "$extract_dir"
        return 1
    fi

    if ! command zsh -n "$staged"; then
        print -u2 -- 'yt-ya: downloaded file failed Zsh syntax validation.'
        command rm -rf -- "$extract_dir"
        return 1
    fi

    current_mode="$(command stat -f '%Lp' "$install_path")" || {
        command rm -rf -- "$extract_dir"
        return 1
    }

    command chmod "$current_mode" "$staged" || {
        command rm -rf -- "$extract_dir"
        return 1
    }

    print -- 'yt-ya: creating backup...'

    if ! command cp -p "$install_path" "$backup"; then
        print -u2 -- 'yt-ya: could not create backup.'
        command rm -rf -- "$extract_dir"
        return 1
    fi

    print -- 'yt-ya: installing update...'

    if ! command mv -f "$staged" "$install_path"; then
        print -u2 -- 'yt-ya: installation failed. Restoring backup...'
        command cp -p "$backup" "$install_path"
        command rm -rf -- "$extract_dir"
        return 1
    fi

    if ! command grep -Fq "_YT_YA_VERSION=\"${latest_version}\"" "$install_path" ||
        ! command zsh -n "$install_path"; then
        print -u2 -- 'yt-ya: installed file validation failed. Rolling back...'

        if command cp -p "$backup" "$install_path"; then
            print -- 'yt-ya: previous version restored.'
        else
            print -u2 -- "yt-ya: rollback failed. Backup: $backup"
        fi

        command rm -rf -- "$extract_dir"
        return 1
    fi

    command rm -rf -- "$extract_dir"

    print -- ''
    print -- "yt-ya: successfully updated to ${latest_version}."
    print -- "Backup: ${backup}"
    print -- ''
    print -- 'Reload the integration in your current terminal:'
    print -- "  source \"$install_path\""
}

# ---------------------------------------------------------------------------
# Dependencies
# ---------------------------------------------------------------------------

_yt_ya_requirements() {
    local -a missing=()

    (( $+commands[mpv] )) || missing+=(mpv)
    (( $+commands[yt-dlp] )) || missing+=(yt-dlp)

    if (( ${#missing[@]} )); then
        print -u2 -- "yt-ya: missing required command(s): ${missing[*]}"
        return 127
    fi
}

# ---------------------------------------------------------------------------
# Audio download
# ---------------------------------------------------------------------------

_yt_ya_download() {
    local query="$*" tmp selected video_id target output_dir
    local -a results

    if [[ -z "$query" ]]; then
        print -u2 -- 'Usage: ya --download <search terms|URL>'
        return 2
    fi

    (( $+commands[yt-dlp] )) || {
        print -u2 -- 'yt-ya: download requires yt-dlp.'
        return 127
    }

    (( $+commands[ffmpeg] )) || {
        print -u2 -- 'yt-ya: download requires ffmpeg.'
        return 127
    }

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

        selected="$(printf '%s\n' "${results[@]}" | command fzf \
            --delimiter=$'\t' --with-nth=1,2,3,4 \
            --layout=reverse --border --height=80% \
            --prompt='download> ' \
            --header='Select audio to download (Esc to cancel)')"

        [[ -n "$selected" ]] || return 130

        video_id="${selected##*$'\t'}"
        [[ -n "$video_id" ]] || {
            print -u2 -- 'yt-ya: could not read selected video ID.'
            return 1
        }

        target="https://www.youtube.com/watch?v=$video_id"
    else
        target="ytsearch1:$query"
    fi

    print -- "yt-ya: downloading audio as MP3 to $output_dir"

    command yt-dlp --no-warnings --extract-audio \
        --audio-format mp3 --audio-quality 0 \
        --embed-metadata \
        --output "$output_dir/%(title)s.%(ext)s" -- "$target"
}

# ---------------------------------------------------------------------------
# Playback and search
# ---------------------------------------------------------------------------

_yt_ya_play() {
    local mode="$1"
    shift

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

    _yt_ya_check_update_notification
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

    [[ -n "$video_id" ]] || {
        print -u2 -- 'yt-ya: could not read selected video ID.'
        return 1
    }

    if [[ "$mode" == ya ]]; then
        command mpv --no-video -- "https://www.youtube.com/watch?v=$video_id"
    else
        command mpv -- "https://www.youtube.com/watch?v=$video_id"
    fi
}

# ---------------------------------------------------------------------------
# Public commands
# ---------------------------------------------------------------------------

yt() { _yt_ya_play yt "$@"; }
ya() { _yt_ya_play ya "$@"; }

yt-ya() {
    case "${1:-}" in
        --help|-h)
            print -- 'yt-ya - YouTube search, playback, and audio download'
            print -- ''
            print -- 'Usage:'
            print -- '  yt <search terms>'
            print -- '  ya <search terms>'
            print -- '  ya -d <search terms|URL>'
            print -- '  ya --download <search terms|URL>'
            print -- ''
            print -- 'Updater:'
            print -- '  yt-ya --check-update'
            print -- '  yt-ya --update'
            print -- ''
            print -- 'Interactive controls:'
            print -- '  Enter     Play selected result'
            print -- "  Ctrl-P    Preview for ${_YT_YA_PREVIEW_SECONDS} seconds"
            print -- '  Esc       Cancel'
            print -- ''
            print -- 'Dependencies:'
            print -- '  Required: mpv, yt-dlp'
            print -- '  Optional: fzf, curl, ffmpeg, python3, unzip'
            print -- ''
            print -- 'Environment:'
            print -- '  YT_YA_PREVIEW_SECONDS'
            print -- '  YT_YA_DOWNLOAD_DIR'
            print -- ''
            print -- 'Update notifications:'
            print -- '  Automatically checks at most once every 24 hours.'
            print -- '  Updates are never installed automatically.'
            ;;
        --version|-v)
            print -- "yt-ya ${_YT_YA_VERSION}"
            ;;
        --check-update)
            _yt_ya_check_update
            ;;
        --update)
            _yt_ya_update
            ;;
        *)
            print -u2 -- 'Usage: yt-ya --help | --version | --check-update | --update'
            return 2
            ;;
    esac
}
