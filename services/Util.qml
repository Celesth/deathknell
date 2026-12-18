pragma Singleton

import Quickshell

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string cacheRoot: {
        const base = Quickshell.env("XDG_CACHE_HOME");
        return (base && base.length > 0) ? base : (root.home + "/.cache");
    }
    readonly property string cacheDir: root.cacheRoot + "/deathknell"
    readonly property string scriptDir: Quickshell.shellDir + "/scripts"

    function expand(path) {
        if (!path)
            return "";
        if (path === "~")
            return root.home;
        if (path.startsWith("~/"))
            return root.home + path.slice(1);
        return path;
    }

    function fileUrl(path) {
        if (!path)
            return "";
        if (path.startsWith("file://") || path.startsWith("http://")
                || path.startsWith("https://") || path.startsWith("data:"))
            return path;
        return "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    // Resolve a desktop icon name or path to an Image source.
    function iconSource(name) {
        if (!name)
            return "";
        if (name.startsWith("/"))
            return root.fileUrl(name);
        if (name.startsWith("file://") || name.startsWith("image://"))
            return name;
        return Quickshell.iconPath(name, "");
    }

    function basename(path) {        if (!path)
            return "";
        const i = path.lastIndexOf("/");
        return i === -1 ? path : path.slice(i + 1);
    }

    function dirname(path) {
        if (!path)
            return "";
        const i = path.lastIndexOf("/");
        return i <= 0 ? "/" : path.slice(0, i);
    }

    function stamp() {
        const d = new Date();
        const p = n => String(n).padStart(2, "0");
        return d.getFullYear() + "-" + p(d.getMonth() + 1) + "-" + p(d.getDate())
            + "_" + p(d.getHours()) + "-" + p(d.getMinutes()) + "-" + p(d.getSeconds());
    }

    function clock(seconds) {
        const s = Math.max(0, Math.floor(seconds));
        const m = Math.floor(s / 60);
        const h = Math.floor(m / 60);
        const p = n => String(n).padStart(2, "0");
        return h > 0 ? (h + ":" + p(m % 60) + ":" + p(s % 60))
                     : (p(m) + ":" + p(s % 60));
    }
}
