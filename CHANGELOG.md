# Changelog

All notable changes to yt-ya are documented here.

## [2.1.0] - Unreleased

### Added
- Initial cross-platform project layout.
- macOS Zsh integration.
- Windows PowerShell integration.
- Platform-aware installer and uninstaller.
- Documentation for Linux, macOS, Windows, and WSL.

### Compatibility
- Preserves the Linux Bash command names `yt`, `ya`, and `yt-ya`.
- Preserves the Linux Bash install location `~/.config/bash/yt-ya.sh`.
- Keeps `mpv` and `yt-dlp` as required dependencies and `fzf` optional.

### Notes
- macOS and Windows implementations require native-platform testing before a stable release.
- Windows CMD is not supported.
- No media download feature is included.

## [2.0.0] - 2026-12-21

### Added
- Interactive YouTube search with fzf.
- Up to 10 search results with title, duration, and channel.
- `yt-ya --help` and `yt-ya --version`.
- Timestamped backup before replacing an existing Linux integration.

### Compatibility
- `yt` plays video and `ya` plays audio only.
- `mpv` and `yt-dlp` are required; `fzf` is optional.
- Direct playback remains available without fzf.

### Not included
- Media downloading.

## [1.0.0]

- Initial Bash helpers for video and audio playback.
- Basic installer and uninstaller.
