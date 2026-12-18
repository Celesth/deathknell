import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

// Capsule of StatusNotifierItem icons. Quickshell registers the tray watcher,
// so apps can publish icons here as soon as the shell starts.
//
//   left click    activate (or the menu when the item only has one)
//   middle click  secondaryActivate
//   right click   the item's DBus menu, else secondaryActivate
//   wheel         scroll (e.g. volume on a mixer)
//
// Menus are drawn by TrayMenu (a themed overlay) rather than QsMenuAnchor,
// which needs `//@ pragma UseQApplication` and platform menu support.
Rectangle {
    id: root

    // Screen this capsule lives on, so the menu overlay opens on the right one.
    property string screenName: ""

    readonly property var items: SystemTray.items ? SystemTray.items.values : []
    readonly property bool hasItems: items.length > 0 && Config.bar.showTray !== false

    visible: hasItems
    width: hasItems ? row.implicitWidth + 12 : 0
    height: Config.bar.height
    radius: height / 2
    color: Theme.alpha(Theme.surface, 0.82)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.7)
    clip: true

    Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: SystemTray.items

            delegate: Item {
                id: tile

                required property var modelData

                readonly property bool needsAttention: tile.modelData
                    && tile.modelData.status === Status.NeedsAttention
                readonly property bool hasIcon: (tile.modelData.icon || "").length > 0

                width: 28
                height: 28
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    anchors.fill: parent
                    radius: 8
                    color: area.containsMouse ? Theme.alpha(Theme.surfaceHigh, 0.95) : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 18
                    source: tile.modelData.icon || ""
                    visible: status === Image.Ready
                }

                Text {
                    anchors.centerIn: parent
                    visible: !tile.hasIcon
                    text: "󰀻"
                    color: Theme.muted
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
                    anchors.rightMargin: 1
                    anchors.topMargin: 1
                }

                function openMenu() {
                    if (!tile.modelData || !tile.modelData.menu)
                        return;
                    const p = tile.mapToItem(null, tile.width / 2, tile.height);
                    UiState.openTrayMenu(
                        tile.modelData.menu,
                        tile.modelData.title || tile.modelData.id,
                        tile.modelData.icon || "",
                        p.x,
                        p.y + 7 * Theme.scale,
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
                        const horizontal = Math.abs(wheel.angleDelta.x) > Math.abs(wheel.angleDelta.y);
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
