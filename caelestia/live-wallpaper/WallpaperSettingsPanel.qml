/*
 * Caelestia Wallpaper Settings Panel
 * Integrated into the shell's settings/dashboard
 * 
 * Place at: ~/.config/quickshell/caelestia/components/wallpaper/WallpaperSettingsPanel.qml
 * Use in settings or dashboard
 */

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root
    property bool liveWallpaperEnabled: Config.background.liveWallpaperEnabled
    property string liveWallpaperSource: Config.background.liveWallpaperSource
    property bool autoColor: Config.background.liveWallpaperAutoColor
    property int colorInterval: Config.background.liveWallpaperColorInterval
    property real volume: Config.background.liveWallpaperVolume
    property bool loop: Config.background.liveWallpaperLoop
    property bool shuffle: Config.background.liveWallpaperShuffle
    
    // Live wallpaper state
    property var liveStatus: {}
    property bool daemonRunning: false
    
    function refreshStatus() {
        var result = Shell.exec("cwl status 2>/dev/null || echo '{}'")
        try {
            liveStatus = JSON.parse(result.stdout || "{}")
            daemonRunning = liveStatus.enabled === true
        } catch(e) {
            liveStatus = {}
            daemonRunning = false
        }
    }
    
    function toggleDaemon() {
        if (daemonRunning) {
            Shell.exec("systemctl --user stop live-wallpaper.service")
        } else {
            Shell.exec("systemctl --user start live-wallpaper.service")
        }
        // Refresh after a moment
        Qt.callLater(refreshStatus)
    }
    
    function setLiveWallpaper(path) {
        Shell.exec("cwl set '" + path + "'")
        liveWallpaperSource = path
        refreshStatus()
    }
    
    function openWallpaperManager() {
        // Open the drawer/panel
        Shell.ipc_call("wallpaper_manager", "show")
    }
    
    Component.onCompleted: refreshStatus()
    
    // Auto-refresh timer
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: refreshStatus()
    }
    
    Column {
        anchors.fill: parent
        spacing: Tokens.spacing.large
        
        // Live Wallpaper Section
        SettingsSection {
            title: "Live Wallpapers"
            icon: "live_tv"
            
            Column {
                spacing: Tokens.spacing.medium
                
                // Daemon toggle
                SettingsRow {
                    title: "Live Wallpaper Daemon"
                    subtitle: daemonRunning ? "Running" : "Stopped"
                    
                    StyledSwitch {
                        checked: daemonRunning
                        onClicked: toggleDaemon()
                    }
                }
                
                // Auto color extraction
                SettingsRow {
                    title: "Auto Color Extraction"
                    subtitle: "Extract colors from video frames for dynamic theming"
                    
                    StyledSwitch {
                        checked: autoColor
                        onClicked: {
                            autoColor = !autoColor
                            Shell.exec("cwl autocolor " + (autoColor ? "true" : "false"))
                        }
                    }
                }
                
                // Color update interval
                SettingsRow {
                    title: "Color Update Interval"
                    subtitle: "How often to extract colors from video (ms)"
                    
                    StyledSlider {
                        Layout.fillWidth: true
                        minimum: 1000
                        maximum: 30000
                        stepSize: 1000
                        value: colorInterval
                        onValueChanged: {
                            colorInterval = value
                            Shell.exec("cwl autocolor-interval " + value) // Would need to add this command
                        }
                    }
                }
                
                // Volume
                SettingsRow {
                    title: "Volume"
                    subtitle: "Live wallpaper audio volume"
                    
                    StyledSlider {
                        Layout.fillWidth: true
                        minimum: 0
                        maximum: 1
                        stepSize: 0.1
                        value: volume
                        onValueChanged: {
                            volume = value
                            Shell.exec("cwl volume " + value)
                        }
                    }
                }
                
                // Loop
                SettingsRow {
                    title: "Loop Playback"
                    subtitle: "Repeat video when it ends"
                    
                    StyledSwitch {
                        checked: loop
                        onClicked: {
                            loop = !loop
                            // Would need to add cwl loop command
                        }
                    }
                }
                
                // Shuffle
                SettingsRow {
                    title: "Shuffle Playlist"
                    subtitle: "Randomize playlist order"
                    
                    StyledSwitch {
                        checked: shuffle
                        onClicked: {
                            shuffle = !shuffle
                            Shell.exec("cwl shuffle " + (shuffle ? "true" : "false"))
                        }
                    }
                }
                
                // Current wallpaper info
                SettingsRow {
                    visible: liveStatus.current
                    title: "Current Live Wallpaper"
                    subtitle: liveStatus.current?.name || "None"
                    
                    Row {
                        spacing: 8
                        StyledButton {
                            text: "Stop"
                            leadingIcon: "stop"
                            onClicked: Shell.exec("cwl stop")
                        }
                        StyledButton {
                            text: "Next"
                            leadingIcon: "skip_next"
                            onClicked: Shell.exec("cwl next")
                        }
                    }
                }
                
                // Open full manager
                SettingsRow {
                    title: "Open Wallpaper Manager"
                    subtitle: "Browse, organize, and manage all wallpapers"
                    
                    StyledButton {
                        text: "Open Manager"
                        leadingIcon: "photo_library"
                        onClicked: openWallpaperManager()
                    }
                }
            }
        }
        
        // Static Wallpaper Section
        SettingsSection {
            title: "Static Wallpapers"
            icon: "image"
            
            Column {
                spacing: Tokens.spacing.medium
                
                SettingsRow {
                    title: "Current Wallpaper"
                    subtitle: Wallpapers.current || "None"
                    
                    StyledButton {
                        text: "Change"
                        leadingIcon: "photo_library"
                        onClicked: Shell.exec("caelestia wallpaper pick")
                    }
                }
                
                SettingsRow {
                    title: "Random Wallpaper"
                    subtitle: "Pick a random wallpaper from your collection"
                    
                    StyledButton {
                        text: "Randomize"
                        leadingIcon: "shuffle"
                        onClicked: Shell.exec("caelestia wallpaper random")
                    }
                }
                
                SettingsRow {
                    title: "Wallpaper Folder"
                    subtitle: "~/Pictures/Wallpapers"
                    
                    StyledButton {
                        text: "Open Folder"
                        leadingIcon: "folder_open"
                        onClicked: Shell.exec("dolphin ~/Pictures/Wallpapers")
                    }
                }
            }
        }
        
        // Live Wallpaper Folder
        SettingsSection {
            title: "Live Wallpaper Folder"
            icon: "folder"
            
            Column {
                spacing: Tokens.spacing.medium
                
                SettingsRow {
                    title: "Live Wallpaper Directory"
                    subtitle: "~/Pictures/LiveWallpapers"
                    
                    StyledButton {
                        text: "Open Folder"
                        leadingIcon: "folder_open"
                        onClicked: Shell.exec("dolphin ~/Pictures/LiveWallpapers")
                    }
                }
                
                SettingsRow {
                    title: "Scan for New Wallpapers"
                    subtitle: "Refresh the wallpaper database"
                    
                    StyledButton {
                        text: "Scan Now"
                        leadingIcon: "refresh"
                        onClicked: {
                            Shell.exec("cwl scan")
                            refreshStatus()
                        }
                    }
                }
                
                SettingsRow {
                    title: "Add Folder Link"
                    subtitle: "Link a folder to your live wallpapers directory"
                    
                    StyledButton {
                        text: "Add Folder"
                        leadingIcon: "add_to_folder"
                        onClicked: Shell.exec("zenity --file-selection --directory --title='Select Folder to Link' 2>/dev/null | xargs -I {} ln -sf {} ~/Pictures/LiveWallpapers/ 2>/dev/null; cwl scan; refreshStatus()")
                    }
                }
            }
        }
        
        // Playlist Management
        SettingsSection {
            title: "Playlist"
            icon: "playlist_play"
            
            Column {
                spacing: Tokens.spacing.medium
                
                SettingsRow {
                    title: "Playlist Length"
                    subtitle: (liveStatus.playlist?.length || 0) + " wallpapers"
                    
                    StyledButton {
                        text: "View Playlist"
                        leadingIcon: "playlist_play"
                        onClicked: {
                            var status = liveStatus
                            var msg = "Playlist:\n"
                            if (status.playlist) {
                                for (var i = 0; i < status.playlist.length; i++) {
                                    msg += (i === status.playlist_index ? "▶ " : "  ") + status.playlist[i].name + "\n"
                                }
                            } else {
                                msg += "Empty"
                            }
                            Shell.notify("Live Wallpaper Playlist", msg)
                        }
                    }
                }
                
                SettingsRow {
                    title: "Clear Playlist"
                    subtitle: "Remove all wallpapers from playlist"
                    
                    StyledButton {
                        text: "Clear"
                        leadingIcon: "clear_all"
                        color: Colours.palette.m3errorContainer
                        onClicked: Shell.exec("cwl clear")
                    }
                }
            }
        }
    }
}


// Reusable Settings Components
Component {
    id: SettingsSection
    property string title: ""
    property string icon: ""
    
    Column {
        width: parent.width
        spacing: Tokens.spacing.medium
        
        // Section header
        Row {
            spacing: Tokens.spacing.small
            MaterialIcon { text: icon; color: Colours.palette.m3primary; fontSize: 20 }
            StyledText { text: title; font: Tokens.font.body.builders.large.size(18 * 2).weight(Font.Bold).build(); color: Colours.palette.m3onSurface }
        }
        
        // Content
        StyledRect {
            width: parent.width
            color: Colours.palette.m3surfaceContainer
            radius: Tokens.rounding.large
            padding: Tokens.padding.medium
            
            Column {
                id: content
                spacing: Tokens.spacing.medium
            }
        }
    }
}

Component {
    id: SettingsRow
    property string title: ""
    property string subtitle: ""
    
    Column {
        width: parent.width
        spacing: 4
        
        Row {
            width: parent.width
            spacing: Tokens.spacing.medium
            
            Column {
                Layout.fillWidth: true
                spacing: 2
                StyledText { text: title; font: Tokens.font.body.medium; color: Colours.palette.m3onSurface }
                StyledText { visible: subtitle.length > 0; text: subtitle; font: Tokens.font.body.small; color: Colours.palette.m3onSurfaceVariant }
            }
            
            // Actions go here (loaded by parent)
            Item { id: actions; Layout.fillWidth: true }
        }
    }
}