pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The shell's one source of truth. Stored as JSON at
// ~/.config/deathknell/config.json so the CLI, the settings panel and the
// services all agree on it.
Singleton {
    id: root

    readonly property string configDir: {
        const base = Quickshell.env("XDG_CONFIG_HOME");
        return ((base && base.length > 0) ? base : (Quickshell.env("HOME") + "/.config"))
            + "/deathknell";
    }
    readonly property string path: root.configDir + "/config.json"

    property var data: ({
        bar: {
            height: 40,
            margin: 8,
            style: "hyperos",
            showMedia: true,
            showTitle: true,
            showTray: true,
            showNotifications: true,
            clock12h: true
        },
        wallpaper: {
            directory: "~/Pictures/Wallpapers",
            tool: "auto",
            current: "",
            restoreOnStart: true,
            matugen: true,
            crops: {}
        },
        theme: {
            mode: "dark",
            type: "scheme-tonal-spot",
            prefer: "saturation"
        },
        ui: {
            scale: 1.0,
            ios: false
        },
        audio: {
            step: 5
        },
        recording: {
            directory: "~/Videos/Recordings",
            screenshots: "~/Pictures/Screenshots",
            audio: false,
            framerate: 60
        },
        notifications: {
            dnd: false,
            toastTimeout: 5,
            maxHistory: 40
        }
    })
    // Convenience accessors so QML can write Config.bar.height instead of
    // Config.data.bar.height. They re-evaluate whenever `data` is replaced.
    readonly property var bar: root.data.bar || ({})
    readonly property var wallpaper: root.data.wallpaper || ({})
    readonly property var theme: root.data.theme || ({})
    readonly property var ui: root.data.ui || ({ scale: 1, ios: false })
    readonly property var audio: root.data.audio || ({})
    readonly property var recording: root.data.recording || ({})
    readonly property var notifications: root.data.notifications || ({ dnd: false, toastTimeout: 5, maxHistory: 40 })

    property bool ready: false
    property bool bootstrapped: false
    property string loadPath: ""
    property bool saving: false
    property string pendingJSON: ""

    function defaults() {
        return {
            bar: {
                height: 40,
                margin: 8,
                style: "hyperos",
                showMedia: true,
                showTitle: true,
                showTray: true,
                showNotifications: true,
                clock12h: true
            },
            wallpaper: {
                directory: "~/Pictures/Wallpapers",
                tool: "auto",
                current: "",
                restoreOnStart: true,
                matugen: true,
                crops: {}
            },
            theme: {
                mode: "dark",
                type: "scheme-tonal-spot",
                prefer: "saturation"
            },
            ui: {
                scale: 1.0,
                ios: false
            },
            audio: {
                step: 5
            },
            recording: {
                directory: "~/Videos/Recordings",
                screenshots: "~/Pictures/Screenshots",
                audio: false,
                framerate: 60
            },
            notifications: {
                dnd: false,
                toastTimeout: 5,
                maxHistory: 40
            }
        };
    }

    function isObject(v) {
        return v !== null && typeof v === "object" && !Array.isArray(v);
    }

    function merge(base, override) {
        if (override === undefined || override === null)
            return base;
        if (!root.isObject(base))
            return override;
        if (!root.isObject(override))
            return base;
        const out = {};
        for (const k in base)
            out[k] = root.merge(base[k], override[k]);
        for (const k in override)
            if (!(k in out))
                out[k] = override[k];
        return out;
    }

    function get(key, fallback) {
        let cur = root.data;
        const parts = String(key).split(".");
        for (const p of parts) {
            if (cur === null || cur === undefined)
                return fallback;
            cur = cur[p];
        }
        return cur === undefined ? fallback : cur;
    }

    function set(key, value) {
        const parts = String(key).split(".");
        const next = JSON.parse(JSON.stringify(root.data));
        let cur = next;
        for (let i = 0; i < parts.length - 1; i++) {
            if (!root.isObject(cur[parts[i]]))
                cur[parts[i]] = {};
            cur = cur[parts[i]];
        }
        cur[parts[parts.length - 1]] = value;
        root.data = next;
        root.save();
        return value;
    }

    function coerce(value) {
        if (typeof value !== "string")
            return value;
        if (value === "true")
            return true;
        if (value === "false")
            return false;
        if (value === "null")
            return null;
        if (value.length > 0 && !isNaN(Number(value)))
            return Number(value);
        return value;
    }

    function load(text) {
        let parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (e) {
            console.warn("[deathknell] invalid config.json, keeping defaults:", e);
        }
        root.data = root.merge(root.defaults(), parsed || {});
        root.ready = true;
    }

    function reload() {
        configFile.reload();
    }

    function save() {
        const json = JSON.stringify(root.data, null, 2) + "\n";
        if (writer.running) {
            root.pendingJSON = json;
            return;
        }
        root.writeNow(json);
    }

    function writeNow(json) {
        root.saving = true;
        writer.command = [
            "bash", "-c",
            "printf '%s' \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"",
            "deathknell", json, root.path
        ];
        writer.running = true;
    }

    // Create the config directory and a default file before reading it, so a
    // first launch always has somewhere to write.
    Process {
        id: bootstrap
        running: true
        command: [
            "bash", "-c",
            "mkdir -p \"$1\" && if [ ! -s \"$2\" ]; then printf '%s' \"$3\" > \"$2\"; fi",
            "deathknell", root.configDir, root.path,
            JSON.stringify(root.defaults(), null, 2) + "\n"
        ]
        onExited: {
            root.bootstrapped = true;
            root.loadPath = root.path;
        }
    }

    FileView {
        id: configFile
        path: root.loadPath
        preload: true
        watchChanges: true
        printErrors: false
        onLoaded: root.load(configFile.text())
        onFileChanged: configFile.reload()
        onLoadFailed: {
            // Ignore the empty-path failure that happens before bootstrap has
            // created/selected the real file. Only a genuine missing file
            // (non-empty path) should be replaced with defaults.
            if (!root.bootstrapped || root.loadPath.length === 0)
                return;
            root.ready = true;
            root.save();
        }
    }

    Process {
        id: writer
        onExited: {
            root.saving = false;
            if (root.pendingJSON.length > 0) {
                const next = root.pendingJSON;
                root.pendingJSON = "";
                root.writeNow(next);
            }
        }
    }
}
