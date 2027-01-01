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
    readonly property bool ios: Config.ui.ios === true
    readonly property bool lightTheme: Config.theme.mode === "light"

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

    readonly property var rawPalette: root.useMatugen
        ? root.generated
        : (root.lightTheme ? root.lightPalette : root.darkPalette)
    // iOS UI mode keeps the palette strictly monochrome. The generator already
    // switches matugen to scheme-monochrome; this also guarantees the shell
    // never flashes a colourful palette while matugen is still running.
    readonly property var palette: root.ios ? root.monochrome(root.rawPalette) : root.rawPalette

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
    // Note: QML treats names like "onAccent" as signal-handler syntax and
    // silently drops their bindings, so the ink colours use explicit names.
    readonly property color accentText: root.palette.onPrimary
    readonly property color accentContainer: root.palette.primaryContainer
    readonly property color accentContainerText: root.palette.onPrimaryContainer
    readonly property color secondary: root.palette.secondary
    readonly property color tertiary: root.palette.tertiary || root.palette.secondary
    readonly property color danger: root.palette.error
    readonly property color dangerText: root.palette.onError

    // HyperOS shelf by default, iOS capsules in iOS mode, or the optional
    // Caelestia-style vertical sidebar (ui.ios always wins).
    readonly property string barStyle: root.ios
        ? "ios"
        : (Config.bar.style === "caelestia" ? "caelestia" : "hyperos")

    // iOS design tokens (see IosComponents.kt): grouped flat cards, plain
    // monochrome glyphs, liquid-glass capsules, wide green switch and
    // sliding segmented controls.
    readonly property color grouped: root.ios
        ? (root.lightTheme ? root.palette.surfaceContainerLowest : root.palette.surfaceContainerLow)
        : root.surface
    readonly property color iosFill: root.lightTheme
        ? root.alpha("#767680", 0.12)
        : root.alpha("#767680", 0.24)
    readonly property color iosSegmentTrack: root.iosFill
    readonly property color iosSegmentPill: root.lightTheme ? "#ffffff" : "#636366"
    readonly property color iosSegmentLabel: root.lightTheme ? "#000000" : "#ffffff"
    readonly property color iosGreen: root.lightTheme ? "#34C759" : "#30D158"
    readonly property color iosSwitchOff: root.lightTheme
        ? root.alpha("#8E8E93", 0.24)
        : root.alpha("#8E8E93", 0.36)
    readonly property color iosGlass: root.lightTheme
        ? Qt.rgba(1, 1, 1, 0.62)
        : Qt.rgba(0.11, 0.11, 0.12, 0.66)
    readonly property color iosGlassStrong: root.lightTheme
        ? Qt.rgba(1, 1, 1, 0.86)
        : Qt.rgba(0.11, 0.11, 0.12, 0.88)
    readonly property color iosGlassBorder: root.lightTheme
        ? Qt.rgba(1, 1, 1, 0.92)
        : Qt.rgba(1, 1, 1, 0.24)
    readonly property color iosSheenTop: Qt.rgba(1, 1, 1, root.lightTheme ? 0.30 : 0.14)
    readonly property color iosSheenBottom: Qt.rgba(0, 0, 0, root.lightTheme ? 0.03 : 0.12)
    readonly property color iosSeparator: root.alpha(root.palette.outline,
        root.lightTheme ? 0.35 : 0.45)
    readonly property color barSurface: root.ios ? root.iosGlass : root.alpha(root.surface, 0.82)
    readonly property color barBorder: root.ios ? root.iosGlassBorder : root.alpha(root.border, 0.7)

    readonly property var darkPalette: ({
        background: "#09090b",
        surface: "#111113",
        surfaceContainerLow: "#0d0d10",
        surfaceContainer: "#141417",
        surfaceContainerHigh: "#1b1b1f",
        surfaceContainerHighest: "#242429",
        surfaceVariant: "#27272a",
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
        surfaceVariant: "#e4e4e7",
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

    function toGray(value) {
        if (typeof value !== "string" || value.charAt(0) !== "#"
                || (value.length !== 7 && value.length !== 9))
            return value;
        const r = parseInt(value.substr(1, 2), 16);
        const g = parseInt(value.substr(3, 2), 16);
        const b = parseInt(value.substr(5, 2), 16);
        if (isNaN(r) || isNaN(g) || isNaN(b))
            return value;
        const y = Math.round(0.299 * r + 0.587 * g + 0.114 * b);
        const hex = y.toString(16).padStart(2, "0");
        return "#" + hex + hex + hex + (value.length === 9 ? value.substr(7, 2) : "");
    }

    function monochrome(p) {
        if (!p)
            return p;
        const out = {};
        for (const k in p)
            out[k] = root.toGray(p[k]);
        return out;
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
