# yt-ya

Minimal cross-platform command-line YouTube search and playback helpers.

**Current release target: v2.1.0**

## Commands

```text
yt <search terms>       Search and play video
ya <search terms>       Search and play audio only
yt-ya --help            Show help
yt-ya --version         Show version
```

When `fzf` is installed, the commands show up to 10 search results for interactive selection. Press Enter to play or Esc to cancel. Without `fzf`, direct MPV/yt-dlp playback is used.

This project does not download media.

## Platform support

| Platform | Shell integration | Status in this release |
|---|---|---|
| Linux distributions | Bash | Supported by implementation; tested syntax |
| macOS | Zsh | Implementation included; requires testing on macOS |
| macOS | Bash | Uses Linux Bash integration; requires testing on macOS |
| Windows 10/11 | PowerShell | Implementation included; requires testing on Windows |
| Windows CMD | — | Not supported |
| WSL | Bash | Use Linux instructions inside WSL |

Platform availability is not the same as a completed runtime test. See the release notes and test checklist.

## Dependencies

Required on every platform:
- MPV
- yt-dlp

Optional:
- fzf (interactive result selection)

### Arch Linux / CachyOS

```bash
sudo pacman -S --needed mpv yt-dlp fzf
```

### Debian / Ubuntu

```bash
sudo apt update
sudo apt install mpv fzf
```

Install or update `yt-dlp` using a current method documented by the yt-dlp project if the distribution package is too old.

### macOS

Using Homebrew:

```bash
brew install mpv yt-dlp fzf
```

### Windows

Install MPV, yt-dlp, and optionally fzf, then ensure their executable directories are on `PATH`. For example, with WinGet where package IDs are available:

```powershell
winget install mpv.mpv
winget install yt-dlp.yt-dlp
```

Install fzf using its official Windows installation instructions.

## Install

### Linux (Bash)

```bash
chmod +x install.sh
./install.sh
source ~/.bashrc
```

The Linux installer retains the v2.0.0 integration path: `~/.config/bash/yt-ya.sh`, and adds a guarded loader line to `~/.bashrc`. Existing installed function files are backed up before replacement.

### macOS (Zsh)

```zsh
chmod +x install.sh
./install.sh
source ~/.zshrc
```

The installer selects the Zsh integration when running on macOS with Zsh as the login shell.

### Windows (PowerShell)

Open PowerShell in the project directory:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\install.ps1
. $PROFILE
```

The installer copies the integration to `%LOCALAPPDATA%\yt-ya` and adds a source line to the current PowerShell profile if it is not already present. Review the script before running it.

## Uninstall

Linux/macOS:

```bash
./uninstall.sh
```

Windows PowerShell:

```powershell
.\uninstall.ps1
```

## Compatibility notes

- The original `yt` and `ya` command names and basic playback behavior are retained.
- Linux Bash keeps the same install target used by v2.0.0.
- macOS Zsh and Windows PowerShell use native shell integrations.
- Windows CMD is not supported in this release.
- MPV playback requires an available audio/video output on the machine. A headless server can still search, but local playback needs a usable output or a separate remote-playback design.
- YouTube availability and yt-dlp compatibility can change over time.

## Development status

The Linux Bash integration is the compatibility baseline. macOS and Windows implementations are included but must be tested on their native operating systems before being advertised as fully verified.

## License

MIT. See [LICENSE](LICENSE).
