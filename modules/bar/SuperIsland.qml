import QtQuick
import qs.services

// HyperOS-style "Super Island": a raised, accent-tinted capsule at the centre
// of the default bar. It holds the focused window title and smoothly morphs
// into a live now-playing activity (artwork, track, transport controls) when
// a player is active. Width/colour changes use springy curves.
Item {
    id: root

    property string title: ""
    property real maxWidth: 620

    readonly property bool showTitle: Config.bar.showTitle !== false
    readonly property bool mediaActive: MediaService.hasPlayer && Config.bar.showMedia
    readonly property bool hasContent: root.showTitle || root.mediaActive
    readonly property real mediaReserve: root.mediaActive ? 330 : 0
    readonly property real titleCap: Math.max(48,
        Math.min(240, root.maxWidth - 36 - root.mediaReserve
            - (root.mediaActive ? 12 : 0)))

    width: root.hasContent ? Math.min(root.maxWidth, contentRow.implicitWidth + 40) : 0
    height: Config.bar.height + 6
    opacity: root.hasContent ? 1 : 0
    visible: root.hasContent || width > 0

    Behavior on width {
        NumberAnimation { duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.04 }
    }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // Soft ambient glow that intensifies while media is playing.
    Rectangle {
        anchors.centerIn: parent
        width: parent.width + 10
        height: parent.height + 8
        radius: height / 2
        color: Theme.alpha(Theme.accent, root.mediaActive ? 0.12 : 0.04)
        opacity: root.mediaActive ? 1 : 0.55

        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    }

    // Island surface.
    Rectangle {
        id: surface

        anchors.fill: parent
        radius: height / 2
        border.width: 1
        border.color: root.mediaActive
            ? Theme.alpha(Theme.accent, 0.55)
            : Theme.alpha(Theme.border, 0.7)

        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: root.mediaActive
                    ? Theme.mix(Theme.surfaceHigh, Theme.accent, 0.22)
                    : Theme.alpha(Theme.surfaceHigh, 0.98)
            }
            GradientStop {
                position: 0.55
                color: root.mediaActive
                    ? Theme.mix(Theme.surface, Theme.accent, 0.30)
                    : Theme.alpha(Theme.surface, 0.98)
            }
            GradientStop {
                position: 1.0
                color: root.mediaActive
                    ? Theme.mix(Theme.surfaceHigh, Theme.accent, 0.16)
                    : Theme.alpha(Theme.surfaceHigh, 0.98)
            }
        }

        Behavior on border.color { ColorAnimation { duration: 260 } }

        clip: true

        // Glossy top sheen.
        Rectangle {
            anchors.fill: parent
            radius: parent.height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.28 : 0.12) }
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.lightTheme ? 0.03 : 0.14) }
            }
        }

        Row {
            id: contentRow
            anchors.centerIn: parent
            spacing: 10

            // Focused window title.
            Row {
                visible: root.showTitle
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    width: 13
                    height: 13
                    radius: 6.5
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.alpha(Theme.accent, 0.18)

                    Rectangle {
                        anchors.centerIn: parent
                        width: 6
                        height: 6
                        radius: 3
                        color: root.title.length > 0
                            ? Theme.accent
                            : Theme.alpha(Theme.muted, 0.65)
                    }
                }

                Text {
                    id: titleLabel
                    text: root.title.length > 0 ? root.title : "Desktop"
                    color: root.title.length > 0
                        ? Theme.text
                        : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, root.titleCap)
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle {
                visible: root.showTitle && root.mediaActive
                width: 1
                height: 18
                radius: 0.5
                color: Theme.alpha(Theme.border, 0.55)
                anchors.verticalCenter: parent.verticalCenter
            }

            // Live activity: now-playing integrated into the island.
            Row {
                visible: root.mediaActive
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    width: 26
                    height: 26
                    radius: 8
                    color: Theme.alpha(Theme.accent, 0.16)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.32)
                    clip: true
                    anchors.verticalCenter: parent.verticalCenter

                    Image {
                        id: art
                        anchors.fill: parent
                        source: Util.fileUrl(MediaService.artUrl)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 52
                        sourceSize.height: 52
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "󰎆"
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: 14
                    }
                }

                Column {
                    width: 116
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        width: parent.width
                        text: MediaService.title
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: MediaService.artist.length > 0
                            ? MediaService.artist : MediaService.album
                        visible: text.length > 0
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }
                }

                // Playing indicator.
                Text {
                    visible: root.mediaActive
                    text: MediaService.playing ? "󰝚" : "󰏤"
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                }

                Row {
                    spacing: 3
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        width: 24
                        height: 24
                        radius: 12
                        color: prevArea.containsMouse
                            ? Theme.alpha(Theme.surfaceHigh, 0.95) : "transparent"
                        opacity: MediaService.canPrevious ? 1 : 0.32
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            color: Theme.text
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: prevArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: MediaService.canPrevious
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.previous()
                        }
                    }

                    Rectangle {
                        width: 28
                        height: 28
                        radius: 14
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.18)
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Theme.mix(Theme.accent, Qt.rgba(1, 1, 1, 1), 0.18) }
                            GradientStop { position: 1.0; color: Theme.mix(Theme.accent, Qt.rgba(0, 0, 0, 1), 0.08) }
                        }
                        opacity: MediaService.canToggle ? 1 : 0.4
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            text: MediaService.playing ? "󰏤" : "󰐊"
                            color: Theme.accentText
                            font.family: Theme.iconFont
                            font.pixelSize: 15
                        }

                        MouseArea {
                            id: playArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: MediaService.canToggle
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.toggle()
                        }
                    }

                    Rectangle {
                        width: 24
                        height: 24
                        radius: 12
                        color: nextArea.containsMouse
                            ? Theme.alpha(Theme.surfaceHigh, 0.95) : "transparent"
                        opacity: MediaService.canNext ? 1 : 0.32
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            color: Theme.text
                            font.family: Theme.iconFont
                            font.pixelSize: 14
                        }

                        MouseArea {
                            id: nextArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: MediaService.canNext
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.next()
                        }
                    }
                }
            }
        }
    }
}
