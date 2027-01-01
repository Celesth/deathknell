import QtQuick
import Quickshell.Hyprland
import qs.services

// Caelestia-style vertical workspace capsule: a column of five rounded shape
// markers with a primary pill gliding behind the focused workspace. Empty
// workspaces stay as tiny dots, occupied ones grow into soft squares and the
// focused one becomes a large on-primary marker.
Item {
    id: root

    required property int activeId

    readonly property var workspaces: Hyprland.workspaces.values
    readonly property int shown: 5
    readonly property int groupOffset: Math.floor(
        (Math.max(1, root.activeId) - 1) / root.shown) * root.shown
    readonly property int activeIndex: Math.max(0, Math.min(root.shown - 1,
        root.activeId - root.groupOffset - 1))
    readonly property real cellW: 30
    readonly property real cellH: 28
    readonly property real pad: 6
    readonly property real gap: 4

    width: 42
    height: root.pad * 2 + root.shown * root.cellH
        + (root.shown - 1) * root.gap

    Rectangle {
        id: capsule

        anchors.fill: parent
        radius: width / 2
        color: Theme.alpha(Theme.surface, 0.90)
        border.width: 1
        border.color: Theme.alpha(Theme.border, 0.45)
    }

    // Slide the active primary pill behind the focused workspace.
    Rectangle {
        id: activePill

        x: (root.width - width) / 2
        y: root.pad + root.activeIndex * (root.cellH + root.gap)
        width: root.cellW
        height: root.cellH
        radius: height / 2
        color: Theme.accent
        border.width: 1
        border.color: Theme.alpha("#ffffff", 0.18)

        Behavior on y {
            NumberAnimation {
                duration: 360
                easing.type: Easing.OutCubic
            }
        }
    }

    Repeater {
        model: root.shown

        delegate: Item {
            id: slot

            required property int index
            readonly property int wsId: root.groupOffset + slot.index + 1
            readonly property var ws: root.workspaces.find(w => w.id === slot.wsId)
            readonly property bool occupied: slot.ws
                ? (slot.ws.toplevels && slot.ws.toplevels.values.length > 0)
                : false
            readonly property bool focused: slot.wsId === root.activeId

            x: (root.width - width) / 2
            y: root.pad + slot.index * (root.cellH + root.gap)
            width: root.cellW
            height: root.cellH

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: hover.containsMouse && !slot.focused
                    ? Theme.alpha(Theme.surfaceHigh, 0.75)
                    : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }

            Rectangle {
                anchors.centerIn: parent
                width: slot.focused ? 13 : (slot.occupied ? 10 : 5)
                height: width
                radius: slot.focused ? 4.5 : (slot.occupied ? 3 : width / 2)
                color: slot.focused
                    ? Theme.accentText
                    : (slot.occupied
                        ? Theme.text
                        : Theme.alpha(Theme.outline, 0.85))

                Behavior on width {
                    NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                }
                Behavior on radius {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }
                Behavior on color { ColorAnimation { duration: 160 } }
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

    // Scroll over the workspace capsule to cycle workspaces.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: wheel => {
            if (!wheel.angleDelta.y)
                return;
            const next = Math.max(1, root.activeId + (wheel.angleDelta.y < 0 ? 1 : -1));
            Hyprland.dispatch("workspace " + next);
        }
    }
}
