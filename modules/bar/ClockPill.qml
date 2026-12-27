import QtQuick
import qs.services
import qs.components

Rectangle {
    id: root

    property date now: new Date()

    readonly property bool clock12h: Config.bar.clock12h !== false
    readonly property string time: Qt.formatDateTime(root.now,
        root.clock12h ? "h:mm AP" : "HH:mm")
    readonly property string date: Qt.formatDateTime(root.now, "ddd d MMM")

    width: row.implicitWidth + (Theme.ios ? 24 : 20)
    height: Config.bar.height
    radius: height / 2
    color: Theme.barSurface
    border.width: 1
    border.color: Theme.barBorder

    GlassOverlay {}

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Theme.ios ? 7 : 9

        Text {
            text: root.time
            color: Theme.text
            font.family: Theme.ios ? Theme.fontFamily : Theme.monoFont
            font.pixelSize: Theme.ios ? 13 : 12
            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            width: 3
            height: 3
            radius: 1.5
            color: Theme.alpha(Theme.muted, 0.8)
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            text: root.date
            color: Theme.muted
            font.family: Theme.fontFamily
            font.pixelSize: 11
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
}
