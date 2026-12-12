pragma Singleton

// Hava durumu (Open-Meteo; anahtar ve hesap gerektirmez).
// Konum ~/.config/morningbliss/konum.json dosyasından okunur: { "name": "...", "lat": 0.0, "lon": 0.0 }
// ya da böyle nesnelerin listesi. İlk konum ana konumdur; diğerleri genel bakışta kısa satır olarak görünür.
// Dosya depoda değildir; tools/kur.sh konum ile yazılır. Dosya yoksa ya da ayar kapalıysa hiçbir istek yapılmaz.
// Servise yalnız iki ondalığa yuvarlanmış enlem ve boylam gider (yaklaşık 1 km).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var locs: []          // bütün konumlar
    property var all: []           // her konumun cevabı (aynı sırada)
    readonly property var loc: locs.length ? locs[0] : null
    readonly property var data: all.length ? all[0] : null
    // Ana konum dışındakiler: kısa özet.
    readonly property var others: {
        const out = [];
        for (let i = 1; i < locs.length && i < all.length; i++) {
            const d = all[i];
            out.push({ place: locs[i].name, temp: Math.round(d.current.temperature_2m), desc: describe(d.current.weather_code),
                       icon: iconFor(d.current.weather_code, d.current.is_day),
                       high: Math.round(d.daily.temperature_2m_max[0]), low: Math.round(d.daily.temperature_2m_min[0]) });
        }
        return out;
    }
    readonly property bool enabled: Store.s.weather && loc !== null
    readonly property bool ready: enabled && data !== null
    readonly property string place: loc ? loc.name : ""

    readonly property int temp: data ? Math.round(data.current.temperature_2m) : 0
    readonly property int high: data ? Math.round(data.daily.temperature_2m_max[0]) : 0
    readonly property int low: data ? Math.round(data.daily.temperature_2m_min[0]) : 0
    readonly property string desc: data ? describe(data.current.weather_code) : ""
    readonly property string icon: data ? iconFor(data.current.weather_code, data.current.is_day) : "cloud"
    // Şu andan sonraki dört saat.
    readonly property var hours: {
        if (!data) return [];
        const out = [], now = data.current.time, h = data.hourly;
        for (let i = 0; i < h.time.length && out.length < 4; i++) {
            if (h.time[i] <= now) continue;
            out.push({ hour: h.time[i].slice(11, 16), temp: Math.round(h.temperature_2m[i]), icon: iconFor(h.weather_code[i], h.is_day[i]) });
        }
        return out;
    }

    // WMO hava kodu → Türkçe açıklama ve ikon.
    function describe(c) {
        if (c === 0) return "Açık";
        if (c === 1) return "Az bulutlu";
        if (c === 2) return "Parçalı bulutlu";
        if (c === 3) return "Kapalı";
        if (c === 45 || c === 48) return "Sisli";
        if (c >= 51 && c <= 57) return "Çisenti";
        if (c >= 61 && c <= 67) return "Yağmurlu";
        if (c >= 71 && c <= 77) return "Karlı";
        if (c >= 80 && c <= 82) return "Sağanak";
        if (c === 85 || c === 86) return "Kar sağanağı";
        if (c >= 95) return "Gök gürültülü";
        return "—";
    }
    function iconFor(c, day) {
        if (c === 0) return day ? "sun" : "moon";
        if (c <= 2) return day ? "cloudSun" : "cloudMoon";
        if (c === 3) return "cloud";
        if (c === 45 || c === 48) return "fog";
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "snow";
        if (c >= 95) return "storm";
        return "rain";
    }

    function refresh() {
        if (!enabled || fetch.running) return;
        const lat = locs.map(l => Number(l.lat).toFixed(2)).join(","), lon = locs.map(l => Number(l.lon).toFixed(2)).join(",");
        fetch.command = ["curl", "-sf", "--max-time", "15",
            "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon +
            "&current=temperature_2m,weather_code,is_day&hourly=temperature_2m,weather_code,is_day" +
            "&daily=temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=2"];
        fetch.running = true;
    }
    onEnabledChanged: { if (enabled) refresh(); else all = []; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/morningbliss/konum.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const j = JSON.parse(text());
                root.locs = (Array.isArray(j) ? j : [j]).filter(l => l && isFinite(l.lat) && isFinite(l.lon)).slice(0, 4);
            } catch (e) { root.locs = []; }
            root.all = [];
            root.refresh();
        }
        onLoadFailed: root.locs = []
    }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                // Tek konumda nesne, birden çok konumda liste döner.
                try {
                    const j = JSON.parse(text), list = Array.isArray(j) ? j : [j];
                    if (list.length === root.locs.length && list.every(d => d.current && d.hourly && d.daily)) root.all = list;
                }
                catch (e) { /* ağ yok ya da yarım cevap: eski veri kalır, sonraki turda yeniden denenir */ }
            }
        }
    }
    // Yarım saatte bir; veri hiç gelmediyse iki dakikada bir yeniden dener.
    Timer { interval: root.data ? 1800000 : 120000; running: root.enabled; repeat: true; onTriggered: root.refresh() }
}
