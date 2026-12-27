import QtQuick
import qs.services

Item {
    id: root

    property bool checked: false
    property bool pressed: false
    readonly property bool iosMode: Theme.ios

    signal toggled(bool checked)

    implicitWidth: root.iosMode ? 56 : 38
    implicitHeight: root.iosMode ? 28 : 22
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.iosMode
            ? (root.checked ? Theme.iosGreen : Theme.iosSwitchOff)
            : (root.checked ? Theme.accent : Theme.alpha(Theme.surfaceHighest, 0.9))
        border.width: root.iosMode ? 0 : 1
        border.color: root.iosMode
            ? "transparent"
            : (root.checked ? "transparent" : Theme.alpha(Theme.border, 0.8))
        Behavior on color { ColorAnimation { duration: 160 } }
    }

    Rectangle {
        id: knob
        width: root.iosMode ? 34 : 16
        height: root.iosMode ? 24 : 16
        radius: height / 2
        y: (parent.height - height) / 2
        x: root.checked
            ? parent.width - width - (root.iosMode ? 2 : 3)
            : (root.iosMode ? 2 : 3)
        color: root.iosMode ? "#ffffff" : (root.checked ? Theme.accentText : Theme.muted)
        border.width: root.iosMode ? 0.5 : 0
        border.color: Theme.alpha("#000000", 0.08)

        transform: Scale {
            xScale: root.iosMode && root.pressed ? 1.16 : 1
            yScale: 1
            origin.x: root.checked ? knob.width : 0
            origin.y: knob.height / 2
        }

        Behavior on x {
            NumberAnimation {
                duration: root.iosMode ? 200 : 140
                easing.type: Easing.OutCubic
            }
        }
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: root.pressed = true
        onReleased: root.pressed = false
        onCanceled: root.pressed = false
        onClicked: root.toggled(!root.checked)
    }
}
