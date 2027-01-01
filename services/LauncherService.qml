pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

// App index for the SUPER launcher. Reads XDG desktop entries once through
// Quickshell's DesktopEntries, scores them against the typed query, and asks
// Hyprland for the cursor position so the overlay can open under the pointer.
Singleton {
    id: root

    // All launchable desktop entries, alphabetically. Plain objects wrapping
    // the DesktopEntry so search fields are pre-lowercased and cheap to scan
    // and icon paths are resolved once instead of per open/delegate.
    property var apps: []
    // Prebuilt empty-query results and a one-entry query cache, mirroring
    // Caelestia's preloaded app index so opening the drawer never rescans
    // desktop entries or reallocates the full grid model.
    property var allResults: []
    property string cachedQuery: ""
    property var cachedResults: []
    property var cachedApps: null
    // True while `hyprctl cursorpos` is being queried for an open request.
    property bool locatingCursor: false
    // Whether the result of the in-flight cursor query should open the
    // launcher (cleared by a close before the query returns).
    property bool pendingOpen: false

    function refreshApps() {
        const raw = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const seen = {};
        const list = [];
        for (let i = 0; i < raw.length; i++) {
            const e = raw[i];
            if (!e || e.noDisplay === true)
                continue;
            const name = String(e.name || "").trim();
            if (name.length === 0)
                continue;
            const id = String(e.id || name);
            if (seen[id])
                continue;
            seen[id] = true;
            const keywords = Array.isArray(e.keywords) ? e.keywords.join(" ") : String(e.keywords || "");
            const generic = String(e.genericName || "");
            const comment = String(e.comment || "");
            list.push({
                entry: e,
                id: id,
                name: name,
                genericName: generic,
                comment: comment,
                icon: String(e.icon || ""),
                iconSource: Util.iconSource(String(e.icon || "")),
                keywords: keywords,
                nameLower: name.toLowerCase(),
                genericLower: generic.toLowerCase(),
                keywordsLower: keywords.toLowerCase(),
                idLower: id.toLowerCase(),
                haystack: (name + " " + generic + " " + keywords + " " + id).toLowerCase()
            });
        }
        list.sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }));
        root.allResults = list.map((app, i) => ({ app: app, appIndex: i, score: 0 }));
        root.apps = list;
    }

    function isSubsequence(needle, hay) {
        let i = 0;
        for (let j = 0; j < hay.length && i < needle.length; j++)
            if (hay[j] === needle[i])
                i++;
        return i === needle.length;
    }

    // Returns [{app, appIndex, score}] sorted best-first. With an empty query
    // every app is returned in index order (the cloud uses that to show all
    // icons at rest).
    function search(query) {
        const q = String(query || "").trim().toLowerCase();
        const list = root.apps;
        if (q.length === 0)
            return root.allResults;
        if (q === root.cachedQuery && root.cachedApps === list)
            return root.cachedResults;

        const out = [];
        for (let i = 0; i < list.length; i++) {
            const app = list[i];
            const name = app.nameLower;
            const generic = app.genericLower;
            let score = -1;

            if (name === q)
                score = 1000;
            else if (name.startsWith(q))
                score = 900 - name.length * 0.5;
            else if (name.split(/[\s\-_./]+/).some(w => w.startsWith(q)))
                score = 820 - name.length * 0.5;
            else if (name.indexOf(q) !== -1)
                score = 700 - name.length * 0.5;
            else if (generic.startsWith(q))
                score = 600 - generic.length * 0.2;
            else if (generic.indexOf(q) !== -1)
                score = 520;
            else if (app.keywordsLower.indexOf(q) !== -1)
                score = 420;
            else if (app.idLower.indexOf(q) !== -1)
                score = 360;
            else if (q.length >= 2 && root.isSubsequence(q, name))
                score = 200 - name.length * 0.2;

            if (score >= 0)
                out.push({ app: app, appIndex: i, score: score });
        }
        out.sort((a, b) => b.score - a.score
            || a.app.name.localeCompare(b.app.name, undefined, { sensitivity: "base" }));
        root.cachedQuery = q;
        root.cachedApps = list;
        root.cachedResults = out;
        return out;
    }

    function launch(app) {
        if (!app || !app.entry)
            return false;
        try {
            app.entry.execute();
        } catch (e) {
            console.warn("[launcher] execute failed, trying command:", e);
            const cmd = app.entry.command;
            if (cmd && cmd.length > 0)
                Quickshell.execDetached(cmd);
        }
        UiState.closeLauncher();
        return true;
    }

    function requestOpen() {
        if (UiState.launcherOpen) {
            root.pendingOpen = false;
            UiState.closeLauncher();
            return "closed";
        }
        // The index is built once at shell startup and refreshed on
        // DesktopEntries changes; opening only toggles the already-warm UI.
        if (root.apps.length === 0)
            root.refreshApps();
        root.pendingOpen = true;
        if (!cursorProc.running) {
            root.locatingCursor = true;
            cursorProc.running = true;
        }
        return "opening";
    }

    function requestClose() {
        root.pendingOpen = false;
        UiState.closeLauncher();
        return "closed";
    }

    function parseCursor(raw) {
        const text = String(raw || "");
        const nl = text.indexOf("\n");
        const first = nl === -1 ? text : text.slice(0, nl);
        const mt = /(-?\d+(?:\.\d+)?)\s*,\s*(-?\d+(?:\.\d+)?)/.exec(first);
        let gx = mt ? parseFloat(mt[1]) : NaN;
        let gy = mt ? parseFloat(mt[2]) : NaN;

        let monitors = null;
        if (nl !== -1) {
            try {
                monitors = JSON.parse(text.slice(nl + 1));
            } catch (e) {
                monitors = null;
            }
        }

        let screenName = "";
        let localX = NaN;
        let localY = NaN;
        if (Array.isArray(monitors) && isFinite(gx) && isFinite(gy)) {
            const mon = monitors.find(m => gx >= m.x && gx < m.x + m.width
                    && gy >= m.y && gy < m.y + m.height)
                || monitors.find(m => m.focused)
                || monitors[0];
            if (mon) {
                screenName = String(mon.name || "");
                localX = gx - mon.x;
                localY = gy - mon.y;
            }
        }
        if (screenName.length === 0 || !isFinite(localX) || !isFinite(localY)) {
            screenName = UiState.focusedScreenName();
            const scr = Quickshell.screens.find(s => s.name === screenName)
                || Quickshell.screens[0];
            localX = scr ? scr.width / 2 : 0;
            localY = scr ? scr.height / 2 : 0;
        }
        if (!root.pendingOpen)
            return;
        root.pendingOpen = false;
        UiState.openLauncher(screenName, localX, localY);
    }

    Connections {
        target: DesktopEntries

        function onApplicationsChanged() {
            root.refreshApps();
        }
    }

    Component.onCompleted: root.refreshApps()

    // One process gathers both the pointer position ("x, y") and monitor
    // geometry so a multi-monitor layout maps the pointer into screen-local
    // coordinates.
    Process {
        id: cursorProc
        command: ["bash", "-c", "hyprctl cursorpos 2>/dev/null; hyprctl -j monitors 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.parseCursor(text)
        }
        onExited: root.locatingCursor = false
    }
}
