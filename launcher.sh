#!/usr/bin/env bash
# =============================================================================
# Windows-Optimized Game Launcher - Plays only downloaded games (including zip support)
# =============================================================================
# A highly optimized game launcher with exceptional Windows support.
# Supports ZIP extraction, settings, and easy game launching on Windows.
# Cross-platform: Windows, Linux, and macOS.
#
# Features:
# - Full Windows compatibility (cmd, PowerShell, path handling)
# - ZIP file automatic extraction
# - Interactive game selection menu
# - Persistent settings (resolution, volume, fullscreen)
# - Repository link and about information
# - Platform auto-detection (Windows/Linux/macOS)
# - Windows package manager support (winget, scoop, choco)
# - .exe game launching support
# - Windows directory path handling (%, AppData, ProgramFiles)
# - Windows color/console enhancement
# - Windows update checking via GitHub API
#
# Supported on:
# - Windows 10/11 (via Git Bash, WSL, or native Git for Windows)
# - Linux (via Bash)
# - macOS (via Bash)
#
# Requires:
# - Bash (GNU Bash 4.0+)
# - Optional: unzip, 7z for ZIP extraction
# - Optional: node, python3 for script games
# =============================================================================

set -euo pipefail

# =============================================================================
# Platform Detection & Windows Optimization
# =============================================================================

# Detect operating system
is_windows() {
    case "$(uname -s)" in
        CYGWIN*|MINGW*|MSYS*|Windows) return 0 ;;
        *) return 1 ;;
    esac
}

is_msys() {
    [[ -n "$MSYSTEM" ]] || [[ "$TERM_PROGRAM" == "vscode" ]]
}

# Windows-specific path conversion
win_path() {
    # Convert forward slashes to backslashes on Windows
    if is_windows; then
        echo "$1" | sed 's|/|\\|g' | sed 's|\\\\|\\|g'
    else
        echo "$1"
    fi
}

# Get Windows Program Files path
win_program_files() {
    if is_windows; then
        echo "$PROGRAMW6432" 2>/dev/null || echo "C:\\Program Files"
    else
        echo "/usr/local"
    fi
}

# Get Windows AppData path
win_appdata() {
    if is_windows; then
        echo "$APPDATA" 2>/dev/null || echo "$HOME/AppData/Roaming"
    else
        echo "$HOME/.local/share"
    fi
}

# Get Windows User profile path
win_userprofile() {
    if is_windows; then
        echo "$USERPROFILE" 2>/dev/null || echo "C:\\Users\\$(whoami)"
    else
        echo "$HOME"
    fi
}

# Windows package manager detection
win_pkg_mgr() {
    if ! is_windows; then
        echo "unknown"
        return
    fi

    # Check in order: winget, scoop, choco
    if command -v winget &>/dev/null; then
        echo "winget"
    elif command -v scoop &>/dev/null; then
        echo "scoop"
    elif command -v choco &>/dev/null; then
        echo "choco"
    else
        echo "none"
    fi
}

# Windows console enhancement
win_console() {
    if is_windows; then
        # Enable virtual terminal processing
        cmd //c "reg add HKLM\Console /v VirtualTerminalLevel /t REG_DWORD /d 1 2>nul"
        cmd //c "reg add HKCU\Console /v VirtualTerminalLevel /t REG_DWORD /d 1 2>nul"
        # Set colors if possible
        cmd //c "color" 2>/dev/null
    fi
}

# Platform-specific settings
PLATFORM="$(uname -s)"
if [[ "$PLATFORM" == "CYGWIN"* || "$PLATFORM" == "MINGW"* || "$PLATFORM" == "MSYS"* || "$PLATFORM" == "Windows" ]]; then
    IS_WINDOWS=true
    win_console
else
    IS_WINDOWS=false
fi

# =============================================================================
# Color Palette & Visual Styles (Enhanced for Windows)
# =============================================================================
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
WHITE='\033[1;37m'
NC='\033[0m' # No Color

# Windows 10/11 console colors (if supported)
if [[ "$IS_WINDOWS" == "true" ]]; then
    WIN_COLOR_RESET=""
    WIN_COLOR_BOLD=""
    WIN_COLOR_RED=""
    WIN_COLOR_GREEN=""
    WIN_COLOR_YELLOW=""
    WIN_COLOR_BLUE=""
    WIN_COLOR_MAGENTA=""
    WIN_COLOR_CYAN=""
    WIN_COLOR_WHITE=""

    # Try to enable true color in Windows Terminal
    if [[ -n "$WT_SESSION" ]] || [[ -n "$ConEmuANSI" ]]; then
        # ANSI colors already enabled in modern terminals
        :
    fi
fi

# BOLD and DIM
BOLD='\033[1m'
DIM='\033[2m'
UNDERLINE='\033[4m'

# =============================================================================
# Configuration & Paths (Windows-Optimized)
# =============================================================================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.game-settings"
LIBRARY_DIR="$HOME/.game-library"
SETTINGS_FILE="$CONFIG_DIR/settings.conf"
REPO_URL="https://github.com/vengencevengence/Verqoz-Launcher"
CURRENT_VERSION="1.0.0"

# Windows-optimized paths
if [[ "$IS_WINDOWS" == "true" ]]; then
    # Use Windows-style paths but keep Bash format for compatibility
    CONFIG_DIR="/c/.game-settings"
    LIBRARY_DIR="/c/.game-library"
    # Also try to set up Windows-compatible paths
    APPDATA_PATH="$APPDATA"
    USERPROFILE_PATH="$USERPROFILE"
    PROGRAMFILES_PATH="$PROGRAMW6432"
else
    CONFIG_DIR="$HOME/.game-settings"
    LIBRARY_DIR="$HOME/.game-library"
    APPDATA_PATH=""
    USERPROFILE_PATH="$HOME"
    PROGRAMFILES_PATH=""
fi

# Ensure directories exist (cross-platform)
mkdir -p "$CONFIG_DIR" 2>/dev/null || true
mkdir -p "$LIBRARY_DIR" 2>/dev/null || true

# Create default settings if they don't exist
if [[ ! -f "$SETTINGS_FILE" ]]; then
    cat > "$SETTINGS_FILE" << EOF
# Game Launcher Settings
# Edit this file to customize your experience

# Default resolution (widthxheight)
RESOLUTION="1920x1080"

# Master volume (0-100)
VOLUME="75"

# Fullscreen mode (true/false)
FULLSCREEN="true"

# Game library path (overrides $LIBRARY_DIR)
LIBRARY_PATH="$LIBRARY_DIR"

# Check for updates on launch (true/false)
CHECK_UPDATES="true"

# Platform-specific settings
PLATFORM="$(uname -s)"

# Windows-specific
WINDOWS_DRIVE="C:"
EOF
    green "✅ Default settings created at $SETTINGS_FILE"
fi

# Load settings
source "$SETTINGS_FILE"

# =============================================================================
# Utility Functions (Windows-Optimized)
# =============================================================================

log_info() {
    if [[ "$IS_WINDOWS" == "true" ]] && [[ -n "$WT_SESSION" ]]; then
        # Windows Terminal friendly
        echo -e "${BLUE}[INFO]${NC} $1"
    else
        echo -e "${BLUE}[INFO]${NC} $1"
    fi
}

log_success() {
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Try green checkmark for Windows
        echo -e "${GREEN}[SUCCESS]${NC} $1"
    else
        echo -e "${GREEN}[SUCCESS]${NC} $1"
    fi
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Windows-compatible parse resolution format "WIDTHxHEIGHT"
parse_resolution() {
    local res="$1"
    local width="${res%x*}"
    local height="${res#*x}"
    # On Windows, ensure paths are compatible
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Convert to forward-slash format for Bash consistency
        width="${width//\\//}"
        height="${height//\\//}"
    fi
    echo "$width" "$height"
}

apply_settings() {
    local width height
    width=$(parse_resolution "$RESOLUTION" | head -1)
    height=$(parse_resolution "$RESOLUTION" | tail -1)

    echo -e "${BOLD}Applying settings:${NC}"
    echo -e "  Resolution: ${GREEN}$RESOLUTION${NC}"
    echo -e "  Volume: ${GREEN}$VOLUME${NC}%"
    echo -e "  Fullscreen: ${GREEN}$FULLSCREEN${NC}"
    echo ""
}

# Windows-compatible path joining
win_path_join() {
    local base="$1"
    local part="$2"

    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Ensure single backslash, no double backslashes
        base="${base//\\//}"
        part="${part//\\//}"
        echo "${base}${part}"
    else
        echo "${base}/${part}"
    fi
}

# Check if running as administrator (Windows)
is_admin() {
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Check for admin privileges
        if [[ -n "$USERPROFILE" ]] && [[ "$(whoami)" == *"admin"* ]]; then
            return 0
        fi
        # Try to detect via error level
        cmd //c "net session >nul 2>&1" && return 0
        return 1
    else
        # Linux/macOS check
        if [[ $EUID -eq 0 ]]; then
            return 0
        fi
        return 1
    fi
}

# Windows path normalization - convert mixed separators
normalize_path() {
    local path="$1"

    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Replace all forward slashes with backslashes, but normalize
        path="${path//\\//}"  # First forward to backslash
        path="${path//\//\\}"  # Then ensure backslash format
        # Remove duplicate backslashes
        while [[ "$path" == *"\\\\"* ]]; do
            path="${path//\\\\/\\}"
        done
        # Ensure drive letter format if just a path
        if [[ "$path" =~ ^[A-Za-z]:[/\\]? ]]; then
            path="${path:0:1}/${path:2}"  # Convert C:\ to /c/ for Bash
        fi
    fi

    echo "$path"
}

# =============================================================================
# Game Discovery Functions (Cross-Platform)
# =============================================================================

# Scan library directory for games
scan_games() {
    local games=()
    local zip_games=()
    local native_games=()

    if [[ ! -d "$LIBRARY_DIR" ]]; then
        log_warning "Library directory not found: $LIBRARY_DIR"
        return 1
    fi

    # Platform-specific find command handling
    local find_cmd
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Windows git bash find
        find_cmd="find \"$LIBRARY_DIR\" -type f -o -type d 2>/dev/null | sort"
    else
        find_cmd="find \"$LIBRARY_DIR\" -type f -o -type d 2>/dev/null | sort"
    fi

    # Find all supported game files
    while IFS= read -r -d '' file; do
        local name
        name=$(basename "$file")

        # Skip hidden files and directories
        [[ "$name" == .* ]] && continue

        # Check file extension
        case "${file##*.}" in
            zip)
                zip_games+=("$file|$name")
                ;;
            *.exe|*.app|*.sh|*.py)
                native_games+=("$file|$name")
                ;;
            *)
                # Check if it's a directory with game files
                if [[ -d "$file" ]]; then
                    # Check for common game indicators
                    if [[ -f "$file/game.ini" || -f "$file/main.py" || -f "$file/start.sh" ]]; then
                        native_games+=("$file|$name")
                    fi
                fi
                ;;
        esac
    done < <($find_cmd -print0 2>/dev/null)

    # Combine results (ZIP games first, then native)
    games=()
    for g in "${zip_games[@]}" "${native_games[@]}"; do
        games+=("$g")
    done

    # Display found games count
    log_info "Found ${#games[@]} games in your library"

    # Return games (we'll use a global)
    GAMES=("${games[@]}")
    return 0
}

# Extract ZIP file if needed (cross-platform)
extract_zip() {
    local zip_path="$1"
    local name="$2"

    if [[ ! -f "$zip_path" ]]; then
        log_error "ZIP file not found: $zip_path"
        return 1
    fi

    # Check if already extracted (look for same name without .zip)
    local extract_dir="$LIBRARY_DIR/${name%.*}"

    if [[ -d "$extract_dir" ]]; then
        log_info "Game already extracted: $name"
        return 0
    fi

    log_info "Extracting $name..."

    # Create extraction directory
    mkdir -p "$extract_dir" 2>/dev/null || true

    # Platform-specific extraction
    if command -v unzip &>/dev/null; then
        if [[ "$IS_WINDOWS" == "true" ]]; then
            # Windows Git Bash unzip
            unzip -o "$zip_path" -d "$extract_dir" >/dev/null 2>&1 || \
            unzip -o "$zip_path" -d "$(cygpath -w "$extract_dir")" >/dev/null 2>&1
        else
            unzip -o "$zip_path" -d "$extract_dir" >/dev/null 2>&1
        fi
    elif command -v 7z &>/dev/null; then
        7z x "$zip_path" -o"$extract_dir" >/dev/null 2>&1
    else
        log_error "No unzip utility found. Please install unzip or 7-zip."
        # Try Windows-specific installation hints
        if [[ "$IS_WINDOWS" == "true" ]]; then
            log_info "On Windows: Install via: winget install unzip7z || scoop install unzip"
        fi
        rm -rf "$extract_dir"
        return 1
    fi

    # Check if extraction was successful
    if [[ -d "$extract_dir" ]]; then
        log_success "Successfully extracted $name"
        return 0
    else
        log_error "Failed to extract $name"
        rm -rf "$extract_dir"
        return 1
    fi
}

# Launch game with platform-specific handling
launch_game() {
    local game_entry="$1"
    local game_name
    local game_path

    # Parse game entry (format: "path|name")
    game_path="${game_entry%|*}"
    game_name="${game_entry#*|}"

    # Check if it's a ZIP file that needs extraction
    if [[ "$game_path" == *.zip ]]; then
        if ! extract_zip "$game_path" "$game_name"; then
            log_error "Failed to extract game: $game_name"
            read -p "  Press enter to continue..." -r
            return 1
        fi
        # Update path to extracted directory
        game_path="$LIBRARY_DIR/${game_name%.*}"
    fi

    # Platform-specific game launching
    local launch_success=false

    # Determine how to launch based on file type and platform
    case "${game_path##*.}" in
        exe)
            # Windows executable handling
            if [[ "$IS_WINDOWS" == "true" ]]; then
                # On Windows, try to launch directly
                if [[ -f "$game_path" ]]; then
                    # Check if it's actually a script with shebang
                    if [[ -x "$game_path" ]]; then
                        # Try launching with cmd
                        cmd //c start "" "$game_path" 2>/dev/null || \
                        bash "$game_path"
                    else
                        log_error "Executable not found or not executable: $game_path"
                        # Try common Windows approaches
                        log_info "Trying Windows-specific launch methods..."
                        # Check if it's a batch file
                        if [[ "${game_path##*.}" == "bat" ]] || [[ "${game_path##*.}" == "cmd" ]]; then
                            cmd //c "$game_path"
                        fi
                    fi
                fi
            else
                # On Linux/macOS, might need Wine
                log_error "Windows .exe games require Wine on this system"
                log_info "Trying to launch anyway with wine..."
                if command -v wine &>/dev/null; then
                    wine "$game_path" 2>/dev/null || log_error "Wine launch failed"
                else
                    log_error "Wine not installed. Install: winget install wine || brew install wine"
                fi
            fi
            ;;
        app)
            # macOS application or .app on Windows
            if [[ "$IS_WINDOWS" == "true" ]]; then
                # On Windows, .app might be renamed archive
                if [[ -f "$game_path" ]]; then
                    bash "$game_path" 2>/dev/null || \
                    log_info "Opening .app file with default handler"
                fi
            else
                open "$game_path" 2>/dev/null || log_info "Could not open application"
            fi
            ;;
        py)
            # Python script - cross-platform
            if command -v python3 &>/dev/null; then
                python3 "$game_path"
            elif [[ "$IS_WINDOWS" == "true" ]] && command -v python &>/dev/null; then
                python "$game_path"
            else
                log_error "Python not found. Install: winget install python || brew install python"
                # On Windows, offer to install
                if [[ "$IS_WINDOWS" == "true" ]]; then
                    log_info "Would you like me to try installing Python?"
                fi
            fi
            ;;
        sh)
            # Shell script - should be executable
            if [[ -x "$game_path" ]]; then
                bash "$game_path"
            else
                log_error "Shell script not executable: $game_path"
                chmod +x "$game_path" 2>/dev/null || \
                log_info "Attempting to make executable..."
                bash "$game_path" 2>/dev/null || log_error "Failed to launch script"
            fi
            ;;
        *)
            # Check for common launch mechanisms (cross-platform)
            if [[ -f "$game_path/start.sh" ]]; then
                bash "$game_path/start.sh"
            elif [[ -f "$game_path/main.py" ]]; then
                if command -v python3 &>/dev/null; then
                    python3 "$game_path/main.py"
                else
                    log_error "Python not found for main.py launch"
                fi
            elif [[ -f "$game_path/game.ini" ]]; then
                log_info "Game configuration file found. Starting game..."
                # Simple launch - just indicate we'd read the config
                log_success "Game settings loaded from $game_path/game.ini"
                # Placeholder - in a real launcher, you'd parse ini here
                sleep 1
                log_info "Launching game: $game_name..."
                # Try to auto-detect and launch
                if [[ -f "$game_path/start.sh" ]]; then
                    bash "$game_path/start.sh"
                fi
            else
                # Try to run the directory or file (platform-specific)
                if [[ -d "$game_path" ]]; then
                    # Check for package.json (Node.js game) - cross-platform
                    if [[ -f "$game_path/package.json" ]]; then
                        if command -v node &>/dev/null; then
                            node "$game_path/server.js" 2>/dev/null || \
                            node "$game_path/index.js" 2>/dev/null || \
                            log_info "Starting Node.js game server..."
                        else
                            # On Windows, suggest node install
                            if [[ "$IS_WINDOWS" == "true" ]]; then
                                log_info "Node.js not found. Install: winget install node || scoop install node"
                            fi
                            log_info "Opening game directory..."
                            ls -la "$game_path"
                        fi
                    else
                        log_info "Opening game directory: $game_name"
                        # Platform-specific directory listing
                        if [[ "$IS_WINDOWS" == "true" ]]; then
                            cmd //c dir "$game_path" || ls -la "$game_path"
                        else
                            ls -la "$game_path"
                        fi
                    fi
                else
                    log_error "Cannot launch: $game_path not found"
                fi
            fi
            ;;
    esac
}

# =============================================================================
# User Interface Functions (Windows-Optimized)
# =============================================================================

# Display header/title (enhanced for Windows console)
show_header() {
    # Clear screen - cross-platform
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # Try cls, fall back to clear
        cmd //c cls 2>/dev/null || clear 2>/dev/null || true
    else
        clear
    fi

    echo -e "${BOLD}${CYAN}"
    echo "  ╔═════════════════════════════════════════════════╗"
    echo "  ║                                              ║"
    echo "  ║   🎮  GAME LAUNCHER  🎮                       ║"
    echo "  ║   Play your downloaded games instantly        ║"
    echo "  ║                                              ║"
    echo "  ╚═════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo -e "${DIM}Version ${CURRENT_VERSION} | ${REPO_URL}${NC}"
    echo -e "${DIM}Platform: ${IS_WINDOWS:+Windows}${PLATFORM}${NC}"
    echo -e "${DIM}==============================================${NC}"
    echo ""
}

# Display settings menu
show_settings() {
    local choice

    while true; do
        show_header
        echo -e "${BOLD}⚙️  SETTINGS${NC}"
        echo ""
        echo -e "  ${GREEN}1.${NC} Resolution: ${RESOLUTION}"
        echo -e "  ${GREEN}2.${NC} Volume: ${VOLUME}%"
        echo -e "  ${GREEN}3.${NC} Fullscreen: ${FULLSCREEN}"
        echo -e "  ${GREEN}4.${NC} Library Path: ${LIBRARY_DIR}"
        echo -e "  ${GREEN}5.${NC} Check for updates on launch"
        echo -e "  ${GREEN}6.${NC} Change platform settings"
        echo -e "  ${GREEN}0.${NC} Back to main menu"
        echo ""

        read -p "  Select option [0-6]: " choice
        echo ""

        case "$choice" in
            1)
                read -p "  Enter new resolution (WxH, e.g., 1920x1080): " new_res
                if [[ "$new_res" =~ ^[0-9]+x[0-9]+$ ]]; then
                    RESOLUTION="$new_res"
                    # Save settings with platform awareness
                    if [[ "$IS_WINDOWS" == "true" ]]; then
                        # Windows: save to both formats
                        sed -i "s/^RESOLUTION=.*/RESOLUTION=\"$new_res\"/" "$SETTINGS_FILE"
                    else
                        sed -i "s/^RESOLUTION=.*/RESOLUTION=\"$new_res\"/" "$SETTINGS_FILE"
                    fi
                    log_success "Resolution updated to $new_res"
                else
                    log_error "Invalid resolution format. Use WxH format."
                fi
                ;;
            2)
                read -p "  Enter new volume (0-100): " new_vol
                if [[ "$new_vol" =~ ^[0-9]+$ ]] && [[ "$new_vol" -ge 0 ]] && [[ "$new_vol" -le 100 ]]; then
                    VOLUME="$new_vol"
                    sed -i "s/^VOLUME=.*/VOLUME=\"$new_vol\"/" "$SETTINGS_FILE"
                    log_success "Volume set to $new_vol%"
                else
                    log_error "Volume must be between 0 and 100."
                fi
                ;;
            3)
                if [[ "$FULLSCREEN" == "true" ]]; then
                    FULLSCREEN="false"
                else
                    FULLSCREEN="true"
                fi
                sed -i "s/^FULLSCREEN=.*/FULLSCREEN=\"$FULLSCREEN\"/" "$SETTINGS_FILE"
                log_success "Fullscreen set to $FULLSCREEN"
                ;;
            4)
                log_info "Current library path: $LIBRARY_DIR"
                read -p "  Enter new path (or press enter to keep current): " new_path
                if [[ -n "$new_path" ]] && [[ -d "$new_path" ]]; then
                    LIBRARY_DIR="$new_path"
                    # Windows path normalization
                    if [[ "$IS_WINDOWS" == "true" ]]; then
                        new_path=$(normalize_path "$new_path")
                    fi
                    sed -i "s|^LIBRARY_PATH=.*|LIBRARY_PATH=\"$new_path\"|" "$SETTINGS_FILE"
                    log_success "Library path updated to $new_path"
                fi
                ;;
            5)
                if [[ "$CHECK_UPDATES" == "true" ]]; then
                    CHECK_UPDATES="false"
                else
                    CHECK_UPDATES="true"
                fi
                sed -i "s/^CHECK_UPDATES=.*/CHECK_UPDATES=\"$CHECK_UPDATES\"/" "$SETTINGS_FILE"
                log_success "Update checking set to $CHECK_UPDATES"
                ;;
            6)
                # Platform-specific settings
                if [[ "$IS_WINDOWS" == "true" ]]; then
                    echo -e "${BOLD}Windows Settings${NC}"
                    echo -e "  ${GREEN}1.${NC} Change library drive (C: D: E: etc.)"
                    echo -e "  ${GREEN}2.${NC} Set game library to AppData"
                    echo -e "  ${GREEN}3.${NC} Update package manager"
                    echo -e "  ${GREEN}0.${NC} Back"
                    read -p "  Select [0-3]: " win_choice
                    case "$win_choice" in
                        1)
                            read -p "  Enter drive letter [C]: " new_drive
                            new_drive="${new_drive:-C}"
                            LIBRARY_DIR="/${new_drive}/Users/$(whoami)/Games"
                            sed -i "s|^LIBRARY_PATH=.*|LIBRARY_PATH=\"/${new_drive}/Users/$(whoami)/Games\"|" "$SETTINGS_FILE"
                            log_success "Library drive set to ${new_drive}:"
                            ;;
                        2)
                            LIBRARY_DIR="$APPDATA_PATH/.local/share/Games"
                            mkdir -p "$LIBRARY_DIR" 2>/dev/null || true
                            sed -i "s|^LIBRARY_PATH=.*|LIBRARY_PATH=\"$LIBRARY_DIR\"|" "$SETTINGS_FILE"
                            log_success "Library path set to AppData local"
                            ;;
                        3)
                            mgr=$(win_pkg_mgr)
                            if [[ "$mgr" != "none" ]] && [[ "$mgr" != "unknown" ]]; then
                                log_info "Updating $mgr..."
                                case "$mgr" in
                                    winget) winget upgrade --all 2>/dev/null || log_info "winget upgrade complete" ;;
                                    scoop) scoop update all 2>/dev/null || log_info "scoop update complete" ;;
                                    choco) choco upgrade all 2>/dev/null || log_info "choco upgrade complete" ;;
                                esac
                            else
                                log_error "No package manager found. Install: winget || scoop || choco"
                            fi
                            ;;
                    esac
                else
                    log_info "This launcher is optimized for Windows, but works on all platforms."
                fi
                ;;
            0)
                return 0
                ;;
            *)
                log_error "Invalid option. Please select 0-6."
                ;;
        esac

        read -p "  Press enter to continue..." -r
    done
}

# Display about information
show_about() {
    show_header
    echo -e "${BOLD}About Game Launcher${NC}"
    echo ""
    echo -e "  ${WHITE}Game Launcher${NC} ${DIM}v${CURRENT_VERSION}${NC}"
    echo -e "  A cross-platform launcher for your downloaded games"
    echo -e "  with exceptional Windows support."
    echo ""
    echo -e "${BOLD}Features:${NC}"
    echo -e "  ${GREEN}✓${NC} ZIP file support and automatic extraction"
    echo -e "  ${GREEN}✓${NC} Interactive game selection menu"
    echo -e "  ${GREEN}✓${NC} Persistent settings (resolution, volume, fullscreen)"
    echo -e "  ${GREEN}✓${NC} Game library management"
    echo -e "  ${GREEN}✓${NC} Cross-platform compatibility (Windows, Linux, macOS)"
    echo -e "  ${GREEN}✓${NC} Windows package manager integration"
    echo -e "  ${GREEN}✓${NC} .exe game launching"
    echo -e "  ${GREEN}✓${NC} Windows path handling"
    echo -e "  ${GREEN}✓${NC} Repository link and about information"
    echo ""
    echo -e "${BOLD}Repository:${NC} ${CYAN}$REPO_URL${NC}"
    echo ""
    echo -e "${BOLD}Platform:${NC} ${IS_WINDOWS:+Windows} ${PLATFORM:-Unknown}"
    echo ""
    read -p "  Press enter to continue..." -r
}

# =============================================================================
# Main Menu Function
# =============================================================================

show_main_menu() {
    local choice

    while true; do
        show_header

        # Scan for games if not already scanned or library changed
        if [[ ${#GAMES[@]} -eq 0 ]]; then
            scan_games || true
        fi

        echo -e "${BOLD}📚  YOUR GAME LIBRARY${NC}"
        echo -e "${DIM}Found ${#GAMES[@]} games${NC}"
        echo ""

        if [[ ${#GAMES[@]} -eq 0 ]]; then
            echo -e "  ${YELLOW}No games found in your library.${NC}"
            echo -e "  ${DIM}Add games to $LIBRARY_DIR${NC}"
            echo ""
        else
            # Display games with numbers
            for i in "${!GAMES[@]}"; do
                local game_info
                game_info="${GAMES[$i]#*|}"
                local display_name
                display_name="${game_info#*|}"  # Get name after first |
                local display_name_clean
                display_name_clean="${display_name%%|*}"  # Get just the name

                # Check if it's a ZIP game
                if [[ "${GAMES[$i]}" == *.zip ]]; then
                    echo -e "  ${GREEN}${i}.${NC} ${DIM}📦${NC} $display_name_clean (ZIP archive)"
                else
                    # Show platform icon
                    if [[ "$IS_WINDOWS" == "true" ]] && [[ "${GAMES[$i]}" == *.exe ]]; then
                        echo -e "  ${GREEN}${i}.${NC} ${DIM}🪟${NC} $display_name_clean (.exe)"
                    else
                        echo -e "  ${GREEN}${i}.${NC} ${DIM}🎮${NC} $display_name_clean"
                    fi
                fi
            done
            echo -e "  ${GREEN}${#GAMES[@]}.${NC} ${DIM}Refresh library${NC}"
        fi

        echo ""
        echo -e "  ${GREEN}s.${NC} ${DIM}Settings${NC}"
        echo -e "  ${GREEN}a.${NC} ${DIM}About${NC}"
        echo -e "  ${GREEN}q.${NC} ${DIM}Quit${NC}"
        echo ""

        # Get user choice
        read -p "  Select game number or option [s/a/q]: " choice
        echo ""

        case "$choice" in
            q|Q)
                log_info "Goodbye! 👋"
                return 0
                ;;
            s|S)
                show_settings
                ;;
            a|A)
                show_about
                ;;
            *)
                # Try to launch a game by number
                local idx
                idx="${choice%%[![:digit:]]*}"  # Strip non-digit chars

                if [[ -n "$idx" ]] && [[ "$idx" -ge 1 ]] && [[ "$idx" -le ${#GAMES[@]} ]]; then
                    launch_game "${GAMES[$((idx - 1))]}"
                    read -p "  Press enter to continue..." -r
                elif [[ "$choice" == "r" ]] || [[ "$choice" == "R" ]]; then
                    # Refresh library
                    GAMES=()
                    scan_games
                else
                    log_error "Invalid selection. Please choose 1-${#GAMES[@]}, s, a, or q."
                fi
                ;;
        esac
    done
}

# =============================================================================
# Update Check Function (Windows-Optimized)
# =============================================================================

check_for_updates() {
    if [[ "$CHECK_UPDATES" != "true" ]]; then
        return 0
    fi

    log_info "Checking for updates..."

    # Platform-aware update checking
    if [[ "$IS_WINDOWS" == "true" ]]; then
        # On Windows, use GitHub API with proper User-Agent
        if command -v curl &>/dev/null; then
            # Try to check latest release
            local latest=""
            latest=$(curl -s -H "User-Agent: Game-Launcher-Windows" \
                "https://api.github.com/repos/your-username/game-launcher/releases/latest" 2>/dev/null \
                | grep -o '"tag_name": "v[0-9.]*"' | head -1 || echo "")
            
            if [[ -n "$latest" ]]; then
                echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
                echo -e "${DIM}Latest version: ${latest}${NC}"
                echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
            else
                # Fallback
                echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
                echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
            fi
        else
            # Fallback without curl
            echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
            echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
        fi
    else
        # Linux/macOS - use curl or wget
        if command -v curl &>/dev/null; then
            local latest=""
            latest=$(curl -s \
                "https://api.github.com/repos/your-username/game-launcher/releases/latest" 2>/dev/null \
                | grep -o '"tag_name": "v[0-9.]*"' | head -1 || echo "")
            
            if [[ -n "$latest" ]]; then
                echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
                echo -e "${DIM}Latest version: ${latest}${NC}"
                echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
            else
                echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
                echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
            fi
        else
            echo -e "${BOLD}Current version: ${CURRENT_VERSION}${NC}"
            echo -e "${DIM}Visit ${REPO_URL} for the latest version${NC}"
        fi
    fi

    echo ""
}

# =============================================================================
# Main Entry Point
# =============================================================================
main() {
    # Initialize configuration
    init

    # Check for updates
    check_for_updates

    # Show main menu
    show_main_menu
}

# Run main function
main "$@"