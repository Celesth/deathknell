import QtQuick
import qs.services
import qs.components
import qs.modules.bar

// iOS-mode bar layout, modelled on the iOS/iPadOS status bar and Dynamic
// Island:
//   left   clock (time on the left, like iOS) + segmented workspace switcher
//   centre window title + live now-playing, inline without a separate capsule
//   right  one liquid-glass status dock: tray, bell, wallpaper, settings
//
// Rendered at design resolution and scaled by uiScale from the top-left so the
// outer anchors still line up with the bar's margins.
Item {
    id: root

    required property string screenName
    required property int activeWorkspaceId
    required property string activeTitle
    required property real uiScale

    scale: root.uiScale
    transformOrigin: Item.TopLeft

    readonly property real centerMaxWidth: Math.max(180,
        Math.min(620, root.width - leftRow.width - rightDock.width - 72))

    Row {
        id: leftRow
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        ClockPill {}

        WorkspacePill {
            activeId: root.activeWorkspaceId
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    BarCenter {
        id: centerContent
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        title: root.activeTitle
        maxWidth: root.centerMaxWidth
    }

    // Unified floating glass status dock, in the style of the iOS bottom bar
    // from IosComponents.kt (one pill holding all status/quick actions).
    Rectangle {
        id: rightDock

        width: dockRow.implicitWidth + 12
        height: Config.bar.height
        radius: height / 2
        color: Theme.barSurface
        border.width: 1
        border.color: Theme.barBorder

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        GlassOverlay {}

        Row {
            id: dockRow
            anchors.centerIn: parent
            spacing: 3

            TrayPill {
                id: dockTray
                embedded: true
                screenName: root.screenName
                anchors.verticalCenter: parent.verticalCenter
            }

            Rectangle {
                visible: dockTray.hasItems
                width: 1
                height: 16
                radius: 0.5
                color: Theme.iosSeparator
                anchors.verticalCenter: parent.verticalCenter
            }

            IconButton {
                icon: NotificationService.dnd ? "󰂛" : "󰂚"
                iconSize: 16
                buttonSize: Config.bar.height - 8
                flat: true
                visible: Config.bar.showNotifications !== false
                badge: (NotificationService.dnd ? 0 : NotificationService.unread)
                active: UiState.notificationsOpen
                    && UiState.overlayScreen === root.screenName
                anchors.verticalCenter: parent.verticalCenter
                onClicked: UiState.toggleNotifications(root.screenName)
                onRightClicked: NotificationService.toggleDnd()
            }

            IconButton {
                icon: "󰸉"
                iconSize: 16
                buttonSize: Config.bar.height - 8
                flat: true
                active: UiState.wallpaperOpen
                    && UiState.overlayScreen === root.screenName
                anchors.verticalCenter: parent.verticalCenter
                onClicked: UiState.toggleWallpaper(root.screenName)
            }

            IconButton {
                icon: "󰒓"
                iconSize: 17
                buttonSize: Config.bar.height - 8
                flat: true
                active: UiState.settingsOpen
                    && UiState.overlayScreen === root.screenName
                anchors.verticalCenter: parent.verticalCenter
                onClicked: UiState.toggleSettings(root.screenName)
            }
        }
    }
}
