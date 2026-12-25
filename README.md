# yt-ya

Minimal cross-platform command-line YouTube search, playback, and audio-download helpers.

**Development version: v2.3.0 (not yet a stable release).**

## Commands

```text
yt <search terms>             Search and play video
ya <search terms>             Search and play audio only
ya -d <search terms|URL>      Download audio as MP3
ya --download <terms|URL>    Download audio as MP3
yt-ya --help                  Show help
yt-ya --version               Show version
```

For downloads, a search query opens an interactive list when `fzf` is installed. Choose a result and press Enter; Esc cancels. Without `fzf`, yt-dlp downloads the first search result. A direct HTTP(S) URL is downloaded without searching.

Downloaded files are saved by default to `~/Music/yt-ya` on Linux/macOS and the user's Music folder under `yt-ya` on Windows. Set `YT_YA_DOWNLOAD_DIR` to override the directory on any platform.

Audio extraction to MP3 requires `yt-dlp` and `ffmpeg`. `yt-dlp` obtains the source audio; FFmpeg converts it to MP3. `--audio-quality 0` asks for the best variable bitrate quality available from the conversion encoder. This does not improve the quality of the original source.

## Platform support

| Platform | Shell integration | Status |
|---|---|---|
| Linux distributions | Bash | Implementation included; syntax-tested |
| macOS | Zsh | Implementation included; native testing required |
| macOS | Bash | Uses Linux Bash integration; native testing required |
| Windows 10/11 | PowerShell | Implementation included; native testing required |
| Windows CMD | — | Not supported |
| WSL | Bash | Use Linux instructions inside WSL |

## Dependencies

Playback requires `mpv` and `yt-dlp`. Download requires `yt-dlp` and `ffmpeg`. `fzf` is optional. In the interactive search picker, press `Ctrl-P` to play a 15-second preview in MPV. Search results include title, duration, channel, and view count. Set `YT_YA_PREVIEW_SECONDS` to change the preview duration.

### Arch Linux / CachyOS

```bash
sudo pacman -S --needed mpv yt-dlp ffmpeg fzf
```

### Debian / Ubuntu

```bash
sudo apt update
sudo apt install mpv ffmpeg fzf
```

Install or update `yt-dlp` using a current method documented by the yt-dlp project if the distribution package is too old.

### macOS

```bash
brew install mpv yt-dlp ffmpeg fzf
```

### Windows

Install MPV, yt-dlp, FFmpeg, and optionally fzf, then ensure their executable directories are on `PATH`. For example:

```powershell
winget install mpv.mpv
winget install yt-dlp.yt-dlp
winget install Gyan.FFmpeg
```

Install fzf using its official Windows installation instructions.

## Install

### Linux (Bash)

```bash
chmod +x install.sh
./install.sh
source ~/.bashrc
```

The Linux installer retains the integration path `~/.config/bash/yt-ya.sh` and adds a guarded loader line to `~/.bashrc`. Existing installed function files are backed up before replacement.

### macOS (Zsh)

```zsh
chmod +x install.sh
./install.sh
source ~/.zshrc
```

### Windows (PowerShell)

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\install.ps1
. $PROFILE
```

## Uninstall

Linux/macOS: `./uninstall.sh`

Windows PowerShell: `./uninstall.ps1`

## Compatibility and notes

- Existing `yt <query>` and `ya <query>` playback behavior is retained.
- `ya -d` and `ya --download` are the new download modes.
- MP3 extraction uses FFmpeg. The original source's quality is the upper limit; conversion cannot restore missing audio detail.
- Use downloads only when you have the rights or permission to save the content, and follow the platform's terms and applicable law.
- MPV playback requires an available audio/video output. A headless server can search and download, but local playback needs an output or remote-playback setup.
- macOS and Windows implementations need native testing before a stable release.

## License

MIT. See [LICENSE](LICENSE).
