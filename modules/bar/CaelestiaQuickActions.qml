import QtQuick
import qs.services
import qs.components

// Caelestia-style capsule holding deathknell's notification, wallpaper and
// settings shortcuts so none of the shell's core actions disappear when the
// vertical sidebar is selected.
Rectangle {
    id: root

    required property string screenName

    width: 42
    height: actionsColumn.implicitHeight + 12
    radius: width / 2
    color: Theme.alpha(Theme.surface, 0.90)
    border.width: 1
    border.color: Theme.alpha(Theme.border, 0.45)

    Column {
        id: actionsColumn
        anchors.centerIn: parent
        spacing: 2

        IconButton {
            icon: NotificationService.dnd ? "󰂛" : "󰂚"
            iconSize: 16
            buttonSize: 28
            cornerRadius: 10
            flat: true
            visible: Config.bar.showNotifications !== false
            badge: (NotificationService.dnd ? 0 : NotificationService.unread)
            active: UiState.notificationsOpen
                && UiState.overlayScreen === root.screenName
            onClicked: UiState.toggleNotifications(root.screenName)
            onRightClicked: NotificationService.toggleDnd()
        }

        IconButton {
            icon: "󰸉"
            iconSize: 16
            buttonSize: 28
            cornerRadius: 10
            flat: true
            active: UiState.wallpaperOpen
                && UiState.overlayScreen === root.screenName
            onClicked: UiState.toggleWallpaper(root.screenName)
        }

        IconButton {
            icon: "󰒓"
            iconSize: 17
            buttonSize: 28
            cornerRadius: 10
            flat: true
            active: UiState.settingsOpen
                && UiState.overlayScreen === root.screenName
            onClicked: UiState.toggleSettings(root.screenName)
        }
    }
}
