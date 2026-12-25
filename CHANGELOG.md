# Changelog

All notable changes to yt-ya are documented in this file.

## [2.3.0] - Unreleased

### Added
- Display video metadata (title, duration, channel, views, and ID).
- Add thumbnail previews in interactive FZF search.
- Add Windows thumbnail previews using Chafa Sixel graphics.
- Add a 15-second MPV preview on `Ctrl-P` in FZF.
- Configure preview duration with `YT_YA_PREVIEW_SECONDS`.

### Fixed
- Fix Zsh reserved variable conflicts.
- Fix URL wildcard expansion in FZF preview commands.
- Fix Linux thumbnail preview compatibility when using Fish as the parent terminal.
- Fix installer shebang handling.
- Fix thumbnail cleanup when exiting FZF with `Esc`.

### Compatibility
- Linux tested on Arch Linux.
- Windows tested with PowerShell and Windows Terminal.
- macOS implementation included; native testing pending.
- Windows thumbnail previews require Chafa and a Sixel-compatible terminal.

### Preserved
- Existing video playback workflow.
- Existing audio-only playback workflow.
- Existing MP3 download workflow.

## [2.2.0] - Unreleased

### Added
- `ya -d <query|URL>` and `ya --download <query|URL>` to download audio as MP3.
- Interactive selection of up to 10 search results when FZF is available.
- Direct URL downloads and first-result search fallback when FZF is unavailable.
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
- Interactive YouTube search with FZF.
- Up to 10 search results with title, duration, and channel.
- `yt-ya --help` and `yt-ya --version`.
- Timestamped backup before replacing an existing Linux integration.

### Compatibility
- `yt` plays video and `ya` plays audio only.
- MPV and yt-dlp are required; FZF is optional.
- Direct playback remains available without FZF.

## [1.0.0]

- Initial Bash helpers for video and audio playback.