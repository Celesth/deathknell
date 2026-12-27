import QtQuick
import qs.services

Rectangle {
    id: root

    property string label: ""
    property string icon: ""
    property bool primary: false
    property bool active: false
    property int horizontalPadding: 12
    property int buttonHeight: 32

    readonly property bool iosMode: Theme.ios

    signal clicked()

    implicitWidth: row.implicitWidth + root.horizontalPadding * 2
    implicitHeight: root.buttonHeight
    width: implicitWidth
    height: implicitHeight

    radius: height / 2
    color: root.primary || root.active
        ? Theme.accent
        : root.iosMode
            ? (hover.containsMouse
                ? Theme.alpha(Theme.text, 0.14)
                : Theme.alpha(Theme.text, 0.08))
            : (hover.containsMouse
                ? Theme.alpha(Theme.surfaceHigh, 1)
                : Theme.alpha(Theme.surfaceHigh, 0.7))
    border.width: root.iosMode ? 0 : 1
    border.color: root.primary || root.active
        ? "transparent"
        : Theme.alpha(Theme.border, 0.6)
    opacity: root.enabled ? 1 : 0.45

    Behavior on color { ColorAnimation { duration: 120 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            visible: root.icon.length > 0
            text: root.icon
            color: root.primary || root.active ? Theme.accentText : Theme.text
            font.family: Theme.iconFont
            font.pixelSize: root.iosMode ? 13 : 14
            anchors.verticalCenter: parent.verticalCenter
        }

        Text {
            visible: root.label.length > 0
            text: root.label
            color: root.primary || root.active ? Theme.accentText : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: root.iosMode ? Font.DemiBold : Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        onClicked: root.clicked()
    }
}
