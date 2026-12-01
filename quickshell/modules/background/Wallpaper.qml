pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Caelestia.Config
import Caelestia.I18n
import qs.components
import qs.components.filedialog
import qs.components.images
import qs.services
import qs.utils

Item {
    id: root

    property string source: Wallpapers.current
    property Item current
    property bool completed

    onSourceChanged: {
        if (!source)
            current = null;
        else
            current = imgComp.createObject(this, {
                path: source
            });
    }

    // Launcher hover previews already show the picked wallpaper before it is
    // committed, so source never changes on Enter. Replay the reveal from the
    // wallpaper that was active before the preview in that case.
    Connections {
        target: Wallpapers

        function onCommitted(path: string, wasPreviewing: bool): void {
            if (!wasPreviewing || Wallpapers.previewPath !== path || !Wallpapers.previousActual || Wallpapers.previousActual === path)
                return;

            imgComp.createObject(root, {
                path: Wallpapers.previousActual,
                instant: true
            });
            current = imgComp.createObject(root, {
                path: path
            });
        }
    }

    Component.onCompleted: {
        if (source)
            Qt.callLater(() => {
                current = imgComp.createObject(this, {
                    path: source
                });
                completed = true;
            });
    }

    Loader {
        asynchronous: true
        anchors.fill: parent

        active: root.completed && !root.source

        sourceComponent: StyledRect {
            color: Colours.palette.m3surfaceContainer

            Row {
                anchors.centerIn: parent
                spacing: Tokens.spacing.largeIncreased

                MaterialIcon {
                    text: "sentiment_stressed"
                    color: Colours.palette.m3onSurfaceVariant
                    fontStyle: Tokens.font.icon.builders.extraLarge.scale(5).build()
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Tokens.spacing.small

                    StyledText {
                        text: Tr.tr("Wallpaper missing?")
                        color: Colours.palette.m3onSurfaceVariant
                        font: Tokens.font.body.builders.large.size(28 * 2).weight(Font.Bold).build()
                    }

                    StyledRect {
                        implicitWidth: selectWallText.implicitWidth + Tokens.padding.extraLargeIncreased
                        implicitHeight: selectWallText.implicitHeight + Tokens.padding.small

                        radius: Tokens.rounding.full
                        color: Colours.palette.m3primary

                        FileDialog {
                            id: dialog

                            title: Tr.tr("Select a wallpaper")
                            filterLabel: Tr.tr("Image files")
                            filters: Images.validImageExtensions
                            onAccepted: path => Wallpapers.setWallpaper(path)
                        }

                        StateLayer {
                            radius: parent.radius
                            color: Colours.palette.m3onPrimary
                            onClicked: dialog.open()
                        }

                        StyledText {
                            id: selectWallText

                            anchors.centerIn: parent

                            text: Tr.tr("Set it now!")
                            color: Colours.palette.m3onPrimary
                            font: Tokens.font.body.large
                        }
                    }
                }
            }
        }
    }

    Component {
        id: imgComp

        Item {
            id: wrapper

            anchors.fill: parent

            property string path
            property bool instant: false
            property real reveal: 0
            readonly property real maxRevealRadius: Math.hypot(width / 2, height / 2)
            readonly property alias status: img.status

            CachingImage {
                id: img

                anchors.fill: parent
                path: wrapper.path
                // MultiEffect uses Image items directly as a texture source and
                // does not hide them automatically. Hide it so only the masked
                // (circular reveal) copy is visible.
                visible: false

                onStatusChanged: {
                    if (status === Image.Ready) {
                        if (wrapper.instant)
                            wrapper.reveal = 1;
                        else
                            revealAnim.start();
                    }
                }
            }

            // Circular alpha mask. The white circle grows from the centre of
            // the screen until it covers every pixel.
            Item {
                id: maskRoot

                anchors.fill: parent

                Rectangle {
                    anchors.centerIn: parent
                    width: wrapper.reveal * wrapper.maxRevealRadius * 2
                    height: width
                    radius: width / 2
                    color: "white"
                }
            }

            ShaderEffectSource {
                id: maskTexture

                anchors.fill: parent
                sourceItem: maskRoot
                hideSource: true
                live: true
            }

            MultiEffect {
                anchors.fill: parent
                source: img
                maskEnabled: true
                maskSource: maskTexture
                maskSpreadAtMin: 0.05
            }

            Anim on reveal {
                id: revealAnim

                running: false
                from: 0
                to: 1
                type: Anim.DefaultSpatial
                duration: 600
            }

            Timer {
                running: root.current !== wrapper && root.current?.status === Image.Ready
                interval: revealAnim.duration
                onTriggered: wrapper.destroy()
            }
        }
    }
}
