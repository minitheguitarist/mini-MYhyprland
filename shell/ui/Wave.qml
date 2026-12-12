// Dalgalı ilerleme çizgisi: çalınan kısım akan bir dalga, kalan kısım düz ince çizgi, arada küçük bir tutamak.
// Çalarken dalga akar; duraklatınca düzleşir. Görünmüyorken ya da duraklamışken çizim yapılmaz.
import QtQuick
import qs

Item {
    id: root
    property real progress: 0          // 0–1
    property bool playing: false
    property color tint: Tokens.color("accent.primary")
    property color track: Tokens.color("text.tertiary")
    property real wavelength: 13
    property real maxAmplitude: 2.3
    property real stroke: 2
    property real thumb: 3.2
    property real speed: 0.16

    implicitWidth: 90
    implicitHeight: 14

    // İlerleme saniyede bir güncellenir; aradaki adım yumuşatılır.
    property real shown: progress
    Behavior on shown { NumberAnimation { duration: 1000 } }
    property real amplitude: playing ? maxAmplitude : 0
    Behavior on amplitude { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }
    property real phase: 0

    onShownChanged: canvas.requestPaint()
    onAmplitudeChanged: canvas.requestPaint()
    onTintChanged: canvas.requestPaint()
    onTrackChanged: canvas.requestPaint()

    Timer {
        interval: 33; repeat: true
        running: root.playing && root.visible
        onTriggered: { root.phase = (root.phase + root.speed) % (Math.PI * 2); canvas.requestPaint(); }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const pad = root.thumb + 1, w = width - pad * 2, mid = height / 2;
            const px = pad + w * Math.max(0, Math.min(1, root.shown));
            ctx.lineCap = "round"; ctx.lineJoin = "round";
            // kalan kısım
            ctx.strokeStyle = Qt.rgba(root.track.r, root.track.g, root.track.b, 0.55);
            ctx.lineWidth = root.stroke * 0.75;
            ctx.beginPath(); ctx.moveTo(Math.min(px + root.thumb + 2, width - pad), mid); ctx.lineTo(width - pad, mid); ctx.stroke();
            // çalınan kısım: uçlarda sönen dalga
            ctx.strokeStyle = root.tint;
            ctx.lineWidth = root.stroke;
            ctx.beginPath();
            for (let x = pad; x <= px; x += 1) {
                const edge = Math.min(1, (x - pad) / 6, (px - x) / 6);
                const y = mid + root.amplitude * Math.max(0, edge) * Math.sin((x / root.wavelength) * Math.PI * 2 - root.phase);
                if (x === pad) ctx.moveTo(x, y); else ctx.lineTo(x, y);
            }
            ctx.stroke();
            // tutamak
            ctx.fillStyle = root.tint;
            ctx.beginPath(); ctx.arc(px, mid, root.thumb, 0, Math.PI * 2); ctx.fill();
        }
    }
}
