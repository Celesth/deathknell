import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// Themed replacement for QsMenuAnchor, which needs Quickshell's QApplication
// mode and platform menu support. A tray item's DBusMenu is read with
// QsMenuOpener and drawn as a capsule under the icon; submenus push onto
// `stack` and are popped with the Back row (or Escape).
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.trayMenuOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale

    property real progress: 0
    property bool closing: false
    readonly property bool panelShown: win.open || win.closing || win.progress > 0
    readonly property real p: Math.max(0, Math.min(1, win.progress))

    // Entries of a submenu currently open; empty = the app's top-level menu.
    property var stack: []

    readonly property var entries: opener.children ? opener.children.values : []
    readonly property bool hasChecks: {
        const list = win.entries;
        for (let i = 0; i < list.length; i++)
            if (list[i] && (list[i].checkState === Qt.Checked
                    || list[i].checkState === Qt.PartiallyChecked))
                return true;
        return false;
    }
    readonly property real menuWidth: 240
    readonly property real iconSlot: win.hasChecks ? 22 : 0

    onOpenChanged: {
        if (win.open) {
            win.closing = false;
            win.stack = [];
            progressAnim.stop();
            progressAnim.duration = 190;
            progressAnim.easing.type = Easing.OutCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 1;
            progressAnim.start();
            Qt.callLater(scope.forceActiveFocus);
        } else if (win.visible || win.closing) {
            win.closing = true;
            progressAnim.stop();
            progressAnim.duration = 140;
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

    Connections {
        target: UiState

        function onTrayMenuHandleChanged() {
            win.stack = [];
        }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: win.panelShown
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-tray-menu"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    QsMenuOpener {
        id: opener
        menu: win.stack.length > 0
            ? win.stack[win.stack.length - 1]
            : UiState.trayMenuHandle
    }

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: UiState.closeTrayMenu()

        // Click anywhere else to dismiss.
        MouseArea {
            anchors.fill: parent
            onClicked: UiState.closeTrayMenu()
        }

        Rectangle {
            id: card
            x: Math.max(8, Math.min(win.width - width * win.uiScale - 8,
                UiState.trayMenuX - width * win.uiScale / 2))
            y: Math.min(win.height - height * win.uiScale - 8, UiState.trayMenuY)
            width: win.menuWidth
            height: column.implicitHeight + 14
            scale: win.uiScale * (0.94 + 0.06 * win.p)
            opacity: Math.min(1, win.p * 1.2)
            transform: Translate {
                y: -(1 - win.p) * 6 * win.uiScale
            }
            transformOrigin: Item.TopLeft
            radius: Theme.ios ? 18 : 12
            color: Theme.ios ? Theme.alpha(Theme.canvas, 0.97) : Theme.surface
            border.width: 1
            border.color: Theme.ios
                ? Theme.alpha(Theme.outline, 0.25)
                : Theme.alpha(Theme.border, 0.9)
            clip: true

            MouseArea { anchors.fill: parent }

            Column {
                id: column
                anchors.top: parent.top
                anchors.topMargin: 7
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 7
                anchors.rightMargin: 7
                spacing: 1

                Item {
                    visible: UiState.trayMenuTitle.length > 0
                    width: column.width
                    height: 26

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7

                        Image {
                            width: 15
                            height: 15
                            source: Util.iconSource(UiState.trayMenuIcon)
                            sourceSize.width: 30
                            sourceSize.height: 30
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            visible: status === Image.Ready
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            width: parent.width - 22
                            text: UiState.trayMenuTitle
                            color: Theme.alpha(Theme.muted, 0.9)
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Rectangle {
                    visible: win.stack.length > 0
                    width: column.width
                    height: 26
                    radius: 7
                    color: backArea.containsMouse
                        ? Theme.alpha(Theme.surfaceHigh, 0.95)
                        : "transparent"

                    Text {
                        text: "󰁍  Back"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        anchors.left: parent.left
                        anchors.leftMargin: 7
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    MouseArea {
                        id: backArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.stack = win.stack.slice(0, win.stack.length - 1)
                    }
                }

                Repeater {
                    model: opener.children

                    delegate: Rectangle {
                        id: entryRow

                        required property var modelData

                        readonly property bool separator:
                            entryRow.modelData ? entryRow.modelData.isSeparator : false
                        readonly property bool entryEnabled:
                            entryRow.modelData ? entryRow.modelData.enabled : false
                        readonly property bool checked: entryRow.modelData
                            && (entryRow.modelData.checkState === Qt.Checked
                                || entryRow.modelData.checkState === Qt.PartiallyChecked)

                        width: column.width
                        height: entryRow.separator ? 9 : 28
                        radius: 7
                        color: !entryRow.separator && area.containsMouse && entryRow.entryEnabled
                            ? Theme.alpha(Theme.surfaceHigh, 0.95)
                            : "transparent"

                        Rectangle {
                            visible: entryRow.separator
                            width: parent.width
                            height: 1
                            color: Theme.alpha(Theme.border, 0.7)
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Row {
                            visible: !entryRow.separator
                            anchors.fill: parent
                            anchors.leftMargin: 7
                            anchors.rightMargin: 6
                            spacing: 7

                            Item {
                                width: win.iconSlot
                                height: parent.height
                                visible: win.iconSlot > 0

                                Text {
                                    anchors.centerIn: parent
                                    visible: entryRow.checked
                                    text: entryRow.modelData
                                        && entryRow.modelData.checkState === Qt.PartiallyChecked
                                        ? "󰡖" : "󰄬"
                                    color: Theme.accent
                                    font.family: Theme.iconFont
                                    font.pixelSize: 13
                                }
                            }

                            Text {
                                width: parent.width - win.iconSlot - arrow.width - parent.spacing * 2
                                text: entryRow.modelData ? entryRow.modelData.text : ""
                                color: entryRow.entryEnabled
                                    ? Theme.text
                                    : Theme.alpha(Theme.muted, 0.45)
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                anchors.verticalCenter: parent.verticalCenter
                            }

                            Text {
                                id: arrow
                                visible: entryRow.modelData && entryRow.modelData.hasChildren
                                text: "󰅂"
                                color: Theme.muted
                                font.family: Theme.iconFont
                                font.pixelSize: 13
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !entryRow.separator && entryRow.entryEnabled
                            onClicked: {
                                const entry = entryRow.modelData;
                                if (!entry)
                                    return;
                                if (entry.hasChildren) {
                                    win.stack = win.stack.concat([entry]);
                                    return;
                                }
                                entry.triggered();
                                UiState.closeTrayMenu();
                            }
                        }
                    }
                }

                Text {
                    visible: win.entries.length === 0 && win.open
                    width: column.width
                    height: 30
                    text: "Loading…"
                    color: Theme.alpha(Theme.muted, 0.8)
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    verticalAlignment: Text.AlignVCenter
                    leftPadding: 7
                }
            }
        }
    }
}
