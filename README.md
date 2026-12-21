# yt-ya

A minimal Bash helper for searching YouTube and playing results with **MPV** and **yt-dlp**.

## Commands

```bash
yt lofi hip hop       # Search and play video
ya jazz for studying  # Search and play audio only
yt-ya --help          # Show help
yt-ya --version       # Show version
```

When `fzf` is installed, `yt` and `ya` show up to 10 search results for interactive selection. Press `Enter` to play a result or `Esc` to cancel.

If `fzf` is not installed, the original direct-search playback behavior is retained.

## Requirements

Required:
- Bash
- [MPV](https://mpv.io/)
- [yt-dlp](https://github.com/yt-dlp/yt-dlp)

Optional:
- [fzf](https://github.com/junegunn/fzf) for interactive result selection

On Arch Linux:

```bash
sudo pacman -S --needed mpv yt-dlp fzf
```

## Install

```bash
git clone https://github.com/raswi-iwa/yt-ya.git
cd yt-ya
chmod +x install.sh
./install.sh
source ~/.bashrc
```

The installer places the functions at `~/.config/bash/yt-ya.sh` (or `$XDG_CONFIG_HOME/bash/yt-ya.sh`) and adds one loader line to `~/.bashrc` only if it is not already present. It does not replace `.bashrc`. If an older installed function file would be overwritten, a timestamped backup is created.

## Update

Pull the latest project files, then run:

```bash
./install.sh
source ~/.bashrc
```

## Uninstall

From the project directory:

```bash
./uninstall.sh
source ~/.bashrc
```

The uninstaller removes the installed function file and the loader line added by this project. It does not remove MPV, yt-dlp, or fzf.

## Notes

- Search uses yt-dlp's YouTube search integration.
- Playback depends on YouTube availability, network conditions, and yt-dlp compatibility.
- This project streams/plays media; it does not include a download feature.
- Use the tools in accordance with the source's terms and applicable copyright law.

## License

MIT. See [LICENSE](LICENSE).
