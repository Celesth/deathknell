import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import QtQuick
import qs.services

Item {
    id: root

    IpcHandler {
        target: "bar"

        function toggle(): string {
            UiState.toggleBar();
            return UiState.barVisible ? "shown" : "hidden";
        }

        function enable(): string {
            UiState.barVisible = true;
            return "shown";
        }

        function disable(): string {
            UiState.barVisible = false;
            return "hidden";
        }

        function style(value: string): string {
            return WallpaperService.setBarStyle(value);
        }

        function status(): string {
            return JSON.stringify({
                visible: UiState.barVisible,
                style: Theme.barStyle
            });
        }
    }

    IpcHandler {
        target: "settings"

        function toggle(): string {
            UiState.toggleSettings();
            return UiState.settingsOpen ? "open" : "closed";
        }

        function open(): string {
            UiState.openSettings();
            return "open";
        }

        function close(): string {
            UiState.closeSettings();
            return "closed";
        }
    }

    IpcHandler {
        target: "wallpaper"

        function set(path: string): string {
            return WallpaperService.setWallpaper(path);
        }

        function next(): string {
            return WallpaperService.next();
        }

        function prev(): string {
            return WallpaperService.prev();
        }

        function random(): string {
            return WallpaperService.random();
        }

        function current(): string {
            return WallpaperService.currentPath;
        }

        function list(): string {
            return WallpaperService.list();
        }

        function refresh(): string {
            WallpaperService.refresh();
            return "refreshing";
        }

        function picker(): string {
            UiState.openWallpaper();
            return "open";
        }

        function adjust(path: string): string {
            const p = (path && String(path).trim().length > 0)
                ? Util.expand(String(path).trim())
                : WallpaperService.currentPath;
            if (!p)
                return "error: no wallpaper";
            UiState.openCropEditor(p);
            return "open " + p;
        }

        function close(): string {
            UiState.closeWallpaper();
            return "closed";
        }

        function matugen(value: string): string {
            return WallpaperService.setMatugen(value);
        }

        function tool(value: string): string {
            return WallpaperService.setTool(value);
        }

        function dir(value: string): string {
            return WallpaperService.setDirectory(value);
        }

        function restore(): string {
            WallpaperService.restored = false;
            WallpaperService.tryRestore();
            return "restoring";
        }

        function crop(x: string, y: string): string {
            const path = WallpaperService.currentPath;
            const result = WallpaperService.setCrop(path, x, y);
            if (result === "ok")
                WallpaperService.setWallpaper(path);
            return result;
        }

        function uncrop(): string {
            const path = WallpaperService.currentPath;
            const result = WallpaperService.clearCrop(path);
            if (result === "ok")
                WallpaperService.setWallpaper(path);
            return result;
        }
    }

    IpcHandler {
        target: "audio"

        function volume(value: string): string {
            const v = String(value || "");
            if (v.startsWith("+") || v.startsWith("-"))
                AudioService.adjust(parseFloat(v));
            else
                AudioService.setPercent(parseFloat(v));
            return AudioService.status();
        }

        function up(step: string): string {
            AudioService.adjust(Math.abs(parseFloat(step || "5")));
            return AudioService.status();
        }

        function down(step: string): string {
            AudioService.adjust(-Math.abs(parseFloat(step || "5")));
            return AudioService.status();
        }

        function mute(): string {
            AudioService.toggleMute();
            return AudioService.status();
        }

        function status(): string {
            return AudioService.status();
        }
    }

    IpcHandler {
        target: "media"

        function toggle(): string {
            return MediaService.toggle();
        }

        function next(): string {
            return MediaService.next();
        }

        function previous(): string {
            return MediaService.previous();
        }

        function status(): string {
            return MediaService.status();
        }
    }

    IpcHandler {
        target: "notifications"

        function toggle(): string {
            UiState.toggleNotifications();
            return UiState.notificationsOpen ? "open" : "closed";
        }

        function open(): string {
            UiState.openNotifications();
            return "open";
        }

        function close(): string {
            UiState.closeNotifications();
            return "closed";
        }

        function clear(): string {
            NotificationService.clear();
            return "cleared";
        }

        function dismiss(key: string): string {
            NotificationService.dismiss(key);
            return "dismissed";
        }

        function dnd(value: string): string {
            const v = String(value || "").toLowerCase();
            if (v === "" || v === "toggle")
                NotificationService.toggleDnd();
            else
                NotificationService.setDnd(v === "on" || v === "true" || v === "1");
            return JSON.stringify({dnd: NotificationService.dnd});
        }

        function status(): string {
            return NotificationService.status();
        }

        function send(summary: string, body: string): string {
            Quickshell.execDetached([
                "notify-send",
                summary && summary.length > 0 ? summary : "deathknell",
                body || ""
            ]);
            return "sent";
        }
    }

    IpcHandler {
        target: "tray"

        function items(): string {
            const list = SystemTray.items ? SystemTray.items.values : [];
            const out = [];
            for (let i = 0; i < list.length; i++) {
                out.push({
                    id: list[i].id,
                    title: list[i].title,
                    icon: list[i].icon,
                    status: list[i].status,
                    hasMenu: list[i].hasMenu,
                    onlyMenu: list[i].onlyMenu
                });
            }
            return JSON.stringify(out);
        }

        function count(): string {
            return String(SystemTray.items ? SystemTray.items.values.length : 0);
        }

        function activate(id: string): string {
            const list = SystemTray.items ? SystemTray.items.values : [];
            for (let i = 0; i < list.length; i++) {
                if (list[i].id === id) {
                    list[i].activate();
                    return "activated " + id;
                }
            }
            return "not found";
        }
    }

    IpcHandler {
        target: "launcher"

        function toggle(): string {
            return LauncherService.requestOpen();
        }

        function open(): string {
            if (UiState.launcherOpen)
                return "open";
            return LauncherService.requestOpen();
        }

        function close(): string {
            return LauncherService.requestClose();
        }

        function status(): string {
            return JSON.stringify({
                open: UiState.launcherOpen,
                screen: UiState.overlayScreen,
                x: UiState.launcherX,
                y: UiState.launcherY
            });
        }
    }

    IpcHandler {
        target: "quicktiles"

        function toggle(): string {
            UiState.toggleQuickTiles();
            return UiState.quickTilesOpen ? "open" : "closed";
        }

        function open(): string {
            UiState.openQuickTiles();
            return "open";
        }

        function close(): string {
            UiState.closeQuickTiles();
            return "closed";
        }

        function status(): string {
            return JSON.stringify({
                open: UiState.quickTilesOpen,
                screen: UiState.overlayScreen
            });
        }
    }

    IpcHandler {
        target: "recording"

        function start(mode: string, audio: string): string {
            return RecordingService.start(mode, audio);
        }

        function stop(): string {
            return RecordingService.stop();
        }

        function toggle(mode: string, audio: string): string {
            if (RecordingService.active)
                return RecordingService.stop();
            return RecordingService.start(mode || "screen", audio || "config");
        }

        function status(): string {
            return RecordingService.status();
        }

        function screenshot(mode: string): string {
            return RecordingService.screenshot(mode);
        }
    }

    IpcHandler {
        target: "config"

        function get(key: string): string {
            return JSON.stringify(Config.get(key, null));
        }

        function set(key: string, value: string): string {
            Config.set(key, Config.coerce(value));
            return JSON.stringify(Config.get(key, null));
        }

        function list(): string {
            return JSON.stringify(Config.data);
        }

        function reload(): string {
            Config.reload();
            return "reloaded";
        }

        function path(): string {
            return Config.path;
        }
    }

    IpcHandler {
        target: "theme"

        function mode(value: string): string {
            return WallpaperService.setThemeMode(value);
        }

        function toggle(): string {
            return WallpaperService.setThemeMode("toggle");
        }

        function darkToggle(): string {
            return WallpaperService.setThemeMode("toggle");
        }

        function ios(value: string): string {
            return WallpaperService.setIosMode(value);
        }

        function status(): string {
            return JSON.stringify({
                mode: Config.theme.mode,
                matugen: Config.wallpaper.matugen,
                ios: Config.ui.ios === true,
                source: WallpaperService.currentPath
            });
        }
    }

    IpcHandler {
        target: "shell"

        function reload(): string {
            Quickshell.reload(false);
            return "reloading";
        }

        function quit(): string {
            Qt.callLater(() => Qt.quit());
            return "quitting";
        }

        function version(): string {
            return "deathknell 0.1.0";
        }
    }
}
