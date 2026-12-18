import QtQuick
import Quickshell.Hyprland
import qs.services

Rectangle {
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

    width: row.width + 12
    height: Config.bar.height
    radius: height / 2
    color: Theme.alpha(Theme.surface, 0.82)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.7)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 1

        Repeater {
            model: root.highest

            Rectangle {
                id: pill
                property int wsId: index + 1
                property var ws: root.workspaces.find(w => w.id === pill.wsId)
                property bool occupied: pill.ws
                    ? (pill.ws.toplevels && pill.ws.toplevels.values.length > 0)
                    : false
                property bool focused: pill.wsId === root.activeId

                width: pill.focused ? 27 : 23
                height: 25
                radius: 13
                color: pill.focused
                    ? Theme.accent
                    : (hover.containsMouse ? Theme.alpha(Theme.surfaceHigh, 0.95) : "transparent")

                Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text: pill.wsId
                    color: pill.focused
                        ? Theme.onAccent
                        : (pill.occupied ? Theme.text : Theme.muted)
                    opacity: pill.occupied || pill.focused ? 1 : 0.5
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    font.weight: pill.focused ? Font.DemiBold : Font.Medium
                }

                Rectangle {
                    visible: pill.occupied && !pill.focused
                    width: 3
                    height: 3
                    radius: 1.5
                    color: Theme.accent
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("workspace " + pill.wsId)
                }
            }
        }
    }
}
