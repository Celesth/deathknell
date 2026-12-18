pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

// Palette for the whole shell. When matugen colouring is on we read the JSON
// written by scripts/matugen.sh; otherwise (or until it exists) we fall back
// to a neutral shadcn-style palette.
Singleton {
    id: root

    property var generated: null
    property string generatedRaw: ""

    readonly property string colorsPath: Util.cacheDir + "/colors.json"
    readonly property bool useMatugen: Config.wallpaper.matugen === true && root.generated !== null

    readonly property string fontFamily: "Adwaita Sans"
    readonly property string iconFont: "JetBrainsMono Nerd Font"
    readonly property string monoFont: "JetBrainsMono Nerd Font Mono"

    readonly property int radius: 14
    readonly property int smallRadius: 10
    readonly property int barGap: 8
    readonly property real scale: {
        const s = Number(Config.ui.scale);
        return isFinite(s) ? Math.max(0.6, Math.min(2, s)) : 1;
    }

    readonly property var palette: root.useMatugen
        ? root.generated
        : (Config.theme.mode === "light" ? root.lightPalette : root.darkPalette)

    readonly property color canvas: root.palette.background
    readonly property color surface: root.palette.surfaceContainer
    readonly property color surfaceLow: root.palette.surfaceContainerLow
    readonly property color surfaceHigh: root.palette.surfaceContainerHigh
    readonly property color surfaceHighest: root.palette.surfaceContainerHighest
    readonly property color text: root.palette.onSurface
    readonly property color muted: root.palette.onSurfaceVariant
    readonly property color border: root.palette.outlineVariant
    readonly property color outline: root.palette.outline
    readonly property color accent: root.palette.primary
    readonly property color onAccent: root.palette.onPrimary
    readonly property color accentContainer: root.palette.primaryContainer
    readonly property color onAccentContainer: root.palette.onPrimaryContainer
    readonly property color secondary: root.palette.secondary
    readonly property color danger: root.palette.error
    readonly property color onDanger: root.palette.onError

    readonly property var darkPalette: ({
        background: "#09090b",
        surface: "#111113",
        surfaceContainerLow: "#0d0d10",
        surfaceContainer: "#141417",
        surfaceContainerHigh: "#1b1b1f",
        surfaceContainerHighest: "#242429",
        onSurface: "#f4f4f5",
        onSurfaceVariant: "#a1a1aa",
        outline: "#52525b",
        outlineVariant: "#27272a",
        primary: "#fafafa",
        onPrimary: "#09090b",
        primaryContainer: "#27272a",
        onPrimaryContainer: "#fafafa",
        secondary: "#a1a1aa",
        onSecondary: "#09090b",
        secondaryContainer: "#27272a",
        onSecondaryContainer: "#fafafa",
        tertiary: "#d4d4d8",
        error: "#f87171",
        onError: "#180606"
    })

    readonly property var lightPalette: ({
        background: "#fafafa",
        surface: "#ffffff",
        surfaceContainerLow: "#ffffff",
        surfaceContainer: "#ffffff",
        surfaceContainerHigh: "#f4f4f5",
        surfaceContainerHighest: "#e4e4e7",
        onSurface: "#18181b",
        onSurfaceVariant: "#71717a",
        outline: "#a1a1aa",
        outlineVariant: "#e4e4e7",
        primary: "#18181b",
        onPrimary: "#fafafa",
        primaryContainer: "#e4e4e7",
        onPrimaryContainer: "#18181b",
        secondary: "#71717a",
        onSecondary: "#fafafa",
        secondaryContainer: "#e4e4e7",
        onSecondaryContainer: "#18181b",
        tertiary: "#3f3f46",
        error: "#dc2626",
        onError: "#ffffff"
    })

    function apply(text) {
        if (text === root.generatedRaw)
            return;
        try {
            const parsed = JSON.parse(text);
            if (!parsed || !parsed.primary || !parsed.surfaceContainer)
                return;
            root.generatedRaw = text;
            root.generated = parsed;
        } catch (e) {
            console.warn("[deathknell] could not parse matugen colors:", e);
        }
    }

    function alpha(c, a) {
        if (c === undefined || c === null)
            return "transparent";
        return Qt.rgba(c.r, c.g, c.b, Math.max(0, Math.min(1, a)));
    }

    function mix(a, b, t) {
        const f = Math.max(0, Math.min(1, t));
        return Qt.rgba(
            a.r + (b.r - a.r) * f,
            a.g + (b.g - a.g) * f,
            a.b + (b.b - a.b) * f,
            1
        );
    }

    FileView {
        id: colorsFile
        path: root.colorsPath
        preload: true
        watchChanges: true
        printErrors: false
        onFileChanged: colorsFile.reload()
        onLoaded: root.apply(colorsFile.text())
    }
}
