import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

// Invisible edge hot corner at the top-right of each monitor. A mouse press
// near the corner followed by a downward drag opens Quick Tiles, like pulling
// down the control centre on HyperOS/iOS. The strip sits mostly in the bar's
// top margin so normal bar buttons stay clickable.
PanelWindow {
    id: edge

    required property var modelData
    screen: modelData

    readonly property string screenName: edge.modelData ? edge.modelData.name : ""
    readonly property real s: Theme.scale

    anchors {
        top: true
        right: true
    }
    margins.top: 0
    margins.right: 0
    implicitWidth: 96 * edge.s
    implicitHeight: 13 * edge.s
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-quicktiles-edge"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: false
        acceptedButtons: Qt.LeftButton

        property real startX: 0
        property real startY: 0
        property bool tracking: false
        property bool armed: false

        onPressed: mouse => {
            area.startX = mouse.x;
            area.startY = mouse.y;
            area.tracking = true;
            area.armed = false;
        }

        onPositionChanged: mouse => {
            if (!area.tracking || !area.pressed)
                return;
            const dy = mouse.y - area.startY;
            const dx = mouse.x - area.startX;
            if (dy > 26 * edge.s && dy > Math.abs(dx) * 0.55)
                area.armed = true;
        }

        onReleased: mouse => {
            if (!area.tracking) {
                area.armed = false;
                return;
            }
            if (area.armed && mouse.button === Qt.LeftButton)
                UiState.openQuickTiles(edge.screenName);
            area.tracking = false;
            area.armed = false;
        }

        onCanceled: {
            area.tracking = false;
            area.armed = false;
        }
    }
}
