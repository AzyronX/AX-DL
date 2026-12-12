# AX-DL 🎬

![Platform](https://shields.io)
![Language](https://shields.io)
![Powered By](https://shields.io)
![License](https://shields.io)

**AX-DL** is a lightweight, interactive command-line video and audio downloader powered by `yt-dlp`. No need to memorize complex terminal flags—just run the script, pick your quality, and download.

---

## ✨ Key Features

* **🔧 Auto-Dependency Setup:** Checks for `yt-dlp`, `ffmpeg`, and `Node.js` on launch and offers one-click installation via `apt`, `dnf`, `pacman`, or `brew`.
* **🍪 Smart Session Mode:** Automatically detects and uses Firefox, Chrome, or Chromium cookies for age-restricted or login-protected videos, with seamless fallback to Anonymous Mode if an error occurs.
* **🎞️ Quality Presets & Custom Formats:** Pick from preset resolutions, extract audio-only MP3s, or inspect raw stream IDs.
* **📦 Bulk Batch Downloading:** Queue multiple URLs from a `.txt` file (automatically strips Windows line endings, blank lines, and `#` comments).
* **📁 Flexible Save Paths:** Choose your output folder at startup, switch anytime inside the menu, or override it via environment variable.

---

## 🚀 Quick Start

### Option 1: Instant Run (No Git Required)
Download the script directly and launch it in three commands:
```bash
curl -O https://githubusercontent.com
chmod +x ax-dl.sh
./ax-dl.sh
```

### Option 2: Clone with Git
```bash
git clone https://github.com/AzyronX/AX-DL.git
cd AX-DL
chmod +x ax-dl.sh
./ax-dl.sh
```

---

## 🎛️ Supported Formats & Presets

| Option | Description |
| :--- | :--- |
| **Best Available** | Downloads highest video + audio quality merged automatically |
| **1080p / 720p / 480p** | Caps resolution to your selected quality preset |
| **MP3 Audio Only** | Extracts and converts audio directly to `.mp3` |
| **Custom Stream ID** | Lists all available video/audio streams so you can pick exact IDs |

---

## 💡 Usage Tips

### Custom Default Save Folder
By default, files save to `~/Downloads/AX-DL`. To launch with a different folder:
```bash
DOWNLOAD_DIR=/path/to/folder ./ax-dl.sh
```

### Batch Download File Format (`urls.txt`)
Create a plain text file with one link per line. Comments and blank lines are ignored automatically:
```text
# Music playlist
https://youtube.com
https://youtube.com
```

---

## 📄 License

Released under the [MIT License](LICENSE).
