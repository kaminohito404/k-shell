pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Services
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Mouse & Touchpad")

    // Internal properties (0-1 range for SliderRow)
    property real mouseSensitivity: Input.mouseSensitivity
    property real touchpadSensitivity: Input.touchpadSensitivity
    property real touchpadScrollFactor: Input.touchpadScrollFactor
    property bool touchpadNaturalScroll: Input.touchpadNaturalScroll
    property bool touchpadDisableWhileTyping: Input.touchpadDisableWhileTyping

    // Convert from Hyprland range (-1 to 1) to slider range (0 to 1)
    function hyprlandToSlider(val: real): real {
        return (val + 1.0) / 2.0
    }

    // Convert from slider range (0 to 1) to Hyprland range (-1 to 1)
    function sliderToHyprland(val: real): real {
        return val * 2.0 - 1.0
    }

    // Convert from scroll factor range (0.1 to 2.0) to slider range (0 to 1)
    function scrollFactorToSlider(val: real): real {
        return (val - 0.1) / 1.9
    }

    // Convert from slider range (0 to 1) to scroll factor range (0.1 to 2.0)
    function sliderToScrollFactor(val: real): real {
        return val * 1.9 + 0.1
    }

    // Update local properties when service properties change
    Component.onCompleted: {
        mouseSensitivity = hyprlandToSlider(Input.mouseSensitivity)
        touchpadSensitivity = hyprlandToSlider(Input.touchpadSensitivity)
        touchpadScrollFactor = scrollFactorToSlider(Input.touchpadScrollFactor)
        touchpadNaturalScroll = Input.touchpadNaturalScroll
        touchpadDisableWhileTyping = Input.touchpadDisableWhileTyping
    }

    function saveSettings(): void {
        const config = {
            mouseSensitivity: sliderToHyprland(mouseSensitivity),
            touchpadSensitivity: sliderToHyprland(touchpadSensitivity),
            touchpadScrollFactor: sliderToScrollFactor(touchpadScrollFactor),
            touchpadNaturalScroll: touchpadNaturalScroll,
            touchpadDisableWhileTyping: touchpadDisableWhileTyping
        }
        Input.saveConfig(config)
    }

    function applySettings(): void {
        // Apply global mouse sensitivity
        Input.hyprEval(`hl.config({ input = { sensitivity = ${sliderToHyprland(mouseSensitivity)} } })`)

        // Apply touchpad settings
        Input.hyprEval(`
            hl.config({
                input = {
                    touchpad = {
                        natural_scroll = ${touchpadNaturalScroll},
                        disable_while_typing = ${touchpadDisableWhileTyping},
                        scroll_factor = ${sliderToScrollFactor(touchpadScrollFactor)}
                    }
                }
            })
        `)

        // Apply per-device sensitivities
        applyDeviceSensitivities()
    }

    function applyDeviceSensitivities(): void {
        const devices = Hypr.devices
        if (devices && devices.mice) {
            for (const device of devices.mice) {
                const name = device.name
                if (name.includes("touchpad") || name.includes("Touchpad")) {
                    Input.hyprEval(`hl.device({ name = "${name}", sensitivity = ${sliderToHyprland(touchpadSensitivity)} })`)
                } else if (!name.includes("keyboard") && !name.includes("Keyboard")) {
                    Input.hyprEval(`hl.device({ name = "${name}", sensitivity = ${sliderToHyprland(mouseSensitivity)} })`)
                }
            }
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        // Mouse section
        SectionHeader {
            first: true
            text: Tr.tr("Mouse")
        }

        SliderRow {
            first: true
            icon: "mouse"
            label: Tr.tr("Mouse sensitivity")
            value: mouseSensitivity
            onMoved: v => {
                mouseSensitivity = v
                saveSettings()
            }
            valueLabel: (sliderToHyprland(mouseSensitivity) * 100).toFixed(0) + "%"
        }

        SliderRow {
            last: true
            icon: "gesture"
            label: Tr.tr("Touchpad sensitivity")
            value: touchpadSensitivity
            onMoved: v => {
                touchpadSensitivity = v
                saveSettings()
            }
            valueLabel: (sliderToHyprland(touchpadSensitivity) * 100).toFixed(0) + "%"
        }

        // Touchpad section
        SectionHeader {
            text: Tr.tr("Touchpad")
        }

        SliderRow {
            first: true
            icon: "gesture"
            label: Tr.tr("Scroll speed")
            value: touchpadScrollFactor
            onMoved: v => {
                touchpadScrollFactor = v
                saveSettings()
            }
            valueLabel: (sliderToScrollFactor(touchpadScrollFactor) * 100).toFixed(0) + "%"
        }

        ToggleRow {
            text: Tr.tr("Natural scrolling")
            checked: touchpadNaturalScroll
            onToggled: v => {
                touchpadNaturalScroll = v
                saveSettings()
            }
        }

        ToggleRow {
            last: true
            text: Tr.tr("Disable while typing")
            checked: touchpadDisableWhileTyping
            onToggled: v => {
                touchpadDisableWhileTyping = v
                saveSettings()
            }
        }

        // Device list section
        SectionHeader {
            text: Tr.tr("Connected devices")
        }

        NavRow {
            first: true
            last: true
            icon: "devices_other"
            text: Tr.tr("Configure individual devices")
            subtext: Tr.tr("Set sensitivity per device")
            onClicked: root.nState.openSubPage(1)
        }
    }
}