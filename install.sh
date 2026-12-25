#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"
SHELL_NAME="${SHELL##*/}"

if [[ "$OS" == "Darwin" && "$SHELL_NAME" == "zsh" ]]; then
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya"
    TARGET="$CONFIG_DIR/yt-ya.zsh"
    PROFILE="$HOME/.zshrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh"'
    mkdir -p "$CONFIG_DIR"
    install -m 0644 "$ROOT/src/macos/yt-ya.zsh" "$TARGET"
elif [[ "$OS" == "Linux" || "$OS" == "Darwin" ]]; then
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bash"
    TARGET="$CONFIG_DIR/yt-ya.sh"
    PROFILE="$HOME/.bashrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'
    mkdir -p "$CONFIG_DIR"
    if [[ -f "$TARGET" ]] && ! cmp -s "$ROOT/src/linux/yt-ya.sh" "$TARGET"; then
        cp -p "$TARGET" "${TARGET}.bak.$(date +%Y%m%d-%H%M%S)"
    fi
    install -m 0644 "$ROOT/src/linux/yt-ya.sh" "$TARGET"
else
    printf 'Unsupported operating system: %s\nUse install.ps1 on Windows.\n' "$OS" >&2
    exit 1
fi

touch "$PROFILE"
if ! grep -Fqx "$SOURCE_LINE" "$PROFILE"; then
    printf '\n# yt-ya helpers\n%s\n' "$SOURCE_LINE" >> "$PROFILE"
fi
printf 'Installed yt-ya 2.2.0 to: %s\n' "$TARGET"
printf 'Shell profile checked: %s\n' "$PROFILE"
printf 'Download mode also requires yt-dlp and ffmpeg; fzf is optional.
Open a new shell or source the profile to activate.\n'
