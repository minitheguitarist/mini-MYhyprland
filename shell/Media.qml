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
    property real progress: 0

    function update() {
        root.progress = (player && player.lengthSupported && player.length > 0)
            ? Math.max(0, Math.min(1, player.position / player.length)) : 0;
    }
    // position kendiliğinden bildirilmez; çalarken saniyede bir okunur.
    Timer { interval: 1000; running: root.playing; repeat: true; triggeredOnStart: true; onTriggered: root.update() }
    onPlayerChanged: update()
}
