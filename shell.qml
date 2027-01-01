import Quickshell
import Quickshell.Services.Notifications
import qs.modules.bar
import qs.modules.wallpaper
import qs.modules.settings
import qs.modules.notifications
import qs.modules.launcher
import qs.modules.quicktiles
import qs.services
import qs.ipc

ShellRoot {
    // Owns org.freedesktop.Notifications. Tracked notifications survive shell
    // reloads; NotificationService keeps the history/toast copies.
    NotificationServer {
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        onNotification: notification => NotificationService.receive(notification)
    }

    Variants {
        model: Quickshell.screens
        Bar {}
    }

    Variants {
        model: Quickshell.screens
        CaelestiaBar {}
    }

    Variants {
        model: Quickshell.screens
        WallpaperSelector {}
    }

    Variants {
        model: Quickshell.screens
        SettingsPanel {}
    }

    Variants {
        model: Quickshell.screens
        NotificationPanel {}
    }

    Variants {
        model: Quickshell.screens
        NotificationToasts {}
    }

    Variants {
        model: Quickshell.screens
        TrayMenu {}
    }

    Variants {
        model: Quickshell.screens
        Launcher {}
    }

    Variants {
        model: Quickshell.screens
        QuickTilesPanel {}
    }

    Variants {
        model: Quickshell.screens
        QuickTilesGesture {}
    }

    Ipc {}
}
