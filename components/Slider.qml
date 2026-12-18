import QtQuick
import qs.services

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1

    signal moved(real value)

    implicitHeight: 20
    height: implicitHeight

    readonly property real fraction: {
        const span = root.to - root.from;
        if (span <= 0)
            return 0;
        return Math.max(0, Math.min(1, (root.value - root.from) / span));
    }

    function valueAt(x) {
        const f = Math.max(0, Math.min(1, x / Math.max(1, root.width)));
        return root.from + f * (root.to - root.from);
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        radius: 2
        color: Theme.alpha(Theme.surfaceHighest, 0.95)
    }

    Rectangle {
        anchors.verticalCenter: track.verticalCenter
        height: 4
        radius: 2
        width: track.width * root.fraction
        color: Theme.accent
        Behavior on width { NumberAnimation { duration: 80 } }
    }

    Rectangle {
        id: handle
        width: 14
        height: 14
        radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(parent.width - width, parent.width * root.fraction - width / 2))
        color: Theme.accent
        border.width: 2
        border.color: Theme.alpha(Theme.surface, 0.9)
        Behavior on x { NumberAnimation { duration: 80 } }
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => root.moved(root.valueAt(mouse.x))
        onPositionChanged: mouse => {
            if (pressed)
                root.moved(root.valueAt(mouse.x));
        }
    }
}
