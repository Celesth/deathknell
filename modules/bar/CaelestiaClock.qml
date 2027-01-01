import QtQuick
import qs.services

// Caelestia-style vertical clock: a tertiary-coloured calendar glyph over
// stacked hour and minute numerals with a small lowercase am/pm marker.
Item {
    id: root

    property date now: new Date()

    readonly property bool clock12h: Config.bar.clock12h !== false
    readonly property string hourText: Qt.formatDateTime(root.now,
        root.clock12h ? "hh" : "HH")
    readonly property string minuteText: Qt.formatDateTime(root.now, "mm")
    readonly property string amPm: Qt.formatDateTime(root.now, "AP").toLowerCase()

    implicitWidth: 42
    implicitHeight: clockColumn.implicitHeight

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Column {
        id: clockColumn
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "󰃭"
            color: Theme.tertiary
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: -6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.hourText
                color: Theme.tertiary
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.minuteText
                color: Theme.tertiary
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }

            Text {
                visible: root.clock12h
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.amPm
                color: Theme.alpha(Theme.tertiary, 0.85)
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.Medium
            }
        }
    }
}
