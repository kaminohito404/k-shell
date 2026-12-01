pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: Tr.tr("Timers")

    readonly property var presets: [
        { seconds: 60, label: Tr.tr("1 min") },
        { seconds: 300, label: Tr.tr("5 min") },
        { seconds: 600, label: Tr.tr("10 min") },
        { seconds: 1500, label: Tr.tr("25 min") }
    ]

    function presetLabel(seconds: real): string {
        return root.presets.find(p => p.seconds === seconds)?.label ?? `${seconds}s`;
    }

    ColumnLayout {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: root.cappedWidth
        spacing: Tokens.spacing.extraSmall / 2

        SectionHeader {
            first: true
            text: Tr.tr("Countdown timer")
        }

        StyledRect {
            Layout.fillWidth: true
            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.extraLarge
            implicitHeight: timerBody.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: timerBody

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.large

                    CircularProgress {
                        id: countdownRing

                        Layout.alignment: Qt.AlignVCenter
                        implicitSize: 108
                        strokeWidth: Tokens.padding.small
                        value: TimeTools.countdownProgress
                        wavy: TimeTools.countdownRunning
                        wavePaused: false

                        Behavior on clampedVal {
                            Anim {}
                        }

                        StyledText {
                            anchors.centerIn: parent
                            text: TimeTools.countdownRunning ? "timer" : "schedule"
                            color: Colours.palette.m3primary
                            font: Tokens.font.icon.large
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Tokens.spacing.extraSmall

                        StyledText {
                            Layout.fillWidth: true
                            text: TimeTools.format(TimeTools.countdownRemainingMs, false)
                            font: Tokens.font.headline.medium
                            elide: Text.ElideRight
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: TimeTools.countdownRunning
                                ? Tr.tr("Counting down from %1").arg(TimeTools.format(TimeTools.countdownDurationMs, false))
                                : TimeTools.countdownRemainingMs > 0
                                    ? Tr.tr("Paused at %1").arg(TimeTools.format(TimeTools.countdownRemainingMs, false))
                                    : Tr.tr("Ready")
                            color: Colours.palette.m3onSurfaceVariant
                            font: Tokens.font.body.small
                            elide: Text.ElideRight
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Tokens.spacing.extraSmall
                            spacing: Tokens.spacing.small

                            Repeater {
                                model: root.presets

                                TextButton {
                                    required property var modelData

                                    text: modelData.label
                                    type: TimeTools.presetSeconds === modelData.seconds ? TextButton.Filled : TextButton.Tonal
                                    onClicked: TimeTools.prepareCountdown(modelData.seconds)
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconButton {
                        id: countdownToggle

                        icon: TimeTools.countdownRunning ? "pause" : "play_arrow"
                        type: IconButton.Filled
                        isRound: true
                        onClicked: {
                            if (TimeTools.countdownRunning) {
                                TimeTools.pauseCountdown();
                            } else if (TimeTools.countdownRemainingMs > 0 && TimeTools.countdownDurationMs > 0) {
                                if (TimeTools.countdownRemainingMs === TimeTools.countdownDurationMs)
                                    TimeTools.startCountdown(TimeTools.countdownDurationMs / 1000);
                                else
                                    TimeTools.resumeCountdown();
                            } else {
                                TimeTools.startCountdown(TimeTools.presetSeconds);
                            }
                        }
                    }

                    IconTextButton {
                        icon: "add"
                        text: Tr.tr("1 min")
                        type: IconTextButton.Tonal
                        onClicked: TimeTools.addCountdown(60)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    IconButton {
                        icon: "restart_alt"
                        type: IconButton.Tonal
                        isRound: true
                        disabled: TimeTools.countdownDurationMs === 0
                        onClicked: TimeTools.resetCountdown()
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Stopwatch")
        }

        StyledRect {
            Layout.fillWidth: true
            color: Colours.tPalette.m3surfaceContainer
            radius: Tokens.rounding.extraLarge
            implicitHeight: stopwatchBody.implicitHeight + Tokens.padding.large * 2

            ColumnLayout {
                id: stopwatchBody

                anchors.fill: parent
                anchors.margins: Tokens.padding.large
                spacing: Tokens.spacing.medium

                StyledText {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: TimeTools.format(TimeTools.stopwatchElapsedMs, true)
                    font: Tokens.font.headline.medium
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Tokens.spacing.small

                    IconButton {
                        icon: TimeTools.stopwatchRunning ? "pause" : "play_arrow"
                        type: IconButton.Filled
                        isRound: true
                        onClicked: TimeTools.toggleStopwatch()
                    }

                    IconTextButton {
                        icon: "flag"
                        text: Tr.tr("Lap")
                        type: IconTextButton.Tonal
                        disabled: !TimeTools.stopwatchRunning && TimeTools.stopwatchElapsedMs <= 0
                        onClicked: TimeTools.lapStopwatch()
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    IconButton {
                        icon: "restart_alt"
                        type: IconButton.Tonal
                        isRound: true
                        disabled: TimeTools.stopwatchElapsedMs <= 0 && TimeTools.laps.length === 0
                        onClicked: TimeTools.resetStopwatch()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: TimeTools.laps.length > 0
                    spacing: Tokens.spacing.extraSmall

                    Repeater {
                        model: TimeTools.laps.slice(-3).reverse()

                        RowLayout {
                            required property real modelData
                            required property int index

                            Layout.fillWidth: true
                            spacing: Tokens.spacing.small

                            StyledText {
                                Layout.fillWidth: true
                                text: Tr.tr("Lap %1").arg(TimeTools.laps.length - index)
                                color: Colours.palette.m3onSurfaceVariant
                                font: Tokens.font.body.small
                            }

                            StyledText {
                                text: {
                                    const allLaps = TimeTools.laps;
                                    const lapIndex = allLaps.length - 1 - index;
                                    const previous = lapIndex > 0 ? allLaps[lapIndex - 1] : 0;
                                    return TimeTools.format(modelData - previous, true);
                                }
                                font: Tokens.font.body.small
                            }
                        }
                    }
                }
            }
        }

        SectionHeader {
            text: Tr.tr("Quick panel")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Show in quick panel")
            subtext: Tr.tr("Show timer and stopwatch cards in the bottom-right panel")
            checked: TimeTools.showInUtilities
            onToggled: TimeTools.showInUtilities = checked
        }

        SectionHeader {
            text: Tr.tr("Notifications")
        }

        ToggleRow {
            first: true
            last: true
            text: Tr.tr("Notify when timer finishes")
            subtext: Tr.tr("Show a toast when a countdown reaches zero")
            checked: TimeTools.notifyOnFinish
            onToggled: TimeTools.notifyOnFinish = checked
        }
    }
}
