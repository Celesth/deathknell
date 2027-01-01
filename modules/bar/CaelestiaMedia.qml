import QtQuick
import qs.services

// Compact vertical now-playing capsule for the Caelestia sidebar: artwork on
// top followed by previous / play-pause / next controls.
Rectangle {
    id: root

    readonly property bool active: MediaService.hasPlayer && Config.bar.showMedia !== false

    visible: root.active
    width: root.active ? 42 : 0
    height: root.active ? mediaColumn.implicitHeight + 12 : 0
    radius: width / 2
    color: Theme.alpha(Theme.surface, 0.90)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.45)
    clip: true

    Column {
        id: mediaColumn
        anchors.centerIn: parent
        spacing: 3

        Rectangle {
            id: artFrame

            width: 30
            height: 30
            radius: 10
            color: Theme.alpha(Theme.accent, 0.16)
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.28)
            clip: true

            Image {
                id: art
                anchors.fill: parent
                source: Util.fileUrl(MediaService.artUrl)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 60
                sourceSize.height: 60
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                text: "󰎇"
                color: Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 15
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: MediaService.toggle()
            }
        }

        MediaGlyph {
            glyph: "󰒮"
            enabled: MediaService.canPrevious
            onClicked: MediaService.previous()
        }

        MediaGlyph {
            glyph: MediaService.playing ? "󰏤" : "󰐊"
            glyphSize: 17
            accent: true
            enabled: MediaService.canToggle
            onClicked: MediaService.toggle()
        }

        MediaGlyph {
            glyph: "󰒭"
            enabled: MediaService.canNext
            onClicked: MediaService.next()
        }
    }

    component MediaGlyph: Item {
        id: glyphRoot

        property string glyph: ""
        property int glyphSize: 15
        property bool accent: false
        signal clicked()

        width: 30
        height: 24
        opacity: glyphRoot.enabled ? 1 : 0.32

        Rectangle {
            anchors.fill: parent
            radius: 9
            color: glyphRoot.accent
                ? Theme.accent
                : (hover.containsMouse
                    ? Theme.alpha(Theme.surfaceHigh, 0.85)
                    : "transparent")
            Behavior on color { ColorAnimation { duration: 110 } }
        }

        Text {
            anchors.centerIn: parent
            text: glyphRoot.glyph
            color: glyphRoot.accent ? Theme.accentText : Theme.text
            font.family: Theme.iconFont
            font.pixelSize: glyphRoot.glyphSize
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            enabled: glyphRoot.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: glyphRoot.clicked()
        }
    }
}
