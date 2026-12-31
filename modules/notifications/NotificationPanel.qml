import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs.services
import qs.components

// Notification centre: a panel under the bar with the tracked history, a
// do-not-disturb switch and per-notification actions.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.notificationsOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale
    readonly property real barInset: (Config.bar.height + Config.bar.margin * 2 + 10) * win.uiScale
    readonly property int panelWidth: Math.min(410, (win.width - 40) / win.uiScale)
    readonly property int panelHeight: Math.min(620, (win.height - win.barInset - 22) / win.uiScale)

    property real progress: 0
    property bool closing: false
    readonly property bool shown: win.open || win.closing || win.progress > 0
    readonly property real p: Math.max(0, Math.min(1, win.progress))

    onOpenChanged: {
        if (win.open) {
            win.closing = false;
            NotificationService.markRead();
            progressAnim.stop();
            progressAnim.duration = Theme.ios ? 360 : 300;
            progressAnim.easing.type = Easing.OutCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 1;
            progressAnim.start();
        } else if (win.visible || win.closing) {
            win.closing = true;
            progressAnim.stop();
            progressAnim.duration = 210;
            progressAnim.easing.type = Easing.InCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 0;
            progressAnim.start();
        }
    }

    NumberAnimation {
        id: progressAnim
        target: win
        property: "progress"
        onFinished: {
            if (!win.open) {
                win.closing = false;
                win.progress = 0;
            }
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: win.shown
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-notifications"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: UiState.closeNotifications()

        Connections {
            target: NotificationService
            function onCountChanged() {
                if (win.open)
                    NotificationService.markRead();
            }
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#000000", 0.34)
            opacity: win.p

            MouseArea {
                anchors.fill: parent
                onClicked: UiState.closeNotifications()
            }
        }

        Rectangle {
            id: panel
            width: win.panelWidth
            height: win.panelHeight
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: win.barInset
            anchors.rightMargin: 12 * win.uiScale
            transformOrigin: Item.TopRight
            scale: win.uiScale * (0.92 + 0.08 * win.p)
            opacity: Math.min(1, win.p * 1.2)
            transform: Translate {
                y: -(1 - win.p) * 18 * win.uiScale
            }
            radius: Theme.ios ? 28 : 20
            color: Theme.ios ? Theme.alpha(Theme.canvas, 0.97) : Theme.surface
            border.width: 1
            border.color: Theme.ios
                ? Theme.alpha(Theme.outline, 0.25)
                : Theme.alpha(Theme.border, 0.9)

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                anchors.margins: 16

                Row {
                    id: header
                    width: parent.width
                    spacing: 10

                    Rectangle {
                        width: 36
                        height: 36
                        radius: 18
                        color: Theme.ios
                            ? Theme.iosFill
                            : Theme.alpha(Theme.surfaceHigh, 0.9)

                        Text {
                            anchors.centerIn: parent
                            text: NotificationService.dnd ? "󰂛" : "󰂚"
                            color: Theme.ios
                                ? Theme.text
                                : (NotificationService.dnd ? Theme.muted : Theme.accent)
                            font.family: Theme.iconFont
                            font.pixelSize: Theme.ios ? 18 : 17
                        }
                    }

                    Column {
                        width: header.width - 36 - closeBtn.width - 20
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: "Notifications"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 22 : 18
                            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: NotificationService.count === 0
                                ? "Nothing waiting"
                                : (NotificationService.count
                                    + (NotificationService.count === 1 ? " notification" : " notifications"))
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 12 : 10
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        id: closeBtn
                        icon: "󰅖"
                        iconSize: 15
                        buttonSize: 30
                        bordered: true
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: UiState.closeNotifications()
                    }
                }

                Item {
                    id: tools
                    anchors.top: header.bottom
                    anchors.topMargin: 12
                    width: parent.width
                    height: 30

                    Row {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9

                        ToggleSwitch {
                            anchors.verticalCenter: parent.verticalCenter
                            checked: NotificationService.dnd
                            onToggled: checked => NotificationService.setDnd(checked)
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Do not disturb"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 13 : 11
                        }
                    }

                    CapsuleButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: "Clear all"
                        icon: "󰎟"
                        buttonHeight: 28
                        enabled: NotificationService.count > 0
                        onClicked: NotificationService.clear()
                    }
                }

                Flickable {
                    id: body
                    anchors.top: tools.bottom
                    anchors.topMargin: 12
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    contentWidth: width
                    contentHeight: listColumn.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: listColumn
                        width: body.width - 6
                        spacing: 8

                        Repeater {
                            model: NotificationService.items

                            delegate: Rectangle {
                                id: card
                                required property var modelData

                                readonly property bool critical:
                                    card.modelData.urgency === NotificationUrgency.Critical
                                readonly property bool hasIcon:
                                    Util.iconSource(card.modelData.appIcon).length > 0

                                width: listColumn.width
                                height: Math.max(58, cardRow.implicitHeight + 22)
                                radius: Theme.ios ? 14 : 12
                                color: Theme.ios
                                    ? Theme.grouped
                                    : Theme.alpha(Theme.surfaceHigh, 0.72)
                                border.width: card.critical || !Theme.ios ? 1 : 0
                                border.color: card.critical
                                    ? Theme.alpha(Theme.danger, 0.7)
                                    : Theme.alpha(Theme.border, 0.6)

                                Rectangle {
                                    visible: card.critical
                                    width: 3
                                    height: parent.height - 18
                                    radius: 1.5
                                    color: Theme.danger
                                    anchors.left: parent.left
                                    anchors.leftMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: win.invokeDefault(card.modelData)
                                }

                                Row {
                                    id: cardRow
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 11
                                    spacing: 10

                                    Rectangle {
                                        id: iconBox
                                        width: 30
                                        height: 30
                                        radius: Theme.ios ? 8 : 9
                                        color: Theme.ios
                                            ? Theme.iosFill
                                            : Theme.alpha(Theme.surfaceHighest, 0.9)
                                        clip: true

                                        Image {
                                            id: appIcon
                                            anchors.centerIn: parent
                                            width: 20
                                            height: 20
                                            source: Util.iconSource(card.modelData.appIcon)
                                            sourceSize.width: 40
                                            sourceSize.height: 40
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            visible: appIcon.status !== Image.Ready
                                            text: card.critical ? "󰅾" : "󰂚"
                                            color: card.critical ? Theme.danger : Theme.muted
                                            font.family: Theme.iconFont
                                            font.pixelSize: 14
                                        }
                                    }

                                    Column {
                                        id: textCol
                                        width: cardRow.width - iconBox.width - cardClose.width - cardRow.spacing * 2
                                        spacing: 3

                                        Text {
                                            width: parent.width
                                            text: card.modelData.summary
                                            color: Theme.text
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            visible: text.length > 0
                                            text: card.modelData.body
                                            color: Theme.muted
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 11
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 4
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            width: parent.width
                                            text: card.modelData.appName + " · "
                                                + Qt.formatDateTime(card.modelData.time, "h:mm AP")
                                            color: Theme.alpha(Theme.muted, 0.75)
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 9
                                            elide: Text.ElideRight
                                        }

                                        Row {
                                            visible: card.modelData.actions
                                                && card.modelData.actions.length > 0
                                            spacing: 6

                                            Repeater {
                                                model: card.modelData.actions

                                                delegate: CapsuleButton {
                                                    required property var modelData
                                                    label: modelData.text
                                                    buttonHeight: 24
                                                    horizontalPadding: 9
                                                    onClicked: win.invokeAction(card, modelData)
                                                }
                                            }
                                        }
                                    }

                                    IconButton {
                                        id: cardClose
                                        icon: "󰅖"
                                        iconSize: 12
                                        buttonSize: 24
                                        anchors.top: parent.top
                                        onClicked: NotificationService.dismiss(card.modelData.key)
                                    }
                                }
                            }
                        }
                    }
                }

                Column {
                    visible: NotificationService.count === 0
                    anchors.centerIn: body
                    spacing: 9

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: NotificationService.dnd ? "󰂛" : "󰂚"
                        color: Theme.alpha(Theme.muted, 0.45)
                        font.family: Theme.iconFont
                        font.pixelSize: 38
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: NotificationService.dnd ? "Do not disturb is on" : "You're all caught up"
                        color: Theme.alpha(Theme.muted, 0.8)
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    function invokeAction(card, action) {
        try {
            action.action.invoke();
        } catch (e) {
            // The notification may have expired.
        }
        NotificationService.dismiss(card.modelData.key);
    }

    function invokeDefault(entry) {
        if (!entry || !entry.actions)
            return;
        for (let i = 0; i < entry.actions.length; i++) {
            if (entry.actions[i].identifier === "default") {
                try {
                    entry.actions[i].action.invoke();
                } catch (e) {
                    // The notification may have expired.
                }
                NotificationService.dismiss(entry.key);
                return;
            }
        }
    }
}
