# Changelog

All notable changes to yt-ya are documented here.

## [2.3.0] - Unreleased

### Added
- Display video metadata (title, duration, channel, views, and ID).
- Add thumbnail previews in interactive fzf search.
- Add a 15-second MPV preview on Ctrl-P in fzf.
- Configure preview duration with `YT_YA_PREVIEW_SECONDS`.

### Preserved
- Existing video playback, audio-only playback, and MP3 download workflows.

## [2.2.0] - Unreleased

### Added
- `ya -d <query|URL>` and `ya --download <query|URL>` to download audio as MP3.
- Interactive selection of up to 10 search results when fzf is available.
- Direct URL downloads and first-result search fallback when fzf is unavailable.
- Default output directory under the user's Music folder, configurable with `YT_YA_DOWNLOAD_DIR`.
- FFmpeg dependency checks for audio extraction.

### Compatibility
- Existing `yt` and `ya` playback commands remain available.
- Playback still requires MPV and yt-dlp; audio download requires yt-dlp and FFmpeg.
- macOS and Windows implementations remain pending native-platform testing.

## [2.1.0] - Unreleased

### Added
- Initial cross-platform project layout.
- macOS Zsh integration.
- Windows PowerShell integration.
- Platform-aware installer and uninstaller.
- Documentation for Linux, macOS, Windows, and WSL.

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

## [1.0.0]

- Initial Bash helpers for video and audio playback.
