/*
 * Caelestia Bar Button - Wallpaper Manager
 * Add to your bar entries in shell.json:
 *   { "enabled": true, "id": "wallpaper_manager" }
 * 
 * Place at: ~/.config/quickshell/caelestia/modules/bar/WallpaperManagerButton.qml
 */

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls

Item {
    id: root
    
    property alias visible: button.visible
    
    // Check if live wallpaper is active
    property bool liveActive: false
    property string currentWallpaper: ""
    
    function updateStatus() {
        var result = Shell.exec("cwl status 2>/dev/null || echo '{}'")
        try {
            var status = JSON.parse(result.stdout || "{}")
            liveActive = status.enabled === true
            currentWallpaper = status.current?.name || ""
        } catch(e) {
            liveActive = false
            currentWallpaper = ""
        }
    }
    
    Component.onCompleted: {
        updateStatus()
    }
    
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: updateStatus()
    }
    
    StyledButton {
        id: button
        width: implicitWidth
        height: Tokens.sizes.bar.innerHeight
        
        leadingIcon: liveActive ? "live_tv" : "photo_library"
        trailingIcon: "chevron_right"
        checkable: true
        checked: false
        
        // Tooltip
        ToolTip {
            text: liveActive ? ("Live: " + currentWallpaper) : "Open Wallpaper Manager"
            delay: 500
        }
        
        onClicked: {
            // Toggle wallpaper manager panel
            Shell.ipc_call("wallpaper_manager_toggle")
        }
        
        // Right-click for quick menu
        CustomMouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            onClicked: showQuickMenu(mouse.x, mouse.y)
        }
    }
    
    function showQuickMenu(x, y) {
        var actions = [
            { text: liveActive ? "Stop Live Wallpaper" : "Start Live Wallpaper", icon: liveActive ? "stop" : "play_arrow", action: "cwl toggle" },
            { text: "Next Live Wallpaper", icon: "skip_next", action: "cwl next", enabled: liveActive },
            { text: "Previous Live Wallpaper", icon: "skip_previous", action: "cwl prev", enabled: liveActive },
            { text: "Open Wallpaper Manager", icon: "photo_library", action: "qs -c caelestia ipc call wallpaper_manager_panel show" },
            { text: "Set Static Wallpaper", icon: "image", action: "caelestia wallpaper pick" },
            { text: "Scan Wallpapers", icon: "refresh", action: "cwl scan" },
            { text: "Open Wallpaper Folder", icon: "folder_open", action: "dolphin ~/Pictures/Wallpapers" },
            { text: "Open Live Wallpaper Folder", icon: "folder_open", action: "dolphin ~/Pictures/LiveWallpapers" }
        ]
        
        // Create context menu
        var menu = Menu {
            x: x
            y: y
            
            Repeater {
                model: actions
                delegate: MenuItem {
                    text: modelData.text
                    leadingIcon: modelData.icon
                    enabled: modelData.enabled !== false
                    onTriggered: Shell.exec(modelData.action)
                }
            }
        }
        
        menu.open()
    }
}