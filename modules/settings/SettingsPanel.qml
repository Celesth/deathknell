import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property bool open: UiState.settingsOpen
        && UiState.overlayScreen === win.screenName
    readonly property real uiScale: Theme.scale
    readonly property int panelWidth: Math.min(660, (win.width - 80) / win.uiScale)
    readonly property int panelHeight: Math.min(800, (win.height - 80) / win.uiScale)

    property string query: ""

    readonly property string secAppearance: "appearance"
    readonly property string secWallpaper: "wallpaper"
    readonly property string secAudio: "audio"
    readonly property string secRecording: "recording"

    function matches(text) {
        const q = win.query.trim().toLowerCase();
        if (q.length === 0)
            return true;
        const hay = String(text).toLowerCase();
        const tokens = q.split(/\s+/);
        for (let i = 0; i < tokens.length; ++i) {
            if (hay.indexOf(tokens[i]) === -1)
                return false;
        }
        return true;
    }

    function resetSearch() {
        win.query = "";
        searchInput.text = "";
        body.contentY = 0;
    }

    function clearSearch() {
        win.resetSearch();
        searchInput.forceActiveFocus();
    }

    function grabFocus() {
        if (win.open)
            Qt.callLater(searchInput.forceActiveFocus);
    }

    onOpenChanged: {
        if (win.open) {
            win.resetSearch();
            Qt.callLater(win.grabFocus);
        }
    }
    onVisibleChanged: if (win.visible) Qt.callLater(win.grabFocus)

    function setDirectory() {
        const p = dirField.text.trim();
        if (p.length > 0) {
            WallpaperService.setDirectory(p);
            dirField.text = WallpaperService.directory;
        }
    }

    function cycleBackend() {
        const order = ["auto", "awww", "hyprpaper", "swaybg"];
        const i = order.indexOf(WallpaperService.configuredTool);
        WallpaperService.setTool(order[(i + 1) % order.length]);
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
    WlrLayershell.namespace: "deathknell-settings"
    WlrLayershell.keyboardFocus: win.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    FocusScope {
        id: scope
        anchors.fill: parent
        focus: win.open

        Keys.onEscapePressed: {
            if (win.query.length > 0)
                win.clearSearch();
            else
                UiState.closeSettings();
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#000000", 0.5)

            MouseArea {
                anchors.fill: parent
                onClicked: UiState.closeSettings()
            }
        }

        Rectangle {
            id: panel
            width: win.panelWidth
            height: win.panelHeight
            anchors.centerIn: parent
            scale: win.uiScale
            radius: 28
            color: Theme.alpha(Theme.canvas, 0.98)
            border.width: 1
            border.color: Theme.alpha(Theme.border, 0.75)

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                anchors.margins: 22

                Row {
                    id: header
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        width: 38
                        height: 38
                        radius: 13
                        color: Theme.alpha(Theme.accentContainer, 0.8)
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            color: Theme.onAccentContainer
                            font.family: Theme.iconFont
                            font.pixelSize: 19
                        }
                    }

                    Column {
                        width: header.width - closeBtn.width - 38 - 24
                        spacing: 2
                        anchors.verticalCenter: parent.verticalCenter

                        Text {
                            text: "Settings"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: "deathknell · quickshell shell"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            elide: Text.ElideRight
                        }
                    }

                    IconButton {
                        id: closeBtn
                        icon: "󰅖"
                        iconSize: 16
                        buttonSize: 34
                        bordered: true
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: UiState.closeSettings()
                    }
                }

                // Centred global settings search.
                Rectangle {
                    id: searchBox
                    width: Math.min(480, parent.width)
                    height: 44
                    anchors.top: header.bottom
                    anchors.topMargin: 16
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: height / 2
                    color: Theme.alpha(Theme.surface, 0.96)
                    border.width: searchInput.activeFocus ? 1.5 : 1
                    border.color: searchInput.activeFocus
                        ? Theme.alpha(Theme.accent, 0.9)
                        : Theme.alpha(Theme.border, 0.55)

                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 1.5
                        radius: parent.radius - 1.5
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.035)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 8
                        spacing: 10

                        Text {
                            text: "󰍉"
                            color: searchInput.activeFocus || win.query.length > 0
                                ? Theme.accent : Theme.muted
                            font.family: Theme.iconFont
                            font.pixelSize: 18
                            Layout.alignment: Qt.AlignVCenter
                            Behavior on color { ColorAnimation { duration: 140 } }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            TextInput {
                                id: searchInput
                                anchors.fill: parent
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                selectionColor: Theme.alpha(Theme.accent, 0.45)
                                selectedTextColor: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                clip: true
                                selectByMouse: true
                                text: win.query

                                onTextChanged: {
                                    if (win.query !== text) {
                                        win.query = text;
                                        body.contentY = 0;
                                    }
                                }

                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Escape) {
                                        if (win.query.length > 0)
                                            win.clearSearch();
                                        else
                                            UiState.closeSettings();
                                        event.accepted = true;
                                    }
                                }
                            }

                            Text {
                                visible: searchInput.text.length === 0
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search settings"
                                color: Theme.alpha(Theme.muted, 0.85)
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                            }
                        }

                        IconButton {
                            visible: win.query.length > 0
                            icon: "󰅖"
                            iconSize: 13
                            buttonSize: 28
                            bordered: true
                            Layout.alignment: Qt.AlignVCenter
                            onClicked: win.clearSearch()
                        }
                    }
                }

                Item {
                    id: footer
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 34

                    Text {
                        anchors.left: parent.left
                        anchors.right: rowActions.left
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "config  " + Config.path
                        color: Theme.muted
                        font.family: Theme.monoFont
                        font.pixelSize: 9
                        elide: Text.ElideMiddle
                    }

                    Row {
                        id: rowActions
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        CapsuleButton {
                            label: "Reload shell"
                            icon: "󰑓"
                            buttonHeight: 32
                            onClicked: Quickshell.reload(false)
                        }

                        CapsuleButton {
                            label: "Close"
                            buttonHeight: 32
                            primary: true
                            onClicked: UiState.closeSettings()
                        }
                    }
                }

                Flickable {
                    id: body
                    anchors.top: searchBox.bottom
                    anchors.topMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footer.top
                    anchors.bottomMargin: 14
                    contentWidth: width
                    contentHeight: column.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: column
                        width: body.width - 8
                        spacing: 12

                        // ── Appearance ──────────────────────────────────────
                        SettingsCard {
                            id: cardAppearance
                            width: column.width
                            icon: "󰒓"
                            title: "Appearance"
                            subtitle: "Bar, theme and shell surfaces"
                            visible: rowBar.visible || rowTray.visible || rowBell.visible
                                || rowClock.visible || rowDnd.visible || rowMatugen.visible
                                || rowUiScale.visible || rowThemeMode.visible

                            SettingRow {
                                id: rowBar
                                label: "Bar"
                                description: "Show the floating capsule bar"
                                keywords: "bar capsule top panel show hide visible"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: UiState.barVisible
                                    onToggled: checked => UiState.barVisible = checked
                                }
                            }

                            SettingRow {
                                id: rowTray
                                label: "System tray"
                                description: "Show StatusNotifier icons in the bar"
                                keywords: "tray statusnotifier icons notification area"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: Config.bar.showTray !== false
                                    onToggled: checked => Config.set("bar.showTray", checked)
                                }
                            }

                            SettingRow {
                                id: rowBell
                                label: "Notification bell"
                                description: "Bar button with unread count · right-click DND"
                                keywords: "bell notifications unread count dnd"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: Config.bar.showNotifications !== false
                                    onToggled: checked => Config.set("bar.showNotifications", checked)
                                }
                            }

                            SettingRow {
                                id: rowClock
                                label: "12-hour clock"
                                description: "Off uses 24-hour time"
                                keywords: "clock time 12 24 hour format"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: Config.bar.clock12h !== false
                                    onToggled: checked => Config.set("bar.clock12h", checked)
                                }
                            }

                            SettingRow {
                                id: rowDnd
                                label: "Do not disturb"
                                description: "Keep notifications in the centre, hide toasts"
                                keywords: "dnd do not disturb notifications mute toasts silence"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: NotificationService.dnd
                                    onToggled: checked => NotificationService.setDnd(checked)
                                }
                            }

                            SettingRow {
                                id: rowMatugen
                                label: "Matugen colours"
                                description: "Tint the shell from the current wallpaper"
                                keywords: "matugen color colour wallpaper palette theme tint dynamic"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: Config.wallpaper.matugen
                                    onToggled: checked => WallpaperService.setMatugen(checked)
                                }
                            }

                            SettingRow {
                                id: rowUiScale
                                label: "UI size"
                                description: "Scale the bar, picker and settings"
                                keywords: "scale size zoom ui interface larger smaller"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                Slider {
                                    width: 150
                                    from: 0.75
                                    to: 1.75
                                    value: Config.ui.scale
                                    anchors.verticalCenter: parent.verticalCenter
                                    onMoved: v => Config.set("ui.scale",
                                        Math.round(v * 100) / 100)
                                }

                                Text {
                                    width: 44
                                    text: Math.round(Config.ui.scale * 100) + "%"
                                    color: Theme.text
                                    font.family: Theme.monoFont
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }

                            SettingRow {
                                id: rowThemeMode
                                label: "Theme mode"
                                description: "Matugen target and fallback palette"
                                keywords: "theme mode dark light palette appearance"
                                visible: win.matches(win.secAppearance + " " + label + " "
                                    + description + " " + keywords)

                                CapsuleButton {
                                    label: "Dark"
                                    active: Config.theme.mode === "dark"
                                    buttonHeight: 30
                                    onClicked: WallpaperService.setThemeMode("dark")
                                }

                                CapsuleButton {
                                    label: "Light"
                                    active: Config.theme.mode === "light"
                                    buttonHeight: 30
                                    onClicked: WallpaperService.setThemeMode("light")
                                }
                            }
                        }

                        // ── Wallpaper ───────────────────────────────────────
                        SettingsCard {
                            id: cardWallpaper
                            width: column.width
                            icon: "󰸉"
                            title: "Wallpaper"
                            subtitle: "Desktop background and picker"
                            visible: rowDirectory.visible || rowBackend.visible || rowPicker.visible

                            SettingRow {
                                id: rowDirectory
                                label: "Directory"
                                description: WallpaperService.directory
                                keywords: "wallpaper directory folder path location"
                                visible: win.matches(win.secWallpaper + " " + label + " "
                                    + description + " " + keywords)

                                TextField {
                                    id: dirField
                                    width: 200
                                    height: 30
                                    text: WallpaperService.directory
                                    placeholderText: "~/Pictures/Wallpapers"
                                    onAccepted: win.setDirectory()
                                }

                                CapsuleButton {
                                    label: "Set"
                                    buttonHeight: 30
                                    onClicked: win.setDirectory()
                                }
                            }

                            SettingRow {
                                id: rowBackend
                                label: "Backend"
                                description: "Detected: " + (WallpaperService.detectedTool || "…")
                                keywords: "backend tool awww hyprpaper swaybg engine"
                                visible: win.matches(win.secWallpaper + " " + label + " "
                                    + description + " " + keywords)

                                Text {
                                    text: WallpaperService.configuredTool
                                    color: Theme.muted
                                    font.family: Theme.monoFont
                                    font.pixelSize: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                }

                                CapsuleButton {
                                    label: "Cycle"
                                    icon: "󰦨"
                                    buttonHeight: 30
                                    onClicked: win.cycleBackend()
                                }
                            }

                            SettingRow {
                                id: rowPicker
                                label: "Wallpaper picker"
                                description: "Browse the directory and apply with one click"
                                keywords: "wallpaper picker browser gallery chooser apply"
                                visible: win.matches(win.secWallpaper + " " + label + " "
                                    + description + " " + keywords)

                                CapsuleButton {
                                    label: "Browse"
                                    icon: "󰸉"
                                    buttonHeight: 30
                                    onClicked: UiState.openWallpaper(win.screen.name)
                                }
                            }
                        }

                        // ── Audio ───────────────────────────────────────────
                        SettingsCard {
                            id: cardAudio
                            width: column.width
                            icon: "󰕾"
                            title: "Audio"
                            subtitle: "Default output volume"
                            visible: rowVolume.visible

                            SettingRow {
                                id: rowVolume
                                label: "Output volume"
                                description: AudioService.present
                                    ? (AudioService.muted ? "Muted" : "Default output")
                                    : "No PipeWire sink found"
                                keywords: "audio sound volume speaker mute output sink pipewire"
                                visible: win.matches(win.secAudio + " " + label + " "
                                    + description + " " + keywords)

                                IconButton {
                                    icon: AudioService.muted ? "󰝟" : AudioService.icon
                                    iconSize: 16
                                    buttonSize: 30
                                    bordered: true
                                    enabled: AudioService.present
                                    anchors.verticalCenter: parent.verticalCenter
                                    onClicked: AudioService.toggleMute()
                                }

                                Slider {
                                    width: 150
                                    from: 0
                                    to: 1
                                    value: AudioService.volume
                                    anchors.verticalCenter: parent.verticalCenter
                                    onMoved: v => AudioService.setVolume(v)
                                }

                                Text {
                                    width: 36
                                    text: AudioService.percent + "%"
                                    color: Theme.text
                                    font.family: Theme.monoFont
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignRight
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }

                        // ── Recording ───────────────────────────────────────
                        SettingsCard {
                            id: cardRecording
                            width: column.width
                            icon: "󰑊"
                            title: "Recording"
                            subtitle: "Screen capture, screenshots and audio"
                            visible: rowScreenRec.visible || rowScreenshots.visible
                                || rowRecAudio.visible

                            SettingRow {
                                id: rowScreenRec
                                label: "Screen recording"
                                description: RecordingService.active
                                    ? ("Recording " + Util.clock(RecordingService.elapsed)
                                        + " · " + Util.basename(RecordingService.output))
                                    : "wf-recorder · output in " + Config.recording.directory
                                keywords: "screen recording video record wf-recorder capture stop"
                                visible: win.matches(win.secRecording + " " + label + " "
                                    + description + " " + keywords)

                                CapsuleButton {
                                    label: "Screen"
                                    icon: "󰑊"
                                    buttonHeight: 30
                                    enabled: !RecordingService.active
                                    onClicked: RecordingService.start("screen", "config")
                                }

                                CapsuleButton {
                                    label: "Region"
                                    icon: "󰩭"
                                    buttonHeight: 30
                                    enabled: !RecordingService.active
                                    onClicked: RecordingService.start("region", "config")
                                }

                                CapsuleButton {
                                    label: "Stop"
                                    buttonHeight: 30
                                    enabled: RecordingService.active
                                    onClicked: RecordingService.stop()
                                }
                            }

                            SettingRow {
                                id: rowScreenshots
                                label: "Screenshots"
                                description: RecordingService.lastScreenshot.length > 0
                                    ? Util.basename(RecordingService.lastScreenshot)
                                    : "grim + slurp · saved in " + Config.recording.screenshots
                                keywords: "screenshot capture image grim slurp full region"
                                visible: win.matches(win.secRecording + " " + label + " "
                                    + description + " " + keywords)

                                CapsuleButton {
                                    label: "Full"
                                    icon: "󰹑"
                                    buttonHeight: 30
                                    onClicked: RecordingService.screenshot("full")
                                }

                                CapsuleButton {
                                    label: "Region"
                                    icon: "󰩭"
                                    buttonHeight: 30
                                    onClicked: RecordingService.screenshot("region")
                                }
                            }

                            SettingRow {
                                id: rowRecAudio
                                label: "Record audio"
                                description: "Include the default microphone/source"
                                keywords: "audio microphone mic sound record voice"
                                visible: win.matches(win.secRecording + " " + label + " "
                                    + description + " " + keywords)

                                ToggleSwitch {
                                    checked: Config.recording.audio
                                    onToggled: checked => Config.set("recording.audio", checked)
                                }
                            }
                        }
                    }
                }

                // Empty search state.
                Item {
                    visible: !cardAppearance.visible && !cardWallpaper.visible
                        && !cardAudio.visible && !cardRecording.visible
                    anchors.top: searchBox.bottom
                    anchors.topMargin: 16
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: footer.top
                    anchors.bottomMargin: 14

                    Column {
                        anchors.centerIn: parent
                        spacing: 10

                        Rectangle {
                            width: 56
                            height: 56
                            radius: 20
                            color: Theme.alpha(Theme.surfaceHigh, 0.7)
                            anchors.horizontalCenter: parent.horizontalCenter

                            Text {
                                anchors.centerIn: parent
                                text: "󰍉"
                                color: Theme.muted
                                font.family: Theme.iconFont
                                font.pixelSize: 24
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No settings found"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Try another keyword or clear the search."
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                        }

                        CapsuleButton {
                            anchors.horizontalCenter: parent.horizontalCenter
                            label: "Clear search"
                            icon: "󰅖"
                            buttonHeight: 30
                            onClicked: win.clearSearch()
                        }
                    }
                }
            }
        }
    }
}
