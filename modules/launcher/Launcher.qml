import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// SUPER launcher: a compact cover-flow deck that opens at the pointer.
// Search stays in the centre and five app cards form a small carousel beneath
// it. There is no per-frame timer, physics loop or canvas repaint: only the
// five visible cards exist, so the overlay is cheap on both CPU and GPU.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.launcherOpen
        && UiState.overlayScreen === win.screenName
    readonly property real s: Theme.scale

    // Design-space metrics (scaled by uiScale).
    readonly property real fieldWidth: 382 * win.s
    readonly property real fieldHeight: 54 * win.s
    readonly property real contentW: 512 * win.s
    readonly property real topReach: 27 * win.s
    readonly property real bottomReach: 242 * win.s
    readonly property real contentH: win.topReach + win.bottomReach

    // Keep the whole deck on screen while opening under the pointer.
    readonly property real originX: Math.max(12,
        Math.min(win.width - win.contentW - 12,
            UiState.launcherX - win.contentW / 2))
    readonly property real originY: Math.max(12,
        Math.min(win.height - win.contentH - 12,
            UiState.launcherY - win.topReach))
    readonly property real cx: win.originX + win.contentW / 2
    readonly property real cy: win.originY + win.topReach
    readonly property real carouselCenterY: win.cy + win.fieldHeight / 2
        + 20 * win.s + 59 * win.s
    readonly property real captionY: win.carouselCenterY + 59 * win.s + 22 * win.s

    property string query: ""
    property int selectedIndex: 0
    property real reveal: 0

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
        win.query = "";
        input.text = "";
        win.selectedIndex = 0;
        Qt.callLater(input.forceActiveFocus);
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
    }

    function jumpSelection(index) {
        const count = win.results.length;
        if (count === 0)
            return;
        win.selectedIndex = Math.max(0, Math.min(count - 1, index));
    }

    onOpenChanged: {
        if (win.open) {
            win.openFresh();
            win.reveal = 1;
        } else {
            win.reveal = 0;
        }
    }

    onResultsChanged: {
        const count = win.results.length;
        if (count === 0)
            win.selectedIndex = 0;
        else if (win.selectedIndex >= count)
            win.selectedIndex = count - 1;
    }

    Behavior on reveal {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    visible: win.open
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "deathknell-launcher"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        // Simple dim scrim. Solid fill only, no blurred snapshot or gradient.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.56)
            opacity: win.reveal

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onClicked: win.close()
                onWheel: wheel => {
                    win.moveSelection(wheel.angleDelta.y > 0 ? -1 : 1);
                    wheel.accepted = true;
                }
            }
        }

        Item {
            anchors.fill: parent
            opacity: win.reveal

            AppCarousel {
                anchors.fill: parent
                results: win.results
                selectedIndex: win.selectedIndex
                centerX: win.cx
                centerY: win.carouselCenterY
                uiScale: win.s

                onAppClicked: app => LauncherService.launch(app)
                onStepped: delta => win.moveSelection(delta)
            }

            // Centred search capsule.
            Item {
                id: inputWrap
                width: win.fieldWidth
                height: win.fieldHeight
                x: win.cx - width / 2
                y: win.cy - height / 2
                z: 30

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width + 26 * win.s
                    height: parent.height + 26 * win.s
                    radius: height / 2
                    color: Theme.alpha(Theme.accent, win.hasQuery ? 0.14 : 0.06)
                    Behavior on color { ColorAnimation { duration: 140 } }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.alpha(Theme.surface, 0.97)
                    border.width: 1.5
                    border.color: win.hasQuery
                        ? Theme.alpha(Theme.accent, 0.9)
                        : Theme.alpha(Theme.border, 0.85)
                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1.5
                        radius: Math.max(0, parent.radius - 1.5)
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.045)
                    }
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 18 * win.s
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉"
                    color: win.hasQuery ? Theme.accent : Theme.muted
                    font.family: Theme.iconFont
                    font.pixelSize: Math.round(18 * win.s)
                    Behavior on color { ColorAnimation { duration: 140 } }
                }

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 48 * win.s
                    anchors.rightMargin: 48 * win.s
                    horizontalAlignment: TextInput.AlignHCenter
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.text
                    selectionColor: Theme.alpha(Theme.accent, 0.45)
                    selectedTextColor: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(17 * win.s)
                    font.weight: Font.Medium
                    clip: false
                    focus: true
                    selectByMouse: true
                    cursorVisible: win.query.length > 0
                    text: win.query

                    onTextChanged: {
                        if (win.query !== text) {
                            win.query = text;
                            win.selectedIndex = 0;
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            win.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            win.launchSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                            win.moveSelection(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                            win.moveSelection(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_PageUp) {
                            win.moveSelection(-5);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_PageDown) {
                            win.moveSelection(5);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Home) {
                            win.jumpSelection(0);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_End) {
                            win.jumpSelection(win.results.length - 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Tab) {
                            win.moveSelection((event.modifiers & Qt.ShiftModifier) ? -1 : 1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Backtab) {
                            win.moveSelection(-1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    visible: input.text.length === 0
                    anchors.centerIn: parent
                    text: "Search apps…"
                    color: Theme.alpha(Theme.muted, 0.85)
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(16 * win.s)
                    font.weight: Font.Normal
                }

                Rectangle {
                    visible: win.hasQuery && win.results.length > 0
                    anchors.right: parent.right
                    anchors.rightMargin: 14 * win.s
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26 * win.s
                    height: 22 * win.s
                    radius: 8 * win.s
                    color: Theme.alpha(Theme.accent, 0.18)
                    border.width: 1
                    border.color: Theme.alpha(Theme.accent, 0.45)

                    Text {
                        anchors.centerIn: parent
                        text: "↵"
                        color: Theme.accent
                        font.family: Theme.monoFont
                        font.pixelSize: Math.round(12 * win.s)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    onPressed: input.forceActiveFocus()
                    onWheel: wheel => {
                        win.moveSelection(wheel.angleDelta.y > 0 ? -1 : 1);
                        wheel.accepted = true;
                    }
                    z: -1
                }
            }

            // Caption: selected app name plus a compact keyboard hint/status.
            Item {
                id: caption
                visible: win.results.length > 0
                width: 420 * win.s
                height: captionCol.implicitHeight + 14 * win.s
                x: win.cx - width / 2
                y: win.captionY
                z: 25

                Rectangle {
                    anchors.fill: parent
                    radius: 14 * win.s
                    color: Theme.alpha(Theme.surface, 0.9)
                    border.width: 1
                    border.color: Theme.alpha(Theme.border, 0.5)
                }

                Column {
                    id: captionCol
                    anchors.centerIn: parent
                    width: parent.width - 28 * win.s
                    spacing: 3 * win.s

                    Text {
                        width: parent.width
                        visible: text.length > 0
                        text: {
                            if (win.selectedApp)
                                return win.selectedApp.name;
                            if (win.hasQuery)
                                return "No apps match “" + win.query.trim() + "”";
                            return "";
                        }
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(14 * win.s)
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        text: {
                            if (win.results.length === 0)
                                return "Try another name or keyword";
                            if (win.hasQuery)
                                return (win.selectedIndex + 1) + " / " + win.results.length
                                    + "  ·  ← → browse  ·  ↵ launch  ·  esc close";
                            return "Type to search  ·  ← → browse  ·  ↵ launch  ·  esc close";
                        }
                        color: Theme.alpha(Theme.muted, 0.96)
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.max(9, Math.round(11 * win.s))
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
