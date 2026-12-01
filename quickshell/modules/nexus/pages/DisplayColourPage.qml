pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Display colour")

    readonly property string tool: "/home/kaminohito/.local/bin/caelestia-color"

    property bool loading: true
    property var pending: ({})

    property bool colourEnabled: false
    property string presetName: "default"
    property real brightness: 1
    property real contrast: 1
    property real saturation: 1
    property real vibrance: 0
    property real hue: 0
    property real temperature: 0
    property real gamma: 1
    property real red: 1
    property real green: 1
    property real blue: 1

    readonly property list<MenuItem> presetItems: [
        MenuItem {
            text: Tr.tr("Default")
            value: "default"
        },
        MenuItem {
            text: Tr.tr("Vibrant")
            value: "vibrant"
        },
        MenuItem {
            text: Tr.tr("Cinematic")
            value: "cinematic"
        },
        MenuItem {
            text: Tr.tr("Cool")
            value: "cool"
        },
        MenuItem {
            text: Tr.tr("Warm")
            value: "warm"
        },
        MenuItem {
            text: Tr.tr("Monochrome")
            value: "monochrome"
        },
        MenuItem {
            text: Tr.tr("Custom")
            value: "custom"
        }
    ]

    readonly property var presetValues: ({
        "default": { brightness: 1, contrast: 1, saturation: 1, vibrance: 0, hue: 0, temperature: 0, gamma: 1, red: 1, green: 1, blue: 1 },
        "vibrant": { brightness: 1.03, contrast: 1.12, saturation: 1.35, vibrance: 0.25, hue: 0, temperature: 0.05, gamma: 0.98, red: 1, green: 1, blue: 1 },
        "cinematic": { brightness: 0.98, contrast: 1.22, saturation: 1.12, vibrance: 0.1, hue: 0, temperature: 0.08, gamma: 1.02, red: 1, green: 1, blue: 1 },
        "cool": { brightness: 1, contrast: 1.05, saturation: 1.1, vibrance: 0, hue: 0, temperature: -0.5, gamma: 1, red: 1, green: 1, blue: 1 },
        "warm": { brightness: 1, contrast: 1.05, saturation: 1.1, vibrance: 0, hue: 0, temperature: 0.5, gamma: 1, red: 1, green: 1, blue: 1 },
        "monochrome": { brightness: 1, contrast: 1, saturation: 0, vibrance: 0, hue: 0, temperature: 0, gamma: 1, red: 1, green: 1, blue: 1 },
        "custom": {}
    })

    function queue(patch: var): void {
        if (root.loading)
            return;
        root.pending = Object.assign({}, root.pending, patch);
        applyTimer.restart();
    }

    function setValue(key: string, value: real): void {
        root[key] = value;
        root.presetName = "custom";
        const patch = {};
        patch[key] = value;
        patch.preset = "custom";
        root.queue(patch);
    }

    function selectPreset(name: string): void {
        const values = root.presetValues[name] ?? {};
        for (const key of ["brightness", "contrast", "saturation", "vibrance", "hue", "temperature", "gamma", "red", "green", "blue"])
            if (key in values)
                root[key] = values[key];
        root.presetName = name;
        root.colourEnabled = name !== "default";
        root.queue({ preset: name, enabled: name !== "default" });
    }

    Item {
        Timer {
            id: applyTimer

            interval: 150

            onTriggered: {
                const patch = root.pending;
                root.pending = ({});
                if (Object.keys(patch).length > 0)
                    Quickshell.execDetached([root.tool, "set", JSON.stringify(patch)]);
            }
        }

        Process {
            id: loadState

            running: true
            command: [root.tool, "get"]

            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const state = JSON.parse(text);
                        root.loading = true;
                        root.colourEnabled = state.enabled;
                        root.presetName = state.preset;
                        root.brightness = state.brightness;
                        root.contrast = state.contrast;
                        root.saturation = state.saturation;
                        root.vibrance = state.vibrance;
                        root.hue = state.hue;
                        root.temperature = state.temperature;
                        root.gamma = state.gamma;
                        root.red = state.red;
                        root.green = state.green;
                        root.blue = state.blue;
                    } catch (error) {
                        // Keep neutral values if the state file is missing/invalid.
                    }
                    root.loading = false;
                }
            }
        }
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Colour enhancement")
        }

        ToggleRow {
            first: true
            text: Tr.tr("Enable colour management")
            subtext: Tr.tr("Applies the settings below to the whole screen")
            checked: root.colourEnabled
            onToggled: {
                root.colourEnabled = checked;
                root.queue({ enabled: checked });
            }
        }

        SectionHeader {
            text: Tr.tr("Preset")
        }

        SelectRow {
            first: true
            last: true
            label: Tr.tr("Look")
            subtext: Tr.tr("A starting point - fine tune it with the sliders below")
            menuItems: root.presetItems
            active: root.presetItems.find(i => i.value === root.presetName) ?? root.presetItems[0]
            onSelected: item => root.selectPreset(item.value)
        }

        SectionHeader {
            text: Tr.tr("Brightness and contrast")
        }

        SliderRow {
            first: true
            label: Tr.tr("Brightness")
            valueLabel: Math.round(root.brightness * 100) + "%"
            value: root.brightness - 0.5
            onMoved: v => root.setValue("brightness", 0.5 + v)
        }

        SliderRow {
            label: Tr.tr("Contrast")
            valueLabel: Math.round(root.contrast * 100) + "%"
            value: (root.contrast - 0.5) / 1.5
            onMoved: v => root.setValue("contrast", 0.5 + v * 1.5)
        }

        SliderRow {
            last: true
            label: Tr.tr("Gamma")
            valueLabel: root.gamma.toFixed(2)
            value: (root.gamma - 0.5) / 1.5
            onMoved: v => root.setValue("gamma", 0.5 + v * 1.5)
        }

        SectionHeader {
            text: Tr.tr("Colour")
        }

        SliderRow {
            first: true
            label: Tr.tr("Saturation")
            valueLabel: Math.round(root.saturation * 100) + "%"
            value: root.saturation / 2.5
            onMoved: v => root.setValue("saturation", v * 2.5)
        }

        SliderRow {
            label: Tr.tr("Vibrance")
            valueLabel: Math.round(root.vibrance * 100) + "%"
            value: root.vibrance
            onMoved: v => root.setValue("vibrance", v)
        }

        SliderRow {
            last: true
            label: Tr.tr("Hue")
            valueLabel: Math.round(root.hue) + "\u00b0"
            value: (root.hue + 180) / 360
            onMoved: v => root.setValue("hue", v * 360 - 180)
        }

        SectionHeader {
            text: Tr.tr("White balance")
        }

        SliderRow {
            first: true
            label: Tr.tr("Temperature")
            valueLabel: root.temperature < 0
                ? Tr.tr("Cool") + " " + Math.round(-root.temperature * 100) + "%"
                : root.temperature > 0
                    ? Tr.tr("Warm") + " " + Math.round(root.temperature * 100) + "%"
                    : Tr.tr("Neutral")
            value: (root.temperature + 1) / 2
            onMoved: v => root.setValue("temperature", v * 2 - 1)
        }

        SliderRow {
            label: Tr.tr("Red")
            valueLabel: Math.round(root.red * 100) + "%"
            value: (root.red - 0.8) / 0.4
            onMoved: v => root.setValue("red", 0.8 + v * 0.4)
        }

        SliderRow {
            label: Tr.tr("Green")
            valueLabel: Math.round(root.green * 100) + "%"
            value: (root.green - 0.8) / 0.4
            onMoved: v => root.setValue("green", 0.8 + v * 0.4)
        }

        SliderRow {
            last: true
            label: Tr.tr("Blue")
            valueLabel: Math.round(root.blue * 100) + "%"
            value: (root.blue - 0.8) / 0.4
            onMoved: v => root.setValue("blue", 0.8 + v * 0.4)
        }

        SectionHeader {
            text: Tr.tr("Reset")
        }

        RowButton {
            first: true
            last: true
            icon: "restart_alt"
            text: Tr.tr("Restore default colours")
            subtext: Tr.tr("Turns colour management off and resets every slider")
            onClicked: root.selectPreset("default")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.large
            Layout.leftMargin: Tokens.padding.small
            wrapMode: Text.WordWrap
            color: Colours.palette.m3outline
            font: Tokens.font.label.small
            text: Tr.tr("Only colours are adjusted. Resolution, scale, refresh rate and other display settings are never changed.")
        }
    }
}
