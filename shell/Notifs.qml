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

    function push(n) {
        const entry = { app: n.appName, summary: n.summary, body: n.body, time: new Date(), icon: n.appIcon };
        history = [entry].concat(history).slice(0, 50);
        // Sessizken yalnız geçmişe gider; kritik olanlar yine gösterilir.
        if (quiet && n.urgency !== NotificationUrgency.Critical) { Store.missed += 1; return; }
        popups = [n].concat(popups).slice(0, 3);
    }
    function drop(n) { popups = popups.filter(p => p !== n); }
    function clearHistory() { history = []; Store.missed = 0; }

    // Kabuğun kendi bildirimi (oyun modu özeti, MY-DOT sorusu). force: sessizliği deler.
    function show(summary, body, actions, force) {
        const n = { appName: "Morning Bliss", summary: summary, body: body || "", actions: actions || [], expireTimeout: force ? 12000 : 0, image: "", appIcon: "", urgency: 1 };
        history = [{ app: n.appName, summary: summary, body: n.body, time: new Date(), icon: "" }].concat(history).slice(0, 50);
        if (quiet && !force) { Store.missed += 1; return; }
        popups = [n].concat(popups).slice(0, 3);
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
