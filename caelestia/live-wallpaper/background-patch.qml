/*
 * Patch for Background.qml to support live wallpapers
 * 
 * Option 1: Replace the Wallpaper loader in Background.qml with this component
 * Option 2: Add this as a new layer behind the existing wallpaper
 * 
 * To use: Copy this to ~/.config/quickshell/caelestia/modules/background/LiveWallpaperBackground.qml
 * And modify Background.qml to use it
 */

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers

// Live Wallpaper Background Layer
// Sits at the bottom layer (below regular wallpaper)
Variants {
    model: Screens.screens.filter(s => GlobalConfig.forScreen(s.name).background.liveWallpaperEnabled)

    StyledWindow {
        id: liveWallpaperWin

        required property ShellScreen modelData

        screen: modelData
        name: "live-wallpaper-background"
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        color: "transparent"
        surfaceFormat.opaque: false

        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true

        // Register as background component
        ShellState.ComponentRef {
            screen: liveWallpaperWin.screen
            slot: "live-wallpaper"
            component: liveWallpaperWin
        }

        // Video Wallpaper Item
        LiveWallpaper {
            id: liveWallpaper
            anchors.fill: parent
            screen: liveWallpaperWin.modelData
            source: Config.background.liveWallpaperSource
            enabled: Config.background.liveWallpaperEnabled
            autoColor: Config.background.liveWallpaperAutoColor
            colorUpdateInterval: Config.background.liveWallpaperColorInterval
        }
    }
}

/*
 * INTEGRATION INSTRUCTIONS:
 * 
 * 1. Add these config options to your Caelestia config (shell.json or hypr-vars.lua):
 * 
 * "background": {
 *     "liveWallpaperEnabled": true,
 *     "liveWallpaperSource": "",
 *     "liveWallpaperAutoColor": true,
 *     "liveWallpaperColorInterval": 5000,
 *     "liveWallpaperVolume": 0.0,
 *     "liveWallpaperLoop": true,
 *     "liveWallpaperShuffle": false
 * }
 * 
 * 2. In Background.qml, replace or add the LiveWallpaper layer:
 * 
 * // Add this import at top:
 * import "LiveWallpaperBackground.qml"
 * 
 * // Then inside the Background component, add:
 * LiveWallpaperBackground {}
 * 
 * 3. The LiveWallpaper.qml component handles the actual video playback
 *    via the daemon (DBus IPC).
 */