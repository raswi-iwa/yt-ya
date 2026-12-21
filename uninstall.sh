#!/usr/bin/env bash
set -euo pipefail
OS="$(uname -s)"
SHELL_NAME="${SHELL##*/}"

if [[ "$OS" == "Darwin" && "$SHELL_NAME" == "zsh" ]]; then
    TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh"
    PROFILE="$HOME/.zshrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh"'
else
    TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"
    PROFILE="$HOME/.bashrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'
fi

[[ ! -f "$TARGET" ]] || rm -- "$TARGET"
if [[ -f "$PROFILE" ]]; then
    tmp="$(mktemp)"
    grep -Fvx "$SOURCE_LINE" "$PROFILE" > "$tmp" || true
    sed '/^# yt-ya helpers$/d' "$tmp" > "${PROFILE}.yt-ya-tmp"
    mv -- "${PROFILE}.yt-ya-tmp" "$PROFILE"
    rm -f -- "$tmp"
fi
printf 'Removed yt-ya integration for %s. Open a new shell to finish.\n' "$OS"
