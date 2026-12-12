pragma Singleton

// Kabuğun durumu: kalıcı ayarlar (settings.json) ve geçici arayüz durumu.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // ---- kalıcı ayarlar ----
    readonly property alias s: adapter
    FileView {
        path: Quickshell.statePath("settings.json")
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()
        onLoadFailed: writeAdapter()
        JsonAdapter {
            id: adapter
            property string barPosition: "top"        // top | left
            property string wallpaperSource: "skwd"   // skwd (skwd-wall çizer) | builtin (kabuğun prosedürel sahnesi)
            property string wallpaperMode: "manual"   // animated | manual | auto (yalnız builtin)
            property bool followMouse: true
            property bool widgets: true
            property bool nightLight: false
            property bool weather: true
            property string lockNotes: "show"       // kilit ekranında bildirimler: show | hidden (içerik gizli) | none
            property int lockOffAfter: 10           // kilitliyken ekranın kapanma süresi (sn); 0: kapanmaz
            property bool lockReveal: true          // kilit açılırken halkanın içinden masaüstü görünsün
            property bool gameAuto: true
            property bool mobile60hz: true
            property bool mobileStillWallpaper: true
            property bool mobileReduceGlass: true
            property string displayOverride: "auto"   // auto | dahili | harici | cift
            // Ekran başına tercih (JSON): { "<ekran tanımı>": { "mode": "1920x1080@120.00", "side": "right" } }
            // Dahili ekranın anahtarı "internal". Kip boşsa ekranın kendi tercihi (ya da makine profili) geçerlidir.
            property string displays: "{}"
        }
    }

    // ---- geçici durum ----
    property string open: ""          // "", panel, spotlight, overview, power, settings
    property string settingsSection: "gorunum"
    property bool dnd: false
    property bool gameMode: false
    property string panelSection: ""  // kontrol panelinde açık liste: "", wifi, bt
    property var trayItem: null        // sağ tık menüsü açık olan tepsi öğesi
    property real trayAnchor: 0        // menünün açılacağı konum (simgenin ortası)
    property real mediaAnchor: 0      // müzik kartının açılacağı konum (bar çipinin başı)
    // skwd-wall kurulu mu (Logic.qml denetler). Kurulu değilse kaynak ne seçilirse seçilsin kabuk kendi sahnesini çizer.
    property bool skwdAvailable: true
    readonly property bool skwd: s.wallpaperSource === "skwd" && skwdAvailable
    property bool perfOverlay: false
    property string profile: "prizde"   // mobil | prizde | masa | cift (Logic.qml hesaplar)
    property int missed: 0            // rahatsız etme / oyun sırasında kaçan bildirim sayısı

    readonly property var displayPrefs: { try { return JSON.parse(s.displays) || {}; } catch (e) { return {}; } }
    function displayKey(m) { return m.name.startsWith("eDP") ? "internal" : (m.description || m.name); }
    function setDisplay(m, field, value) {
        const all = Object.assign({}, displayPrefs), k = displayKey(m);
        all[k] = Object.assign({}, all[k] || {});
        if (value === "" || value === undefined) delete all[k][field]; else all[k][field] = value;
        s.displays = JSON.stringify(all);
    }

    function toggle(name) { open = (open === name) ? "" : name; }
    function close() { open = ""; }

    // Odaktaki ekran (katmanlar orada açılır).
    readonly property var focusedScreen: {
        const m = Hyprland.focusedMonitor;
        for (const s of Quickshell.screens) if (m && s.name === m.name) return s;
        return Quickshell.screens[0] ?? null;
    }

    // ---- Hyprland'e komut ----
    function hypr(lua) { Quickshell.execDetached(["hyprctl", "eval", lua]); }
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }
    // skwd-wall seçicisi: ekranı süren ekran kartında açan sarmalayıcıyla (hypr/bin/duvar-sec.sh).
    // Ekranı kilitle: kabuğun kilit ekranı ayrı bir süreçtir; başlatan betik yedeği (hyprlock) de yönetir.
    function lock() { close(); run('"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bin/kilit.sh"'); }
    function pickWallpaper() { close(); run('"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bin/duvar-sec.sh"'); }

    // ---- palet / mod / doygunluk: belirteç üreticisini çalıştırır ----
    function setTheme(key, value) {
        themeProc.command = ["sh", "-c",
            'cd "$(dirname "$(readlink -f "$1")")/.." && node tokens/build.mjs --' + key + ' "$2" && tools/tema-uygula.sh',
            "sh", Quickshell.shellPath("shell.qml"), value];
        themeProc.running = true;
    }
    Process { id: themeProc }
}
