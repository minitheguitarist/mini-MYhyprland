// Kabuğun tepkileri: oyun modu, profil (ekran × güç), gece ışığı, odak davranışı.
// Hyprland tarafını hypr/mb/game.lua ve hypr/mb/profile.lua uygular.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Scope {
    id: root

    // ---------------- profil ----------------
    readonly property var names: Hyprland.monitors.values.map(m => m.name)
    readonly property bool hasInternal: names.some(n => n.startsWith("eDP"))
    readonly property bool hasExternal: names.some(n => !n.startsWith("eDP"))
    property bool lidClosed: false
    // mobil: yalnız dahili ekran ve pilde
    readonly property bool mobile: Sys.onBattery && !hasExternal
    readonly property string profile: hasExternal ? (hasInternal ? "cift" : "masa") : (Sys.onBattery ? "mobil" : "prizde")
    onProfileChanged: Store.profile = profile

    function applyProfile() {
        const o = Store.s.displayOverride;
        // Dahili ekran: "harici" seçiliyse ya da (otomatikte) kapak kapalı ve harici ekran bağlıysa kapanır.
        let internal = true;
        if (o === "harici" && extConnected) internal = false;
        else if (o === "auto" && lidClosed && extConnected) internal = false;
        const hz60 = mobile && Store.s.mobile60hz;
        const glass = mobile && Store.s.mobileReduceGlass;
        // Ayarlar → Ekranlar'da seçilen kip ve konumlar.
        const prefs = Store.displayPrefs, q = v => '"' + String(v).replace(/[^A-Za-z0-9x@._ +-]/g, "") + '"';
        const im = prefs.internal && prefs.internal.mode ? ", internal_mode = " + q(prefs.internal.mode) : "";
        const ext = [];
        for (const m of Hyprland.monitors.values) {
            if (m.name.startsWith("eDP")) continue;
            const p = prefs[Store.displayKey(m)];
            if (!p) continue;
            ext.push("{ output = " + q(m.name) + (p.mode ? ", mode = " + q(p.mode) : "") + ", side = " + q(p.side || "right") + " }");
        }
        Store.hypr('require("mb.profile").apply({ internal = ' + internal + ', hz60 = ' + hz60 + ', reduce_glass = ' + glass + im + ', externals = { ' + ext.join(", ") + ' } })');
    }
    property bool extConnected: false   // harici ekran fiziksel olarak takılı mı (dahili kapalıyken de bilinmeli)
    readonly property string key: [mobile, lidClosed, extConnected, Store.s.displayOverride, Store.s.mobile60hz, Store.s.mobileReduceGlass, Store.gameMode, Store.s.displays, names.join("+")].join()
    onKeyChanged: settle.restart()
    Timer { id: settle; interval: 400; onTriggered: if (!Store.gameMode) root.applyProfile() }

    // Kapak ve harici ekran durumu: yalnız okur. Kapak olayı için ayrı bir servis gerekmesin diye seyrek yoklanır.
    Process {
        id: probe
        command: ["sh", "-c", "grep -q closed /proc/acpi/button/lid/*/state 2>/dev/null && echo lid; for c in /sys/class/drm/card*-*; do case $c in *eDP*|*Writeback*) ;; *) [ \"$(cat $c/status)\" = connected ] && echo ext;; esac; done; true"]
        stdout: StdioCollector {
            onStreamFinished: { root.lidClosed = text.includes("lid"); root.extConnected = text.includes("ext"); }
        }
    }
    Timer { interval: 4000; running: true; repeat: true; triggeredOnStart: true; onTriggered: probe.running = true }

    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if (e.name === "configreloaded") { settle.restart(); applyLock(); if (Store.gameMode) Store.hypr('require("mb.game").set(true)'); focusFix(); }
            if (e.name === "monitoradded" || e.name === "monitorremoved") probe.running = true;
        }
    }

    // ---------------- oyun modu ----------------
    Connections {
        target: Store
        function onGameModeChanged() {
            Store.hypr('require("mb.game").set(' + Store.gameMode + ')');
            if (Store.gameMode) {
                Store.missed = 0;
                Store.close();
                modelCheck.running = true;
            } else {
                settle.restart();
                if (Store.missed > 0)
                    Notifs.show("Oyun modu kapandı", Store.missed + " bildirim oyun sırasında bekletildi. Geçmiş kontrol panelinde.", []);
                Store.missed = 0;
            }
        }
    }
    // ---------------- kilit ekranı ----------------
    // Açılış halkasının içinden masaüstünün görünmesi için Hyprland kilit altında da çizmeye devam eder.
    // Bedeli: kilit süreci çöküp yedeği devralana kadar (yarım saniyeden kısa) masaüstü görünebilir.
    // Ayar kapalıyken kilit altında hiçbir şey çizilmez; açılış halkası siyah açılır.
    readonly property bool lockReveal: Store.s.lockReveal
    function applyLock() { Store.hypr('hl.config({ misc = { session_lock_xray = ' + lockReveal + ' } })'); }
    onLockRevealChanged: applyLock()
    Timer { interval: 600; running: true; onTriggered: root.applyLock() }   // açılışta bir kez

    // ---------------- skwd-wall ----------------
    // Canlı duvar kâğıdı oyun modunda ve (ayar açıksa) pilde dondurulur. Tam ekranda duraklatmayı skwd kendi yapar.
    readonly property bool wallFreeze: Store.gameMode || (Sys.onBattery && Store.s.mobileStillWallpaper)
    function syncWall() { if (Store.skwd) Store.run(wallFreeze ? "skwd-helm pause" : "skwd-helm resume"); }
    onWallFreezeChanged: syncWall()
    Process {
        running: true
        command: ["sh", "-c", "command -v skwd-helm >/dev/null && command -v skwd-wall-v2 >/dev/null && echo var"]
        stdout: StdioCollector { onStreamFinished: { Store.skwdAvailable = text.trim() === "var"; if (root.wallFreeze) root.syncWall(); } }
    }

    // MY-DOT'un yerel modeli çalışıyorsa VRAM'i oyunla paylaşır: kullanıcıya sor.
    Process {
        id: modelCheck
        command: ["sh", "-c", "curl -fsS -m 1 http://127.0.0.1:8080/health >/dev/null 2>&1 && echo up"]
        stdout: StdioCollector {
            onStreamFinished: if (text.includes("up"))
                Notifs.show("MY-DOT modeli çalışıyor", "Model ekran kartı belleğini oyunla paylaşıyor. Kapatmak için MY-DOT'u açın.",
                    [{ text: "MY-DOT'u aç", invoke: () => Hyprland.dispatch('hl.dsp.workspace.toggle_special("ai")') }, { text: "Böyle kalsın", invoke: () => {} }], true)
        }
    }

    // ---------------- duvar kâğıdı: güne göre ----------------
    function autoPalette() {
        if (Store.s.wallpaperMode !== "auto") return;
        const h = new Date().getHours();
        for (const p of (Tokens.data.palettes || [])) {
            const inside = p.from < p.to ? (h >= p.from && h < p.to) : (h >= p.from || h < p.to);
            if (inside) { if (Tokens.data.active.palette !== p.id) Store.setTheme("palette", p.id); return; }
        }
    }
    Timer { interval: 300000; running: Store.s.wallpaperMode === "auto"; repeat: true; triggeredOnStart: true; onTriggered: root.autoPalette() }

    // ---------------- gece ışığı ----------------
    Process { id: sunset; command: ["hyprsunset", "-t", "4300"]; running: Store.s.nightLight }

    // ---------------- odak imleci izler ----------------
    function focusFix() { Store.hypr('hl.config({ input = { follow_mouse = ' + (Store.s.followMouse ? 1 : 2) + ' } })'); }
    Connections { target: Store.s; function onFollowMouseChanged() { root.focusFix(); } }
    Component.onCompleted: focusFix()
}
