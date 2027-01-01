import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import qs.modules.bar

// Caelestia-inspired vertical sidebar bar on the left edge of the screen.
// Floating rounded islands hold the workspace shapes, vertically rotated
// focused-window title, tray, tertiary clock, status glyphs and quick actions,
// with the launcher logo on top and the power button at the bottom. Enable it
// with `deathknell bar style caelestia` or Settings -> Bar layout.
PanelWindow {
    id: win

    required property var modelData
    screen: modelData

    readonly property string screenName: win.modelData ? win.modelData.name : ""
    readonly property var hyprMonitor: Hyprland.monitors.values.find(m => m.name === win.screenName) || null
    readonly property int activeWorkspaceId: win.hyprMonitor && win.hyprMonitor.activeWorkspace
        ? win.hyprMonitor.activeWorkspace.id
        : 1
    readonly property var activeWindow: {
        const mon = win.hyprMonitor;
        if (!mon || !mon.activeWorkspace)
            return null;
        const tops = Hyprland.toplevels.values.filter(t =>
            t.monitor && t.monitor.name === mon.name
            && t.workspace && t.workspace.id === mon.activeWorkspace.id);
        return tops.find(t => t.activated) || tops[0] || null;
    }
    readonly property string activeTitle: win.activeWindow ? win.activeWindow.title : ""
    readonly property string activeClass: {
        const w = win.activeWindow;
        if (!w)
            return "";
        if (w.lastIpcObject && w.lastIpcObject.class)
            return w.lastIpcObject.class;
        if (w.appId)
            return w.appId;
        return "";
    }
    readonly property real uiScale: Theme.scale
    readonly property real baseWidth: 54
    readonly property bool active: UiState.barVisible && Theme.barStyle === "caelestia"

    anchors {
        top: true
        bottom: true
        left: true
    }
    implicitWidth: Math.round(win.baseWidth * win.uiScale)
    color: "transparent"
    visible: win.active
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: win.active ? implicitWidth : 0

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "deathknell-caelestia-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: surface

        width: win.baseWidth
        height: win.height / win.uiScale
        scale: win.uiScale
        transformOrigin: Item.TopLeft

        ColumnLayout {
            id: column

            anchors.fill: parent
            anchors.topMargin: 10
            anchors.bottomMargin: 10
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            spacing: 8

            // Launcher logo.
            Item {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 26
                Layout.alignment: Qt.AlignHCenter

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 10
                    color: logoHover.containsMouse
                        ? Theme.alpha(Theme.surface, 0.85)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰌃"
                    color: Theme.tertiary
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }

                MouseArea {
                    id: logoHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: UiState.toggleLauncher(win.screenName)
                }
            }

            CaelestiaWorkspaces {
                Layout.alignment: Qt.AlignHCenter
                activeId: win.activeWorkspaceId
            }

            // Flexible middle: vertically rotated window title, centred in the
            // spare height between the workspaces and the lower islands.
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                CaelestiaActiveWindow {
                    anchors.centerIn: parent
                    width: 42
                    maxHeight: Math.max(60, parent.height - 12)
                    title: win.activeTitle
                    appClass: win.activeClass
                }
            }

            CaelestiaMedia {
                Layout.alignment: Qt.AlignHCenter
            }

            CaelestiaTray {
                Layout.alignment: Qt.AlignHCenter
                screenName: win.screenName
            }

            CaelestiaClock {
                Layout.alignment: Qt.AlignHCenter
            }

            CaelestiaStatusIcons {
                Layout.alignment: Qt.AlignHCenter
            }

            CaelestiaQuickActions {
                Layout.alignment: Qt.AlignHCenter
                screenName: win.screenName
            }

            // Power button (opens the existing fuzzel power menu).
            Item {
                Layout.preferredWidth: 42
                Layout.preferredHeight: 28
                Layout.alignment: Qt.AlignHCenter

                Rectangle {
                    anchors.centerIn: parent
                    width: 28
                    height: 28
                    radius: 10
                    color: powerHover.containsMouse
                        ? Theme.alpha(Theme.danger, 0.18)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }
                }

                Text {
                    anchors.centerIn: parent
                    text: "󰐥"
                    color: Theme.danger
                    font.family: Theme.iconFont
                    font.pixelSize: 17
                }

                MouseArea {
                    id: powerHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([
                        "bash",
                        Quickshell.env("HOME") + "/.config/hypr/deathknell/power-menu.sh"
                    ])
                }
            }
        }
    }
}
