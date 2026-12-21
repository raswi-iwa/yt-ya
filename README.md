# yt-ya

Two small Bash functions for searching YouTube and playing the result with **MPV** and **yt-dlp**.

- `yt <search terms>` — play video.
- `ya <search terms>` — play audio only.

Example:

```bash
yt lofi hip hop
ya jazz for studying
```

## Requirements

On Arch Linux:

```bash
sudo pacman -S --needed mpv yt-dlp
```

## Install

Clone the repository, then run:

```bash
git clone https://github.com/USERNAME/yt-ya.git
cd yt-ya
chmod +x install.sh
./install.sh
source ~/.bashrc
```

The installer copies the functions to `~/.config/bash/yt-ya.sh` and adds one loader line to `~/.bashrc`. It does not replace your existing `.bashrc`.

## Uninstall

From the project directory:

```bash
./uninstall.sh
source ~/.bashrc
```

## Notes

- These functions search YouTube through yt-dlp's search integration.
- Playback depends on YouTube availability, network conditions, and yt-dlp compatibility.
- Use the tools in accordance with the source's terms and applicable copyright law.

## License

MIT. See [LICENSE](LICENSE).
