import QtQuick
import qs.services

Item {
    id: root

    property bool checked: false

    signal toggled(bool checked)

    implicitWidth: 38
    implicitHeight: 22
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.alpha(Theme.surfaceHighest, 0.9)
        border.width: 1
        border.color: root.checked ? "transparent" : Theme.alpha(Theme.border, 0.8)
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    Rectangle {
        id: knob
        width: 16
        height: 16
        radius: 8
        y: (parent.height - height) / 2
        x: root.checked ? parent.width - width - 3 : 3
        color: root.checked ? Theme.onAccent : Theme.muted
        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled(!root.checked)
    }
}
