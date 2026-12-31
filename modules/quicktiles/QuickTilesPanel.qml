import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// HyperOS/iOS-style Quick Tiles sheet. Opened by swiping down from the
// top-right corner of the screen (or `deathknell quicktiles toggle`) and
// anchored under the bar on the right. Recording, screenshots, DND, theme,
// iOS mode, bar visibility, volume and shortcuts all live here.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.quickTilesOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale
    readonly property real barInset: (Config.bar.height + Config.bar.margin * 2 + 10) * win.uiScale
    readonly property int panelWidth: Math.min(432, (win.width - 32) / win.uiScale)
    readonly property int panelHeight: Math.min(500,
        (win.height - win.barInset - 18) / win.uiScale)

    property real progress: 0
    property bool closing: false
    readonly property bool shown: win.open || win.closing || win.progress > 0
    readonly property real p: Math.max(0, Math.min(1, win.progress))
    readonly property bool screenActive: RecordingService.active
        && RecordingService.mode !== "region"
    readonly property bool regionActive: RecordingService.active
        && RecordingService.mode === "region"

    readonly property bool clock12h: Config.bar.clock12h !== false
    property date now: new Date()

    function performAfterClose(kind, mode) {
        pendingTimer.kind = kind;
        pendingTimer.mode = mode || "";
        UiState.closeQuickTiles();
        pendingTimer.restart();
    }

    function takeShot(mode) {
        win.performAfterClose("screenshot", mode);
    }

    function startRecording(mode) {
        win.performAfterClose("recording", mode);
    }

    onOpenChanged: {
        if (win.open) {
            win.closing = false;
            win.now = new Date();
            progressAnim.stop();
            progressAnim.duration = Theme.ios ? 400 : 350;
            progressAnim.easing.type = Easing.OutCubic;
            progressAnim.from = win.progress;
            progressAnim.to = 1;
            progressAnim.start();
            Qt.callLater(scope.forceActiveFocus);
        } else if (win.visible || win.closing) {
            win.closing = true;
            progressAnim.stop();
            progressAnim.duration = 220;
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

    Timer {
        interval: 10000
        repeat: true
        running: win.open
        triggeredOnStart: true
        onTriggered: win.now = new Date()
    }

    Timer {
        id: pendingTimer
        interval: 260
        repeat: false
        property string kind: ""
        property string mode: ""
        onTriggered: {
            if (pendingTimer.kind === "screenshot")
                RecordingService.screenshot(pendingTimer.mode || "full");
            else if (pendingTimer.kind === "recording")
                RecordingService.start(pendingTimer.mode || "screen", "config");
            pendingTimer.kind = "";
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
    WlrLayershell.namespace: "deathknell-quicktiles"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: UiState.closeQuickTiles()

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#000000", 0.30)
            opacity: win.p

            MouseArea {
                anchors.fill: parent
                onClicked: UiState.closeQuickTiles()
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
            scale: win.uiScale * (0.90 + 0.10 * win.p)
            opacity: Math.min(1, win.p * 1.2)

            radius: Theme.ios ? 34 : 32
            color: Theme.ios
                ? Theme.iosGlassStrong
                : Theme.alpha(Theme.canvas, 0.82)
            border.width: 1
            border.color: Theme.ios
                ? Theme.iosGlassBorder
                : Theme.alpha(Theme.border, 0.55)

            transform: Translate {
                y: -(1 - win.p) * 18 * win.uiScale
            }

            // Frosted glass sheen / highlight.
            Rectangle {
                visible: !Theme.ios
                anchors.fill: parent
                radius: parent.radius
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: Qt.rgba(1, 1, 1, Theme.lightTheme ? 0.42 : 0.10)
                    }
                    GradientStop { position: 0.40; color: "transparent" }
                    GradientStop {
                        position: 1.0
                        color: Qt.rgba(0, 0, 0, Theme.lightTheme ? 0.04 : 0.16)
                    }
                }
            }

            GlassOverlay { visible: Theme.ios }

            MouseArea { anchors.fill: parent }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                // ── Header ─────────────────────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: "Quick Tiles"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.ios ? 21 : 18
                            font.weight: Theme.ios ? Font.Bold : Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: Qt.formatDateTime(win.now,
                                (win.clock12h ? "h:mm AP" : "HH:mm") + " · ddd d MMM")
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        icon: "󰅖"
                        iconSize: 15
                        buttonSize: 30
                        bordered: true
                        onClicked: UiState.closeQuickTiles()
                    }
                }

                // ── Recording & screenshots ─────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 92
                        tileHeight: 92
                        icon: "󰑊"
                        iconSize: 21
                        title: win.screenActive ? "Screen Recording" : "Record Screen"
                        subtitle: win.screenActive
                            ? Util.clock(RecordingService.elapsed) + " · tap to stop"
                            : (RecordingService.active
                                ? "Stop the current recording first"
                                : "Full display · " + Config.recording.framerate + " fps")
                        active: win.screenActive
                        activeColor: Theme.danger
                        activeTextColor: Theme.dangerText
                        onClicked: {
                            if (RecordingService.active) {
                                if (win.screenActive)
                                    RecordingService.stop();
                            } else {
                                win.startRecording("screen");
                            }
                        }
                    }

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 92
                        tileHeight: 92
                        icon: "󰹑"
                        iconSize: 21
                        title: "Screenshot"
                        subtitle: "Capture the whole screen"
                        onClicked: win.takeShot("full")
                        onRightClicked: win.takeShot("region")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        tileHeight: 80
                        tileRadius: 22
                        icon: "󰩭"
                        iconSize: 19
                        title: win.regionActive ? "Region Recording" : "Record Region"
                        subtitle: win.regionActive
                            ? Util.clock(RecordingService.elapsed) + " · tap to stop"
                            : (RecordingService.active
                                ? "Stop the current recording first"
                                : "Drag to choose an area")
                        active: win.regionActive
                        activeColor: Theme.danger
                        activeTextColor: Theme.dangerText
                        onClicked: {
                            if (RecordingService.active) {
                                if (win.regionActive)
                                    RecordingService.stop();
                            } else {
                                win.startRecording("region");
                            }
                        }
                    }

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        tileHeight: 80
                        tileRadius: 22
                        icon: "󰩭"
                        iconSize: 19
                        title: "Screenshot Region"
                        subtitle: "Select an area with slurp"
                        onClicked: win.takeShot("region")
                    }
                }

                // ── Compact toggles ─────────────────────────────────────
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 78
                        tileHeight: 78
                        tileRadius: 22
                        compact: true
                        icon: NotificationService.dnd ? "󰂛" : "󰂚"
                        iconSize: 19
                        title: "DND"
                        active: NotificationService.dnd
                        onClicked: NotificationService.toggleDnd()
                    }

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 78
                        tileHeight: 78
                        tileRadius: 22
                        compact: true
                        icon: Config.theme.mode === "dark" ? "󰖔" : "󰖨"
                        iconSize: 19
                        title: Config.theme.mode === "dark" ? "Dark" : "Light"
                        active: true
                        onClicked: WallpaperService.setThemeMode("toggle")
                    }

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 78
                        tileHeight: 78
                        tileRadius: 22
                        compact: true
                        icon: "󰀵"
                        iconSize: 19
                        title: "iOS"
                        active: Config.ui.ios === true
                        onClicked: WallpaperService.setIosMode("toggle")
                    }

                    QuickTile {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 78
                        tileHeight: 78
                        tileRadius: 22
                        compact: true
                        icon: "󰍹"
                        iconSize: 19
                        title: "Bar"
                        active: UiState.barVisible
                        onClicked: UiState.barVisible = !UiState.barVisible
                    }
                }

                // ── Volume ──────────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 60
                    radius: Theme.ios ? 22 : 22
                    color: Theme.ios
                        ? Theme.alpha(Theme.text, 0.08)
                        : Theme.alpha(Theme.surfaceHigh, 0.58)
                    border.width: 1
                    border.color: Theme.ios
                        ? Theme.alpha(Theme.outline, 0.14)
                        : Theme.alpha(Theme.border, 0.5)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 11

                        IconButton {
                            icon: AudioService.muted ? "󰝟" : AudioService.icon
                            iconSize: 17
                            buttonSize: 34
                            bordered: true
                            enabled: AudioService.present
                            onClicked: AudioService.toggleMute()
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    text: "Volume"
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: AudioService.muted ? "Muted" : "Output"
                                    color: Theme.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: AudioService.present
                                        ? AudioService.percent + "%"
                                        : "—"
                                    color: Theme.muted
                                    font.family: Theme.monoFont
                                    font.pixelSize: 10
                                }
                            }

                            Slider {
                                Layout.fillWidth: true
                                from: 0
                                to: 1
                                value: AudioService.volume
                                onMoved: v => AudioService.setVolume(v)
                            }
                        }
                    }
                }

                // ── Status + shortcuts ──────────────────────────────────
                Text {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 14
                    text: {
                        if (RecordingService.lastError.length > 0)
                            return RecordingService.lastError;
                        if (RecordingService.active)
                            return "Recording " + Util.clock(RecordingService.elapsed)
                                + " · " + Util.basename(RecordingService.output);
                        if (RecordingService.lastScreenshot.length > 0)
                            return "Last screenshot · "
                                + Util.basename(RecordingService.lastScreenshot);
                        return "Swipe down from the top-right corner to open Quick Tiles";
                    }
                    color: RecordingService.lastError.length > 0
                        ? Theme.danger
                        : Theme.muted
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                    elide: Text.ElideMiddle
                    verticalAlignment: Text.AlignVCenter
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    spacing: 8

                    CapsuleButton {
                        label: "Wallpaper"
                        icon: "󰸉"
                        buttonHeight: 32
                        onClicked: {
                            UiState.closeQuickTiles();
                            Qt.callLater(() => UiState.openWallpaper(win.screenName));
                        }
                    }

                    CapsuleButton {
                        label: "Apps"
                        icon: "󰀻"
                        buttonHeight: 32
                        onClicked: {
                            UiState.closeQuickTiles();
                            Qt.callLater(() => LauncherService.requestOpen());
                        }
                    }

                    Item { Layout.fillWidth: true }

                    CapsuleButton {
                        label: "Settings"
                        icon: "󰒓"
                        buttonHeight: 32
                        primary: true
                        onClicked: {
                            UiState.closeQuickTiles();
                            Qt.callLater(() => UiState.openSettings(win.screenName));
                        }
                    }
                }
            }
        }
    }
}
