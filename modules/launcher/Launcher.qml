import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// SUPER launcher: a pool of app molecules floating in liquid space with the
// search capsule in the middle, opened centred at the pointer's position.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.launcherOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale

    // Design-space metrics for the central capsule (scaled by uiScale).
    readonly property real pillW: 344
    readonly property real pillH: 54
    readonly property real fieldWidth: win.pillW * win.uiScale
    readonly property real fieldHeight: win.pillH * win.uiScale

    // The launcher lives at the pointer, nudged only enough to keep the
    // search capsule fully on screen; the icon cloud can spill toward edges.
    readonly property real cx: Math.max(win.fieldWidth / 2 + 14,
        Math.min(win.width - win.fieldWidth / 2 - 14, UiState.launcherX))
    readonly property real cy: Math.max(win.fieldHeight / 2 + 24,
        Math.min(win.height - win.fieldHeight / 2 - 24, UiState.launcherY))

    property string query: ""
    property int selectedIndex: 0
    property int hoveredAppIndex: -1
    property real reveal: 0

    readonly property var results: LauncherService.search(win.query)
    readonly property bool hasQuery: win.query.trim().length > 0
    readonly property var selectedMatch: win.hasQuery && win.results.length > 0
        ? win.results[Math.max(0, Math.min(win.results.length - 1, win.selectedIndex))]
        : null
    readonly property int selectedAppIndex: win.selectedMatch
        ? win.selectedMatch.appIndex : win.hoveredAppIndex

    readonly property var captionApp: {
        if (win.hoveredAppIndex >= 0
                && win.hoveredAppIndex < LauncherService.apps.length)
            return LauncherService.apps[win.hoveredAppIndex];
        if (win.selectedMatch)
            return win.selectedMatch.app;
        return null;
    }

    function openFresh() {
        win.query = "";
        win.selectedIndex = 0;
        win.hoveredAppIndex = -1;
        Qt.callLater(input.forceActiveFocus);
    }

    function close() {
        UiState.closeLauncher();
    }

    function launchSelected() {
        const app = win.captionApp;
        if (app)
            LauncherService.launch(app);
    }

    function moveSelection(delta) {
        if (!win.hasQuery || win.results.length === 0)
            return;
        const count = win.results.length;
        win.selectedIndex = ((win.selectedIndex + delta) % count + count) % count;
        win.hoveredAppIndex = -1;
    }

    onOpenChanged: {
        if (win.open) {
            win.openFresh();
            win.reveal = 1;
            Qt.callLater(pool.requestPaint);
        } else {
            win.reveal = 0;
        }
    }

    Behavior on reveal {
        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
    }

    onUiScaleChanged: pool.requestPaint()
    onCxChanged: pool.requestPaint()
    onCyChanged: pool.requestPaint()
    onWidthChanged: pool.requestPaint()
    onHeightChanged: pool.requestPaint()

    Connections {
        target: Theme
        function onPaletteChanged() {
            pool.requestPaint();
        }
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

        // Click outside the cloud/capsule to dismiss.
        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.44)

            MouseArea {
                anchors.fill: parent
                onClicked: win.close()
            }
        }

        // Pool of light around the pointer: a radial surface grad fading
        // out into the dimmed backdrop, like a drop in liquid.
        Canvas {
            id: pool
            anchors.fill: parent
            antialiasing: true
            opacity: win.reveal

            function rgba(c, a) {
                return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255)
                    + "," + Math.round(c.b * 255) + "," + a + ")";
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (!win.open)
                    return;
                const x = win.cx;
                const y = win.cy;
                const radius = Math.min(430 * win.uiScale,
                    Math.min(win.width, win.height) * 0.52);

                const g = ctx.createRadialGradient(x, y, 16, x, y, radius);
                g.addColorStop(0, rgba(Theme.surface, 0.92));
                g.addColorStop(0.5, rgba(Theme.surface, 0.6));
                g.addColorStop(0.82, rgba(Theme.surface, 0.2));
                g.addColorStop(1, rgba(Theme.surface, 0));
                ctx.fillStyle = g;
                ctx.fillRect(0, 0, width, height);

                const glow = ctx.createRadialGradient(x, y, 0, x, y, radius * 0.55);
                glow.addColorStop(0, rgba(Theme.accent, 0.09));
                glow.addColorStop(1, rgba(Theme.accent, 0));
                ctx.fillStyle = glow;
                ctx.fillRect(0, 0, width, height);
            }
        }

        AppCloud {
            anchors.fill: parent
            active: win.open
            apps: LauncherService.apps
            matches: win.results
            hasQuery: win.hasQuery
            selectedAppIndex: win.selectedAppIndex
            hoveredAppIndex: win.hoveredAppIndex
            centerX: win.cx
            centerY: win.cy
            uiScale: win.uiScale
            inputHalfWidth: win.fieldWidth / 2
            inputHalfHeight: win.fieldHeight / 2
            opacity: win.reveal

            onAppClicked: appIndex => {
                if (appIndex >= 0 && appIndex < LauncherService.apps.length)
                    LauncherService.launch(LauncherService.apps[appIndex]);
            }
            onAppHovered: appIndex => {
                win.hoveredAppIndex = appIndex;
            }
        }

        // The search capsule in the middle.
        Item {
            id: inputWrap
            width: win.pillW
            height: win.pillH
            x: win.cx - win.pillW / 2
            y: win.cy - win.pillH / 2
            scale: win.uiScale * (0.92 + 0.08 * win.reveal)
            transformOrigin: Item.Center
            opacity: win.reveal
            z: 20

            // soft accent aura while typing
            Rectangle {
                anchors.centerIn: parent
                width: parent.width + 30
                height: parent.height + 30
                radius: height / 2
                color: Theme.alpha(Theme.accent, win.hasQuery ? 0.16 : 0.08)
                Behavior on color { ColorAnimation { duration: 140 } }
            }

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: Theme.alpha(Theme.surface, 0.97)
                border.width: 1.5
                border.color: win.hasQuery
                    ? Theme.alpha(Theme.accent, 0.9)
                    : Theme.alpha(Theme.border, 0.9)

                Behavior on border.color { ColorAnimation { duration: 140 } }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1.5
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.05)
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                text: "󰍉"
                color: win.hasQuery ? Theme.accent : Theme.muted
                font.family: Theme.iconFont
                font.pixelSize: 18
                Behavior on color { ColorAnimation { duration: 140 } }
            }

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 46
                anchors.rightMargin: 46
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.text
                selectionColor: Theme.alpha(Theme.accent, 0.45)
                selectedTextColor: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 17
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
                        win.hoveredAppIndex = -1;
                    }
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        win.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        win.launchSelected();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        win.moveSelection(-1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Down) {
                        win.moveSelection(1);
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
                visible: !win.hasQuery
                anchors.centerIn: parent
                text: "Search apps…"
                color: Theme.alpha(Theme.muted, 0.85)
                font.family: Theme.fontFamily
                font.pixelSize: 16
                font.weight: Font.Normal
            }

            // Launch glyph when there is something to run.
            Rectangle {
                visible: win.captionApp !== null
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 22
                radius: 8
                color: Theme.alpha(Theme.accent, 0.18)
                border.width: 1
                border.color: Theme.alpha(Theme.accent, 0.45)

                Text {
                    anchors.centerIn: parent
                    text: "↵"
                    color: Theme.accent
                    font.family: Theme.monoFont
                    font.pixelSize: 12
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                onPressed: input.forceActiveFocus()
                // Don't steal clicks from the TextInput's own cursor/selection.
                z: -1
            }
        }

        // Caption below the capsule: selected / hovered app, match status, or
        // the resting hint line.
        Item {
            id: caption
            width: 380
            height: captionCol.implicitHeight
            x: win.cx - width * win.uiScale / 2
            y: win.cy + win.fieldHeight / 2 + 14 * win.uiScale
            scale: win.uiScale
            transformOrigin: Item.Top
            opacity: win.reveal
            z: 20

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: -16
                anchors.rightMargin: -16
                anchors.topMargin: -7
                anchors.bottomMargin: -7
                radius: 12
                color: Theme.alpha(Theme.surface, 0.9)
                border.width: 1
                border.color: Theme.alpha(Theme.border, 0.55)
            }

            Column {
                id: captionCol
                width: parent.width
                spacing: 4

                Text {
                    width: parent.width
                    visible: win.captionApp !== null || win.hasQuery
                    text: {
                        if (win.captionApp)
                            return win.captionApp.name;
                        if (win.hasQuery)
                            return "No apps match “" + win.query.trim() + "”";
                        return "";
                    }
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: {
                        if (win.captionApp) {
                            const app = win.captionApp;
                            let sub = app.comment || app.genericName || "Click to launch";
                            if (win.hasQuery && win.results.length > 1 && win.hoveredAppIndex < 0)
                                sub = (win.selectedIndex + 1) + " / " + win.results.length + "  ·  " + sub;
                            return sub;
                        }
                        if (win.hasQuery)
                            return "Try another name or keyword";
                        return "Type to search  ·  ↑↓ select  ·  ↵ launch  ·  esc close";
                    }
                    color: Theme.alpha(Theme.muted, 0.96)
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }
}
