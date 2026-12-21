#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bash"
FUNCTIONS_FILE="$CONFIG_DIR/yt-ya.sh"
BASHRC="$HOME/.bashrc"
SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'

mkdir -p "$CONFIG_DIR"
install -m 0644 "$SCRIPT_DIR/src/yt-ya.sh" "$FUNCTIONS_FILE"

touch "$BASHRC"
if ! grep -Fqx "$SOURCE_LINE" "$BASHRC"; then
    {
        printf '\n# yt-ya helpers\n'
        printf '%s\n' "$SOURCE_LINE"
    } >> "$BASHRC"
fi

printf 'Installed functions to: %s\n' "$FUNCTIONS_FILE"
printf 'Added loader to: %s\n' "$BASHRC"
printf '\nRun this to activate now:\n  source ~/.bashrc\n'
printf 'Dependencies on Arch Linux:\n  sudo pacman -S --needed mpv yt-dlp\n'
