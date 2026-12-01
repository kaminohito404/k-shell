## 🎬 Preview

[![Watch the demo](https://img.youtube.com/vi/xItpAAEbjIs/maxresdefault.jpg)](https://www.youtube.com/watch?v=xItpAAEbjIs)

▶️ **Watch on YouTube:** https://www.youtube.com/watch?v=xItpAAEbjIs

---

## What is this, really?

Kaminohito Shell is a **minor riced "glass" version of the [Caelestia](https://github.com/caelestia-dots/shell) shell**.

It keeps the **exact same shortcuts and mechanics** as upstream Caelestia — the keybinds, workflows and behaviour are unchanged. What's different is cosmetic and light-touch:

- 🔤 **Renamed** — rebranded as "Kaminohito Shell"
- 🪟 **Glass look** — a riced, glassy visual treatment
- 🎨 **Some features and looks tweaked** — themes, wallpapers, saved per-wallpaper colour schemes, display colour settings, hidden launcher entries, app configs, a ready-to-use Zen Browser setup, and many more.

In short: **Caelestia under the hood, with a glassy reskin on top with ready to use apps installed** If you already know Caelestia's shortcuts, you already know this.

### Installation

Use the **same install steps as Caelestia** — just replace the Caelestia dotfiles repo link with this one:

```bash
# follow the Caelestia install guide, but use:
https://github.com/kaminohito404/k-shell
```

### Quick Install (Arch Linux)

```bash
# Install CLI from AUR (when available)
paru -S kaminohito-cli
kaminohito install

# OR manual installation - same as Caelestia but with this repo:
git clone https://github.com/kaminohito404/k-shell.git ~/.local/share/kaminohito
cd ~/.local/share/kaminohito
# Install packages from manifest.toml components you want
# Copy configs to ~/.config/
# See manifest.toml for component list
```

### Updating

```bash
kaminohito update
# OR
cd ~/.local/share/kaminohito && git pull
```

### Configuration

**Never edit files in `~/.config/hypr/` directly.** Use:
- `~/.config/kaminohito/hypr-vars.lua` — override apps, keybinds, gaps, borders, etc.
- `~/.config/kaminohito/hypr-user.lua` — custom Hyprland config

Shell config: `~/.config/kaminohito/shell.json`
CLI config: `~/.config/kaminohito/cli.json`

### Wallpapers & Themes

Wallpapers go in `~/Pictures/Wallpapers`. Press `Super` → type `>wallpaper` to switch and auto-generate colors.

```bash
kaminohito wallpaper -f ~/Pictures/Wallpapers/your-wallpaper.jpg
kaminohito scheme set -n dynamic
```

### Default Keybinds (Same as Caelestia)

| Keybind | Action |
|---------|--------|
| `Super` (tap) | Open launcher |
| `Super + 1-9,0` | Go to workspace 1-10 |
| `Super + Alt + 1-9,0` | Move window to workspace |
| `Super + T` | Terminal |
| `Super + W` | Browser |
| `Super + C` | Editor |
| `Super + E` | File explorer |
| `Super + Q` | Close window |
| `Super + F` | Toggle fullscreen |
| `Super + S` | Toggle special workspace |
| `Super + M` | Toggle music workspace |
| `Super + R` | Toggle todo workspace |
| `Super + L` | Lock screen |
| `Super + V` | Clipboard history |
| `Super + Shift + S` | Screenshot region |

### Repository Structure

```
k-shell/
├── hypr/              # Hyprland configuration (Lua)
├── fish/              # Fish shell configuration
├── foot/              # Foot terminal configuration
├── fastfetch/         # Fastfetch configuration
├── btop/              # Btop configuration
├── micro/             # Micro editor configuration
├── thunar/            # Thunar file manager configuration
├── starship.toml      # Starship prompt configuration
├── caelestia/         # Caelestia shell configuration
├── quickshell/        # Quickshell/Caelestia shell source
├── assets/            # Shell assets (logos, gifs, fonts)
├── wallpapers/        # Curated wallpaper collection
├── firefox/           # Firefox userChrome.css & user.js
├── spotify/           # Spicetify theme for Spotify
├── vscode/            # VS Code / VSCodium settings
├── zen/               # Zen Browser configuration
├── cava/              # CAVA audio visualizer
├── htop/              # Htop configuration
├── nvtop/             # NVTOP configuration
├── fuzzel/            # Fuzzel launcher configuration
├── mpv/               # MPV configuration
├── gtk/               # GTK 3/4 configuration
├── qt/                # Qt configuration
├── manifest.toml      # Component manifest for CLI
└── README.md          # This file
```

### Components (from manifest.toml)

**Core (installed by default):**
- hypr, fish, foot, fastfetch, btop, micro, thunar, starship
- caelestia, quickshell, assets, wallpapers
- gtk, qt, auth, network, bluetooth, pipewire, clipboard, fonts, tools
- cava, htop, nvtop, fuzzel, mpv

**Optional:**
- spotify, vscodium, vscode, zen

Enable optional components during install:
```bash
kaminohito install --components spotify,vscodium,zen
```

### Requirements

- Arch Linux (or Arch-based)
- Hyprland
- Quickshell (git version)
- Fish shell
- AUR helper (paru/yay)

### Credits

- [Caelestia Shell](https://github.com/caelestia-dots/caelestia) — The foundation
- [Quickshell](https://quickshell.outfoxxed.me) — Widget engine
- [Hyprland](https://hypr.land) — Wayland compositor
- Kaminohito Sensei — Personalization & ricing ✨

### Support

- [Caelestia Discord](https://discord.gg/BGDCFCmMBk)
- Issues on this repository

---

**Konnichiwa! Enjoy your glassy desktop! 🌸**