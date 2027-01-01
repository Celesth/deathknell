pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

// Wallpaper state: the directory, the files in it, the current pick and the
// calls to the system backend (awww / hyprpaper / swaybg) plus matugen.
Singleton {
    id: root

    readonly property string directory: Config.wallpaper.directory || "~/Pictures/Wallpapers"
    readonly property string directoryExpanded: Util.expand(root.directory)
    readonly property string currentPath: Config.wallpaper.current || ""
    readonly property bool matugenEnabled: Config.wallpaper.matugen === true
    readonly property string configuredTool: Config.wallpaper.tool || "auto"
    readonly property string effectiveTool: root.configuredTool === "auto"
        ? (root.detectedTool || "auto")
        : root.configuredTool

    property var files: []
    property bool listLoaded: false
    property bool currentLoaded: false
    property bool restored: false
    property string detectedTool: ""
    property string systemWallpaper: ""
    property string lastMessage: ""
    property bool refreshing: false
    property bool refreshPending: false
    property string pendingApply: ""
    property string pendingMatugen: ""
    property string pendingCropApply: ""
    property string cropSource: ""
    property string cropOutput: ""

    readonly property real screenAspect: {
        const screens = Quickshell.screens;
        if (screens.length === 0 || screens[0].height <= 0)
            return 16 / 9;
        return screens[0].width / screens[0].height;
    }
    readonly property string cropCacheDir: {
        const base = Quickshell.env("XDG_CACHE_HOME");
        return ((base && base.length > 0) ? base : (Quickshell.env("HOME") + "/.cache"))
            + "/deathknell/crops";
    }

    function tryRestore() {
        if (root.restored || !Config.ready || !root.listLoaded || !root.currentLoaded)
            return;
        root.restored = true;
        if (!Config.wallpaper.restoreOnStart)
            return;

        const configured = Config.wallpaper.current;
        if (!configured && root.systemWallpaper.startsWith("/")) {
            // Adopt what awww is already showing instead of fighting it.
            Config.set("wallpaper.current", root.systemWallpaper);
            if (root.matugenEnabled)
                root.runMatugen(root.systemWallpaper);
            return;
        }

        let pick = configured;
        if (!pick) {
            pick = root.files.find(p => Util.basename(p).toLowerCase() === "default-wallpaper.png")
                || root.files[0] || "";
            if (pick.length > 0)
                Config.set("wallpaper.current", pick);
        }
        if (pick.length === 0)
            return;

        const abs = Util.expand(pick);
        if (abs === root.systemWallpaper && !root.hasCrop(pick)) {
            // Already on screen: don't fight the backend with a redundant set.
            if (root.matugenEnabled)
                root.runMatugen(pick);
            return;
        }

        root.applyConfigured(pick);
        if (root.matugenEnabled)
            root.runMatugen(pick);
    }

    function refresh() {
        if (lister.running) {
            root.refreshPending = true;
            return;
        }
        root.refreshing = true;
        lister.command = [
            "bash", "-c",
            "d=\"$1\"; [ -d \"$d\" ] || exit 0; find \"$d\" -maxdepth 1 -type f "
                + "\\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' "
                + "-o -iname '*.webp' -o -iname '*.gif' -o -iname '*.bmp' "
                + "-o -iname '*.avif' \\) -print | sort",
            "deathknell", root.directoryExpanded
        ];
        lister.running = true;
    }

    function detectTool() {
        detectProc.running = true;
    }

    function probeCurrent() {
        currentProbe.running = true;
    }

    function runMatugen(path) {
        if (!root.matugenEnabled || !path)
            return;
        const abs = Util.expand(path);
        if (matugenProc.running) {
            root.pendingMatugen = abs;
            return;
        }
        matugenProc.command = [
            "bash", Util.scriptDir + "/matugen.sh", abs,
            Config.theme.mode, Config.theme.type, Config.theme.prefer,
            Config.ui.ios === true ? "monochrome" : "color"
        ];
        matugenProc.running = true;
    }

    function applyWallpaper(path) {
        if (!path)
            return;
        const abs = Util.expand(path);
        if (applyProc.running) {
            root.pendingApply = abs;
            return;
        }
        applyProc.command = [
            "bash", Util.scriptDir + "/wallpaper-set.sh", abs, root.configuredTool
        ];
        applyProc.running = true;
    }

    function crops() {
        return Config.wallpaper.crops || ({});
    }

    function cropFor(path) {
        const c = root.crops()[path];
        if (!c)
            return { x: 0, y: 0 };
        return {
            x: Math.max(-1, Math.min(1, Number(c.x) || 0)),
            y: Math.max(-1, Math.min(1, Number(c.y) || 0))
        };
    }

    function hasCrop(path) {
        const c = root.cropFor(path);
        return Math.abs(c.x) > 0.001 || Math.abs(c.y) > 0.001;
    }

    function setCrop(path, x, y) {
        if (path === undefined || path === null || String(path).trim().length === 0)
            return "error: no wallpaper given";
        const abs = Util.expand(String(path).trim());
        const ox = Math.round(Math.max(-1, Math.min(1, Number(x) || 0)) * 1000) / 1000;
        const oy = Math.round(Math.max(-1, Math.min(1, Number(y) || 0)) * 1000) / 1000;
        const next = {};
        const old = root.crops();
        for (const k in old)
            next[k] = old[k];
        if (Math.abs(ox) < 0.001 && Math.abs(oy) < 0.001)
            delete next[abs];
        else
            next[abs] = { x: ox, y: oy };
        Config.set("wallpaper.crops", next);
        return "ok";
    }

    function clearCrop(path) {
        return root.setCrop(path, 0, 0);
    }

    // Apply the cropped render when the wallpaper has a saved framing, otherwise
    // send the original straight to the backend.
    function applyConfigured(path) {
        if (!path)
            return;
        const abs = Util.expand(path);
        if (!root.hasCrop(abs)) {
            root.applyWallpaper(abs);
            return;
        }
        if (cropProc.running) {
            root.pendingCropApply = abs;
            return;
        }
        const c = root.cropFor(abs);
        root.cropSource = abs;
        root.cropOutput = "";
        const screens = Quickshell.screens;
        const target = (screens.length > 0 && screens[0].height > 0)
            ? screens[0].width + "x" + screens[0].height
            : "16x9";
        cropProc.command = [
            "bash", Util.scriptDir + "/wallpaper-crop.sh", abs,
            String(c.x), String(c.y), target, root.cropCacheDir
        ];
        cropProc.running = true;
    }

    function setWallpaper(path) {
        if (path === undefined || path === null || String(path).trim().length === 0)
            return "error: no wallpaper given";

        let p = String(path).trim();
        if (/^\d+$/.test(p)) {
            const i = parseInt(p, 10);
            if (i < 0 || i >= root.files.length)
                return "error: index out of range (0-" + Math.max(0, root.files.length - 1) + ")";
            p = root.files[i];
        }

        p = Util.expand(p);
        if (!p.startsWith("/")) {
            if (p.indexOf("/") === -1)
                p = root.directoryExpanded + "/" + p;
            else
                return "error: path must be absolute or a file name";
        }

        const previous = root.currentPath;
        Config.set("wallpaper.current", p);
        root.applyConfigured(p);
        if (p !== previous)
            root.runMatugen(p);
        return "ok " + p;
    }

    function next() {
        if (root.files.length === 0)
            return "error: no wallpapers";
        let i = root.files.indexOf(root.currentPath);
        i = (i + 1) % root.files.length;
        return root.setWallpaper(root.files[i]);
    }

    function prev() {
        if (root.files.length === 0)
            return "error: no wallpapers";
        let i = root.files.indexOf(root.currentPath);
        i = i <= 0 ? root.files.length - 1 : i - 1;
        return root.setWallpaper(root.files[i]);
    }

    function random() {
        if (root.files.length === 0)
            return "error: no wallpapers";
        if (root.files.length === 1)
            return root.setWallpaper(root.files[0]);
        let pick = root.files[Math.floor(Math.random() * root.files.length)];
        if (pick === root.currentPath)
            pick = root.files[(root.files.indexOf(pick) + 1) % root.files.length];
        return root.setWallpaper(pick);
    }

    function setDirectory(dir) {
        if (!dir)
            return root.directory;
        Config.set("wallpaper.directory", String(dir));
        root.refresh();
        return Config.wallpaper.directory;
    }

    function setTool(tool) {
        const allowed = ["auto", "awww", "hyprpaper", "swaybg"];
        if (tool === undefined || tool === null || String(tool).length === 0)
            return root.effectiveTool;
        const t = String(tool);
        if (allowed.indexOf(t) === -1)
            return "error: tool must be one of " + allowed.join(", ");
        Config.set("wallpaper.tool", t);
        root.detectTool();
        if (root.currentPath)
            root.applyConfigured(root.currentPath);
        return t;
    }

    function setMatugen(value) {
        let on;
        if (value === true || value === "true" || value === "on" || value === "1")
            on = true;
        else if (value === false || value === "false" || value === "off" || value === "0")
            on = false;
        else
            on = !root.matugenEnabled;

        Config.set("wallpaper.matugen", on);
        if (on)
            root.runMatugen(root.currentPath);
        return on ? "on" : "off";
    }

    function setIosMode(value) {
        let on;
        if (value === true || value === "true" || value === "on" || value === "1")
            on = true;
        else if (value === false || value === "false" || value === "off" || value === "0")
            on = false;
        else
            on = Config.ui.ios !== true;

        Config.set("ui.ios", on);
        if (root.matugenEnabled)
            root.runMatugen(root.currentPath);
        return on ? "on" : "off";
    }

    function setBarStyle(value) {
        let style = String(value || "").toLowerCase();
        if (style === "sidebar" || style === "vertical")
            style = "caelestia";
        if (style === "shelf" || style === "top")
            style = "hyperos";
        if (style === "" || style === "toggle")
            style = Config.bar.style === "caelestia" ? "hyperos" : "caelestia";
        if (style !== "hyperos" && style !== "caelestia")
            return "error: bar style must be hyperos, caelestia or toggle";
        Config.set("bar.style", style);
        return style;
    }

    function setThemeMode(value) {
        let mode = String(value || "").toLowerCase();
        if (mode === "toggle")
            mode = Config.theme.mode === "dark" ? "light" : "dark";
        if (mode !== "dark" && mode !== "light")
            return "error: mode must be dark, light or toggle";
        Config.set("theme.mode", mode);
        if (root.matugenEnabled)
            root.runMatugen(root.currentPath);
        return mode;
    }

    function list() {
        return root.files.join("\n");
    }

    Component.onCompleted: {
        root.refresh();
        root.detectTool();
        root.probeCurrent();
    }

    Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready)
                root.tryRestore();
        }
    }

    Process {
        id: lister
        stdout: StdioCollector {
            onStreamFinished: {
                const raw = text.trim();
                root.files = raw.length === 0
                    ? []
                    : raw.split("\n").filter(p => p.length > 0);
                root.listLoaded = true;
                root.tryRestore();
            }
        }
        onExited: {
            root.refreshing = false;
            root.listLoaded = true;
            if (root.refreshPending) {
                root.refreshPending = false;
                root.refresh();
            }
            root.tryRestore();
        }
    }

    Process {
        id: detectProc
        command: ["bash", Util.scriptDir + "/wallpaper-set.sh", "--detect"]
        stdout: StdioCollector {
            onStreamFinished: root.detectedTool = text.trim()
        }
    }

    Process {
        id: currentProbe
        command: ["bash", Util.scriptDir + "/wallpaper-current.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.systemWallpaper = text.trim()
        }
        onExited: {
            root.currentLoaded = true;
            root.tryRestore();
        }
    }

    Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: root.lastMessage = text.trim()
        }
        onExited: {
            if (root.pendingApply.length > 0) {
                const p = root.pendingApply;
                root.pendingApply = "";
                root.applyWallpaper(p);
            }
        }
    }

    Process {
        id: cropProc
        stdout: StdioCollector {
            id: cropStdout
            onStreamFinished: root.cropOutput = text.trim()
        }
        onExited: {
            const source = root.cropSource;
            const produced = cropStdout.text.trim();
            const out = produced.length > 0 ? produced : source;
            root.cropSource = "";
            root.cropOutput = "";
            if (root.pendingCropApply.length > 0) {
                const next = root.pendingCropApply;
                root.pendingCropApply = "";
                root.applyConfigured(next);
            } else if (source.length > 0) {
                root.applyWallpaper(out);
            }
        }
    }

    Process {
        id: matugenProc
        onExited: {
            if (root.pendingMatugen.length > 0) {
                const p = root.pendingMatugen;
                root.pendingMatugen = "";
                root.runMatugen(p);
            }
        }
    }
}
