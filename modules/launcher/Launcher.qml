import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// SUPER launcher: a HyperOS-style app drawer. A frosted glass sheet slides
// and scales into the centre of the monitor with a smooth ease-out, its app
// grid cascades in with a short stagger, and closing reverses with ease-in.
// Only the visible grid cells are instantiated by GridView.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.launcherOpen
        && UiState.overlayScreen === win.screenName
    readonly property bool shown: win.open || win.closing || win.progress > 0
    readonly property real s: Theme.scale

    readonly property real barInset: (Config.bar.height + Config.bar.margin * 2 + 10) * win.s
    readonly property int panelWidth: Math.min(880, (win.width - 64) / win.s)
    readonly property int panelHeight: Math.min(700,
        (win.height - win.barInset - 24 * win.s) / win.s)
    readonly property int gridColumns: Math.max(4, Math.min(6,
        Math.floor((win.panelWidth - 48) / 128)))
    readonly property real topMargin: win.barInset + Math.max(0,
        (win.height - win.barInset - 24 * win.s - win.panelHeight * win.s) / 2)

    property real progress: 0
    property bool closing: false
    readonly property real p: Math.max(0, Math.min(1, win.progress))

    property string query: ""
    property int selectedIndex: 0

    readonly property var results: LauncherService.search(win.query)
    readonly property bool hasQuery: win.query.trim().length > 0
    readonly property var selectedEntry: {
        const n = win.results.length;
        if (n === 0)
            return null;
        const i = Math.max(0, Math.min(n - 1, win.selectedIndex));
        return win.results[i];
    }
    readonly property var selectedApp: win.selectedEntry ? win.selectedEntry.app : null

    function openFresh() {
        if (LauncherService.apps.length === 0)
            LauncherService.refreshApps();
        win.query = "";
        input.text = "";
        win.selectedIndex = 0;
        grid.scrollToTop();
        Qt.callLater(() => {
            input.forceActiveFocus();
            grid.scrollToTop();
        });
    }

    function close() {
        UiState.closeLauncher();
    }

    function launchSelected() {
        if (win.selectedApp)
            LauncherService.launch(win.selectedApp);
    }

    function moveSelection(delta) {
        const count = win.results.length;
        if (count === 0)
            return;
        win.selectedIndex = ((win.selectedIndex + delta) % count + count) % count;
        grid.ensureSelectedVisible();
    }

    function moveByGrid(delta) {
        const count = win.results.length;
        if (count === 0)
            return;
        win.selectedIndex = Math.max(0, Math.min(count - 1,
            win.selectedIndex + delta));
        grid.ensureSelectedVisible();
    }

    function jumpSelection(index) {
        const count = win.results.length;
        if (count === 0)
            return;
        win.selectedIndex = Math.max(0, Math.min(count - 1, index));
        grid.ensureSelectedVisible();
    }

    function clearQuery() {
        win.query = "";
        input.text = "";
        win.selectedIndex = 0;
        input.forceActiveFocus();
        Qt.callLater(() => {
            grid.scrollToTop();
            grid.ensureSelectedVisible();
        });
    }

    onOpenChanged: {
        if (win.open) {
            win.closing = false;
            win.openFresh();
            progressAnim.stop();
            progressAnim.duration = Theme.ios ? 440 : 400;
            progressAnim.easing.type = Easing.OutCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 1;
            progressAnim.start();
            Qt.callLater(input.forceActiveFocus);
        } else if (win.visible || win.closing) {
            win.closing = true;
            progressAnim.stop();
            progressAnim.duration = 250;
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

    onResultsChanged: {
        const count = win.results.length;
        if (count === 0)
            win.selectedIndex = 0;
        else if (win.selectedIndex >= count)
            win.selectedIndex = count - 1;
    }

    onVisibleChanged: {
        if (win.visible && win.open)
            Qt.callLater(input.forceActiveFocus);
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
    WlrLayershell.namespace: "deathknell-launcher"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: win.close()

        // Dim scrim fades with the drawer.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, Theme.ios ? 0.42 : 0.46)
            opacity: win.p

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onClicked: win.close()
            }
        }

        Rectangle {
            id: panel

            width: win.panelWidth
            height: win.panelHeight
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: win.topMargin
            transformOrigin: Item.Center
            scale: win.s * (0.94 + 0.06 * win.p)
            opacity: Math.min(1, win.p * 1.18)

            transform: Translate {
                y: (1 - win.p) * 30 * win.s
            }

            radius: Theme.ios ? 36 : 34
            color: Theme.ios
                ? Theme.iosGlassStrong
                : Theme.alpha(Theme.canvas, 0.80)
            border.width: 1
            border.color: Theme.ios
                ? Theme.iosGlassBorder
                : Theme.alpha(Theme.border, 0.55)

            // Frosted glass sheen / highlight.
            Rectangle {
                visible: !Theme.ios
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.44 : 0.11)
                    }
                    GradientStop { position: 0.38; color: "transparent" }
                    GradientStop {
                        position: 1.0
                        color: Qt.rgba(0, 0, 0, Theme.lightTheme ? 0.04 : 0.18)
                    }
                }
            }

            GlassOverlay { visible: Theme.ios }

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                anchors.margins: 24
                anchors.leftMargin: 26
                anchors.rightMargin: 26

                // ── Header ─────────────────────────────────────────────
                Row {
                    id: header
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 30
                    spacing: 10

                    Rectangle {
                        width: 30
                        height: 30
                        radius: Theme.ios ? 10 : 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.ios
                            ? Theme.iosFill
                            : Theme.alpha(Theme.accent, 0.16)

                        Text {
                            anchors.centerIn: parent
                            text: "󰀻"
                            color: Theme.ios ? Theme.text : Theme.accent
                            font.family: Theme.iconFont
                            font.pixelSize: 16
                        }
                    }

                    Column {
                        id: headerTitle
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            text: "Apps"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 20 : 18
                            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                        }

                        Text {
                            text: win.hasQuery
                                ? (win.results.length
                                    + (win.results.length === 1 ? " match" : " matches"))
                                : (LauncherService.apps.length
                                    + (LauncherService.apps.length === 1 ? " app" : " apps"))
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }

                    Item {
                        width: Math.max(0, header.width - 30 - headerTitle.width
                            - closeBtn.width - 30)
                        height: 1
                    }

                    IconButton {
                        id: closeBtn
                        icon: "󰅖"
                        iconSize: 15
                        buttonSize: 30
                        bordered: true
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: win.close()
                    }
                }

                // ── Search capsule ─────────────────────────────────────
                Rectangle {
                    id: searchBox
                    anchors.top: header.bottom
                    anchors.topMargin: 12
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 46
                    radius: height / 2
                    color: Theme.ios
                        ? Theme.iosFill
                        : Theme.alpha(Theme.surfaceHigh, 0.68)
                    border.width: Theme.ios
                        ? (input.activeFocus ? 1 : 0)
                        : (input.activeFocus || win.hasQuery ? 1.5 : 1)
                    border.color: win.hasQuery || input.activeFocus
                        ? Theme.alpha(Theme.accent, Theme.ios ? 0.55 : 0.85)
                        : Theme.alpha(Theme.border, 0.55)

                    Behavior on border.color { ColorAnimation { duration: 140 } }
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Rectangle {
                        visible: !Theme.ios
                        anchors.fill: parent
                        anchors.margins: 1.5
                        radius: Math.max(0, parent.radius - 1.5)
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.045)
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 8
                        spacing: 10

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰍉"
                            color: win.hasQuery || input.activeFocus
                                ? (Theme.ios ? Theme.text : Theme.accent)
                                : Theme.muted
                            font.family: Theme.iconFont
                            font.pixelSize: 18
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        Item {
                            width: parent.width - 18 - 10 - 10 - clearBtn.width - 20
                            height: parent.height

                            TextInput {
                                id: input
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                selectionColor: Theme.alpha(Theme.accent, 0.45)
                                selectedTextColor: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.Medium
                                clip: true
                                selectByMouse: true
                                focus: true
                                text: win.query

                                onTextChanged: {
                                    if (win.query !== text) {
                                        win.query = text;
                                        win.selectedIndex = 0;
                                        Qt.callLater(() => {
                                            grid.scrollToTop();
                                            grid.ensureSelectedVisible();
                                        });
                                    }
                                }

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Escape) {
                                        win.close();
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Return
                                            || event.key === Qt.Key_Enter) {
                                        win.launchSelected();
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Left) {
                                        win.moveSelection(-1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Right) {
                                        win.moveSelection(1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Up) {
                                        win.moveByGrid(-win.gridColumns);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Down) {
                                        win.moveByGrid(win.gridColumns);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_PageUp) {
                                        win.moveByGrid(-win.gridColumns * 2);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_PageDown) {
                                        win.moveByGrid(win.gridColumns * 2);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Home) {
                                        win.jumpSelection(0);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_End) {
                                        win.jumpSelection(win.results.length - 1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Tab
                                            || event.key === Qt.Key_Backtab) {
                                        win.moveSelection(
                                            event.key === Qt.Key_Backtab
                                                || (event.modifiers & Qt.ShiftModifier)
                                                ? -1 : 1);
                                        event.accepted = true;
                                    } else if (event.key === Qt.Key_Delete
                                            && (event.modifiers & Qt.ControlModifier)) {
                                        input.selectAll();
                                        event.accepted = true;
                                    }
                                }
                            }

                            Text {
                                visible: input.text.length === 0
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search apps"
                                color: Theme.alpha(Theme.muted, 0.85)
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.Normal
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton
                                z: -1
                                onPressed: input.forceActiveFocus()
                            }
                        }

                        IconButton {
                            id: clearBtn
                            visible: win.query.length > 0
                            icon: "󰅖"
                            iconSize: 12
                            buttonSize: 28
                            bordered: true
                            anchors.verticalCenter: parent.verticalCenter
                            onClicked: win.clearQuery()
                        }
                    }
                }

                // ── App grid ───────────────────────────────────────────
                AppDrawer {
                    id: grid
                    anchors.top: searchBox.bottom
                    anchors.topMargin: 10
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footer.top
                    anchors.bottomMargin: 8
                    results: win.results
                    selectedIndex: win.selectedIndex
                    columns: win.gridColumns
                    uiScale: 1
                    revealProgress: win.p

                    onAppClicked: app => LauncherService.launch(app)
                }

                // ── Footer hint / selection ────────────────────────────
                Item {
                    id: footer
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 18

                    Text {
                        anchors.left: parent.left
                        anchors.right: hint.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            if (win.selectedApp)
                                return win.selectedApp.name;
                            if (win.hasQuery)
                                return "No apps match “" + win.query.trim() + "”";
                            return "Scroll to browse all apps";
                        }
                        color: Theme.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Text {
                        id: hint
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Type to search · arrows move · ↵ open · esc close"
                        color: Theme.alpha(Theme.muted, 0.9)
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }
    }
}
