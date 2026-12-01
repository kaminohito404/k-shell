#!/bin/bash

# Kaminohito Shell - Installation Script
# Usage: ./install.sh [--components component1,component2,...]

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration
REPO_URL="https://github.com/kaminohito404/k-shell.git"
REPO_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/kaminohito"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
WALLPAPER_DIR="$HOME/Pictures/Wallpapers"

# Default components to install
DEFAULT_COMPONENTS=(
    "hypr" "fish" "foot" "fastfetch" "btop" "micro" "thunar" "starship"
    "caelestia" "quickshell" "assets" "wallpapers" "gtk" "qt" "auth"
    "network" "bluetooth" "pipewire" "clipboard" "fonts" "tools"
    "cava" "htop" "nvtop" "fuzzel" "mpv"
)

# Optional components
OPTIONAL_COMPONENTS=(
    "spotify" "vscodium" "vscode" "zen"
)

# Parse arguments
SELECTED_COMPONENTS=()
while [[ $# -gt 0 ]]; do
    case $1 in
        --components)
            IFS=',' read -ra SELECTED_COMPONENTS <<< "$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--components component1,component2,...]"
            echo ""
            echo "Default components: ${DEFAULT_COMPONENTS[*]}"
            echo "Optional components: ${OPTIONAL_COMPONENTS[*]}"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            exit 1
            ;;
    esac
done

# If no components specified, use defaults
if [[ ${#SELECTED_COMPONENTS[@]} -eq 0 ]]; then
    SELECTED_COMPONENTS=("${DEFAULT_COMPONENTS[@]}")
fi

# Helper functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() { echo -e "${MAGENTA}[STEP]${NC} $1"; }

# Check if running on Arch
check_arch() {
    if [[ ! -f /etc/arch-release ]]; then
        log_warn "This script is designed for Arch Linux. Continuing anyway..."
    fi
}

# Install packages with pacman
install_packages() {
    local packages=("$@")
    if [[ ${#packages[@]} -gt 0 ]]; then
        log_step "Installing packages: ${packages[*]}"
        sudo pacman -S --needed --noconfirm "${packages[@]}"
    fi
}

# Install AUR packages
install_aur_packages() {
    local packages=("$@")
    if [[ ${#packages[@]} -gt 0 ]]; then
        log_step "Installing AUR packages: ${packages[*]}"
        if command -v paru &> /dev/null; then
            paru -S --needed --noconfirm "${packages[@]}"
        elif command -v yay &> /dev/null; then
            yay -S --needed --noconfirm "${packages[@]}"
        else
            log_error "No AUR helper found (paru or yay). Please install one first."
            exit 1
        fi
    fi
}

# Clone or update repository
setup_repo() {
    log_step "Setting up repository..."
    if [[ -d "$REPO_DIR" ]]; then
        log_info "Repository exists, updating..."
        cd "$REPO_DIR"
        git pull
    else
        log_info "Cloning repository..."
        git clone "$REPO_URL" "$REPO_DIR"
        cd "$REPO_DIR"
    fi
    export KAMINOHITO_DOTS="$REPO_DIR"
}

# Create config directories
create_dirs() {
    log_step "Creating configuration directories..."
    mkdir -p "$CONFIG_DIR/kaminohito"
    mkdir -p "$CONFIG_DIR/hypr"
    mkdir -p "$CONFIG_DIR/fish"
    mkdir -p "$CONFIG_DIR/foot"
    mkdir -p "$CONFIG_DIR/fastfetch"
    mkdir -p "$CONFIG_DIR/btop"
    mkdir -p "$CONFIG_DIR/micro"
    mkdir -p "$CONFIG_DIR/Thunar"
    mkdir -p "$CONFIG_DIR/caelestia"
    mkdir -p "$CONFIG_DIR/quickshell/caelestia"
    mkdir -p "$CONFIG_DIR/quickshell/caelestia/assets"
    mkdir -p "$WALLPAPER_DIR"
    mkdir -p "$CONFIG_DIR/gtk-3.0"
    mkdir -p "$CONFIG_DIR/gtk-4.0"
    mkdir -p "$CONFIG_DIR/qt6ct"
    mkdir -p "$CONFIG_DIR/qtengine"
    mkdir -p "$CONFIG_DIR/KDE"
    mkdir -p "$CONFIG_DIR/cava"
    mkdir -p "$CONFIG_DIR/htop"
    mkdir -p "$CONFIG_DIR/nvtop"
    mkdir -p "$CONFIG_DIR/fuzzel"
    mkdir -p "$CONFIG_DIR/mpv"
    mkdir -p "$CONFIG_DIR/spicetify"
    mkdir -p "$CONFIG_DIR/VSCodium/User"
    mkdir -p "$CONFIG_DIR/Code/User"
    mkdir -p "$CONFIG_DIR/zen"
    mkdir -p "$HOME/.mozilla/firefox"
}

# Install core packages
install_core_packages() {
    log_step "Installing core packages..."
    
    # Core Hyprland packages
    install_packages hyprland xdg-desktop-portal-hyprland xdg-desktop-portal-gtk ttf-jetbrains-mono-nerd
    
    # Shell & terminal
    install_packages fish eza zoxide direnv foot
    
    # System tools
    install_packages fastfetch btop micro thunar starship
    
    # GTK/Qt theming
    install_packages adw-gtk-theme papirus-icon-theme papirus-folders
    install_aur_packages qtengine frameworkintegration darkly-bin
    
    # Auth & system
    install_packages gnome-keyring polkit-gnome networkmanager bluez bluez-utils
    
    # Audio
    install_packages pipewire pipewire-pulse pipewire-audio pipewire-alsa pipewire-jack wireplumber pwvucontrol
    
    # Clipboard & fonts
    install_packages wl-clipboard cliphist noto-fonts noto-fonts-cjk noto-fonts-emoji
    
    # Development tools
    install_packages curl git trash-cli jq lazygit bat ripgrep ydotool hyprpicker xdg-user-dirs
    
    # Media & monitoring
    install_packages cava htop nvtop fuzzel mpv
    
    # Firefox
    install_packages firefox
    
    # Enable services
    log_step "Enabling system services..."
    sudo systemctl enable --now NetworkManager bluetooth 2>/dev/null || true
    systemctl --user enable --now pipewire wireplumber 2>/dev/null || true
    
    # Update user dirs
    xdg-user-dirs-update
}

# Copy configurations
copy_configs() {
    log_step "Copying configurations..."
    cd "$REPO_DIR"
    
    # Core configs
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " hypr " ]] && cp -r hypr/. "$CONFIG_DIR/hypr/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " fish " ]] && cp -r fish/. "$CONFIG_DIR/fish/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " foot " ]] && cp -r foot/. "$CONFIG_DIR/foot/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " fastfetch " ]] && cp -r fastfetch/. "$CONFIG_DIR/fastfetch/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " btop " ]] && cp -r btop/. "$CONFIG_DIR/btop/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " micro " ]] && cp -r micro/. "$CONFIG_DIR/micro/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " thunar " ]] && cp -r thunar/. "$CONFIG_DIR/Thunar/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " starship " ]] && cp starship.toml "$CONFIG_DIR/starship.toml"
    
    # Caelestia configs
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " caelestia " ]] && cp -r caelestia/. "$CONFIG_DIR/caelestia/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " quickshell " ]] && cp -r quickshell/. "$CONFIG_DIR/quickshell/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " assets " ]] && cp -r assets/. "$CONFIG_DIR/quickshell/caelestia/assets/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " wallpapers " ]] && cp -r wallpapers/. "$WALLPAPER_DIR/"
    
    # GTK/Qt
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " gtk " ]] && {
        cp -r gtk/gtk-3.0/. "$CONFIG_DIR/gtk-3.0/" 2>/dev/null || true
        cp -r gtk/gtk-4.0/. "$CONFIG_DIR/gtk-4.0/" 2>/dev/null || true
    }
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " qt " ]] && {
        cp -r qt/qt6ct/. "$CONFIG_DIR/qt6ct/" 2>/dev/null || true
        cp -r qt/qtengine/. "$CONFIG_DIR/qtengine/" 2>/dev/null || true
        cp -r qt/KDE/. "$CONFIG_DIR/KDE/" 2>/dev/null || true
    }
    
    # Monitoring
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " cava " ]] && cp -r cava/. "$CONFIG_DIR/cava/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " htop " ]] && cp -r htop/. "$CONFIG_DIR/htop/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " nvtop " ]] && cp -r nvtop/. "$CONFIG_DIR/nvtop/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " fuzzel " ]] && cp -r fuzzel/. "$CONFIG_DIR/fuzzel/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " mpv " ]] && cp -r mpv/. "$CONFIG_DIR/mpv/"
    
    # Optional components
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " spotify " ]] && cp -r spotify/. "$CONFIG_DIR/spicetify/"
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " vscodium " ]] && {
        cp vscode/settings.json "$CONFIG_DIR/VSCodium/User/settings.json" 2>/dev/null || true
        cp vscode/keybindings.json "$CONFIG_DIR/VSCodium/User/keybindings.json" 2>/dev/null || true
        cp vscode/flags.conf "$CONFIG_DIR/codium-flags.conf" 2>/dev/null || true
    }
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " vscode " ]] && {
        cp vscode/settings.json "$CONFIG_DIR/Code/User/settings.json" 2>/dev/null || true
        cp vscode/keybindings.json "$CONFIG_DIR/Code/User/keybindings.json" 2>/dev/null || true
        cp vscode/flags.conf "$CONFIG_DIR/code-flags.conf" 2>/dev/null || true
    }
    [[ " ${SELECTED_COMPONENTS[*]} " =~ " zen " ]] && cp -r zen/. "$CONFIG_DIR/zen/"
    
    # Create user config files if they don't exist
    touch "$CONFIG_DIR/kaminohito/user-config.fish"
    touch "$CONFIG_DIR/kaminohito/hypr-vars.lua"
    touch "$CONFIG_DIR/kaminohito/hypr-user.lua"
}

# Setup Firefox theme
setup_firefox() {
    log_step "Setting up Firefox theme..."
    # Find Firefox profile
    local profile_dir=$(find "$HOME/.mozilla/firefox" -maxdepth 1 -name "*.default*" -type d | head -1)
    if [[ -n "$profile_dir" ]]; then
        mkdir -p "$profile_dir/chrome"
        cp "$REPO_DIR/firefox/userChrome.css" "$profile_dir/chrome/" 2>/dev/null || true
        cp "$REPO_DIR/firefox/user.js" "$profile_dir/" 2>/dev/null || true
        log_success "Firefox theme applied to $profile_dir"
    else
        log_warn "Firefox profile not found. Run Firefox once first, then re-run this script."
    fi
}

# Setup Spicetify for Spotify
setup_spotify() {
    if [[ " ${SELECTED_COMPONENTS[*]} " =~ " spotify " ]]; then
        log_step "Setting up Spotify theming..."
        spicetify config current_theme kaminohito color_scheme kaminohito custom_apps marketplace 2>/dev/null || true
        spicetify apply 2>/dev/null || true
    fi
}

# Reload Hyprland
reload_hyprland() {
    log_step "Reloading Hyprland..."
    hyprctl reload 2>/dev/null || log_warn "Hyprland not running or reload failed"
}

# Start shell
start_shell() {
    log_step "Starting Kaminohito Shell..."
    if command -v kaminohito &> /dev/null; then
        kaminohito shell -d >/dev/null 2>&1 &
    else
        # Fallback to quickshell directly
        qs -c caelestia -n -d >/dev/null 2>&1 &
    fi
    log_success "Shell started in background"
}

# Main installation flow
main() {
    echo -e "${CYAN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Kaminohito Shell (k-shell) Installation Script          ║"
    echo "║                    Konnichiwa! 🌸                           ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    check_arch
    setup_repo
    create_dirs
    install_core_packages
    copy_configs
    setup_firefox
    setup_spotify
    reload_hyprland
    start_shell
    
    echo -e "${GREEN}"
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║     Installation Complete! 🎉                               ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Log out and log back in (or reboot) for all changes to take effect"
    echo "  2. Press Super (Windows key) to open the launcher"
    echo "  3. Type '>wallpaper' to change wallpaper and generate colors"
    echo "  4. Customize keybinds in ~/.config/kaminohito/hypr-vars.lua"
    echo "  5. Customize shell in ~/.config/kaminohito/shell.json"
    echo ""
    echo "For updates, run: kaminohito update (if CLI installed) or re-run this script"
    echo ""
    echo "Konnichiwa! Enjoy your new desktop! 🌸"
}

main "$@"