/*
 * Caelestia Live Wallpaper QML Component
 * Integrates video wallpapers into the shell using wlr-layer-shell
 * Place this in: /etc/xdg/quickshell/caelestia/modules/background/LiveWallpaper.qml
 * Or in user config: ~/.config/quickshell/caelestia/modules/background/LiveWallpaper.qml
 */

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    property string source: ""
    property bool enabled: Config.background.wallpaperEnabled && Config.background.liveWallpaperEnabled
    property string monitor: ""
    property bool autoColor: true
    property real colorUpdateInterval: 5000 // ms

    // Internal state
    property bool _playing: false
    property string _currentSource: ""

    // DBus connection for daemon control
    property var _dbusService: null

    function _initDBus() {
        try {
            var bus = DBus.sessionBus()
            _dbusService = bus.createInterface(
                "org.caelestia.LiveWallpaper",
                "/org/caelestia/LiveWallpaper",
                "org.caelestia.LiveWallpaper"
            )
        } catch (e) {
            console.warn("LiveWallpaper: DBus not available:", e)
        }
    }

    Component.onCompleted: {
        _initDBus()
        
        // Watch for config changes
        Config.background.onLiveWallpaperEnabledChanged.connect(_onEnabledChanged)
        Config.background.onLiveWallpaperSourceChanged.connect(_onSourceChanged)
        
        if (enabled && source) {
            _play(source)
        }
    }

    Component.onDestruction: {
        _stop()
    }

    function _onEnabledChanged() {
        if (Config.background.liveWallpaperEnabled) {
            if (source) _play(source)
        } else {
            _stop()
        }
    }

    function _onSourceChanged(newSource) {
        if (enabled && newSource) {
            _play(newSource)
        }
    }

    function _play(path) {
        if (_currentSource === path && _playing) return
        
        _currentSource = path
        _playing = true
        
        if (_dbusService) {
            try {
                _dbusService.SetWallpaper(path)
            } catch (e) {
                console.error("LiveWallpaper: Failed to set wallpaper:", e)
            }
        }
    }

    function _stop() {
        if (!_playing) return
        
        _playing = false
        _currentSource = ""
        
        if (_dbusService) {
            try {
                _dbusService.Stop()
            } catch (e) {
                console.error("LiveWallpaper: Failed to stop:", e)
            }
        }
    }

    function _next() {
        if (_dbusService) {
            try {
                _dbusService.Next()
            } catch (e) {
                console.error("LiveWallpaper: Next failed:", e)
            }
        }
    }

    function _prev() {
        if (_dbusService) {
            try {
                _dbusService.Previous()
            } catch (e) {
                console.error("LiveWallpaper: Previous failed:", e)
            }
        }
    }

    function _togglePause() {
        if (_dbusService) {
            try {
                _dbusService.TogglePause()
            } catch (e) {
                console.error("LiveWallpaper: Toggle pause failed:", e)
            }
        }
    }

    function _setVolume(vol) {
        if (_dbusService) {
            try {
                _dbusService.SetVolume(vol)
            } catch (e) {
                console.error("LiveWallpaper: Set volume failed:", e)
            }
        }
    }

    // Expose controls to other components
    property var controls: {
        play: _play,
        stop: _stop,
        next: _next,
        prev: _prev,
        togglePause: _togglePause,
        setVolume: _setVolume
    }

    // Visual placeholder (shows when no video playing)
    Loader {
        id: placeholder
        anchors.fill: parent
        active: enabled && !_playing && source

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer
            opacity: 0.5

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.large

                MaterialIcon {
                    text: "live_tv"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(4).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: "Live Wallpaper"
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(24 * 2).weight(Font.Bold).build()
                    }

                    StyledText {
                        text: "Click to play: " + source
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.medium
                    }
                }
            }

            StateLayer {
                anchors.fill: parent
                onClicked: root.controls.play(source)
            }
        }
    }
}