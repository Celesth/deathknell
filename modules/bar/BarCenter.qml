import QtQuick
import qs.services

// Inline centre content for the main bar: the focused window title and the
// compact now-playing controls sit directly on the bar surface itself. There
// is deliberately no capsule, border or glow around it.
Item {
    id: root

    property string title: ""
    property real maxWidth: 620

    readonly property bool showTitle: Config.bar.showTitle !== false
    readonly property bool mediaActive: MediaService.hasPlayer && Config.bar.showMedia
    readonly property bool hasContent: root.showTitle || root.mediaActive
    readonly property real titleCap: Math.max(48,
        Math.min(280, root.maxWidth - 36 - (root.mediaActive ? 304 : 0)))

    width: root.hasContent ? Math.min(root.maxWidth, contentRow.implicitWidth) : 0
    height: Config.bar.height
    opacity: root.hasContent ? 1 : 0
    visible: root.hasContent || width > 0

    Behavior on width {
        NumberAnimation { duration: 340; easing.type: Easing.OutCubic }
    }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: Theme.ios ? 10 : 10

        // Focused window title, inline on the bar.
        Row {
            visible: root.showTitle
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: Theme.ios ? 6 : 13
                height: Theme.ios ? 6 : 13
                radius: width / 2
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.ios
                    ? (root.title.length > 0
                        ? Theme.accent
                        : Theme.alpha(Theme.muted, 0.6))
                    : Theme.alpha(Theme.accent, 0.18)

                Rectangle {
                    visible: !Theme.ios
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
                font.pixelSize: Theme.ios ? 13 : 12
                font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                elide: Text.ElideRight
                width: Math.min(implicitWidth, root.titleCap)
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Rectangle {
            visible: root.showTitle && root.mediaActive
            width: 1
            height: Theme.ios ? 16 : 18
            radius: 0.5
            color: Theme.ios
                ? Theme.iosSeparator
                : Theme.alpha(Theme.border, 0.55)
            anchors.verticalCenter: parent.verticalCenter
        }

        // Inline now-playing controls (no surrounding pill).
        Row {
            visible: root.mediaActive
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: 24
                height: 24
                radius: 8
                color: Theme.ios
                    ? Theme.iosFill
                    : Theme.alpha(Theme.accent, 0.16)
                border.width: 1
                border.color: Theme.ios
                    ? Theme.alpha(Theme.outline, 0.2)
                    : Theme.alpha(Theme.accent, 0.32)
                clip: true
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    id: art
                    anchors.fill: parent
                    source: Util.fileUrl(MediaService.artUrl)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 48
                    sourceSize.height: 48
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: art.status !== Image.Ready
                    text: "󰎆"
                    color: Theme.ios ? Theme.text : Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 13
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
                        ? Theme.alpha(Theme.surfaceHigh, Theme.ios ? 0.55 : 0.95)
                        : "transparent"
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
                    width: 27
                    height: 27
                    radius: 13.5
                    border.width: 1
                    border.color: Theme.ios
                        ? Theme.alpha(Theme.outline, 0.18)
                        : Qt.rgba(1, 1, 1, 0.18)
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
                        ? Theme.alpha(Theme.surfaceHigh, Theme.ios ? 0.55 : 0.95)
                        : "transparent"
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
