# Caelestia Wallpaper Manager Panel - Complete Guide

## 🎯 Overview

A fully integrated wallpaper management system for your Caelestia/Kaminohito Shell with:

- **Full-screen Panel** - Slides from right, browse all wallpapers
- **Bar Button** - Quick access from the top bar
- **Drawer Integration** - Access from sidebar (optional)
- **Settings Panel** - Integrated into shell settings
- **Keybinds** - Quick keyboard shortcuts
- **Live Wallpaper Support** - Video/GIF with dynamic theming

---

## 🎮 Keybinds

| Shortcut | Action |
|----------|--------|
| `Super + W` | Toggle Wallpaper Manager Panel |
| `Super + Shift + W` | Toggle Live Wallpaper |
| `Super + Shift + N` | Next Live Wallpaper |
| `Super + Shift + P` | Previous Live Wallpaper |
| `Super + Shift + Space` | Play/Pause Live Wallpaper |

---

## 🖱️ Bar Button

The **wallpaper_manager** button is now in your bar (between status icons and power):

- **Left-click** → Opens full Wallpaper Manager Panel
- **Right-click** → Quick actions menu:
  - Start/Stop Live Wallpaper
  - Next/Previous Live Wallpaper
  - Open Wallpaper Manager
  - Set Static Wallpaper
  - Scan Wallpapers
  - Open Wallpaper Folders

---

## 📱 Wallpaper Manager Panel

Press `Super + W` to open the panel. Features:

### Sidebar (Categories)
- **All** - All wallpapers
- **Favorites** ❤️ - Your favorited wallpapers
- **Live** 📺 - Video/GIF live wallpapers
- **Videos** 🎥 - Video files only
- **Images** 🖼️ - Static images only

### Search
Type to filter wallpapers by name instantly.

### Wallpaper Cards
Each card shows:
- **Thumbnail** (auto-generated for videos)
- **Type badge** (LIVE/VIDEO/GIF)
- **Favorite toggle** (click heart)
- **Name** and **file size**
- **Actions**: Set, Add to Playlist, More

### Actions Menu (⋮ button)
- Set as Wallpaper
- Add to Live Playlist
- Open Folder
- Copy Path
- Add/Remove Favorite

---

## 🎨 Live Wallpaper Features

### Dynamic Theming
When **Auto Color Extraction** is enabled:
- Every 5 seconds, a frame is extracted from the playing video
- Material You colors are generated from that frame
- Your **entire shell theme adapts** in real-time!

### Playlist Management
- Add multiple videos to playlist
- Shuffle, loop, next/previous
- Per-monitor different wallpapers

### Per-Monitor Configuration
Edit `~/.config/caelestia/hypr-user.lua`:
```lua
Config.background.liveWallpaperMonitors = {
    ["eDP-1"] = { source = "~/Pictures/LiveWallpapers/laptop.mp4", volume = 0.3 },
    ["HDMI-A-1"] = { source = "~/Pictures/LiveWallpapers/monitor.mp4", volume = 0.0 }
}
```

---

## 📁 Wallpaper Directories

### Static Wallpapers
```
~/Pictures/Wallpapers/
├── anime/
├── nature/
├── abstract/
└── your-images.jpg
```

### Live Wallpapers
```
~/Pictures/LiveWallpapers/
├── anime/
│   ├── scene1.mp4
│   └── scene2.webm
├── nature/
│   └── forest.mp4
└── abstract/
    └── waves.gif
```

**Supported formats:**
- Video: mp4, mkv, webm, mov, avi, flv, wmv, m4v
- GIF: gif
- Images: jpg, jpeg, png, webp, tif, tiff, bmp

---

## ⚙️ Settings Panel

Access via Shell Settings → **Wallpaper Manager**:

- **Live Wallpaper Daemon** - Start/stop systemd service
- **Auto Color Extraction** - Toggle dynamic theming
- **Color Update Interval** - How often to extract colors (1-30s)
- **Volume** - Live wallpaper audio (0-100%)
- **Loop** - Repeat video
- **Shuffle** - Randomize playlist
- **Current Wallpaper Info** - See what's playing
- **Open Wallpaper Manager** - Quick link to panel

---

## 🔧 CLI Commands (`cwl`)

```bash
# Scan & List
cwl scan                    # Scan for wallpapers
cwl status                  # Show current status

# Live Wallpaper Control
cwl set <path>              # Set live wallpaper
cwl play / stop             # Play/stop
cwl next / prev             # Next/previous in playlist
cwl toggle                  # Play/pause
cwl volume 0.5              # Set volume (0.0-1.0)

# Playlist
cwl add <path>              # Add to playlist
cwl remove 0                # Remove by index
cwl clear                   # Clear playlist
cwl shuffle true            # Enable shuffle
cwl autocolor true          # Enable auto colors

# Favorites (via panel)
# Click heart icon on any wallpaper card
```

---

## 🔄 Adding New Wallpapers

### Method 1: Panel (GUI)
1. Press `Super + W`
2. Click **"Add Folder"** button
3. Select folder to link

### Method 2: Terminal
```bash
# Link a folder
ln -sf /path/to/your/videos ~/Pictures/LiveWallpapers/
cwl scan

# Or for static wallpapers
ln -sf /path/to/images ~/Pictures/Wallpapers/
```

### Method 3: File Manager
Open `~/Pictures/LiveWallpapers/` or `~/Pictures/Wallpapers/` and drag & drop files.

---

## 🐛 Troubleshooting

### Panel won't open
```bash
# Check if panel module exists
ls ~/.config/quickshell/caelestia/modules/wallpaper/

# Reload shell
hyprctl reload
```

### Live wallpaper not playing
```bash
# Check daemon status
systemctl --user status live-wallpaper.service

# View logs
journalctl --user -u live-wallpaper.service -f

# Manual test
mpv --vo=gpu-next --gpu-context=wayland your-video.mp4
```

### Colors not updating
```bash
# Check auto-color is enabled
cwl status | grep auto_color

# Enable it
cwl autocolor true
```

### Bar button missing
```bash
# Check shell.json has the entry
grep wallpaper_manager ~/.config/caelestia/shell.json

# Reload bar
hyprctl reload
```

---

## 📂 File Locations

| Component | Location |
|-----------|----------|
| Main Panel | `~/.config/quickshell/caelestia/modules/wallpaper/WallpaperManagerPanel.qml` |
| Drawer | `~/.config/quickshell/caelestia/components/wallpaper/WallpaperManagerDrawer.qml` |
| Settings | `~/.config/quickshell/caelestia/components/wallpaper/WallpaperSettingsPanel.qml` |
| Bar Button | `~/.config/quickshell/caelestia/modules/bar/WallpaperManagerButton.qml` |
| Daemon | `~/.config/caelestia/live-wallpaper/live-wallpaper-daemon.py` |
| CLI | `~/.local/bin/cwl` |
| Config | `~/.config/caelestia/shell.json` |
| Keybinds | `~/.config/caelestia/hypr-user.lua` |
| Favorites | `~/.config/caelestia/wallpaper-favorites.json` |
| State | `~/.config/caelestia/live-wallpaper/state.json` |

---

## 🎉 Enjoy!

Your Kaminohito Shell now has a **complete wallpaper management system** with:

- ✅ Beautiful panel UI
- ✅ Bar integration
- ✅ Keyboard shortcuts
- ✅ Live video wallpapers
- ✅ Dynamic Material You theming
- ✅ Playlist support
- ✅ Favorites
- ✅ Per-monitor configuration
- ✅ Systemd integration

**Press `Super + W` to start exploring!** 🌸