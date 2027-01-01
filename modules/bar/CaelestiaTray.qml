import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

// Vertical StatusNotifier pile for the Caelestia sidebar. Icons float directly
// on the bar (no extra capsule), matching Caelestia's default tray style;
// left click activates, right click opens the themed DBus menu, and the wheel
// is forwarded to the item.
Item {
    id: root

    property string screenName: ""

    readonly property var items: SystemTray.items ? SystemTray.items.values : []
    readonly property bool hasItems: root.items.length > 0
        && Config.bar.showTray !== false

    width: 42
    height: root.hasItems ? trayColumn.implicitHeight : 0
    visible: root.hasItems

    Column {
        id: trayColumn
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 2

        Repeater {
            model: SystemTray.items

            delegate: Item {
                id: tile

                required property var modelData

                readonly property bool needsAttention: tile.modelData
                    && tile.modelData.status === Status.NeedsAttention
                readonly property bool hasIcon: (tile.modelData.icon || "").length > 0

                width: 30
                height: 28

                Rectangle {
                    anchors.fill: parent
                    radius: 10
                    color: area.containsMouse
                        ? Theme.alpha(Theme.surface, 0.85)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 17
                    source: tile.modelData.icon || ""
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !tile.hasIcon
                    text: "󰀻"
                    color: Theme.secondary
                    font.family: Theme.iconFont
                    font.pixelSize: 15
                }

                Rectangle {
                    visible: tile.needsAttention
                    width: 7
                    height: 7
                    radius: 3.5
                    color: Theme.danger
                    border.width: 1
                    border.color: Theme.surface
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: 2
                    anchors.topMargin: 2
                }

                function openMenu() {
                    if (!tile.modelData || !tile.modelData.menu)
                        return;
                    const p = tile.mapToItem(null, tile.width + 132 * Theme.scale,
                        tile.height / 2);
                    UiState.openTrayMenu(
                        tile.modelData.menu,
                        tile.modelData.title || tile.modelData.id,
                        tile.modelData.icon || "",
                        p.x,
                        p.y - 18 * Theme.scale,
                        root.screenName
                    );
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onClicked: mouse => {
                        if (!tile.modelData)
                            return;
                        if (mouse.button === Qt.LeftButton) {
                            if (tile.modelData.onlyMenu === true)
                                tile.openMenu();
                            else
                                tile.modelData.activate();
                        } else if (mouse.button === Qt.RightButton) {
                            if (tile.modelData.hasMenu)
                                tile.openMenu();
                            else
                                tile.modelData.secondaryActivate();
                        } else {
                            tile.modelData.secondaryActivate();
                        }
                    }

                    onWheel: wheel => {
                        if (!tile.modelData)
                            return;
                        const horizontal = Math.abs(wheel.angleDelta.x)
                            > Math.abs(wheel.angleDelta.y);
                        const delta = horizontal ? wheel.angleDelta.x : wheel.angleDelta.y;
                        if (delta === 0) {
                            wheel.accepted = false;
                            return;
                        }
                        tile.modelData.scroll(delta, horizontal);
                    }
                }
            }
        }
    }
}
