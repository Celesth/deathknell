import QtQuick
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
    readonly property int panelWidth: Math.min(560, (win.width - 80) / win.uiScale)
    readonly property int panelHeight: Math.min(760, (win.height - 80) / win.uiScale)

    function grabFocus() {
        if (win.open)
            scope.forceActiveFocus();
    }

    onOpenChanged: {
        if (win.open)
            Qt.callLater(win.grabFocus);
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

        Keys.onEscapePressed: UiState.closeSettings()

        Rectangle {
            anchors.fill: parent
            color: Theme.alpha("#000000", 0.46)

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
            radius: 24
            color: Theme.alpha(Theme.surface, 0.97)
            border.width: 1
            border.color: Theme.alpha(Theme.border, 0.85)

            MouseArea { anchors.fill: parent }

            Item {
                anchors.fill: parent
                anchors.margins: 22

                Row {
                    id: header
                    width: parent.width
                    spacing: 12

                    Column {
                        width: header.width - closeBtn.width - 12
                        spacing: 3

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
                        buttonSize: 32
                        bordered: true
                        onClicked: UiState.closeSettings()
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
                    anchors.top: header.bottom
                    anchors.topMargin: 18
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
                        width: body.width - 10
                        spacing: 14

                        Text {
                            text: "APPEARANCE"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 1.4
                            font.weight: Font.DemiBold
                        }

                        SettingRow {
                            width: column.width
                            label: "Bar"
                            description: "Show the floating capsule bar"

                            ToggleSwitch {
                                checked: UiState.barVisible
                                onToggled: checked => UiState.barVisible = checked
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "System tray"
                            description: "Show StatusNotifier icons in the bar"

                            ToggleSwitch {
                                checked: Config.bar.showTray !== false
                                onToggled: checked => Config.set("bar.showTray", checked)
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "Notification bell"
                            description: "Bar button with unread count · right-click DND"

                            ToggleSwitch {
                                checked: Config.bar.showNotifications !== false
                                onToggled: checked => Config.set("bar.showNotifications", checked)
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "12-hour clock"
                            description: "Off uses 24-hour time"

                            ToggleSwitch {
                                checked: Config.bar.clock12h !== false
                                onToggled: checked => Config.set("bar.clock12h", checked)
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "Do not disturb"
                            description: "Keep notifications in the centre, hide toasts"

                            ToggleSwitch {
                                checked: NotificationService.dnd
                                onToggled: checked => NotificationService.setDnd(checked)
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "Matugen colours"
                            description: "Tint the shell from the current wallpaper"

                            ToggleSwitch {
                                checked: Config.wallpaper.matugen
                                onToggled: checked => WallpaperService.setMatugen(checked)
                            }
                        }

                        SettingRow {
                            width: column.width
                            label: "UI size"
                            description: "Scale the bar, picker and settings"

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
                            width: column.width
                            label: "Theme mode"
                            description: "Matugen target and fallback palette"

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

                        Divider { width: column.width }

                        Text {
                            text: "WALLPAPER"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 1.4
                            font.weight: Font.DemiBold
                        }

                        SettingRow {
                            width: column.width
                            label: "Directory"
                            description: WallpaperService.directory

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
                            width: column.width
                            label: "Backend"
                            description: "Detected: " + (WallpaperService.detectedTool || "…")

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
                            width: column.width
                            label: "Wallpaper picker"
                            description: "Browse the directory and apply with one click"

                            CapsuleButton {
                                label: "Browse"
                                icon: "󰸉"
                                buttonHeight: 30
                                onClicked: UiState.openWallpaper(win.screen.name)
                            }
                        }

                        Divider { width: column.width }

                        Text {
                            text: "AUDIO"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 1.4
                            font.weight: Font.DemiBold
                        }

                        SettingRow {
                            width: column.width
                            label: "Output volume"
                            description: AudioService.present
                                ? (AudioService.muted ? "Muted" : "Default output")
                                : "No PipeWire sink found"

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

                        Divider { width: column.width }

                        Text {
                            text: "RECORDING"
                            color: Theme.muted
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            font.letterSpacing: 1.4
                            font.weight: Font.DemiBold
                        }

                        SettingRow {
                            width: column.width
                            label: "Screen recording"
                            description: RecordingService.active
                                ? ("Recording " + Util.clock(RecordingService.elapsed)
                                    + " · " + Util.basename(RecordingService.output))
                                : "wf-recorder · output in " + Config.recording.directory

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
                            width: column.width
                            label: "Screenshots"
                            description: RecordingService.lastScreenshot.length > 0
                                ? Util.basename(RecordingService.lastScreenshot)
                                : "grim + slurp · saved in " + Config.recording.screenshots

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
                            width: column.width
                            label: "Record audio"
                            description: "Include the default microphone/source"

                            ToggleSwitch {
                                checked: Config.recording.audio
                                onToggled: checked => Config.set("recording.audio", checked)
                            }
                        }

                        Divider { width: column.width }
                    }
                }
            }
        }
    }
}
