
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"
SHELL_NAME="${SHELL##*/}"
VERSION="2.3.0"

backup_if_needed() {
    local source="$1"
    local target="$2"

    if [[ -f "$target" ]] && ! cmp -s "$source" "$target"; then
        cp -p "$target" "${target}.bak.$(date +%Y%m%d-%H%M%S)"
    fi
}

if [[ "$OS" == "Darwin" && "$SHELL_NAME" == "zsh" ]]; then
    SOURCE="$ROOT/src/macos/yt-ya.zsh"
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya"
    TARGET="$CONFIG_DIR/yt-ya.zsh"
    PROFILE="$HOME/.zshrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/yt-ya/yt-ya.zsh"'

elif [[ "$OS" == "Linux" || "$OS" == "Darwin" ]]; then
    SOURCE="$ROOT/src/linux/yt-ya.sh"
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bash"
    TARGET="$CONFIG_DIR/yt-ya.sh"
    PROFILE="$HOME/.bashrc"
    SOURCE_LINE='[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh" ] && source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/yt-ya.sh"'

else
    printf 'Unsupported operating system: %s\nUse install.ps1 on Windows.\n' "$OS" >&2
    exit 1
fi

if [[ ! -f "$SOURCE" ]]; then
    printf 'Source file not found: %s\n' "$SOURCE" >&2
    exit 1
fi

mkdir -p "$CONFIG_DIR"

backup_if_needed "$SOURCE" "$TARGET"
install -m 0644 "$SOURCE" "$TARGET"

touch "$PROFILE"

if ! grep -Fqx "$SOURCE_LINE" "$PROFILE"; then
    printf '\n# yt-ya helpers\n%s\n' "$SOURCE_LINE" >> "$PROFILE"
fi

printf 'Installed yt-ya %s to: %s\n' "$VERSION" "$TARGET"
printf 'Shell profile checked: %s\n' "$PROFILE"
printf 'Download mode requires yt-dlp and ffmpeg; fzf is optional.\n'
printf 'Open a new shell or source the profile to activate.\n'
