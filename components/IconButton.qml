import QtQuick
import qs.services

Rectangle {
    id: root

    property string icon: ""
    property int iconSize: 16
    property bool active: false
    property bool bordered: false
    property int buttonSize: 30
    property color foreground: root.active ? Theme.onAccent : Theme.text
    property int badge: 0

    signal clicked()
    signal rightClicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: implicitWidth
    height: implicitHeight

    radius: height / 2
    color: root.active
        ? Theme.accent
        : (hover.containsMouse ? Theme.alpha(Theme.surfaceHigh, 0.9) : "transparent")
    border.width: root.bordered && !root.active ? 1 : 0
    border.color: Theme.alpha(Theme.border, 0.6)
    opacity: root.enabled ? 1 : 0.4

    Behavior on color { ColorAnimation { duration: 120 } }

    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.foreground
        font.family: Theme.iconFont
        font.pixelSize: root.iconSize
    }

    Rectangle {
        id: badgePill
        visible: root.badge > 0
        width: Math.max(16, badgeLabel.implicitWidth + 7)
        height: 16
        radius: height / 2
        color: Theme.danger
        border.width: 1
        border.color: Theme.alpha(Theme.surface, 0.9)
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: -3
        anchors.topMargin: -2

        Text {
            id: badgeLabel
            anchors.centerIn: parent
            text: root.badge > 99 ? "99+" : String(root.badge)
            color: Theme.onDanger
            font.family: Theme.fontFamily
            font.pixelSize: 9
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }
    }
}
