# AX-DL 🎬

A lightweight, interactive CLI video and audio downloader powered by `yt-dlp`.

## ✨ Features
- **Auto-Dependency Setup:** Checks for `yt-dlp`, `ffmpeg`, and `Node.js` on launch and offers one-click installation (`apt`, `dnf`, `pacman`, `brew`).
- **Smart Session Mode:** Automatically uses Firefox, Chrome, or Chromium cookies for restricted videos, with automatic fallback to Anonymous Mode if errors occur.
- **Quality Presets & Custom Formats:** Choose from Best Available, 1080p, 720p, 480p, MP3 Audio Only, or inspect exact stream IDs.
- **Bulk Batch Downloading:** Download multiple URLs from a `.txt` file (automatically cleans Windows line endings, blank lines, and `#` comments).
- **Flexible Save Paths:** Pick your download location at startup or anytime from the menu.

## ⚡ One-Line Install & Run (No Git Required)

Download and launch AX-DL immediately in your terminal:
```bash
curl -fsSL https://githubusercontent.com -o ax-dl.sh && chmod +x ax-dl.sh && ./ax-dl.sh
```

### Optional: Install Globally (`ax-dl` from anywhere)
```bash
sudo curl -fsSL https://githubusercontent.com -o /usr/local/bin/ax-dl && sudo chmod +x /usr/local/bin/ax-dl && ax-dl
```

## 🚀 Quick Start (With Git)

```bash
# 1. Clone the repository
git clone https://github.com

# 2. Enter the directory
cd AX-DL

# 3. Make executable & run
chmod +x ax-dl.sh
./ax-dl.sh
```

## 📁 Optional: Custom Default Save Folder
Override the default `~/Downloads/AX-DL` folder on launch:
```bash
DOWNLOAD_DIR=/path/to/folder ./ax-dl.sh
```

## 📄 License
Released under the [MIT License](LICENSE).
