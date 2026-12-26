# Changelog

All notable changes to yt-ya are documented here.

## [2.3.1] - 2026-12-26

### Added
- Added manual update check with `yt-ya --check-update`.
- Added manual update installation with `yt-ya --update`.
- Added automatic update notifications when searching with `yt` or `ya`.
- Added a 24-hour update check cache.
- Added GitHub Releases integration for stable version detection.
- Added cross-platform updater implementations for Linux, macOS, and Windows.
- Added backup and rollback mechanisms during updates.
- Added downloaded source validation before installation.

### Compatibility
- Linux updater tested on Arch Linux.
- Windows updater tested with PowerShell.
- macOS updater implementation included but not tested natively.
- Only stable GitHub Releases are considered.
- Updates are never installed automatically.

### Preserved
- Existing YouTube search and playback functionality.
- Audio download functionality.
- Existing user configuration and download directory behavior.

## [2.3.0]

### Added
- Added video metadata display.
- Added thumbnail previews.
- Added video preview functionality.
- Improved terminal playback experience.

### Fixed
- Various playback and terminal behavior improvements.

### Compatibility
- Linux and Windows support.

## [2.2.0] - Unreleased

### Added
- Previous development improvements.

## [2.1.0] - Unreleased

### Added
- Previous development improvements.

## [2.0.0]

- Major improvements to the yt-ya command-line tool.

## [1.0.0]

- Initial release.
