pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Services
import qs.utils

Singleton {
    id: root

    readonly property string configPath: Paths.configDir + "/input.json"
    readonly property string luaConfigPath: Paths.configDir + "/input-config.lua"

    // Config properties for binding from UI
    property real mouseSensitivity: 0.4
    property real touchpadSensitivity: 0.4
    property real touchpadScrollFactor: 0.3
    property bool touchpadNaturalScroll: true
    property bool touchpadDisableWhileTyping: true

    property bool configLoaded: false

    FileView {
        id: configFile
        path: root.configPath
        printErrors: false
        onLoaded: {
            if (text && text.length > 0) {
                try {
                    const config = JSON.parse(text)
                    root.mouseSensitivity = config.mouseSensitivity ?? 0.4
                    root.touchpadSensitivity = config.touchpadSensitivity ?? 0.4
                    root.touchpadScrollFactor = config.touchpadScrollFactor ?? 0.3
                    root.touchpadNaturalScroll = config.touchpadNaturalScroll ?? true
                    root.touchpadDisableWhileTyping = config.touchpadDisableWhileTyping ?? true
                } catch (e) {
                    console.warn("Failed to parse input config:", e, "Text:", text)
                }
            }
            root.configLoaded = true
        }
        onLoadFailed: err => {
            console.warn("Failed to load input config:", err)
            root.configLoaded = true
        }
    }

    FileView {
        id: luaConfigFile
        path: root.luaConfigPath
        printErrors: false
    }

    // Function to execute hyprctl eval (this works for input settings)
    function hyprEval(code: string): void {
        Quickshell.execDetached(["hyprctl", "eval", code])
    }

    // Function to write file using cat and heredoc
    function writeFile(path: string, content: string): void {
        const tempPath = path + ".tmp"
        Quickshell.execDetached(["sh", "-c", `cat > "${tempPath}" << "EOF"\n${content}\nEOF && mv "${tempPath}" "${path}"`])
    }

    // IPC handler for external calls
    IpcHandler {
        function hyprEval(code: string): void {
            root.hyprEval(code)
        }
        function saveConfig(mouseSensitivity: real, touchpadSensitivity: real, touchpadScrollFactor: real, touchpadNaturalScroll: bool, touchpadDisableWhileTyping: bool): void {
            root.saveConfig({
                mouseSensitivity: mouseSensitivity,
                touchpadSensitivity: touchpadSensitivity,
                touchpadScrollFactor: touchpadScrollFactor,
                touchpadNaturalScroll: touchpadNaturalScroll,
                touchpadDisableWhileTyping: touchpadDisableWhileTyping
            })
        }
        target: "input"
    }

    // Apply settings on startup when config is loaded
    function onConfigLoaded(): void {
        if (root.configLoaded) {
            applySavedSettings()
        } else {
            Qt.callLater(onConfigLoaded)
        }
    }

    Component.onCompleted: {
        Qt.callLater(onConfigLoaded)
    }

    function applySavedSettings(): void {
        console.log("Applying saved input settings...")
        console.log("Mouse sens:", root.mouseSensitivity, "Touchpad sens:", root.touchpadSensitivity)
        applySettings({
            mouseSensitivity: root.mouseSensitivity,
            touchpadSensitivity: root.touchpadSensitivity,
            touchpadScrollFactor: root.touchpadScrollFactor,
            touchpadNaturalScroll: root.touchpadNaturalScroll,
            touchpadDisableWhileTyping: root.touchpadDisableWhileTyping
        })
    }

    function applySettings(config: var): void {
        // Apply global mouse sensitivity using hyprctl eval
        const mouseSens = config.mouseSensitivity ?? 0.4
        hyprEval(`hl.config({ input = { sensitivity = ${mouseSens} } })`)

        // Apply touchpad settings using hyprctl eval
        const touchpadSens = config.touchpadSensitivity ?? 0.4
        const scrollFactor = config.touchpadScrollFactor ?? 0.3
        const naturalScroll = config.touchpadNaturalScroll ?? true
        const disableTyping = config.touchpadDisableWhileTyping ?? true

        hyprEval(`
            hl.config({
                input = {
                    touchpad = {
                        natural_scroll = ${naturalScroll},
                        disable_while_typing = ${disableTyping},
                        scroll_factor = ${scrollFactor}
                    }
                }
            })
        `)

        // Apply per-device sensitivities using hyprctl eval
        applyDeviceSensitivities(mouseSens, touchpadSens)
    }

    function applyDeviceSensitivities(mouseSens: real, touchpadSens: real): void {
        Qt.callLater(() => {
            const devices = Hypr.devices
            if (devices && devices.mice) {
                for (const device of devices.mice) {
                    const name = device.name
                    if (name.includes("touchpad") || name.includes("Touchpad")) {
                        hyprEval(`hl.device({ name = "${name}", sensitivity = ${touchpadSens} })`)
                    } else if (!name.includes("keyboard") && !name.includes("Keyboard")) {
                        hyprEval(`hl.device({ name = "${name}", sensitivity = ${mouseSens} })`)
                    }
                }
            }
        })
    }

    // Function to save config from UI
    function saveConfig(config: var): void {
        root.mouseSensitivity = config.mouseSensitivity ?? 0.4
        root.touchpadSensitivity = config.touchpadSensitivity ?? 0.4
        root.touchpadScrollFactor = config.touchpadScrollFactor ?? 0.3
        root.touchpadNaturalScroll = config.touchpadNaturalScroll ?? true
        root.touchpadDisableWhileTyping = config.touchpadDisableWhileTyping ?? true

        const jsonContent = JSON.stringify(config, null, 2)
        writeFile(root.configPath, jsonContent)
        generateLuaConfig(config)
        applySettings(config)
    }

    function generateLuaConfig(config: var): void {
        const luaContent = `-- Input configuration generated from input.json
-- DO NOT EDIT MANUALLY - changes will be overwritten

return {
    -- Input. Hyprland 0.57 sensitivity is an adjustment in -1.0..1.0
    -- (0 = default speed, positive = faster).
    mouseSensitivity = ${config.mouseSensitivity ?? 0.4},

    -- Touchpad sensitivity (same range as mouse)
    touchpadSensitivity = ${config.touchpadSensitivity ?? 0.4},

    -- Touchpad scroll speed
    touchpadScrollFactor = ${config.touchpadScrollFactor ?? 0.3},

    -- Touchpad natural scrolling
    touchpadNaturalScroll = ${config.touchpadNaturalScroll ?? true},

    -- Touchpad disable while typing
    touchpadDisableTyping = ${config.touchpadDisableWhileTyping ?? true},

    -- Gaming mouse: user preference set to 0.7 (Hyprland -1..1 trim).
    -- Raw/no-accel profile kept for a clean, linear feel.
    -- Applied per-device in hypr-user.lua so the touchpad stays untouched.
    gamingMouseSensitivity = 0.7,
    gamingMouseAccelProfile = "flat",

    -- Volume: allow KDE-style over-amplification up to 150%
    volumeMax = 170,

    -- Default browser for SUPER + W
    browser = "zen-browser",
}`

        writeFile(root.luaConfigPath, luaContent)
    }
}