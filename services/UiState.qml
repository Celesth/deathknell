pragma Singleton

import Quickshell
import Quickshell.Hyprland

// Which layer the shell's overlays are on, and whether the bar is shown.
Singleton {
    id: root

    property bool barVisible: true
    property bool settingsOpen: false
    property bool wallpaperOpen: false
    property bool notificationsOpen: false
    property bool launcherOpen: false
    property bool quickTilesOpen: false
    property real launcherX: 0
    property real launcherY: 0
    property bool trayMenuOpen: false
    property var trayMenuHandle: null
    property string trayMenuTitle: ""
    property string trayMenuIcon: ""
    property real trayMenuX: 0
    property real trayMenuY: 0
    property string overlayScreen: ""
    property string cropRequest: ""

    function focusedScreenName() {
        if (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name)
            return Hyprland.focusedMonitor.name;
        return Quickshell.screens.length > 0 ? Quickshell.screens[0].name : "";
    }

    function toggleBar() {
        root.barVisible = !root.barVisible;
        return root.barVisible;
    }

    function openSettings(screenName) {
        root.wallpaperOpen = false;
        root.notificationsOpen = false;
        root.trayMenuOpen = false;
        root.launcherOpen = false;
        root.quickTilesOpen = false;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.settingsOpen = true;
    }

    function closeSettings() {
        root.settingsOpen = false;
    }

    function toggleSettings(screenName) {
        const target = screenName || root.overlayScreen || root.focusedScreenName();
        if (root.settingsOpen && root.overlayScreen === target) {
            root.settingsOpen = false;
            return false;
        }
        root.openSettings(target);
        return true;
    }

    function openWallpaper(screenName) {
        root.settingsOpen = false;
        root.notificationsOpen = false;
        root.trayMenuOpen = false;
        root.launcherOpen = false;
        root.quickTilesOpen = false;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.wallpaperOpen = true;
    }

    function closeWallpaper() {
        root.wallpaperOpen = false;
    }

    function toggleWallpaper(screenName) {
        const target = screenName || root.overlayScreen || root.focusedScreenName();
        if (root.wallpaperOpen && root.overlayScreen === target) {
            root.wallpaperOpen = false;
            return false;
        }
        root.openWallpaper(target);
        return true;
    }

    function closeAll() {
        root.settingsOpen = false;
        root.wallpaperOpen = false;
        root.notificationsOpen = false;
        root.trayMenuOpen = false;
        root.launcherOpen = false;
        root.quickTilesOpen = false;
    }

    function openNotifications(screenName) {
        root.settingsOpen = false;
        root.wallpaperOpen = false;
        root.trayMenuOpen = false;
        root.launcherOpen = false;
        root.quickTilesOpen = false;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.notificationsOpen = true;
    }

    function closeNotifications() {
        root.notificationsOpen = false;
    }

    function openTrayMenu(handle, title, icon, x, y, screenName) {
        if (!handle)
            return false;
        root.settingsOpen = false;
        root.wallpaperOpen = false;
        root.notificationsOpen = false;
        root.launcherOpen = false;
        root.quickTilesOpen = false;
        root.trayMenuHandle = handle;
        root.trayMenuTitle = title || "";
        root.trayMenuIcon = icon || "";
        root.trayMenuX = x || 0;
        root.trayMenuY = y || 0;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.trayMenuOpen = true;
        return true;
    }

    function closeTrayMenu() {
        root.trayMenuOpen = false;
    }

    function toggleNotifications(screenName) {
        const target = screenName || root.overlayScreen || root.focusedScreenName();
        if (root.notificationsOpen && root.overlayScreen === target) {
            root.notificationsOpen = false;
            return false;
        }
        root.openNotifications(target);
        return true;
    }

    function openLauncher(screenName, x, y) {
        root.settingsOpen = false;
        root.wallpaperOpen = false;
        root.notificationsOpen = false;
        root.trayMenuOpen = false;
        root.quickTilesOpen = false;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.launcherX = Number(x) || 0;
        root.launcherY = Number(y) || 0;
        root.launcherOpen = true;
        return true;
    }

    function closeLauncher() {
        root.launcherOpen = false;
    }

    function toggleLauncher(screenName, x, y) {
        const target = screenName || root.overlayScreen || root.focusedScreenName();
        if (root.launcherOpen && root.overlayScreen === target) {
            root.launcherOpen = false;
            return false;
        }
        return root.openLauncher(target, x, y);
    }

    function openQuickTiles(screenName) {
        root.settingsOpen = false;
        root.wallpaperOpen = false;
        root.notificationsOpen = false;
        root.trayMenuOpen = false;
        root.launcherOpen = false;
        root.overlayScreen = screenName || root.focusedScreenName();
        root.quickTilesOpen = true;
        return true;
    }

    function closeQuickTiles() {
        root.quickTilesOpen = false;
    }

    function toggleQuickTiles(screenName) {
        const target = screenName || root.overlayScreen || root.focusedScreenName();
        if (root.quickTilesOpen && root.overlayScreen === target) {
            root.quickTilesOpen = false;
            return false;
        }
        return root.openQuickTiles(target);
    }

    function openCropEditor(path) {
        if (!path)
            return;
        root.openWallpaper();
        root.cropRequest = String(path);
    }
}
