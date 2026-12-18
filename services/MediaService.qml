pragma Singleton

import Quickshell
import Quickshell.Services.Mpris

// The MPRIS player the bar shows: whichever one is actually playing, else the
// first paused player, else the first player at all.
Singleton {
    id: root

    readonly property var player: {
        const list = Mpris.players.values;
        if (!list || list.length === 0)
            return null;
        return list.find(p => p.isPlaying)
            || list.find(p => p.playbackState === MprisPlaybackState.Paused)
            || list[0];
    }

    readonly property bool hasPlayer: root.player !== null
    readonly property bool playing: root.player ? root.player.isPlaying : false
    readonly property string title: root.player ? (root.player.trackTitle || "Unknown track") : ""
    readonly property string artist: root.player ? (root.player.trackArtist || "") : ""
    readonly property string album: root.player ? (root.player.trackAlbum || "") : ""
    readonly property string artUrl: root.player ? (root.player.trackArtUrl || "") : ""
    readonly property bool canPrevious: root.player ? root.player.canGoPrevious : false
    readonly property bool canNext: root.player ? root.player.canGoNext : false
    readonly property bool canToggle: root.player ? root.player.canTogglePlaying : false

    function toggle() {
        if (!root.player)
            return "no-player";
        root.player.togglePlaying();
        return "ok";
    }

    function next() {
        if (!root.player)
            return "no-player";
        root.player.next();
        return "ok";
    }

    function previous() {
        if (!root.player)
            return "no-player";
        root.player.previous();
        return "ok";
    }

    function status() {
        return JSON.stringify({
            player: root.player ? root.player.identity : "",
            title: root.title,
            artist: root.artist,
            playing: root.playing
        });
    }
}
