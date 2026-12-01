pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.controls
import qs.services

StyledRect {
    id: root

    readonly property real nonAnimHeight: implicitHeight
    readonly property var presets: [60, 300, 600, 1500]

    implicitHeight: layout.implicitHeight + Tokens.padding.extraLargeIncreased

    radius: Tokens.rounding.large
    color: Colours.tPalette.m3surfaceContainer

    ColumnLayout {
        id: layout

        anchors.fill: parent
        anchors.margins: Tokens.padding.large
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.medium

            StyledRect {
                implicitWidth: implicitHeight
                implicitHeight: icon.implicitHeight + Tokens.padding.large

                radius: Tokens.rounding.full
                color: TimeTools.countdownRunning ? Colours.palette.m3secondary : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    text: "timer"
                    color: TimeTools.countdownRunning ? Colours.palette.m3onSecondary : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.large
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Timer")
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: TimeTools.format(TimeTools.countdownRemainingMs, false)
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.mono.medium
                    elide: Text.ElideRight
                }
            }

            IconButton {
                icon: TimeTools.countdownRunning ? "pause" : "play_arrow"
                type: IconButton.Filled
                isRound: true
                font: Tokens.font.icon.medium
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

            IconButton {
                icon: "restart_alt"
                type: IconButton.Tonal
                isRound: true
                font: Tokens.font.icon.medium
                onClicked: TimeTools.resetCountdown()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Tokens.spacing.extraSmall

            Repeater {
                model: root.presets

                TextButton {
                    required property int modelData

                    text: `${modelData / 60}m`
                    type: TimeTools.presetSeconds === modelData ? TextButton.Filled : TextButton.Tonal
                    font: Tokens.font.body.builders.small.size(Math.round(Tokens.font.body.small.pointSize * 0.9)).build()
                    onClicked: TimeTools.prepareCountdown(modelData)
                }
            }

            Item {
                Layout.fillWidth: true
            }

            TextButton {
                text: "+1m"
                type: TextButton.Tonal
                font: Tokens.font.body.builders.small.size(Math.round(Tokens.font.body.small.pointSize * 0.9)).build()
                onClicked: TimeTools.addCountdown(60)
            }
        }
    }
}
