# yt-ya

Minimal cross-platform command-line YouTube search, playback, and audio-download tool.

**Development version: v2.3.1 (not yet a stable release).**

## Features

- Search YouTube videos directly from the terminal.
- Play videos using MPV.
- Download audio from YouTube.
- Display video information and thumbnail previews.
- Preview videos before playing.
- Cross-platform support for Linux, macOS, and Windows.
- Check for new stable releases.
- Receive update notifications automatically.
- Update yt-ya manually from the terminal.

## Commands

```text
yt <search terms>             Search and play video
ya <search terms>             Search and play video (alias)

yt -d <search terms>          Download audio
ya -d <search terms>          Download audio

yt-ya --version               Show version
yt-ya --help                  Show help
yt-ya --check-update          Check for updates
yt-ya --update                Install the latest stable release
```

## Update System

yt-ya includes a built-in update checker.

### Manual update check

```bash
yt-ya --check-update
```

Checks GitHub Releases for the latest stable version.

### Manual update

```bash
yt-ya --update
```

Downloads and installs the latest stable release.

### Automatic update notification

- Checks for updates when running `yt` or `ya` with a search query.
- Uses a 24-hour cache to avoid unnecessary requests.
- Only displays notifications; it never installs updates automatically.
- Manual update checks bypass the cache.
- Only stable GitHub Releases are considered.
- Prereleases and development branches are excluded.

### Update safety

The updater is designed to:

- Back up the existing script before replacement.
- Validate the downloaded source before installation.
- Verify the installed file after replacement.
- Restore the backup if installation fails.
- Preserve user configuration and download directories.

## Download Behavior

Downloaded audio is saved to the configured download directory.

yt-ya uses yt-dlp for downloading and supports MP3 conversion when the required dependencies are available.

## Platform Support

| Platform | Shell | Status |
|---|---|---|
| Linux | Bash | Tested on Arch Linux |
| macOS | Zsh | Implementation included; native testing pending |
| macOS | Bash | Uses Linux Bash integration; testing pending |
| Windows | PowerShell | Tested |
| Windows | CMD | Not supported |
| WSL | Bash | Supported |

## Requirements

### Linux

- Bash
- curl
- Python 3
- unzip
- yt-dlp
- MPV
- fzf
- chafa
- ffmpeg (for audio conversion)

Arch Linux:

```bash
sudo pacman -S curl python unzip yt-dlp mpv fzf chafa ffmpeg
```

Debian / Ubuntu:

```bash
sudo apt install curl python3 unzip mpv fzf chafa ffmpeg
```

### macOS

- Zsh
- curl
- Python 3
- unzip
- yt-dlp
- MPV
- fzf
- chafa
- ffmpeg

Install dependencies with Homebrew:

```bash
brew install yt-dlp mpv fzf chafa ffmpeg
```

### Windows

- Windows PowerShell
- yt-dlp
- MPV
- fzf
- chafa
- ffmpeg (for audio conversion)

## Installation

### Linux

Clone the repository:

```bash
git clone https://github.com/raswi-iwa/yt-ya.git
cd yt-ya
```

Run the installer:

```bash
bash install.sh
```

### Windows

Clone the repository:

```powershell
git clone https://github.com/raswi-iwa/yt-ya.git
cd yt-ya
```

Run the installer:

```powershell
.\install.ps1
```

## Uninstallation

Use the corresponding uninstall script if it is included in your installation.

## Notes

- yt-ya is a command-line helper, not a standalone media player.
- Playback uses MPV.
- YouTube search and download functionality relies on yt-dlp.
- Some features depend on external command-line tools.
- macOS implementation has not been tested natively.
- The v2.3.1 updater has not yet been tested against a published v2.3.1 GitHub Release.
- v2.3.1 is currently a development version, not a stable release.

## License

MIT License.
