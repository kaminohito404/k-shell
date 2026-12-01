#!/usr/bin/env python3
"""
Caelestia Live Wallpaper Manager - CLI Tool
Manage live wallpapers from command line.
"""

import sys
import json
import argparse
import asyncio
import dbus
from pathlib import Path

# Add to path
sys.path.insert(0, str(Path(__file__).parent))

def get_dbus_proxy():
    """Get DBus proxy for the daemon."""
    try:
        bus = dbus.SessionBus()
        proxy = bus.get_object("org.caelestia.LiveWallpaper", "/org/caelestia/LiveWallpaper")
        return dbus.Interface(proxy, "org.caelestia.LiveWallpaper")
    except Exception as e:
        print(f"Error: Could not connect to daemon. Is it running? ({e})", file=sys.stderr)
        return None

def cmd_status(args):
    """Show current status."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
        
    try:
        status = json.loads(proxy.GetStatus())
        print(json.dumps(status, indent=2))
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_play(args):
    """Play current wallpaper."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.Play()
        print("Playing")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_stop(args):
    """Stop wallpaper."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.Stop()
        print("Stopped")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_next(args):
    """Next wallpaper."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.Next()
        print("Next")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_prev(args):
    """Previous wallpaper."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.Previous()
        print("Previous")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_set(args):
    """Set wallpaper."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        path = str(Path(args.path).resolve())
        proxy.SetWallpaper(path)
        print(f"Set wallpaper: {path}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_volume(args):
    """Set volume."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.SetVolume(args.volume)
        print(f"Volume: {args.volume}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_toggle(args):
    """Toggle pause."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.TogglePause()
        print("Toggled pause")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_add(args):
    """Add to playlist."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        path = str(Path(args.path).resolve())
        proxy.AddToPlaylist(path)
        print(f"Added to playlist: {path}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_remove(args):
    """Remove from playlist."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.RemoveFromPlaylist(args.index)
        print(f"Removed index {args.index}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_clear(args):
    """Clear playlist."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.ClearPlaylist()
        print("Playlist cleared")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_autocolor(args):
    """Toggle auto color extraction."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.SetAutoColor(args.enabled)
        print(f"Auto color: {'enabled' if args.enabled else 'disabled'}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_shuffle(args):
    """Toggle shuffle."""
    proxy = get_dbus_proxy()
    if not proxy:
        return 1
    try:
        proxy.SetShuffle(args.enabled)
        print(f"Shuffle: {'enabled' if args.enabled else 'disabled'}")
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return 1
    return 0

def cmd_scan(args):
    """Scan for wallpapers."""
    from live_wallpaper_daemon import LiveWallpaperDaemon
    daemon = LiveWallpaperDaemon()
    items = daemon.scan_wallpapers()
    for item in items:
        print(f"  {item.name} ({item.type}) - {item.path}")
    print(f"\nFound {len(items)} wallpapers")
    return 0

def main():
    parser = argparse.ArgumentParser(prog="cwl", description="Caelestia Live Wallpaper Manager")
    subparsers = parser.add_subparsers(dest="command", required=True)
    
    # status
    subparsers.add_parser("status", help="Show current status")
    
    # play
    subparsers.add_parser("play", help="Play current wallpaper")
    
    # stop
    subparsers.add_parser("stop", help="Stop wallpaper")
    
    # next
    subparsers.add_parser("next", help="Next wallpaper in playlist")
    
    # prev
    subparsers.add_parser("prev", help="Previous wallpaper in playlist")
    
    # set
    set_parser = subparsers.add_parser("set", help="Set wallpaper")
    set_parser.add_argument("path", help="Path to video/image file")
    
    # volume
    vol_parser = subparsers.add_parser("volume", help="Set volume (0.0 to 1.0)")
    vol_parser.add_argument("volume", type=float, help="Volume level")
    
    # toggle
    subparsers.add_parser("toggle", help="Toggle pause/play")
    
    # add
    add_parser = subparsers.add_parser("add", help="Add to playlist")
    add_parser.add_argument("path", help="Path to video/image file")
    
    # remove
    rm_parser = subparsers.add_parser("remove", help="Remove from playlist")
    rm_parser.add_argument("index", type=int, help="Playlist index")
    
    # clear
    subparsers.add_parser("clear", help="Clear playlist")
    
    # autocolor
    ac_parser = subparsers.add_parser("autocolor", help="Toggle auto color extraction")
    ac_parser.add_argument("enabled", type=lambda x: x.lower() == "true", help="true/false")
    
    # shuffle
    sh_parser = subparsers.add_parser("shuffle", help="Toggle shuffle mode")
    sh_parser.add_argument("enabled", type=lambda x: x.lower() == "true", help="true/false")
    
    # scan
    subparsers.add_parser("scan", help="Scan wallpaper directory")
    
    args = parser.parse_args()
    
    commands = {
        "status": cmd_status,
        "play": cmd_play,
        "stop": cmd_stop,
        "next": cmd_next,
        "prev": cmd_prev,
        "set": cmd_set,
        "volume": cmd_volume,
        "toggle": cmd_toggle,
        "add": cmd_add,
        "remove": cmd_remove,
        "clear": cmd_clear,
        "autocolor": cmd_autocolor,
        "shuffle": cmd_shuffle,
        "scan": cmd_scan,
    }
    
    if args.command in commands:
        return commands[args.command](args)
    else:
        parser.print_help()
        return 1

if __name__ == "__main__":
    sys.exit(main())