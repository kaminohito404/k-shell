# Caelestia Live Wallpaper System - Usage Guide

## 🎯 Overview

This system adds **native live video wallpapers** to your Caelestia/Kaminohito Shell with:
- **Video/GIF playback** via mpv + wlr-layer-shell
- **Dynamic Material You theming** - colors extracted from video frames
- **System integration** - runs as a systemd service, part of your shell
- **Per-monitor support** - different wallpapers on different monitors
- **Playlist support** - shuffle, next/previous, loop

## 📦 Installation

```bash
cd ~/.config/caelestia/live-wallpaper
./install.sh
```

The installer will:
1. Install dependencies (mpv, python packages)
2. Set up systemd user service
3. Install QML components
4. Add config to shell.json
5. Add keybinds to hypr-user.lua
6. Enable and start the service

## 🎮 Usage

### CLI Commands (`cwl`)

```bash
# Scan for wallpapers in ~/Pictures/LiveWallpapers
cwl scan

# Set a wallpaper (video, gif, or image)
cwl set ~/Pictures/LiveWallpapers/my-video.mp4

# Play/Stop
cwl play
cwl stop

# Playlist controls
cwl next
cwl prev
cwl add ~/Pictures/LiveWallpapers/another.mp4
cwl remove 0
cwl clear

# Volume (0.0 to 1.0)
cwl volume 0.5

# Toggle pause
cwl toggle

# Auto color extraction from video frames
cwl autocolor true
cwl autocolor false

# Shuffle playlist
cwl shuffle true
cwl shuffle false

# Show status
cwl status
```

### Keybinds (Super+Shift+...)

| Key | Action |
|-----|--------|
| `W` | Toggle live wallpaper |
| `N` | Next wallpaper |
| `P` | Previous wallpaper |
| `SPACE` | Play/Pause |
| `UP` | Volume up |
| `DOWN` | Volume down |

### Config (shell.json)

```json
"background": {
    "liveWallpaperEnabled": true,
    "liveWallpaperSource": "",
    "liveWallpaperAutoColor": true,
    "liveWallpaperColorInterval": 5000,
    "liveWallpaperVolume": 0.0,
    "liveWallpaperLoop": true,
    "liveWallpaperShuffle": false
}
```

## 📁 Wallpaper Directory

Place your video/GIF files in:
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

Supported formats:
- **Video**: mp4, mkv, webm, mov, avi, flv, wmv, m4v
- **GIF**: gif
- **Images**: jpg, jpeg, png, webp, tif, tiff, bmp

## 🎨 Dynamic Color Extraction

When `liveWallpaperAutoColor` is enabled (default):
1. Every 5 seconds (configurable), a frame is extracted from the playing video
2. Material You colors are generated from that frame
3. The system theme (accent colors, surface colors, etc.) updates automatically
4. Works with both light and dark modes

This means your **entire shell theme adapts to your live wallpaper** in real-time!

## 🔧 Advanced Configuration

### Per-Monitor Wallpapers

Edit `~/.config/caelestia/hypr-user.lua`:

```lua
Config.background.liveWallpaperMonitors = {
    ["eDP-1"] = { 
        source = "~/Pictures/LiveWallpapers/laptop.mp4",
        volume = 0.3
    },
    ["HDMI-A-1"] = { 
        source = "~/Pictures/LiveWallpapers/monitor.mp4",
        volume = 0.0
    }
}
```

### Custom Color Update Interval

```json
"liveWallpaperColorInterval": 3000  // 3 seconds (faster but more CPU)
```

### Disable Auto Colors (use manual theme)

```json
"liveWallpaperAutoColor": false
```

## 🐛 Troubleshooting

### Daemon not starting
```bash
# Check service status
systemctl --user status live-wallpaper.service

# View logs
journalctl --user -u live-wallpaper.service -f

# Manual start for debugging
cd ~/.config/caelestia/live-wallpaper
./launch-daemon.sh
```

### Video not playing
1. Ensure mpv is installed: `mpv --version`
2. Check Wayland support: `mpv --vo=help | grep wayland`
3. Try playing manually: `mpv --vo=gpu-next --gpu-context=wayland your-video.mp4`

### Colors not updating
1. Check `liveWallpaperAutoColor` is `true`
2. Verify Python packages: `python3 -c "import materialyoucolor; print('OK')"`
3. Check daemon logs for color extraction errors

### DBus connection failed
```bash
# Restart daemon
systemctl --user restart live-wallpaper.service

# Or check if DBus is running
dbus-send --session --dest=org.caelestia.LiveWallpaper --type=method_call --print-reply /org/caelestia/LiveWallpaper org.caelestia.LiveWallpaper.GetStatus
```

## 🔄 Updating

```bash
cd ~/.config/caelestia/live-wallpaper
git pull  # if cloned
./install.sh  # re-run installer
```

## 🗑️ Uninstall

```bash
systemctl --user stop live-wallpaper.service
systemctl --user disable live-wallpaper.service
rm ~/.config/systemd/user/live-wallpaper.service
rm ~/.local/bin/cwl
rm ~/.config/quickshell/caelestia/modules/background/LiveWallpaper.qml
# Remove config from shell.json and hypr-user.lua manually
systemctl --user daemon-reload
```

## 📝 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Caelestia Shell (QML)                    │
├─────────────────────────────────────────────────────────────┤
│  LiveWallpaper.qml (DBus IPC)                               │
│       │                                                     │
│       ▼                                                     │
└─────────────────────────────────────────────────────────────┘
                              │ DBus (Session Bus)
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              Live Wallpaper Daemon (Python)                 │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │ MPV Manager │  │ Color       │  │ State Manager       │  │
│  │ (per mon)   │  │ Extractor   │  │ (playlist, config)  │  │
│  └─────────────┘  └─────────────┘  └─────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    mpv Processes (per monitor)              │
│  - Wayland native (wlr-layer-shell)                         │
│  - Hardware decoding                                        │
│  - Zero-copy frame extraction                               │
└─────────────────────────────────────────────────────────────┘
```

## 🎉 Enjoy your live wallpapers!

Your Kaminohito Shell now has beautiful, dynamic video wallpapers that automatically theme your entire desktop! 🌸