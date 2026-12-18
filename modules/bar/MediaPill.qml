import QtQuick
import qs.services
import qs.components

Rectangle {
    id: root

    readonly property bool active: MediaService.hasPlayer && Config.bar.showMedia
    readonly property real contentWidth: row.implicitWidth + 18

    // Keep the capsule alive and animate its width so it grows out of the
    // title capsule instead of popping into the bar.
    width: root.active ? root.contentWidth : 0
    height: Config.bar.height
    radius: height / 2
    clip: true
    opacity: root.active ? 1 : 0
    color: Theme.alpha(Theme.surface, 0.82)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.7)

    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Rectangle {
            width: 24
            height: 24
            radius: 7
            color: Theme.alpha(Theme.surfaceHigh, 0.9)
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
                color: Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 13
            }
        }

        Column {
            width: 148
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: MediaService.title
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: MediaService.artist.length > 0 ? MediaService.artist : MediaService.album
                visible: text.length > 0
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
            }
        }

        IconButton {
            icon: "󰒮"
            iconSize: 14
            buttonSize: 24
            enabled: MediaService.canPrevious
            anchors.verticalCenter: parent.verticalCenter
            onClicked: MediaService.previous()
        }

        IconButton {
            icon: MediaService.playing ? "󰏤" : "󰐊"
            iconSize: 15
            buttonSize: 26
            active: true
            enabled: MediaService.canToggle
            anchors.verticalCenter: parent.verticalCenter
            onClicked: MediaService.toggle()
        }

        IconButton {
            icon: "󰒭"
            iconSize: 14
            buttonSize: 24
            enabled: MediaService.canNext
            anchors.verticalCenter: parent.verticalCenter
            onClicked: MediaService.next()
        }
    }
}
