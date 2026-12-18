pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.services

// Screen recording (wf-recorder) and screenshots (grim + slurp).
Singleton {
    id: root

    property bool active: false
    property string mode: ""
    property string output: ""
    property string lastScreenshot: ""
    property string lastError: ""
    property bool stopRequested: false
    property double startedAt: 0
    property int elapsed: 0

    function start(modeArg, audioArg) {
        if (root.active)
            return "already-recording";

        let mode = String(modeArg || "screen");
        if (mode !== "region")
            mode = "screen";

        let withAudio;
        if (audioArg === undefined || audioArg === null || audioArg === ""
                || audioArg === "config")
            withAudio = Config.recording.audio === true;
        else
            withAudio = (audioArg === true || audioArg === "true"
                || audioArg === "1" || audioArg === "yes");

        const file = Util.expand(Config.recording.directory)
            + "/deathknell-" + Util.stamp() + ".mp4";

        root.mode = mode;
        root.output = file;
        root.lastError = "";
        root.stopRequested = false;
        root.active = true;
        root.startedAt = Date.now();
        root.elapsed = 0;

        recorder.command = [
            "bash", Util.scriptDir + "/record.sh",
            file, mode, String(Config.recording.framerate),
            withAudio ? "true" : "false"
        ];
        recorder.running = true;
        return "recording " + file;
    }

    function stop() {
        if (!root.active)
            return "not-recording";
        root.stopRequested = true;
        if (recorder.running)
            recorder.signal(2);
        return "stopping";
    }

    function status() {
        return JSON.stringify({
            active: root.active,
            mode: root.mode,
            elapsed: root.elapsed,
            output: root.output,
            lastScreenshot: root.lastScreenshot,
            error: root.lastError
        });
    }

    function screenshot(modeArg) {
        let mode = String(modeArg || "full");
        if (mode !== "region")
            mode = "full";
        const file = Util.expand(Config.recording.screenshots)
            + "/deathknell-" + Util.stamp() + ".png";
        root.lastScreenshot = file;
        shot.command = [
            "bash", Util.scriptDir + "/screenshot.sh", file, mode
        ];
        shot.running = true;
        return file;
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: root.elapsed = Math.floor((Date.now() - root.startedAt) / 1000)
    }

    Process {
        id: recorder
        onStarted: {
            root.active = true;
            root.startedAt = Date.now();
            root.elapsed = 0;
        }
        onExited: {
            if (!root.stopRequested && exitCode !== 0)
                root.lastError = "wf-recorder exited with code " + exitCode;
            else
                root.lastError = "";
            root.stopRequested = false;
            root.active = false;
            root.mode = "";
        }
    }

    Process {
        id: shot
        stderr: StdioCollector {
            onStreamFinished: {
                const t = text.trim();
                if (t.length > 0)
                    root.lastError = t;
            }
        }
    }
}
