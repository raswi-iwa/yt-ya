#!/usr/bin/env bash
set -euo pipefail

CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bash"
FUNCTIONS_FILE="$CONFIG_DIR/yt-ya.sh"
BASHRC="$HOME/.bashrc"
SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'

if [[ -f "$FUNCTIONS_FILE" ]]; then
    rm -- "$FUNCTIONS_FILE"
    printf 'Removed %s\n' "$FUNCTIONS_FILE"
fi

if [[ -f "$BASHRC" ]]; then
    tmp="$(mktemp)"
    grep -Fvx "$SOURCE_LINE" "$BASHRC" > "$tmp" || true
    sed '/^# yt-ya helpers$/d' "$tmp" > "${BASHRC}.yt-ya-tmp"
    mv -- "${BASHRC}.yt-ya-tmp" "$BASHRC"
    rm -f -- "$tmp"
    printf 'Removed yt-ya loader from %s (if present)\n' "$BASHRC"
fi

printf 'Open a new Bash session or run: source ~/.bashrc\n'
