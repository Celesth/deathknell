import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import qs.modules.bar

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
    readonly property real uiScale: Theme.scale

    anchors {
        top: true
        left: true
        right: true
    }
    margins.top: 0
    implicitHeight: (Config.bar.height + Config.bar.margin * 2) * win.uiScale
    color: "transparent"
    readonly property bool active: UiState.barVisible && Theme.barStyle !== "caelestia"
    visible: win.active
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: win.active ? implicitHeight : 0

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "deathknell-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Item {
        id: barContent

        anchors.fill: parent
        // Inset the whole bar from the screen edges so the floating surfaces
        // never sit flush against the top/left/right borders.
        anchors.margins: Config.bar.margin * win.uiScale

        // Default HyperOS-inspired shelf.
        HyperBar {
            id: hyperBar

            visible: !Theme.ios
            x: 0
            y: (barContent.height - Config.bar.height * win.uiScale) / 2
            width: barContent.width / win.uiScale
            height: Config.bar.height
            uiScale: win.uiScale
            screenName: win.screenName
            activeWorkspaceId: win.activeWorkspaceId
            activeTitle: win.activeTitle
        }

        // iOS-style bar: clock + workspaces left, inline title/media centre,
        // unified glass status dock right.
        IosBar {
            id: iosBar

            visible: Theme.ios
            x: 0
            y: (barContent.height - Config.bar.height * win.uiScale) / 2
            width: barContent.width / win.uiScale
            height: Config.bar.height
            uiScale: win.uiScale
            screenName: win.screenName
            activeWorkspaceId: win.activeWorkspaceId
            activeTitle: win.activeTitle
        }
    }
}
