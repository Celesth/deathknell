import QtQuick
import qs.services
import qs.components
import qs.modules.bar

// New default bar: a single HyperOS-inspired frosted shelf floating across the
// top. One continuous glass surface holds the workspace slider and stacked
// clock on the left, the focused window title and live now-playing inline in
// the centre, and the tray / quick controls on the right. The iOS mode uses
// IosBar instead.
Item {
    id: root

    required property string screenName
    required property int activeWorkspaceId
    required property string activeTitle
    required property real uiScale

    property date now: new Date()

    readonly property bool clock12h: Config.bar.clock12h !== false
    readonly property string timeText: Qt.formatDateTime(root.now,
        root.clock12h ? "h:mm AP" : "HH:mm")
    readonly property string dateText: Qt.formatDateTime(root.now, "ddd, d MMM")

    scale: root.uiScale
    transformOrigin: Item.TopLeft

    readonly property real centerMaxWidth: Math.max(200,
        Math.min(700, root.width - leftZone.width - rightZone.width - 72))

    Timer {
        interval: 5000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    // Soft accent halo under the shelf.
    Rectangle {
        anchors.centerIn: parent
        width: shelf.width + 10
        height: shelf.height + 8
        radius: height / 2
        color: Theme.alpha(Theme.accent, Theme.lightTheme ? 0.05 : 0.07)
    }

    // One continuous frosted HyperOS shelf.
    Rectangle {
        id: shelf

        anchors.fill: parent
        radius: height / 2
        border.width: 1
        border.color: Theme.alpha(Theme.border, 0.55)

        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.alpha(Theme.surfaceHigh, 0.88) }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.surface, 0.84) }
            GradientStop { position: 1.0; color: Theme.alpha(Theme.surfaceLow, 0.88) }
        }
    }

    // Glassy sheen + bright inner rim.
    Rectangle {
        anchors.fill: shelf
        radius: shelf.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.42 : 0.10) }
            GradientStop { position: 0.42; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, Theme.lightTheme ? 0.03 : 0.16) }
        }
    }

    Rectangle {
        anchors.fill: shelf
        anchors.margins: 1
        radius: Math.max(0, shelf.radius - 1)
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.65 : 0.09)
    }

    // Left: workspaces + hairline + stacked clock.
    Row {
        id: leftZone

        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        HyperWorkspaces {
            activeId: root.activeWorkspaceId
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            width: 1
            height: 18
            radius: 0.5
            color: Theme.alpha(Theme.border, 0.5)
            anchors.verticalCenter: parent.verticalCenter
        }

        Column {
            id: clockColumn
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                text: root.timeText
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.Bold
            }

            Text {
                text: root.dateText
                color: Theme.muted
                font.family: Theme.fontFamily
                font.pixelSize: 9
                font.weight: Font.Medium
            }
        }
    }

    // Centre: window title + media inline on the main shelf itself.
    BarCenter {
        id: centerContent

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        title: root.activeTitle
        maxWidth: root.centerMaxWidth
    }

    // Right: tray + squircle quick-control tiles inside the shelf.
    Row {
        id: rightZone

        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        TrayPill {
            id: shelfTray
            embedded: true
            screenName: root.screenName
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle {
            visible: shelfTray.hasItems
            width: 1
            height: 18
            radius: 0.5
            color: Theme.alpha(Theme.border, 0.5)
            anchors.verticalCenter: parent.verticalCenter
        }

        IconButton {
            icon: NotificationService.dnd ? "󰂛" : "󰂚"
            iconSize: 17
            buttonSize: Config.bar.height - 8
            cornerRadius: 11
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
            iconSize: 17
            buttonSize: Config.bar.height - 8
            cornerRadius: 11
            flat: true
            active: UiState.wallpaperOpen
                && UiState.overlayScreen === root.screenName
            anchors.verticalCenter: parent.verticalCenter
            onClicked: UiState.toggleWallpaper(root.screenName)
        }

        IconButton {
            icon: "󰒓"
            iconSize: 18
            buttonSize: Config.bar.height - 8
            cornerRadius: 11
            flat: true
            active: UiState.settingsOpen
                && UiState.overlayScreen === root.screenName
            anchors.verticalCenter: parent.verticalCenter
            onClicked: UiState.toggleSettings(root.screenName)
        }
    }
}
