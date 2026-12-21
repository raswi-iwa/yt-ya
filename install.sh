#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bash"
FUNCTIONS_FILE="$CONFIG_DIR/yt-ya.sh"
BASHRC="$HOME/.bashrc"
SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'

mkdir -p "$CONFIG_DIR"

# Keep a backup before replacing an existing installation.
if [[ -f "$FUNCTIONS_FILE" ]] && ! cmp -s "$SCRIPT_DIR/src/yt-ya.sh" "$FUNCTIONS_FILE"; then
    backup="${FUNCTIONS_FILE}.bak.$(date +%Y%m%d-%H%M%S)"
    cp -p -- "$FUNCTIONS_FILE" "$backup"
    printf 'Backup created: %s\n' "$backup"
fi

install -m 0644 "$SCRIPT_DIR/src/yt-ya.sh" "$FUNCTIONS_FILE"

touch "$BASHRC"
if ! grep -Fqx "$SOURCE_LINE" "$BASHRC"; then
    {
        printf '\n# yt-ya helpers\n'
        printf '%s\n' "$SOURCE_LINE"
    } >> "$BASHRC"
fi

printf 'Installed yt-ya %s to: %s\n' "2.0.0" "$FUNCTIONS_FILE"
printf 'Bash loader checked: %s\n' "$BASHRC"
printf '\nActivate in the current terminal:\n  source ~/.bashrc\n'
printf '\nArch Linux dependencies:\n'
printf '  sudo pacman -S --needed mpv yt-dlp fzf\n'
