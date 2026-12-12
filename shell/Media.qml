pragma Singleton

// Çalan müzik: etkin MPRIS oynatıcısı ve ilerlemesi.
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    readonly property var player: {
        const list = Mpris.players.values;
        for (const p of list) if (p.isPlaying) return p;
        return list.length ? list[0] : null;
    }
    readonly property bool active: player !== null && player.trackTitle !== ""
    readonly property bool playing: player !== null && player.isPlaying
    readonly property string title: player ? player.trackTitle : ""
    readonly property string artist: player ? player.trackArtist : ""
    readonly property string art: player ? player.trackArtUrl : ""
    readonly property string source: player ? (player.identity || "") : ""
    property real progress: 0
    property real position: 0   // saniye
    property real length: 0     // saniye
    readonly property bool canSeek: player !== null && player.canSeek && length > 0

    function clock(sec) {
        const s = Math.max(0, Math.floor(sec)), m = Math.floor(s / 60), r = s % 60;
        return (m < 10 ? "0" : "") + m + ":" + (r < 10 ? "0" : "") + r;
    }
    function seek(fraction) {
        if (!canSeek) return;
        player.position = Math.max(0, Math.min(1, fraction)) * length;
        update();
    }

    function update() {
        const ok = player && player.lengthSupported && player.length > 0;
        root.length = ok ? player.length : 0;
        root.position = ok ? Math.max(0, Math.min(player.length, player.position)) : 0;
        root.progress = ok ? root.position / root.length : 0;
    }
    // position kendiliğinden bildirilmez; çalarken saniyede bir okunur.
    Timer { interval: 1000; running: root.playing; repeat: true; triggeredOnStart: true; onTriggered: root.update() }
    onPlayerChanged: update()
}
