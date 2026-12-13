#!/usr/bin/env bash

# ==============================================================================
# AX-DL - Lightweight CLI Video & Audio Downloader
# By AzyronX
# ==============================================================================

# Colors & Formatting for UI
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# Default download directory (portable for GitHub users; override via DOWNLOAD_DIR)
DEFAULT_DIR="${DOWNLOAD_DIR:-$HOME/Downloads/AX-DL}"
DOWNLOAD_DIR="$DEFAULT_DIR"

# Global configuration array for yt-dlp
COMMON_ARGS=(
    "--socket-timeout" "30"
    "--retries" "15"
    "--fragment-retries" "15"
    "--limit-rate" "5M"
    "--merge-output-format" "mp4"
    "--js-runtimes" "node"
    "--remote-components" "ejs:github"
    "--newline"
    "--progress"
)

# Cookie & Session State
BROWSER_COOKIE_ARG=()
DETECTED_BROWSER=""
USE_COOKIES=true

detect_browser() {
    if command -v firefox &> /dev/null; then
        DETECTED_BROWSER="firefox"
    elif command -v google-chrome &> /dev/null; then
        DETECTED_BROWSER="chrome"
    elif command -v chromium &> /dev/null; then
        DETECTED_BROWSER="chromium"
    else
        DETECTED_BROWSER=""
    fi
    sync_cookie_mode
}

sync_cookie_mode() {
    if [[ "$USE_COOKIES" == true && -n "$DETECTED_BROWSER" ]]; then
        BROWSER_COOKIE_ARG=("--cookies-from-browser" "$DETECTED_BROWSER")
    else
        BROWSER_COOKIE_ARG=()
    fi
}

# ==============================================================================
# Smart yt-dlp Updater (Handles pipx, pip/venv, and standalone binaries)
# ==============================================================================
run_ytdlp_upgrade() {
    local ytdlp_bin real_bin first_line
    ytdlp_bin=$(command -v yt-dlp 2>/dev/null)

    if [[ -z "$ytdlp_bin" ]]; then
        echo -e "  ${RED}[✘] yt-dlp is not installed.${NC}"
        return 1
    fi

    real_bin=$(readlink -f "$ytdlp_bin" 2>/dev/null || echo "$ytdlp_bin")

    # 1. Check if installed via pipx (either by resolved symlink path or pipx list)
    if [[ "$ytdlp_bin" == *"/pipx/"* || "$real_bin" == *"/pipx/"* ]] && command -v pipx &> /dev/null; then
        pipx upgrade yt-dlp
        return $?
    fi
    if command -v pipx &> /dev/null && pipx list --short 2>/dev/null | grep -qi "^yt-dlp"; then
        pipx upgrade yt-dlp
        return $?
    fi

    # 2. Check if yt-dlp is a Python script (pip / venv install)
    IFS= read -r first_line < "$ytdlp_bin" 2>/dev/null
    first_line="${first_line%$'\r'}"
    if [[ "$first_line" == "#!"*python* ]]; then
        local shebang_cmd=(${first_line#\#!})
        "${shebang_cmd[@]}" -m pip install -U "yt-dlp[default]" 2>/dev/null \
            || "${shebang_cmd[@]}" -m pip install --break-system-packages -U "yt-dlp[default]"
        return $?
    fi

    # 3. Fallback for standalone release binary
    yt-dlp -U
}

# ==============================================================================
# First-Time User Dependency Check & Auto-Installer
# ==============================================================================
install_missing_packages() {
    local pkgs=("$@")
    echo
    echo -e "  ${CYAN}[i] Attempting to install: ${BOLD}${pkgs[*]}${NC}"
    echo

    if command -v apt-get &> /dev/null; then
        sudo apt-get update && sudo apt-get install -y "${pkgs[@]}"
    elif command -v dnf &> /dev/null; then
        sudo dnf install -y "${pkgs[@]}"
    elif command -v pacman &> /dev/null; then
        sudo pacman -Sy --noconfirm "${pkgs[@]}"
    elif command -v brew &> /dev/null; then
        brew install "${pkgs[@]}"
    else
        echo -e "  ${RED}[✘] Could not detect a supported package manager (apt, dnf, pacman, brew).${NC}"
        echo -e "  ${YELLOW}    Please install manually: ${pkgs[*]}${NC}"
        return 1
    fi

    # Keep yt-dlp + EJS challenge solver current if already installed via pip/pipx
    if command -v yt-dlp &> /dev/null; then
        echo
        echo -e "  ${CYAN}[i] Ensuring yt-dlp is on the latest release...${NC}"
        run_ytdlp_upgrade
    fi
}

check_dependencies() {
    local missing_required=()
    local missing_recommended=()
    local has_ytdlp=false
    local has_ffmpeg=false
    local has_node=false

    command -v yt-dlp &> /dev/null && has_ytdlp=true || missing_required+=("yt-dlp")
    command -v ffmpeg &> /dev/null && has_ffmpeg=true || missing_recommended+=("ffmpeg")
    command -v node &> /dev/null && has_node=true || missing_recommended+=("nodejs")

    # Only interrupt startup with the setup wizard if something is missing
    if [[ "$has_ytdlp" == false || "$has_ffmpeg" == false || "$has_node" == false ]]; then
        clear
        echo
        echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
        echo -e "  ${CYAN}${BOLD}│                       AX-DL FIRST-TIME SYSTEM CHECK                          │${NC}"
        echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
        echo
        echo -e "  Welcome! Checking required tools before launching AX-DL:"
        echo

        if [[ "$has_ytdlp" == true ]]; then
            echo -e "  ${GREEN}[✔] yt-dlp${NC}   ${GRAY}→${NC} Installed (Core download engine)"
        else
            echo -e "  ${RED}[✘] yt-dlp${NC}   ${GRAY}→${NC} ${RED}MISSING (Required to download videos)${NC}"
        fi
        echo

        if [[ "$has_ffmpeg" == true ]]; then
            echo -e "  ${GREEN}[✔] ffmpeg${NC}   ${GRAY}→${NC} Installed (Merges HD video + audio & converts MP3)"
        else
            echo -e "  ${YELLOW}[!] ffmpeg${NC}   ${GRAY}→${NC} ${YELLOW}MISSING (Recommended for 1080p+ video & MP3 audio)${NC}"
        fi
        echo

        if [[ "$has_node" == true ]]; then
            echo -e "  ${GREEN}[✔] Node.js${NC}  ${GRAY}→${NC} Installed (Solves YouTube anti-bot JS challenges)"
        else
            echo -e "  ${YELLOW}[!] Node.js${NC}  ${GRAY}→${NC} ${YELLOW}MISSING (Recommended to prevent YouTube format errors)${NC}"
        fi
        echo
        echo -e "  ${GRAY}──────────────────────────────────────────────────────────────────────────────────${NC}"

        local all_missing=("${missing_required[@]}" "${missing_recommended[@]}")
        read -rp "  Would you like AX-DL to install missing tools now? [Y/n]: " install_choice
        if [[ -z "$install_choice" || "$install_choice" =~ ^[Yy]$ ]]; then
            install_missing_packages "${all_missing[@]}"
            echo
            read -rp "  Press Enter to continue..."
        fi

        # Re-verify core requirement (yt-dlp)
        if ! command -v yt-dlp &> /dev/null; then
            echo
            echo -e "  ${RED}${BOLD}[✘] Error: 'yt-dlp' is still missing and is required to run AX-DL.${NC}"
            echo -e "  ${YELLOW}    Install it with: ${CYAN}pipx install \"yt-dlp[default]\"${NC}  OR  ${CYAN}sudo apt install yt-dlp${NC}"
            echo
            exit 1
        fi
    fi

    detect_browser
}

# ==============================================================================
# Banner & Status Dashboard
# ==============================================================================
show_banner() {
    clear
    echo
    echo -e "${RED}${BOLD}"
    cat << 'EOF'
              /$$$$$$  /$$   /$$                 /$$$$$$$  /$$      
             /$$__  $$| $$  / $$                | $$__  $$| $$      
            | $$  \ $$|  $$/ $$/                | $$  \ $$| $$      
            | $$$$$$$$ \  $$$$/      /$$$$$$    | $$  | $$| $$      
            | $$__  $$  >$$  $$     |______/    | $$  | $$| $$      
            | $$  | $$ /$$/\  $$                | $$  | $$| $$      
            | $$  | $$| $$  \ $$                | $$$$$$$/| $$$$$$$$
            |__/  |__/|__/  |__/                |_______/ |________/
EOF
    echo -e "${NC}"
    echo -e "                 ${CYAN}${BOLD}Lightweight CLI Video & Audio Downloader${NC}  ${GRAY}•${NC}  ${BOLD}By AzyronX${NC}"
    echo -e "  ${GRAY}══════════════════════════════════════════════════════════════════════════════════${NC}"
    echo -e "  ${BOLD}Save Location :${NC} ${YELLOW}$DOWNLOAD_DIR${NC}"
    if [[ ${#BROWSER_COOKIE_ARG[@]} -gt 0 ]]; then
        echo -e "  ${BOLD}Session Mode  :${NC} ${GREEN}Authenticated (${DETECTED_BROWSER} cookies active)${NC}"
    else
        echo -e "  ${BOLD}Session Mode  :${NC} ${YELLOW}Anonymous (No browser cookies used)${NC}"
    fi
    echo -e "  ${GRAY}══════════════════════════════════════════════════════════════════════════════════${NC}"
    echo
}

# ==============================================================================
# Download Location Picker
# ==============================================================================
select_download_dir() {
    local is_startup="$1"
    show_banner
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                          SELECT DOWNLOAD LOCATION                            │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    echo -e "  ${BOLD}[1]${NC} Default Folder   ${GRAY}→${NC} ${YELLOW}$DEFAULT_DIR${NC}"
    echo
    echo -e "  ${BOLD}[2]${NC} Videos Folder    ${GRAY}→${NC} ${YELLOW}$HOME/Videos/AX-DL${NC}"
    echo
    echo -e "  ${BOLD}[3]${NC} Desktop Folder   ${GRAY}→${NC} ${YELLOW}$HOME/Desktop/AX-DL${NC}"
    echo
    echo -e "  ${BOLD}[4]${NC} Custom Path      ${GRAY}→${NC} Enter any folder or external drive path"
    if [[ "$is_startup" != "startup" ]]; then
        echo
        echo -e "  ${BOLD}[5]${NC} Keep Current     ${GRAY}→${NC} ${GREEN}$DOWNLOAD_DIR${NC}"
    fi
    echo
    echo -e "  ${GRAY}──────────────────────────────────────────────────────────────────────────────────${NC}"
    if [[ "$is_startup" == "startup" ]]; then
        read -rp "  Select destination [1-4] (Press Enter for Default): " dir_choice
    else
        read -rp "  Select destination [1-5]: " dir_choice
    fi

    local new_dir=""
    case "$dir_choice" in
        1|"")
            new_dir="$DEFAULT_DIR"
            ;;
        2)
            new_dir="$HOME/Videos/AX-DL"
            ;;
        3)
            new_dir="$HOME/Desktop/AX-DL"
            ;;
        4)
            echo
            read -rp "  Enter custom directory path (e.g., ~/Media or /mnt/drive): " custom_path
            custom_path="${custom_path%\"}"
            custom_path="${custom_path#\"}"
            custom_path="${custom_path%\'}"
            custom_path="${custom_path#\'}"
            custom_path="${custom_path/#\~/$HOME}"

            if [[ -z "$custom_path" ]]; then
                echo
                echo -e "  ${YELLOW}[!] Empty path entered. Keeping current location.${NC}"
                sleep 1
                return
            fi
            new_dir="$custom_path"
            ;;
        5)
            if [[ "$is_startup" != "startup" ]]; then
                return
            fi
            new_dir="$DEFAULT_DIR"
            ;;
        *)
            echo
            echo -e "  ${YELLOW}[!] Invalid selection. Using default directory.${NC}"
            new_dir="$DEFAULT_DIR"
            sleep 1
            ;;
    esac

    if mkdir -p "$new_dir" 2>/dev/null; then
        DOWNLOAD_DIR="$new_dir"
        echo
        echo -e "  ${GREEN}[✔] Download directory set to: ${BOLD}$DOWNLOAD_DIR${NC}"
        sleep 1
    else
        echo
        echo -e "  ${RED}[✘] Cannot create or write to '$new_dir'. Check folder permissions.${NC}"
        echo -e "  ${YELLOW}    Reverting to: $DOWNLOAD_DIR${NC}"
        sleep 2
    fi
}

# ==============================================================================
# Quality Selection Menu
# ==============================================================================
select_quality() {
    echo
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                            SELECT VIDEO QUALITY                              │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    echo -e "  ${BOLD}[1]${NC} Best Available   ${GRAY}→${NC} Auto-select highest resolution & audio"
    echo
    echo -e "  ${BOLD}[2]${NC} 1080p (Full HD)  ${GRAY}→${NC} High definition MP4"
    echo
    echo -e "  ${BOLD}[3]${NC} 720p (HD)        ${GRAY}→${NC} Balanced quality & file size"
    echo
    echo -e "  ${BOLD}[4]${NC} 480p (Data Saver)${GRAY}→${NC} Lightweight mobile-friendly video"
    echo
    echo -e "  ${BOLD}[5]${NC} Audio Only (MP3) ${GRAY}→${NC} Extract high-quality MP3 audio track"
    echo
    echo -e "  ${BOLD}[6]${NC} Custom Format    ${GRAY}→${NC} Inspect exact stream IDs, codecs & sizes first"
    echo
    echo -e "  ${GRAY}──────────────────────────────────────────────────────────────────────────────────${NC}"
    read -rp "  Enter choice [1-6]: " q_choice

    EXTRA_ARGS=()
    case $q_choice in
        1) FORMAT="bv*+ba/b" ;;
        2) FORMAT="bv*[height<=1080]+ba/b[height<=1080]/bv*+ba/b" ;;
        3) FORMAT="bv*[height<=720]+ba/b[height<=720]/bv*+ba/b" ;;
        4) FORMAT="bv*[height<=480]+ba/b[height<=480]/bv*+ba/b" ;;
        5) FORMAT="ba/b" ; EXTRA_ARGS=("--extract-audio" "--audio-format" "mp3") ;;
        6) FORMAT="CUSTOM" ;;
        *)
            echo
            echo -e "  ${YELLOW}[!] Invalid choice, defaulting to Best Available.${NC}"
            FORMAT="bv*+ba/b"
            ;;
    esac
}

# Inspect metadata and custom format table
show_metadata_and_custom() {
    local url="$1"
    echo
    echo -e "  ${CYAN}[i] Fetching video metadata...${NC}"
    yt-dlp "${BROWSER_COOKIE_ARG[@]}" --socket-timeout 30 --print "  Title    : %(title)s\n  Duration : %(duration_string)s\n  Uploader : %(uploader)s" "$url" 2>/dev/null
    
    if [[ "$FORMAT" == "CUSTOM" ]]; then
        echo
        echo -e "  ${YELLOW}${BOLD}Available Formats & File Sizes:${NC}"
        echo
        yt-dlp "${BROWSER_COOKIE_ARG[@]}" --socket-timeout 30 -F "$url"
        echo
        read -rp "  Enter exact ID code from the left ID column (e.g., 22 or 137+140): " custom_id
        if [[ -z "$custom_id" ]]; then
            echo -e "  ${YELLOW}[!] No ID entered, falling back to Best Available.${NC}"
            FORMAT="bv*+ba/b"
        else
            FORMAT="$custom_id"
        fi
    fi
}

# ==============================================================================
# Single URL Download (with Automatic Anonymous Retry)
# ==============================================================================
single_download() {
    show_banner
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                           SINGLE VIDEO DOWNLOAD                              │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    read -rp "  Paste the video URL: " url
    if [[ -z "$url" ]]; then
        echo
        echo -e "  ${RED}[✘] Error: URL cannot be empty.${NC}"
        echo
        return
    fi

    select_quality
    show_metadata_and_custom "$url"
    echo
    echo -e "  ${GREEN}${BOLD}[▶] Starting download to: ${YELLOW}$DOWNLOAD_DIR${NC}\n"
    yt-dlp -f "$FORMAT" \
        "${COMMON_ARGS[@]}" \
        "${BROWSER_COOKIE_ARG[@]}" \
        "${EXTRA_ARGS[@]}" \
        --console-title \
        -o "$DOWNLOAD_DIR/%(title)s [%(resolution)s].%(ext)s" \
        "$url"

    local exit_code=$?

    # Automatic fallback if authenticated cookies triggered a YouTube player/JS error
    if [[ $exit_code -ne 0 && ${#BROWSER_COOKIE_ARG[@]} -gt 0 ]]; then
        echo
        echo -e "  ${YELLOW}[!] Download failed with browser cookies. Retrying in Anonymous Mode...${NC}\n"
        yt-dlp -f "$FORMAT" \
            "${COMMON_ARGS[@]}" \
            "${EXTRA_ARGS[@]}" \
            --console-title \
            -o "$DOWNLOAD_DIR/%(title)s [%(resolution)s].%(ext)s" \
            "$url"
        exit_code=$?
    fi

    if [[ $exit_code -eq 0 ]]; then
        echo
        echo -e "  ${GREEN}${BOLD}[✔] Download completed! Saved to: $DOWNLOAD_DIR${NC}"
    else
        echo
        echo -e "  ${RED}${BOLD}[✘] Download failed.${NC}"
        echo -e "  ${YELLOW}Tip: Run Option [5] to update yt-dlp, or verify the URL opens in your browser.${NC}"
    fi
    echo
}

# ==============================================================================
# Bulk URL Download from Text File (Sanitizes CRLF & Retries Anonymously)
# ==============================================================================
bulk_download() {
    show_banner
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                         BULK DOWNLOAD FROM FILE                              │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    read -rp "  Enter path to .txt file (e.g., ~/Desktop/urls.txt): " file_path
    
    # Strip drag-and-drop quotes and expand leading tilde
    file_path="${file_path%\"}"
    file_path="${file_path#\"}"
    file_path="${file_path%\'}"
    file_path="${file_path#\'}"
    file_path="${file_path/#\~/$HOME}"

    if [[ -d "$file_path" ]]; then
        echo
        echo -e "  ${RED}[✘] Error: '$file_path' is a directory, not a text file.${NC}"
        echo -e "  ${YELLOW}    Did you mean: $file_path/urls.txt ?${NC}"
        echo
        return
    fi

    if [[ ! -f "$file_path" ]]; then
        echo
        echo -e "  ${RED}[✘] Error: File not found at '$file_path'${NC}"
        echo
        return
    fi

    # Create a sanitized temporary batch file (strips Windows \r, blank lines, and # comments)
    local clean_batch
    clean_batch=$(mktemp /tmp/ax-dl-batch.XXXXXX)
    tr -d '\r' < "$file_path" | grep -Ev '^\s*($|#)' > "$clean_batch"

    local total_urls
    total_urls=$(wc -l < "$clean_batch" | tr -d ' ')

    if [[ "$total_urls" -eq 0 ]]; then
        rm -f "$clean_batch"
        echo
        echo -e "  ${RED}[✘] Error: No valid URLs found in '$file_path'.${NC}"
        echo
        return
    fi

    echo
    echo -e "  ${CYAN}[i] Found ${BOLD}$total_urls${NC}${CYAN} valid URL(s) in file.${NC}"

    select_quality
    if [[ "$FORMAT" == "CUSTOM" ]]; then
        echo
        echo -e "  ${YELLOW}[!] Custom format ID is not supported in bulk mode. Switching to Best Available.${NC}"
        FORMAT="bv*+ba/b"
    fi
    echo
    echo -e "  ${GREEN}${BOLD}[▶] Starting bulk batch to: ${YELLOW}$DOWNLOAD_DIR${NC}\n"
    yt-dlp -f "$FORMAT" \
        "${COMMON_ARGS[@]}" \
        "${BROWSER_COOKIE_ARG[@]}" \
        "${EXTRA_ARGS[@]}" \
        --ignore-errors \
        --no-abort-on-error \
        -a "$clean_batch" \
        -o "$DOWNLOAD_DIR/%(title)s [%(resolution)s].%(ext)s"

    local exit_code=$?

    # Automatic fallback if authenticated cookies caused errors during batch processing
    if [[ $exit_code -ne 0 && ${#BROWSER_COOKIE_ARG[@]} -gt 0 ]]; then
        echo
        echo -e "  ${YELLOW}[!] Batch hit an error with browser cookies. Retrying in Anonymous Mode...${NC}\n"
        yt-dlp -f "$FORMAT" \
            "${COMMON_ARGS[@]}" \
            "${EXTRA_ARGS[@]}" \
            --ignore-errors \
            --no-abort-on-error \
            -a "$clean_batch" \
            -o "$DOWNLOAD_DIR/%(title)s [%(resolution)s].%(ext)s"
        exit_code=$?
    fi

    rm -f "$clean_batch"

    echo
    if [[ $exit_code -eq 0 ]]; then
        echo -e "  ${GREEN}${BOLD}[✔] Bulk batch completed! Check: $DOWNLOAD_DIR${NC}"
    else
        echo -e "  ${YELLOW}${BOLD}[!] Bulk batch finished with some skipped/failed URLs. Check: $DOWNLOAD_DIR${NC}"
    fi
    echo
}

# ==============================================================================
# Update yt-dlp (Supports pipx, pip/venv, and standalone binaries)
# ==============================================================================
update_ytdlp() {
    echo -e "  ${CYAN}[i] Checking for yt-dlp updates...${NC}"
    echo
    run_ytdlp_upgrade
    echo
}

# ==============================================================================
# Interactive Help & User Guide
# ==============================================================================
show_help() {
    show_banner
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                           AX-DL HELP & USER GUIDE                            │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    echo -e "  ${YELLOW}${BOLD}1. First-Time Setup & Dependencies${NC}"
    echo -e "     • AX-DL automatically checks for ${BOLD}yt-dlp${NC}, ${BOLD}ffmpeg${NC}, and ${BOLD}Node.js${NC} on launch"
    echo -e "       and offers to install any missing tools before you start."
    echo
    echo -e "  ${YELLOW}${BOLD}2. Download Locations${NC}"
    echo -e "     • Choose a destination folder on startup or switch anytime via ${BOLD}Option [3]${NC}."
    echo -e "     • Set a custom default via environment variable:"
    echo -e "       ${CYAN}DOWNLOAD_DIR=/path/to/folder ./ax-dl.sh${NC}"
    echo
    echo -e "  ${YELLOW}${BOLD}3. Bulk Downloads (.txt)${NC}"
    echo -e "     • Create a plain text file with ${BOLD}one video URL per line${NC} (blank lines &"
    echo -e "       ${CYAN}# comments${NC} are ignored automatically)."
    echo -e "     • Tip: Drag and drop your .txt file directly into the terminal prompt."
    echo
    echo -e "  ${YELLOW}${BOLD}4. Session Mode (Cookies vs. Anonymous)${NC}"
    echo -e "     • Browser cookies help grab age-restricted, private, or member-only vids."
    echo -e "     • ${BOLD}Heads up:${NC} AX-DL isn't magic—it can't snag cookies out of thin air!"
    echo -e "       If a site locks a file behind a login or age wall, you gotta ${BOLD}pop open${NC}"
    echo -e "       ${BOLD}your browser (${DETECTED_BROWSER:-Chrome/Firefox}), visit the site, and log in first${NC}"
    echo -e "       so there are actual session cookies for AX-DL to piggyback on."
    echo -e "     • ${BOLD}Pro Tip:${NC} If Chrome/Chromium locks its cookie database while open,"
    echo -e "       either close the browser window or use ${BOLD}Firefox${NC} for smooth cookie grabs."
    echo -e "     • If YouTube pushes an experimental player bug to your account, AX-DL"
    echo -e "       automatically retries in Anonymous Mode (or toggle manually via ${BOLD}Option [4]${NC})."
    echo
    echo -e "  ${YELLOW}${BOLD}5. Troubleshooting${NC}"
    echo -e "     • ${BOLD}Requested format not available:${NC} Run ${BOLD}Option [5]${NC} to update ${CYAN}yt-dlp${NC}."
    echo -e "     • ${BOLD}Custom Format IDs:${NC} Use the exact ID from the left column (e.g., ${CYAN}137+140${NC})."
    echo
}

# ==============================================================================
# Startup Initialization & Main Loop
# ==============================================================================
check_dependencies
select_download_dir "startup"

while true; do
    show_banner
    echo -e "  ${CYAN}${BOLD}┌──────────────────────────────────────────────────────────────────────────────┐${NC}"
    echo -e "  ${CYAN}${BOLD}│                                  MAIN MENU                                   │${NC}"
    echo -e "  ${CYAN}${BOLD}└──────────────────────────────────────────────────────────────────────────────┘${NC}"
    echo
    echo -e "  ${BOLD}[1]${NC} Download Single Video URL"
    echo
    echo -e "  ${BOLD}[2]${NC} Bulk Download from File (.txt)"
    echo
    echo -e "  ${BOLD}[3]${NC} Change Download Location"
    echo
    echo -e "  ${BOLD}[4]${NC} Toggle Session Mode (Cookies / Anonymous)"
    echo
    echo -e "  ${BOLD}[5]${NC} Update AX-DL (yt-dlp)"
    echo
    echo -e "  ${BOLD}[6]${NC} Help & Usage Guide"
    echo
    echo -e "  ${BOLD}[7]${NC} Exit"
    echo
    echo -e "  ${GRAY}──────────────────────────────────────────────────────────────────────────────────${NC}"
    read -rp "  Choose an option [1-7]: " main_choice
    echo

    case $main_choice in
        1) single_download ; read -rp "  Press Enter to return to menu..." ;;
        2) bulk_download ; read -rp "  Press Enter to return to menu..." ;;
        3) select_download_dir "menu" ;;
        4)
            if [[ -z "$DETECTED_BROWSER" ]]; then
                echo -e "  ${YELLOW}[!] No supported browser (Firefox/Chrome/Chromium) detected for cookies.${NC}"
                sleep 2
            else
                if [[ "$USE_COOKIES" == true ]]; then
                    USE_COOKIES=false
                    echo -e "  ${YELLOW}[i] Switched to Anonymous Mode (browser cookies disabled).${NC}"
                else
                    USE_COOKIES=true
                    echo -e "  ${GREEN}[✔] Switched to Authenticated Mode (${DETECTED_BROWSER} cookies enabled).${NC}"
                fi
                sync_cookie_mode
                sleep 1
            fi
            ;;
        5) update_ytdlp ; read -rp "  Press Enter to return to menu..." ;;
        6) show_help ; read -rp "  Press Enter to return to menu..." ;;
        7) echo -e "  ${GREEN}${BOLD}Goodbye!${NC}"; echo; exit 0 ;;
        *) echo -e "  ${RED}[✘] Invalid option. Please enter 1-7.${NC}"; sleep 1 ;;
    esac
done
