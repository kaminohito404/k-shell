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
                color: TimeTools.stopwatchRunning ? Colours.palette.m3tertiary : Colours.palette.m3secondaryContainer

                MaterialIcon {
                    id: icon

                    anchors.centerIn: parent
                    text: "watch"
                    color: TimeTools.stopwatchRunning ? Colours.palette.m3onTertiary : Colours.palette.m3onSecondaryContainer
                    fontStyle: Tokens.font.icon.large
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.fillWidth: true
                    text: Tr.tr("Stopwatch")
                    font: Tokens.font.body.medium
                    elide: Text.ElideRight
                }

                StyledText {
                    Layout.fillWidth: true
                    text: TimeTools.format(TimeTools.stopwatchElapsedMs, true)
                    color: Colours.palette.m3onSurfaceVariant
                    font: Tokens.font.mono.medium
                    elide: Text.ElideRight
                }
            }

            IconButton {
                icon: TimeTools.stopwatchRunning ? "pause" : "play_arrow"
                type: IconButton.Filled
                isRound: true
                font: Tokens.font.icon.medium
                onClicked: TimeTools.toggleStopwatch()
            }

            IconButton {
                icon: "flag"
                type: IconButton.Tonal
                isRound: true
                font: Tokens.font.icon.medium
                disabled: !TimeTools.stopwatchRunning && TimeTools.stopwatchElapsedMs <= 0
                onClicked: TimeTools.lapStopwatch()
            }

            IconButton {
                icon: "restart_alt"
                type: IconButton.Tonal
                isRound: true
                font: Tokens.font.icon.medium
                disabled: TimeTools.stopwatchElapsedMs <= 0 && TimeTools.laps.length === 0
                onClicked: TimeTools.resetStopwatch()
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: TimeTools.laps.length > 0
            text: Tr.tr("Lap %1: %2").arg(TimeTools.laps.length).arg(TimeTools.format(TimeTools.laps[TimeTools.laps.length - 1], true))
            color: Colours.palette.m3onSurfaceVariant
            font: Tokens.font.body.builders.small.size(Math.round(Tokens.font.body.small.pointSize * 0.9)).build()
            elide: Text.ElideRight
        }
    }
}
