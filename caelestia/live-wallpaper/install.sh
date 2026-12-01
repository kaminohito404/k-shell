#!/bin/bash
# Caelestia Live Wallpaper System - Installer
# Run this script to install the live wallpaper system

set -e

echo "🌸 Installing Caelestia Live Wallpaper System..."

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Paths
CONFIG_DIR="$HOME/.config/caelestia/live-wallpaper"
WALLPAPER_DIR="$HOME/Pictures/LiveWallpapers"
SYSTEMD_DIR="$HOME/.config/systemd/user"
QS_MODULES_DIR="$HOME/.config/quickshell/caelestia/modules/background"
BIN_DIR="$HOME/.local/bin"

# Create directories
echo -e "${BLUE}Creating directories...${NC}"
mkdir -p "$CONFIG_DIR"
mkdir -p "$WALLPAPER_DIR"
mkdir -p "$SYSTEMD_DIR"
mkdir -p "$QS_MODULES_DIR"
mkdir -p "$BIN_DIR"

# Check dependencies
echo -e "${BLUE}Checking dependencies...${NC}"
DEPS=("mpv" "hyprctl" "dbus" "python3" "python3-pip" "gobject-introspection" "gir1.2-glib-2.0" "gir1.2-gtk-4.0" "libdbus-1-dev" "pkg-config")
MISSING=()

for dep in "${DEPS[@]}"; do
    if ! command -v "$dep" &> /dev/null && ! dpkg -l | grep -q "^ii  $dep " 2>/dev/null && ! pacman -Q "$dep" &> /dev/null; then
        MISSING+=("$dep")
    fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
    echo -e "${YELLOW}Missing dependencies: ${MISSING[*]}${NC}"
    echo -e "${BLUE}Installing with pacman...${NC}"
    sudo pacman -S --needed "${MISSING[@]}"
fi

# Install Python dependencies
echo -e "${BLUE}Installing Python dependencies...${NC}"
pip install --user --break-system-packages \
    dbus-python \
    pygobject \
    pillow \
    materialyoucolor \
    2>/dev/null || pip install --user \
    dbus-python \
    pygobject \
    pillow \
    materialyoucolor

# Copy daemon and manager
echo -e "${BLUE}Installing daemon and CLI...${NC}"
cp "$CONFIG_DIR/live-wallpaper-daemon.py" "$CONFIG_DIR/"
cp "$CONFIG_DIR/wallpaper-manager.py" "$CONFIG_DIR/"
chmod +x "$CONFIG_DIR/live-wallpaper-daemon.py"
chmod +x "$CONFIG_DIR/wallpaper-manager.py"

# Create CLI symlink
ln -sf "$CONFIG_DIR/wallpaper-manager.py" "$BIN_DIR/cwl"

# Install systemd service
echo -e "${BLUE}Installing systemd service...${NC}"
cp "$CONFIG_DIR/live-wallpaper.service" "$SYSTEMD_DIR/"
systemctl --user daemon-reload

# Install QML component
echo -e "${BLUE}Installing QML component...${NC}"
cp "$CONFIG_DIR/LiveWallpaper.qml" "$QS_MODULES_DIR/"

# Create default config if not exists
if [ ! -f "$HOME/.config/caelestia/live-wallpaper-config.lua" ]; then
    echo -e "${BLUE}Creating default config...${NC}"
    cat > "$HOME/.config/caelestia/live-wallpaper-config.lua" << 'EOF'
-- Caelestia Live Wallpaper Config
-- This file is sourced by hypr-user.lua

return {
    liveWallpaperEnabled = true,
    liveWallpaperSource = "",
    liveWallpaperAutoColor = true,
    liveWallpaperColorInterval = 5000,
    liveWallpaperVolume = 0.0,
    liveWallpaperLoop = true,
    liveWallpaperShuffle = false,
    liveWallpaperDir = "~/Pictures/LiveWallpapers",
    liveWallpaperMonitors = {}
}
EOF
fi

# Add to hypr-user.lua if not already there
HYPR_USER="$HOME/.config/caelestia/hypr-user.lua"
if [ -f "$HYPR_USER" ]; then
    if ! grep -q "live-wallpaper-config" "$HYPR_USER"; then
        echo -e "${BLUE}Adding config to hypr-user.lua...${NC}"
        echo "" >> "$HYPR_USER"
        echo "-- Live Wallpaper Config" >> "$HYPR_USER"
        echo "require(\"live-wallpaper-config\")" >> "$HYPR_USER"
    fi
else
    echo -e "${YELLOW}hypr-user.lua not found, creating...${NC}"
    cat > "$HYPR_USER" << 'EOF'
-- Caelestia User Config
require("live-wallpaper-config")
EOF
fi

# Enable and start service
echo -e "${BLUE}Enabling systemd service...${NC}"
systemctl --user enable live-wallpaper.service
systemctl --user start live-wallpaper.service

echo -e "${GREEN}✅ Installation complete!${NC}"
echo ""
echo -e "${BLUE}Next steps:${NC}"
echo "1. Add video files to: $WALLPAPER_DIR"
echo "2. Use 'cwl' command to manage wallpapers:"
echo "   cwl scan                    # Scan for wallpapers"
echo "   cwl set <path>              # Set wallpaper"
echo "   cwl add <path>              # Add to playlist"
echo "   cwl play / stop / next / prev"
echo "   cwl volume 0.5              # Set volume (0.0-1.0)"
echo "   cwl status                  # Show status"
echo "   cwl autocolor true          # Enable auto color extraction"
echo "   cwl shuffle true            # Enable shuffle"
echo ""
echo "3. Keybinds (Super+Shift+W/N/P/Space/Up/Down) will work after reload"
echo ""
echo -e "${YELLOW}Reload Hyprland or run: hyprctl reload${NC}"