#!/usr/bin/env python3
"""
Caelestia Live Wallpaper Daemon
Manages video wallpapers using mpv + wlr-layer-shell protocol.
Extracts colors from video frames for dynamic Material You theming.
"""

import os
import sys
import json
import asyncio
import signal
import subprocess
import time
import threading
from pathlib import Path
from typing import Dict, List, Optional, Any
from dataclasses import dataclass, asdict
from enum import Enum
import dbus
import dbus.service
import dbus.mainloop.glib
from gi.repository import GLib

# Add caelestia utils to path
sys.path.insert(0, "/usr/lib/python3.14/site-packages")
from caelestia.utils.material import get_colours_for_image
from caelestia.utils.scheme import Scheme, get_scheme
from caelestia.utils.theme import apply_colours
from caelestia.utils.paths import get_config, wallpaper_path_path, wallpapers_cache_dir
from caelestia.utils.colourfulness import get_variant
from materialyoucolor.hct import Hct
from materialyoucolor.utils.color_utils import argb_from_rgb
from PIL import Image

# ============================================================================
# Configuration & Data Classes
# ============================================================================

@dataclass
class MonitorInfo:
    name: str
    width: int
    height: int
    x: int
    y: int
    scale: float
    focused: bool

@dataclass
class WallpaperItem:
    path: str
    name: str
    type: str  # "video" | "gif" | "image"
    duration: float = 0
    loop: bool = True
    monitor: str = ""  # empty = all monitors

@dataclass
class LiveWallpaperState:
    enabled: bool = True
    current_wallpaper: Optional[WallpaperItem] = None
    playlist: List[WallpaperItem] = None
    playlist_index: int = 0
    shuffle: bool = False
    volume: float = 0.0  # 0.0 to 1.0
    auto_color: bool = True
    color_update_interval: float = 5.0  # seconds
    
    def __post_init__(self):
        if self.playlist is None:
            self.playlist = []


class WallpaperType(Enum):
    VIDEO = "video"
    GIF = "gif"
    IMAGE = "image"


VIDEO_EXTENSIONS = {".mp4", ".mkv", ".webm", ".mov", ".avi", ".flv", ".wmv", ".m4v"}
GIF_EXTENSIONS = {".gif"}
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff", ".bmp"}

# ============================================================================
# Color Extractor
# ============================================================================

class ColorExtractor:
    """Extracts Material You colors from video frames."""
    
    def __init__(self, update_interval: float = 5.0):
        self.update_interval = update_interval
        self._running = False
        self._task: Optional[asyncio.Task] = None
        self._current_scheme: Optional[Scheme] = None
        self._last_colors: Optional[Dict] = None
        self._frame_cache: Dict[str, Path] = {}
        
    async def start(self, wallpaper_path: Path, monitor: str):
        """Start color extraction for a wallpaper."""
        self._running = True
        self._task = asyncio.create_task(self._extract_loop(wallpaper_path, monitor))
        
    async def stop(self):
        """Stop color extraction."""
        self._running = False
        if self._task:
            self._task.cancel()
            try:
                await self._task
            except asyncio.CancelledError:
                pass
                
    async def _extract_loop(self, wallpaper_path: Path, monitor: str):
        """Main loop for extracting colors from video frames."""
        frame_path = self._get_frame_cache_path(wallpaper_path, monitor)
        
        while self._running:
            try:
                # Extract frame using mpv
                await self._extract_frame(wallpaper_path, frame_path)
                
                # Extract colors
                colors = await self._extract_colors(frame_path)
                
                if colors and colors != self._last_colors:
                    self._last_colors = colors
                    await self._apply_colors(colors)
                    
            except Exception as e:
                print(f"Color extraction error: {e}", file=sys.stderr)
                
            await asyncio.sleep(self.update_interval)
            
    async def _extract_frame(self, video_path: Path, output_path: Path):
        """Extract a single frame from video using mpv."""
        cmd = [
            "mpv",
            "--no-audio",
            "--vo=image:format=png:outdir=/tmp",
            "--frames=1",
            f"--start=0",
            str(video_path)
        ]
        
        # Run in thread to avoid blocking
        await asyncio.get_event_loop().run_in_executor(
            None, 
            lambda: subprocess.run(cmd, capture_output=True, timeout=10)
        )
        
        # Find the generated frame
        frame_files = list(Path("/tmp").glob("*.png"))
        if frame_files:
            latest = max(frame_files, key=lambda f: f.stat().st_mtime)
            latest.replace(output_path)
            
    def _get_frame_cache_path(self, video_path: Path, monitor: str) -> Path:
        """Get cache path for extracted frame."""
        cache_dir = wallpapers_cache_dir / f"live-{video_path.stem}-{monitor}"
        cache_dir.mkdir(parents=True, exist_ok=True)
        return cache_dir / "current_frame.png"
        
    async def _extract_colors(self, frame_path: Path) -> Optional[Dict]:
        """Extract Material You colors from frame."""
        try:
            with Image.open(frame_path) as img:
                img = img.convert("RGB")
                img.thumbnail((128, 128), Image.Resampling.LANCZOS)
                
                # Get variant (colorfulness)
                variant = get_variant(img)
                
                # Get dominant color for mode
                img.thumbnail((1, 1), Image.Resampling.LANCZOS)
                pixel = img.getpixel((0, 0))
                hct = Hct.from_int(argb_from_rgb(*pixel))
                mode = "light" if hct.tone > 60 else "dark"
                
                # Get full color scheme
                scheme = get_scheme()
                colors = get_colours_for_image(frame_path, scheme)
                
                return {
                    "mode": mode,
                    "variant": variant,
                    "colors": colors
                }
        except Exception as e:
            print(f"Color extraction failed: {e}", file=sys.stderr)
            return None
            
    async def _apply_colors(self, color_data: Dict):
        """Apply extracted colors to the system theme."""
        try:
            scheme = get_scheme()
            if scheme.name == "dynamic":
                scheme.mode = color_data["mode"]
                scheme.variant = color_data["variant"]
                scheme.update_colours()
                apply_colours(scheme.colours, scheme.mode)
                print(f"Applied dynamic colors: mode={scheme.mode}, variant={scheme.variant}")
        except Exception as e:
            print(f"Failed to apply colors: {e}", file=sys.stderr)


# ============================================================================
# MPV Manager
# ============================================================================

class MPVManager:
    """Manages mpv instances for video wallpaper playback."""
    
    def __init__(self):
        self._processes: Dict[str, subprocess.Popen] = {}  # monitor -> process
        self._sockets: Dict[str, str] = {}  # monitor -> socket path
        self._current_video: Dict[str, str] = {}  # monitor -> video path
        
    def _get_socket_path(self, monitor: str) -> str:
        return f"/tmp/mpv-wallpaper-{monitor}.sock"
        
    def start(self, video_path: Path, monitor: MonitorInfo, loop: bool = True, volume: float = 0.0) -> bool:
        """Start mpv for a monitor."""
        self.stop(monitor.name)
        
        socket_path = self._get_socket_path(monitor.name)
        
        # Remove old socket
        try:
            os.unlink(socket_path)
        except FileNotFoundError:
            pass
            
        # Build mpv command
        cmd = [
            "mpv",
            "--no-audio" if volume <= 0 else f"--volume={int(volume * 100)}",
            f"--loop={'inf' if loop else 'no'}",
            "--vo=gpu-next",
            "--gpu-context=wayland",
            f"--wayland-app-id=caelestia-wallpaper-{monitor.name}",
            f"--input-ipc-server={socket_path}",
            "--no-terminal",
            "--no-config",
            "--no-osc",
            "--no-input-default-bindings",
            "--hwdec=auto",
            "--vd-lavc-threads=2",
            str(video_path)
        ]
        
        # Set WAYLAND_DISPLAY for the specific monitor
        env = os.environ.copy()
        env["WAYLAND_DISPLAY"] = os.environ.get("WAYLAND_DISPLAY", "wayland-0")
        
        try:
            proc = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                env=env,
                start_new_session=True
            )
            
            self._processes[monitor.name] = proc
            self._sockets[monitor.name] = socket_path
            self._current_video[monitor.name] = str(video_path)
            
            # Wait for socket to be ready
            for _ in range(50):
                if os.path.exists(socket_path):
                    break
                time.sleep(0.05)
                
            return True
            
        except Exception as e:
            print(f"Failed to start mpv for {monitor.name}: {e}", file=sys.stderr)
            return False
            
    def stop(self, monitor: str):
        """Stop mpv for a monitor."""
        if monitor in self._processes:
            proc = self._processes[monitor]
            try:
                proc.terminate()
                proc.wait(timeout=2)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
            except Exception:
                pass
            finally:
                self._processes.pop(monitor, None)
                self._sockets.pop(monitor, None)
                self._current_video.pop(monitor, None)
                
                # Clean up socket
                socket_path = self._get_socket_path(monitor)
                try:
                    os.unlink(socket_path)
                except FileNotFoundError:
                    pass
                    
    def stop_all(self):
        """Stop all mpv instances."""
        for monitor in list(self._processes.keys()):
            self.stop(monitor)
            
    def send_command(self, monitor: str, command: List) -> Optional[Any]:
        """Send JSON IPC command to mpv."""
        socket_path = self._sockets.get(monitor)
        if not socket_path or not os.path.exists(socket_path):
            return None
            
        try:
            import socket
            sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            sock.settimeout(1)
            sock.connect(socket_path)
            
            request = {"command": command}
            sock.send((json.dumps(request) + "\n").encode())
            
            response = sock.recv(4096).decode()
            sock.close()
            
            return json.loads(response)
        except Exception as e:
            print(f"IPC error for {monitor}: {e}", file=sys.stderr)
            return None
            
    def pause(self, monitor: str):
        self.send_command(monitor, ["set_property", "pause", True])
        
    def resume(self, monitor: str):
        self.send_command(monitor, ["set_property", "pause", False])
        
    def set_volume(self, monitor: str, volume: float):
        self.send_command(monitor, ["set_property", "volume", int(volume * 100)])
        
    def get_time_pos(self, monitor: str) -> Optional[float]:
        resp = self.send_command(monitor, ["get_property", "time-pos"])
        return resp.get("data") if resp and "data" in resp else None
        
    def get_duration(self, monitor: str) -> Optional[float]:
        resp = self.send_command(monitor, ["get_property", "duration"])
        return resp.get("data") if resp and "data" in resp else None
        
    def is_playing(self, monitor: str) -> bool:
        resp = self.send_command(monitor, ["get_property", "pause"])
        return resp and "data" in resp and not resp["data"]


# ============================================================================
# Main Daemon
# ============================================================================

class LiveWallpaperDaemon:
    """Main daemon for live wallpaper management."""
    
    def __init__(self):
        self.state = LiveWallpaperState()
        self.mpv = MPVManager()
        self.color_extractor = ColorExtractor()
        self._running = False
        self._monitors: List[MonitorInfo] = []
        self._config_path = Path.home() / ".config" / "caelestia" / "live-wallpaper" / "state.json"
        self._wallpaper_dir = Path.home() / "Pictures" / "LiveWallpapers"
        self._wallpaper_dir.mkdir(parents=True, exist_ok=True)
        self._config_path.parent.mkdir(parents=True, exist_ok=True)
        
        # Load saved state
        self._load_state()
        
    def _load_state(self):
        """Load saved state from disk."""
        try:
            if self._config_path.exists():
                data = json.loads(self._config_path.read_text())
                self.state.enabled = data.get("enabled", True)
                self.state.volume = data.get("volume", 0.0)
                self.state.auto_color = data.get("auto_color", True)
                self.state.color_update_interval = data.get("color_update_interval", 5.0)
                self.state.shuffle = data.get("shuffle", False)
                
                # Load playlist
                playlist_data = data.get("playlist", [])
                self.state.playlist = [WallpaperItem(**item) for item in playlist_data]
                self.state.playlist_index = data.get("playlist_index", 0)
                
                # Load current wallpaper
                current = data.get("current_wallpaper")
                if current:
                    self.state.current_wallpaper = WallpaperItem(**current)
                    
                print(f"Loaded state: {len(self.state.playlist)} wallpapers in playlist")
        except Exception as e:
            print(f"Failed to load state: {e}", file=sys.stderr)
            
    def _save_state(self):
        """Save state to disk."""
        try:
            data = {
                "enabled": self.state.enabled,
                "volume": self.state.volume,
                "auto_color": self.state.auto_color,
                "color_update_interval": self.state.color_update_interval,
                "shuffle": self.state.shuffle,
                "playlist": [asdict(item) for item in self.state.playlist],
                "playlist_index": self.state.playlist_index,
                "current_wallpaper": asdict(self.state.current_wallpaper) if self.state.current_wallpaper else None
            }
            self._config_path.write_text(json.dumps(data, indent=2))
        except Exception as e:
            print(f"Failed to save state: {e}", file=sys.stderr)
            
    async def _get_monitors(self) -> List[MonitorInfo]:
        """Get monitor information from Hyprland."""
        try:
            result = subprocess.run(
                ["hyprctl", "monitors", "-j"],
                capture_output=True,
                text=True,
                check=True
            )
            monitors_data = json.loads(result.stdout)
            
            self._monitors = [
                MonitorInfo(
                    name=m["name"],
                    width=m["width"],
                    height=m["height"],
                    x=m["x"],
                    y=m["y"],
                    scale=m["scale"],
                    focused=m.get("focused", False)
                )
                for m in monitors_data
            ]
            return self._monitors
        except Exception as e:
            print(f"Failed to get monitors: {e}", file=sys.stderr)
            return []
            
    def _detect_type(self, path: Path) -> WallpaperType:
        """Detect wallpaper type from extension."""
        ext = path.suffix.lower()
        if ext in VIDEO_EXTENSIONS:
            return WallpaperType.VIDEO
        elif ext in GIF_EXTENSIONS:
            return WallpaperType.GIF
        elif ext in IMAGE_EXTENSIONS:
            return WallpaperType.IMAGE
        else:
            return WallpaperType.VIDEO  # default
            
    def scan_wallpapers(self) -> List[WallpaperItem]:
        """Scan wallpaper directory for valid files."""
        items = []
        for ext in VIDEO_EXTENSIONS | GIF_EXTENSIONS | IMAGE_EXTENSIONS:
            for file in self._wallpaper_dir.rglob(f"*{ext}"):
                wtype = self._detect_type(file)
                items.append(WallpaperItem(
                    path=str(file),
                    name=file.stem,
                    type=wtype.value
                ))
        return items
        
    async def set_wallpaper(self, item: WallpaperItem, monitor: str = "") -> bool:
        """Set wallpaper on specified monitor(s)."""
        video_path = Path(item.path)
        if not video_path.exists():
            print(f"Wallpaper not found: {video_path}", file=sys.stderr)
            return False
            
        monitors = await self._get_monitors()
        if not monitors:
            print("No monitors found", file=sys.stderr)
            return False
            
        target_monitors = [m for m in monitors if not monitor or m.name == monitor]
        if not target_monitors:
            print(f"Monitor not found: {monitor}", file=sys.stderr)
            return False
            
        success = True
        for mon in target_monitors:
            if self.mpv.start(video_path, mon, item.loop, self.state.volume):
                print(f"Started wallpaper on {mon.name}: {item.name}")
                
                # Start color extraction for first monitor
                if mon == target_monitors[0] and self.state.auto_color:
                    self.color_extractor.update_interval = self.state.color_update_interval
                    await self.color_extractor.start(video_path, mon.name)
            else:
                success = False
                
        if success:
            self.state.current_wallpaper = item
            self._save_state()
            
        return success
        
    async def play(self):
        """Play current wallpaper."""
        if self.state.current_wallpaper:
            await self.set_wallpaper(self.state.current_wallpaper)
            
    async def stop(self):
        """Stop all wallpapers."""
        self.mpv.stop_all()
        await self.color_extractor.stop()
        
    async def next_wallpaper(self):
        """Play next wallpaper in playlist."""
        if not self.state.playlist:
            return
            
        if self.state.shuffle:
            import random
            self.state.playlist_index = random.randrange(len(self.state.playlist))
        else:
            self.state.playlist_index = (self.state.playlist_index + 1) % len(self.state.playlist)
            
        await self.set_wallpaper(self.state.playlist[self.state.playlist_index])
        
    async def prev_wallpaper(self):
        """Play previous wallpaper in playlist."""
        if not self.state.playlist:
            return
            
        self.state.playlist_index = (self.state.playlist_index - 1) % len(self.state.playlist)
        await self.set_wallpaper(self.state.playlist[self.state.playlist_index])
        
    def set_volume(self, volume: float):
        """Set volume for all monitors (0.0 to 1.0)."""
        self.state.volume = max(0.0, min(1.0, volume))
        for monitor in self._monitors:
            self.mpv.set_volume(monitor.name, self.state.volume)
        self._save_state()
        
    def toggle_pause(self):
        """Toggle pause for all monitors."""
        for monitor in self._monitors:
            if self.mpv.is_playing(monitor.name):
                self.mpv.pause(monitor.name)
            else:
                self.mpv.resume(monitor.name)
                
    def add_to_playlist(self, path: str) -> bool:
        """Add wallpaper to playlist."""
        p = Path(path)
        if not p.exists():
            return False
            
        wtype = self._detect_type(p)
        item = WallpaperItem(path=str(p), name=p.stem, type=wtype.value)
        self.state.playlist.append(item)
        self._save_state()
        return True
        
    def remove_from_playlist(self, index: int) -> bool:
        """Remove wallpaper from playlist."""
        if 0 <= index < len(self.state.playlist):
            self.state.playlist.pop(index)
            if self.state.playlist_index >= len(self.state.playlist):
                self.state.playlist_index = 0
            self._save_state()
            return True
        return False
        
    def clear_playlist(self):
        """Clear playlist."""
        self.state.playlist.clear()
        self.state.playlist_index = 0
        self._save_state()
        
    def get_status(self) -> Dict:
        """Get current status."""
        return {
            "enabled": self.state.enabled,
            "current": asdict(self.state.current_wallpaper) if self.state.current_wallpaper else None,
            "playlist": [asdict(item) for item in self.state.playlist],
            "playlist_index": self.state.playlist_index,
            "volume": self.state.volume,
            "shuffle": self.state.shuffle,
            "auto_color": self.state.auto_color,
            "monitors": [asdict(m) for m in self._monitors]
        }


# ============================================================================
# DBus Service
# ============================================================================

class LiveWallpaperDBusService(dbus.service.Object):
    """DBus service for controlling the daemon."""
    
    def __init__(self, daemon: LiveWallpaperDaemon):
        self.daemon = daemon
        bus_name = dbus.service.BusName("org.caelestia.LiveWallpaper", bus=dbus.SessionBus())
        super().__init__(bus_name, "/org/caelestia/LiveWallpaper")
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="s")
    def GetStatus(self):
        return json.dumps(self.daemon.get_status())
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="s", out_signature="b")
    def SetWallpaper(self, path):
        # Run async in event loop
        asyncio.run_coroutine_threadsafe(
            self.daemon.set_wallpaper(WallpaperItem(path=path, name=Path(path).stem, type="video")),
            self.daemon._loop
        ).result(timeout=10)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def Play(self):
        asyncio.run_coroutine_threadsafe(self.daemon.play(), self.daemon._loop).result(timeout=10)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def Stop(self):
        asyncio.run_coroutine_threadsafe(self.daemon.stop(), self.daemon._loop).result(timeout=10)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def Next(self):
        asyncio.run_coroutine_threadsafe(self.daemon.next_wallpaper(), self.daemon._loop).result(timeout=10)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def Previous(self):
        asyncio.run_coroutine_threadsafe(self.daemon.prev_wallpaper(), self.daemon._loop).result(timeout=10)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="d", out_signature="b")
    def SetVolume(self, volume):
        self.daemon.set_volume(volume)
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def TogglePause(self):
        self.daemon.toggle_pause()
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="s", out_signature="b")
    def AddToPlaylist(self, path):
        return self.daemon.add_to_playlist(path)
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="i", out_signature="b")
    def RemoveFromPlaylist(self, index):
        return self.daemon.remove_from_playlist(index)
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="", out_signature="b")
    def ClearPlaylist(self):
        self.daemon.clear_playlist()
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="b", out_signature="b")
    def SetAutoColor(self, enabled):
        self.daemon.state.auto_color = enabled
        self.daemon._save_state()
        return True
        
    @dbus.service.method("org.caelestia.LiveWallpaper", in_signature="b", out_signature="b")
    def SetShuffle(self, enabled):
        self.daemon.state.shuffle = enabled
        self.daemon._save_state()
        return True


# ============================================================================
# Main Entry Point
# ============================================================================

async def main():
    """Main daemon entry point."""
    daemon = LiveWallpaperDaemon()
    
    # Initialize DBus
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    
    # Create service
    service = LiveWallpaperDBusService(daemon)
    
    # Store loop reference for DBus callbacks
    daemon._loop = asyncio.get_event_loop()
    
    # Auto-play current wallpaper if enabled
    if daemon.state.enabled and daemon.state.current_wallpaper:
        await daemon.play()
        
    print("Live Wallpaper Daemon started")
    
    # Run GLib main loop
    loop = GLib.MainLoop()
    
    def signal_handler(sig, frame):
        print("Shutting down...")
        asyncio.run_coroutine_threadsafe(daemon.stop(), daemon._loop)
        loop.quit()
        
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)
    
    try:
        loop.run()
    except KeyboardInterrupt:
        pass
    finally:
        await daemon.stop()
        print("Live Wallpaper Daemon stopped")


if __name__ == "__main__":
    asyncio.run(main())