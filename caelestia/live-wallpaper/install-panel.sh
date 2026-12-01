#!/bin/bash
# Caelestia Wallpaper Manager Panel - Installer
# Installs the wallpaper manager panel, drawer, and bar button

set -e

echo "🌸 Installing Caelestia Wallpaper Manager Panel..."

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Paths
CONFIG_DIR="$HOME/.config/caelestia/live-wallpaper"
QS_COMPONENTS="$HOME/.config/quickshell/caelestia/components"
QS_MODULES="$HOME/.config/quickshell/caelestia/modules"
BIN_DIR="$HOME/.local/bin"

# Create directories
echo -e "${BLUE}Creating directories...${NC}"
mkdir -p "$QS_COMPONENTS/wallpaper"
mkdir -p "$QS_MODULES/wallpaper"
mkdir -p "$QS_MODULES/bar"
mkdir -p "$BIN_DIR"

# Copy panel components
echo -e "${BLUE}Installing panel components...${NC}"
cp "$CONFIG_DIR/WallpaperManagerPanel.qml" "$QS_MODULES/wallpaper/"
cp "$CONFIG_DIR/WallpaperManagerDrawer.qml" "$QS_COMPONENTS/wallpaper/"
cp "$CONFIG_DIR/WallpaperSettingsPanel.qml" "$QS_COMPONENTS/wallpaper/"
cp "$CONFIG_DIR/WallpaperManagerButton.qml" "$QS_MODULES/bar/"

# Copy IPC integration
cp "$CONFIG_DIR/shell-integration.lua" "$HOME/.config/caelestia/live-wallpaper-panel-ipc.lua"
cp "$CONFIG_DIR/panel-ipc.lua" "$HOME/.config/caelestia/live-wallpaper-panel-ipc.lua"

# Update hypr-user.lua to include panel integration
HYPR_USER="$HOME/.config/caelestia/hypr-user.lua"
if [ -f "$HYPR_USER" ]; then
    if ! grep -q "live-wallpaper-panel-ipc" "$HYPR_USER"; then
        echo -e "${BLUE}Adding panel integration to hypr-user.lua...${NC}"
        echo "" >> "$HYPR_USER"
        echo "-- Wallpaper Manager Panel Integration" >> "$HYPR_USER"
        echo "dofile(os.getenv(\"HOME\") .. \"/.config/caelestia/live-wallpaper-panel-ipc.lua\")" >> "$HYPR_USER"
    fi
else
    echo -e "${YELLOW}hypr-user.lua not found${NC}"
fi

# Update shell.json to add bar button
SHELL_JSON="$HOME/.config/caelestia/shell.json"
if [ -f "$SHELL_JSON" ]; then
    if ! grep -q '"id": "wallpaper_manager"' "$SHELL_JSON"; then
        echo -e "${BLUE}Adding wallpaper manager button to bar...${NC}"
        # Use Python to properly update JSON
        python3 << 'EOF'
import json

with open('/home/kaminohito/.config/caelestia/shell.json', 'r') as f:
    config = json.load(f)

# Add wallpaper_manager to bar entries if not present
bar_entries = config.get('bar', {}).get('entries', [])
if not any(e.get('id') == 'wallpaper_manager' for e in bar_entries):
    # Insert before power button
    for i, entry in enumerate(bar_entries):
        if entry.get('id') == 'power':
            bar_entries.insert(i, {"enabled": True, "id": "wallpaper_manager"})
            break
    else:
        bar_entries.append({"enabled": True, "id": "wallpaper_manager"})

with open('/home/kaminohito/.config/caelestia/shell.json', 'w') as f:
    json.dump(config, f, indent=4)

print("Updated shell.json")
EOF
    fi
fi

# Reload shell
echo -e "${BLUE}Reloading Caelestia shell...${NC}"
hyprctl reload 2>/dev/null || true

echo -e "${GREEN}✅ Panel installation complete!${NC}"
echo ""
echo -e "${BLUE}Available components:${NC}"
echo "  1. WallpaperManagerPanel - Full panel (slides from right)"
echo "  2. WallpaperManagerDrawer - Sidebar drawer integration"
echo "  3. WallpaperSettingsPanel - Settings panel integration"
echo "  4. WallpaperManagerButton - Bar button for quick access"
echo ""
echo -e "${BLUE}Keybinds:${NC}"
echo "  Super + W          - Toggle wallpaper manager panel"
echo "  Super + Shift + W  - Toggle live wallpaper"
echo "  Super + Shift + N  - Next live wallpaper"
echo "  Super + Shift + P  - Previous live wallpaper"
echo "  Super + Shift + Space - Play/Pause live wallpaper"
echo ""
echo -e "${BLUE}Bar button:${NC}"
echo "  Right-click for quick actions menu"
echo "  Left-click to open full panel"
echo ""
echo -e "${YELLOW}Reload Hyprland or run: hyprctl reload${NC}"