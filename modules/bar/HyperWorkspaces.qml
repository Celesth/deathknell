import QtQuick
import Quickshell.Hyprland
import qs.services

// HyperOS-style workspace strip: a sliding gradient pill glides between
// evenly-spaced slots, occupied slots get a soft dot, empty ones stay quiet.
Item {
    id: root

    required property int activeId

    readonly property var workspaces: Hyprland.workspaces.values
    readonly property int highest: {
        let maxId = Math.max(1, root.activeId);
        for (const w of root.workspaces)
            if (w.id > maxId)
                maxId = w.id;
        return Math.max(5, Math.min(10, maxId));
    }
    readonly property int currentIndex: Math.max(0,
        Math.min(root.highest - 1, root.activeId - 1))
    readonly property real slotW: 26
    readonly property real slotH: 28

    width: root.highest * root.slotW + 8
    height: Config.bar.height

    Rectangle {
        id: activePill

        x: 4 + root.currentIndex * root.slotW
        y: (root.height - height) / 2
        width: root.slotW
        height: root.slotH
        radius: height / 2
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.18)

        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.mix(Theme.accent, Qt.rgba(1, 1, 1, 1), 0.22) }
            GradientStop { position: 1.0; color: Theme.mix(Theme.accent, Qt.rgba(0, 0, 0, 1), 0.10) }
        }

        Behavior on x {
            NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 1.08 }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: root.highest

            Item {
                id: slot

                required property int index
                readonly property int wsId: slot.index + 1
                readonly property var ws: root.workspaces.find(w => w.id === slot.wsId)
                readonly property bool occupied: slot.ws
                    ? (slot.ws.toplevels && slot.ws.toplevels.values.length > 0)
                    : false
                readonly property bool focused: slot.wsId === root.activeId

                width: root.slotW
                height: root.slotH

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: hover.containsMouse && !slot.focused
                        ? Theme.alpha(Theme.surfaceHigh, 0.85)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: slot.wsId
                    color: slot.focused
                        ? Theme.accentText
                        : (slot.occupied ? Theme.text : Theme.muted)
                    opacity: slot.occupied || slot.focused ? 1 : 0.55
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: slot.focused ? Font.DemiBold : Font.Medium
                }

                Rectangle {
                    visible: slot.occupied && !slot.focused
                    width: 3
                    height: 3
                    radius: 1.5
                    color: Theme.accent
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + slot.wsId)
                }
            }
        }
    }
}
