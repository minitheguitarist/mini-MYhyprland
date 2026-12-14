pragma Singleton

// Bildirim sunucusu, açılır kartlar ve geçmiş.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root
    property var popups: []     // ekranda görünen Notification nesneleri (en yeni başta)
    property var history: []    // { app, summary, body, time, icon }
    readonly property bool quiet: Store.dnd || Store.gameMode

    // Kilit ekranı ayrı bir süreçtir; geçmişi oturumun geçici dizinindeki bir dosyadan okur.
    // Dosya yalnız bu kullanıcıya açıktır ve oturum kapanınca silinir.
    onHistoryChanged: exportTimer.restart()
    Timer {
        id: exportTimer
        interval: 120
        onTriggered: exportFile.setText(JSON.stringify(root.history.slice(0, 30).map(h => ({ app: h.app, summary: h.summary, body: h.body, time: h.time.getTime() }))))
    }
    FileView { id: exportFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/morningbliss-bildirimler.json"; printErrors: false; blockLoading: false }

    // Kartların süresi burada tutulur: kart listesi her değiştiğinde kartlar yeniden kurulur, süre o zaman sıfırlanmasın.
    // Fare bir kartın üstündeyken süre işlemez. Süre (ms): kabuğun kendi bildirimleri ms, sistemden gelenler saniye bildirir.
    property bool hovering: false
    property var until: ({})
    property int seq: 0
    function arm(n, ms) { until[n.id] = Date.now() + ms; }
    function realMs(n) { return n.expireTimeout > 0 ? Math.min(Math.max(n.expireTimeout * 1000, 4000), 15000) : 5500; }
    Timer {
        interval: 400; repeat: true; running: root.popups.length > 0
        onTriggered: {
            if (root.hovering) { for (const k in root.until) root.until[k] += 400; return; }
            const now = Date.now(), gone = root.popups.filter(p => (root.until[p.id] || 0) <= now);
            for (const p of gone) { delete root.until[p.id]; root.drop(p); }
        }
    }

    function push(n) {
        const entry = { app: n.appName, summary: n.summary, body: n.body, time: new Date(), icon: n.appIcon };
        history = [entry].concat(history).slice(0, 50);
        // Sessizken yalnız geçmişe gider; kritik olanlar yine gösterilir.
        if (quiet && n.urgency !== NotificationUrgency.Critical) { Store.missed += 1; return; }
        arm(n, realMs(n));
        popups = [n].concat(popups).slice(0, 3);
    }
    function drop(n) { popups = popups.filter(p => p !== n); }
    function clearHistory() { history = []; Store.missed = 0; }

    // Kabuğun kendi bildirimi (oyun modu özeti, MY-DOT sorusu). force: sessizliği deler.
    function show(summary, body, actions, force) {
        const n = { id: "mb" + (++seq), appName: "Morning Bliss", summary: summary, body: body || "", actions: actions || [], expireTimeout: 0, image: "", appIcon: "", urgency: 1 };
        history = [{ app: n.appName, summary: summary, body: n.body, time: new Date(), icon: "" }].concat(history).slice(0, 50);
        if (quiet && !force) { Store.missed += 1; return; }
        arm(n, force ? 12000 : 6000);
        popups = [n].concat(popups.filter(p => p.summary !== summary)).slice(0, 3);   // aynı başlıklı eski kart yenisiyle değişir
    }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.drop(n));
            root.push(n);
        }
    }
}
