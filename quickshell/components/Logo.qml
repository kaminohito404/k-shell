import QtQuick
import qs.services

Item {
    id: root

    readonly property real designWidth: 128
    readonly property real designHeight: 128

    // Kept for compatibility with the old shape logo callers.
    property color topColour: Colours.palette.m3primary
    property color bottomColour: Colours.palette.m3onSurface

    implicitWidth: designWidth
    implicitHeight: designHeight

    Text {
        anchors.centerIn: parent

        text: "神の人"
        color: root.topColour

        font.family: "Noto Sans CJK JP"
        font.pixelSize: Math.max(1, Math.min(root.width / 3.15, root.height))
        font.weight: Font.Black

        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
