# yt-ya

Minimal cross-platform command-line YouTube search, playback, and audio-download tool.

**Development version: v2.3.0 (not yet a stable release).**

## Features

- Search YouTube videos directly from the terminal.
- Play videos using MPV.
- Play audio only.
- Download audio as MP3.
- Display video metadata (title, duration, channel, views, and ID).
- Interactive video selection using FZF.
- Thumbnail previews in interactive search.
- Preview videos using MPV with `Ctrl-P`.
- Configure preview duration.
- Cross-platform shell integration for Linux, macOS, and Windows.

## Commands

| Command | Description |
|---|---|
| `yt <search terms>` | Search and play video |
| `ya <search terms>` | Search and play audio only |
| `ya -d <search terms\|URL>` | Download audio as MP3 |
| `ya --download <terms\|URL>` | Download audio as MP3 |
| `yt-ya --help` | Show help |
| `yt-ya --version` | Show version |

## Download behavior

When downloading audio:

- A search query opens an interactive FZF selection if FZF is installed.
- Press `Enter` to select a video.
- Press `Esc` to cancel.
- Without FZF, yt-dlp downloads the first search result.
- A direct HTTP(S) URL is downloaded without searching.

### Download directory

Default download location:

- Linux/macOS: `~/Music/yt-ya`
- Windows: `%USERPROFILE%\Music\yt-ya`

You can change the download directory using:

```bash
export YT_YA_DOWNLOAD_DIR="/your/custom/directory"
```

On Windows PowerShell:

```powershell
$env:YT_YA_DOWNLOAD_DIR = "D:\Music\yt-ya"
```

### MP3 conversion

Audio extraction requires `yt-dlp` and `FFmpeg`.

- yt-dlp retrieves the source audio.
- FFmpeg converts it to MP3.
- The selected audio quality controls the MP3 encoding quality, not the quality of the original source.

The project uses `--audio-quality 0` to request the best variable-bitrate quality from the encoder. It cannot restore quality that is missing from the original audio.

## Platform support

| Platform | Shell | Status |
|---|---|---|
| Linux | Bash | Tested on Arch Linux |
| macOS | Zsh | Implementation included; native testing pending |
| macOS | Bash | Uses Linux Bash integration; native testing pending |
| Windows 10/11 | PowerShell | Tested on Windows Terminal |
| Windows CMD | — | Not supported |
| WSL | Bash | Use Linux instructions inside WSL |

## Requirements

### Core dependencies

| Dependency | Purpose |
|---|---|
| MPV | Video and audio playback |
| yt-dlp | YouTube search and media extraction |
| FFmpeg | MP3 conversion |
| FZF | Interactive video selection |
| Chafa | Thumbnail previews in supported terminals |

FZF is optional for basic commands, but required for interactive video selection.

### Preview controls

Inside the FZF interface:

| Key | Action |
|---|---|
| `Ctrl-P` | Play a short MPV preview |
| `Enter` | Select and play the video |
| `Esc` | Exit selection |

The default MPV preview duration is 15 seconds.

Change the duration using:

```bash
export YT_YA_PREVIEW_SECONDS=30
```

On Windows PowerShell:

```powershell
$env:YT_YA_PREVIEW_SECONDS = "30"
```

### Installing dependencies

#### Arch Linux

```bash
sudo pacman -S --needed mpv yt-dlp ffmpeg fzf chafa
```

#### Debian / Ubuntu

```bash
sudo apt update
sudo apt install mpv ffmpeg fzf chafa
```

Install or update yt-dlp using an appropriate current installation method if the distribution package is outdated.

#### macOS

Using Homebrew:

```bash
brew install mpv yt-dlp ffmpeg fzf chafa
```

#### Windows

Use Windows Terminal with PowerShell.

Install dependencies using WinGet:

```powershell
winget install mpv.mpv
winget install yt-dlp.yt-dlp
winget install Gyan.FFmpeg
winget install --id hpjansson.Chafa -e
```

Install FZF using its official Windows installation instructions.

Make sure all dependencies are available in your `PATH`.

**Windows thumbnail preview requires:**

- Windows Terminal with Sixel graphics support.
- Chafa.
- FZF.

PowerShell is the shell used to run yt-ya. Windows Terminal is the terminal application used to display the thumbnail previews.

## Installation

### Linux

Clone the repository:

```bash
git clone https://github.com/raswi-iwa/yt-ya.git
cd yt-ya
```

Run the installer:

```bash
chmod +x install.sh
./install.sh
```

Reload Bash:

```bash
source ~/.bashrc
```

### macOS

Clone the repository:

```bash
git clone https://github.com/raswi-iwa/yt-ya.git
cd yt-ya
```

Run the installer:

```bash
chmod +x install.sh
./install.sh
```

Reload Zsh:

```zsh
source ~/.zshrc
```

Native macOS testing is still pending.

### Windows 10/11

**Use Windows Terminal for installation and everyday use.**

1. Open Windows Terminal.
2. Start a PowerShell session.
3. Navigate to the cloned repository:

```powershell
cd D:\yt-ya
```

If script execution is blocked, run:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Run the installer:

```powershell
.\install.ps1
```

The installer:

- Installs yt-ya under `%LOCALAPPDATA%\yt-ya`.
- Adds the integration to your PowerShell profile.
- Creates a backup when replacing a different existing installation.

Restart Windows Terminal or reload your profile:

```powershell
. $PROFILE
```

## Uninstallation

### Linux / macOS

From the repository directory:

```bash
./uninstall.sh
```

### Windows

Open Windows Terminal with PowerShell, navigate to the repository, and run:

```powershell
.\uninstall.ps1
```

## Notes

- Existing video playback and audio-only playback workflows are preserved.
- Audio downloads use MP3 conversion through FFmpeg.
- MP3 encoding cannot improve the original source quality.
- Windows thumbnail previews require Chafa and a Sixel-compatible Windows Terminal.
- Linux testing has been performed on Arch Linux.
- Windows testing has been performed using PowerShell in Windows Terminal.
- macOS implementation is included, but native testing is pending.
- You are responsible for ensuring that downloaded content complies with applicable copyright laws and YouTube's terms of service.
- MPV requires a supported audio or video output environment.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).