# Changelog

All notable changes to **yt-ya** are documented in this file.

This project follows a simple versioning scheme: `MAJOR.MINOR.PATCH`.

## [2.0.0] - 2026-12-21

### Added
- Interactive YouTube search using `fzf`.
- Display up to 10 search results, including title, duration, and channel.
- Select a result with the keyboard and play it using MPV.
- `yt-ya --help` command for usage and dependency information.
- `yt-ya --version` command to display the installed version.

### Changed
- `yt` continues to search and play video with MPV.
- `ya` continues to search and play audio only with MPV.
- The installer now creates a timestamped backup before replacing an existing installed function file.

### Compatibility
- `mpv` and `yt-dlp` are required.
- `fzf` is optional. If it is unavailable, `yt` and `ya` retain the direct-search playback behavior.
- Existing `yt` and `ya` command names are preserved.

### Not included
- Media downloading is intentionally not included in this release.

---

## [1.0.0]

Initial release.

- `yt <search terms>` to search and play YouTube video with MPV.
- `ya <search terms>` to search and play audio only with MPV.
- Bash installer and uninstaller.
