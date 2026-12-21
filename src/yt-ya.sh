# yt-ya: small Bash helpers for searching YouTube with yt-dlp + mpv.
# Source this file from ~/.bashrc.

yt() {
    if ! command -v mpv >/dev/null 2>&1 || ! command -v yt-dlp >/dev/null 2>&1; then
        printf 'yt-ya: install mpv and yt-dlp first.\n' >&2
        return 127
    fi
    if [ "$#" -eq 0 ]; then
        printf 'Usage: yt <search terms>\n' >&2
        return 2
    fi
    mpv -- ytdl://ytsearch:"$*"
}

ya() {
    if ! command -v mpv >/dev/null 2>&1 || ! command -v yt-dlp >/dev/null 2>&1; then
        printf 'yt-ya: install mpv and yt-dlp first.\n' >&2
        return 127
    fi
    if [ "$#" -eq 0 ]; then
        printf 'Usage: ya <search terms>\n' >&2
        return 2
    fi
    mpv --no-video -- ytdl://ytsearch:"$*"
}
