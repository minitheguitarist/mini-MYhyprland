// İlerleme çizgisi ("Kurdele"): çalınan kısım, kalınlığı değişen dolgulu bir şerit olarak akar (hat kalemiyle
// çizilmiş gibi); kalan kısım düz ince çizgi; tutamak içi boş bir halka. Renk ikinci vurgudan birinciye geçer.
// Çalarken şerit akar; duraklatınca düzleşip eşit kalınlıkta bir çizgiye döner. Görünmüyorken çizim yapılmaz.
// Bar, müzik kartı ve kilit ekranı aynı bileşeni kullanır; tasarım seçenekleri: prototype/dalga.html (E).
import QtQuick
import qs

Item {
    id: root
    property real progress: 0          // 0–1
    property bool playing: false
    property color tint: Tokens.color("accent.primary")
    property color tint2: Tokens.color("accent.secondary")   // şeridin başlangıç rengi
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
    onTint2Changed: canvas.requestPaint()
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
            const live = root.maxAmplitude > 0 ? root.amplitude / root.maxAmplitude : 0;   // 0 duruyor · 1 çalıyor
            const wl = root.wavelength * 1.15, two = Math.PI * 2;
            // kalan kısım
            ctx.strokeStyle = Qt.rgba(root.track.r, root.track.g, root.track.b, 0.55);
            ctx.lineWidth = root.stroke * 0.75;
            const restFrom = Math.min(px + root.thumb + 3, width - pad);
            if (restFrom < width - pad) { ctx.beginPath(); ctx.moveTo(restFrom, mid); ctx.lineTo(width - pad, mid); ctx.stroke(); }
            // çalınan kısım: kalınlığı dalgayla birlikte değişen dolgulu şerit; uçlarda incelir
            if (px - pad > 1) {
                const top = [], bot = [];
                for (let x = pad; x <= px; x += 1) {
                    const edge = Math.max(0, Math.min(1, (x - pad) / 10, (px - x) / 10));
                    const a = (x / wl) * two - root.phase;
                    const c = mid + root.amplitude * 0.9 * edge * Math.sin(a);
                    const th = root.stroke * (0.35 + 0.95 * edge * (0.5 + 0.5 * Math.sin(a + 1.4)) + (1 - live) * 0.4);
                    top.push(x, c - th / 2); bot.push(x, c + th / 2);
                }
                const g = ctx.createLinearGradient(pad, 0, px, 0);
                g.addColorStop(0, root.tint2); g.addColorStop(1, root.tint);
                ctx.fillStyle = g;
                ctx.beginPath(); ctx.moveTo(top[0], top[1]);
                for (let i = 2; i < top.length; i += 2) ctx.lineTo(top[i], top[i + 1]);
                for (let i = bot.length - 2; i >= 0; i -= 2) ctx.lineTo(bot[i], bot[i + 1]);
                ctx.closePath(); ctx.fill();
            }
            // tutamak: halka ve ortasında nokta
            ctx.strokeStyle = root.tint; ctx.lineWidth = Math.max(1.6, root.stroke * 0.6);
            ctx.beginPath(); ctx.arc(px, mid, root.thumb * 0.95, 0, two); ctx.stroke();
            ctx.fillStyle = root.tint;
            ctx.beginPath(); ctx.arc(px, mid, root.thumb * 0.34, 0, two); ctx.fill();
        }
    }
}
