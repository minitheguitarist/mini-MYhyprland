pragma Singleton

// Bildirim sunucusu, açılır kartlar ve geçmiş.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root
    property var popups: []     // ekranda görünen Notification nesneleri (en yeni başta)
    property var history: []    // { app, summary, body, time, icon }
    readonly property bool quiet: Store.dnd || Store.gameMode

    function push(n) {
        const entry = { app: n.appName, summary: n.summary, body: n.body, time: new Date(), icon: n.appIcon };
        history = [entry].concat(history).slice(0, 50);
        // Sessizken yalnız geçmişe gider; kritik olanlar yine gösterilir.
        if (quiet && n.urgency !== NotificationUrgency.Critical) { Store.missed += 1; return; }
        popups = [n].concat(popups).slice(0, 3);
    }
    function drop(n) { popups = popups.filter(p => p !== n); }
    function clearHistory() { history = []; Store.missed = 0; }

    // Kabuğun kendi bildirimi (oyun modu özeti vb.).
    function local(summary, body) {
        Quickshell.execDetached(["notify-send", "-a", "Morning Bliss", summary, body || ""]);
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
