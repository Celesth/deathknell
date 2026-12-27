import QtQuick
import qs.services

// iOS Dynamic Island for the centre of the bar. It is always near-black with
// white content (in both light and dark themes), holds the focused window
// title, and expands into a live now-playing activity when media is present.
Rectangle {
    id: root

    property string title: ""
    property real maxWidth: 560

    readonly property bool showTitle: Config.bar.showTitle !== false
    readonly property bool mediaActive: MediaService.hasPlayer && Config.bar.showMedia
    readonly property bool hasContent: root.showTitle || root.mediaActive
    // Width budget for the title once the media activity is reserved.
    readonly property real mediaReserve: root.mediaActive ? 300 : 0
    readonly property real titleCap: Math.max(48,
        Math.min(210, root.maxWidth - 30 - root.mediaReserve
            - (root.mediaActive ? 12 : 0)))

    width: root.hasContent ? Math.min(root.maxWidth, islandRow.implicitWidth + 32) : 0
    height: Config.bar.height
    radius: height / 2
    color: Qt.rgba(0.02, 0.02, 0.03, 0.96)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.12)
    clip: true
    opacity: root.hasContent ? 1 : 0
    visible: root.hasContent || width > 0

    Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Row {
        id: islandRow
        anchors.centerIn: parent
        spacing: 10

        // Focused window title.
        Row {
            visible: root.showTitle
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: 6
                height: 6
                radius: 3
                anchors.verticalCenter: parent.verticalCenter
                color: root.title.length > 0
                    ? "#ffffff"
                    : Qt.rgba(1, 1, 1, 0.38)
            }

            Text {
                id: titleLabel
                text: root.title.length > 0 ? root.title : "Desktop"
                color: root.title.length > 0
                    ? "#ffffff"
                    : Qt.rgba(1, 1, 1, 0.55)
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
            height: 16
            radius: 0.5
            color: Qt.rgba(1, 1, 1, 0.18)
            anchors.verticalCenter: parent.verticalCenter
        }

        // Live activity: compact now-playing inside the island.
        Row {
            visible: root.mediaActive
            spacing: 8
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: 24
                height: 24
                radius: 7
                color: Qt.rgba(1, 1, 1, 0.12)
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
                    color: Qt.rgba(1, 1, 1, 0.85)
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
                    color: "#ffffff"
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: MediaService.artist.length > 0
                        ? MediaService.artist : MediaService.album
                    visible: text.length > 0
                    color: Qt.rgba(1, 1, 1, 0.62)
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }

            Row {
                spacing: 2
                anchors.verticalCenter: parent.verticalCenter

                // Compact island controls (always white on the black island).
                Rectangle {
                    width: 24
                    height: 24
                    radius: 12
                    color: prevArea.containsMouse
                        ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                    opacity: MediaService.canPrevious ? 1 : 0.32
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "󰒮"
                        color: "#ffffff"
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
                    width: 26
                    height: 26
                    radius: 13
                    color: playArea.containsMouse
                        ? Qt.rgba(1, 1, 1, 0.24)
                        : Qt.rgba(1, 1, 1, 0.12)
                    opacity: MediaService.canToggle ? 1 : 0.32
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: MediaService.playing ? "󰏤" : "󰐊"
                        color: "#ffffff"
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
                        ? Qt.rgba(1, 1, 1, 0.14) : "transparent"
                    opacity: MediaService.canNext ? 1 : 0.32
                    anchors.verticalCenter: parent.verticalCenter

                    Text {
                        anchors.centerIn: parent
                        text: "󰒭"
                        color: "#ffffff"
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
