import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.services
import qs.components

// Transient toast stack under the notification button. Click a toast to open
// the centre; the close button hides only the toast (history stays).
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property real uiScale: Theme.scale
    readonly property real topInset: (Config.bar.height + Config.bar.margin * 2 + 6) * win.uiScale
    readonly property real screenWidth: win.screen ? win.screen.width : 1600
    readonly property int toastWidth: Math.min(360, (win.screenWidth - 28) / win.uiScale)
    readonly property bool visibleToasts: NotificationService.toasts.length > 0
        && !UiState.notificationsOpen && !UiState.settingsOpen && !UiState.wallpaperOpen
        && !UiState.trayMenuOpen && !UiState.launcherOpen && !UiState.quickTilesOpen

    anchors {
        top: true
        right: true
    }
    margins.top: win.topInset
    margins.right: 12 * win.uiScale

    implicitWidth: Math.round(win.toastWidth * win.uiScale)
    implicitHeight: Math.round(toastColumn.implicitHeight * win.uiScale)
    color: "transparent"
    visible: win.visibleToasts
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-toasts"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        anchors.fill: parent

        Column {
            id: toastColumn
            width: win.toastWidth
            spacing: 8
            scale: win.uiScale
            transformOrigin: Item.TopRight
            anchors.right: parent.right

            Repeater {
                model: NotificationService.toasts

                delegate: Rectangle {
                    id: toast
                    required property var modelData

                    readonly property bool critical:
                        toast.modelData.urgency === NotificationUrgency.Critical

                    width: toastColumn.width
                    height: Math.max(54, toastRow.implicitHeight + 20)
                    radius: Theme.ios ? 20 : 12
                    color: Theme.ios ? Theme.iosGlassStrong : Theme.surface
                    border.width: 1
                    border.color: toast.critical
                        ? Theme.alpha(Theme.danger, 0.85)
                        : (Theme.ios
                            ? Theme.iosGlassBorder
                            : Theme.alpha(Theme.border, 0.8))

                    opacity: 0
                    property real slide: 9
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Behavior on slide { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    transform: Translate { y: toast.slide }

                    Component.onCompleted: {
                        toast.opacity = 1;
                        toast.slide = 0;
                    }

                    GlassOverlay {
                        visible: Theme.ios && !toast.critical
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            NotificationService.markRead();
                            UiState.openNotifications(win.screenName);
                        }
                    }

                    Row {
                        id: toastRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 9

                        Rectangle {
                            id: toastIconBox
                            width: 28
                            height: 28
                            radius: Theme.ios ? 8 : 8
                            color: Theme.ios
                                ? Theme.iosFill
                                : Theme.alpha(Theme.surfaceHigh, 0.95)
                            clip: true

                            Image {
                                id: toastIcon
                                anchors.centerIn: parent
                                width: 19
                                height: 19
                                source: Util.iconSource(toast.modelData.appIcon)
                                sourceSize.width: 38
                                sourceSize.height: 38
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                visible: status === Image.Ready
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: toastIcon.status !== Image.Ready
                                text: toast.critical ? "󰅾" : "󰂚"
                                color: toast.critical ? Theme.danger : Theme.muted
                                font.family: Theme.iconFont
                                font.pixelSize: 14
                            }
                        }

                        Column {
                            id: toastText
                            width: toastRow.width - toastIconBox.width - toastClose.width - toastRow.spacing * 2
                            spacing: 2

                            Text {
                                width: parent.width
                                text: toast.modelData.summary.length > 0
                                    ? toast.modelData.summary
                                    : toast.modelData.appName
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                visible: text.length > 0
                                text: toast.modelData.body
                                color: Theme.muted
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: toast.modelData.appName
                                color: Theme.alpha(Theme.muted, 0.7)
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                elide: Text.ElideRight
                            }
                        }

                        IconButton {
                            id: toastClose
                            icon: "󰅖"
                            iconSize: 11
                            buttonSize: 22
                            anchors.top: parent.top
                            onClicked: NotificationService.dismissToast(toast.modelData.key)
                        }
                    }
                }
            }
        }
    }
}
