import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import qs.components
import qs.modules.bar

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property var hyprMonitor: Hyprland.monitors.values.find(m => m.name === win.screenName) || null
    readonly property int activeWorkspaceId: win.hyprMonitor && win.hyprMonitor.activeWorkspace
        ? win.hyprMonitor.activeWorkspace.id
        : 1
    readonly property var activeWindow: {
        const mon = win.hyprMonitor;
        if (!mon || !mon.activeWorkspace)
            return null;
        const tops = Hyprland.toplevels.values.filter(t =>
            t.monitor && t.monitor.name === mon.name
            && t.workspace && t.workspace.id === mon.activeWorkspace.id);
        return tops.find(t => t.activated) || tops[0] || null;
    }
    readonly property string activeTitle: win.activeWindow ? win.activeWindow.title : ""
    readonly property real uiScale: Theme.scale
    // Horizontal room the media capsule needs when it is open, so the title
    // shrinks instead of colliding with the right-hand pills.
    readonly property real mediaReserve: mediaPill.active ? mediaPill.contentWidth + 8 : 0

    anchors {
        top: true
        left: true
        right: true
    }
    margins.top: 0
    implicitHeight: (Config.bar.height + Config.bar.margin * 2) * win.uiScale
    color: "transparent"
    visible: UiState.barVisible
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: UiState.barVisible ? implicitHeight : 0

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "deathknell-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: barContent

        anchors.fill: parent
        // Inset the whole bar from the screen edges so the floating pills
        // never sit flush against the top/left/right borders.
        anchors.margins: Config.bar.margin * win.uiScale

        // Material-style bar (default UI mode).
        Item {
            id: materialLayer

            anchors.fill: parent
            visible: !Theme.ios

            WorkspacePill {
                id: left
                activeId: win.activeWorkspaceId
                scale: win.uiScale
                transformOrigin: Item.Left
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            Row {
                id: rightRow
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                scale: win.uiScale
                transformOrigin: Item.Right

                TrayPill { screenName: win.screenName }

                IconButton {
                    icon: NotificationService.dnd ? "󰂛" : "󰂚"
                    iconSize: 17
                    buttonSize: Config.bar.height
                    bordered: true
                    visible: Config.bar.showNotifications !== false
                    badge: (NotificationService.dnd ? 0 : NotificationService.unread)
                    active: UiState.notificationsOpen && UiState.overlayScreen === win.screenName
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: UiState.toggleNotifications(win.screenName)
                    onRightClicked: NotificationService.toggleDnd()
                }

                ClockPill {}

                IconButton {
                    icon: "󰸉"
                    iconSize: 17
                    buttonSize: Config.bar.height
                    bordered: true
                    active: UiState.wallpaperOpen && UiState.overlayScreen === win.screenName
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: UiState.toggleWallpaper(win.screenName)
                }

                IconButton {
                    icon: "󰒓"
                    iconSize: 18
                    buttonSize: Config.bar.height
                    bordered: true
                    active: UiState.settingsOpen && UiState.overlayScreen === win.screenName
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: UiState.toggleSettings(win.screenName)
                }
            }

            // Centre title + media. The media capsule lives next to the title
            // and grows out of its right edge when a player appears, instead
            // of popping in on the far right.
            Item {
                id: centerGroup
                width: titlePill.width
                height: Config.bar.height
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                scale: win.uiScale
                transformOrigin: Item.Center

                TitlePill {
                    id: titlePill
                    visible: Config.bar.showTitle
                    title: win.activeTitle
                    maxWidth: Math.max(110,
                        Math.min((win.width / win.uiScale) * 0.34,
                            win.width / win.uiScale - left.width - rightRow.width
                                - win.mediaReserve - 80))
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                }

                MediaPill {
                    id: mediaPill
                    anchors.left: titlePill.right
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }

        // iOS-style bar: clock + workspaces left, Dynamic Island centre,
        // unified glass status dock right.
        IosBar {
            id: iosBar

            visible: Theme.ios
            x: 0
            y: (barContent.height - Config.bar.height * win.uiScale) / 2
            width: barContent.width / win.uiScale
            height: Config.bar.height
            uiScale: win.uiScale
            screenName: win.screenName
            activeWorkspaceId: win.activeWorkspaceId
            activeTitle: win.activeTitle
        }
    }
}
