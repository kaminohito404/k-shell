# Caelestia Live Wallpaper System

A native live wallpaper system for Caelestia/Kaminohito Shell that:
- Plays video/GIF wallpapers using mpv + wlr-layer-shell
- Extracts colors from video frames for dynamic Material You theming
- Runs as a system service (part of the shell)
- Only active when enabled
- Integrates with existing Caelestia theme system

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Caelestia Shell (QML)                    │
├─────────────────────────────────────────────────────────────┤
│  LiveWallpaper.qml (LayerShell Background)                  │
│       │                    │                    │           │
│       ▼                    ▼                    ▼           │
│  Video Player         Color Extractor      IPC Bridge       │
│  (mpv + wlroots)      (Material You)       (DBus/Unix)      │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              Live Wallpaper Daemon (Python)                 │
│  - Manages mpv processes per monitor                        │
│  - Extracts dominant colors from video frames               │
│  - Applies dynamic color schemes                            │
│  - Handles play/pause/next/prev                             │
│  - Persists state                                           │
└─────────────────────────────────────────────────────────────┘
```

## Components

1. **`live-wallpaper-daemon.py`** - Main daemon managing video playback
2. **`color_extractor.py`** - Extracts Material You colors from video frames
3. **`LiveWallpaper.qml`** - QML component for shell integration
4. **`live-wallpaper.service`** - Systemd user service
5. **`wallpaper-manager.py`** - CLI for managing wallpapers