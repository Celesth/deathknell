pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

// Default output volume through wpctl (PipeWire / WirePlumber).
Singleton {
    id: root

    property real volume: 0.0
    property bool muted: false
    property bool present: false
    property string sink: ""

    readonly property int percent: Math.round(root.volume * 100)
    readonly property string icon: {
        if (!root.present)
            return "󰝟";
        if (root.muted || root.volume <= 0.001)
            return "󰝟";
        if (root.volume < 0.35)
            return "󰕿";
        if (root.volume < 0.7)
            return "󰖀";
        return "󰕾";
    }

    function refresh() {
        root.poll();
    }

    function poll() {
        if (getter.running)
            return;
        getter.command = ["bash", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null"];
        getter.running = true;
    }

    function parse(text) {
        const t = String(text || "");
        const m = t.match(/Volume:\s*([0-9.]+)/);
        root.present = m !== null;
        if (m)
            root.volume = Math.max(0, Math.min(1.5, parseFloat(m[1])));
        root.muted = /\[MUTED\]/.test(t);
    }

    function setVolume(v) {
        const n = Number(v);
        if (!isFinite(n))
            return;
        const clamped = Math.max(0, Math.min(1.5, n));
        root.volume = clamped;
        setter.command = [
            "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@",
            Math.round(clamped * 100) + "%"
        ];
        setter.running = true;
    }

    function setPercent(p) {
        const n = Number(p);
        if (!isFinite(n))
            return;
        root.setVolume(n / 100);
    }

    function adjust(delta) {
        const d = Number(delta);
        if (!isFinite(d) || d === 0)
            return;
        root.volume = Math.max(0, Math.min(1.5, root.volume + d / 100));
        setter.command = [
            "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@",
            Math.abs(Math.round(d)) + "%" + (d > 0 ? "+" : "-")
        ];
        setter.running = true;
    }

    function toggleMute() {
        root.muted = !root.muted;
        setter.command = ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"];
        setter.running = true;
        return root.muted;
    }

    function status() {
        return JSON.stringify({
            volume: root.percent,
            muted: root.muted,
            present: root.present,
            sink: root.sink
        });
    }

    Component.onCompleted: root.poll()

    Timer {
        interval: 1500
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.poll()
    }

    Process {
        id: getter
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: setter
        onExited: refreshTimer.restart()
    }

    Timer {
        id: refreshTimer
        interval: 120
        onTriggered: root.poll()
    }
}
