// Kilit ekranı — ayrı bir süreç olarak çalışır:  qs -p <kabuk>/kilit.qml   (başlatan: hypr/bin/kilit.sh)
//
// Neden ayrı süreç: asıl kabuk yeniden yüklense ya da çökse bile kilit ayakta kalır. Bu süreç çökerse ya da
// başlayamazsa başlatan betik `hyprlock`'u devreye sokar; ekran kilitsiz kalmaz.
//
// Parola doğrulanınca oturumun geçici dizinine bir işaret dosyası yazılır ve süreç kapanır. Betik yalnız bu
// işareti görürse kilidi açılmış sayar; başka her kapanışta (çökme, yükleme hatası, F9) hyprlock'u başlatır.
//
// Parola PAM ile doğrulanır (hyprlock'un kullandığı /etc/pam.d/hyprlock, yoksa login). Parola yalnız bellekte
// durur, hiçbir yere yazılmaz ve doğrulama biter bitmez silinir.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.lock

ShellRoot {
    id: root

    // Yalnız geliştirme: MB_LOCK_TEST=1 iken sahte PAM dizini ve deneme komutları açılır.
    readonly property bool test: Quickshell.env("MB_LOCK_TEST") === "1"

    Scope {
        id: lockCtl
        // ---- durum ----
        property string pw: ""
        property string phase: "entering"   // entering | shown | typing | checking | wrong | success | unlocked
        property string message: ""          // PAM'in ya da kilidin kullanıcıya söylediği
        property bool caps: false
        property bool asleep: false          // ekranı biz kapattık
        property int fails: 0
        property real idle: 0                // saniye
        property bool seenPlaying: false
        property var notes: []               // [{ app, summary, body, time }]
        property string layout: ""
        readonly property string noteMode: Store.s.lockNotes
        readonly property int offAfter: root.test && Quickshell.env("MB_LOCK_NO_OFF") === "1" ? 0 : Store.s.lockOffAfter
        // "Ekranı açık tut": açıkken kilit ekranı ekranı kapatmaz. Seçim hatırlanır (bir sonraki kilitte de geçerlidir).
        // Açıkken oturumun geçici dizinine bir işaret konur; boşta kalma servisi de (hypr/bin/ekran-kapat.sh) ekranı kapatmaz.
        readonly property alias keepAwake: keep.keepAwake
        function toggleKeep() { poke(); keep.keepAwake = !keep.keepAwake; }
        onKeepAwakeChanged: markKeep()
        function markKeep() {
            const f = Quickshell.env("XDG_RUNTIME_DIR") + "/morningbliss-ekran-acik";
            Quickshell.execDetached(keepAwake ? ["touch", f] : ["rm", "-f", f]);
        }
        FileView {
            path: Quickshell.statePath("kilit.json")
            blockLoading: true
            printErrors: false
            onAdapterUpdated: writeAdapter()
            onLoadFailed: writeAdapter()
            onLoaded: lockCtl.markKeep()
            JsonAdapter { id: keep; property bool keepAwake: false }
        }
        readonly property bool busy: phase === "checking" || phase === "success" || phase === "unlocked" || phase === "entering"
        // Müzik bölümü: Cider ya da telefon (KDE Connect) açıksa ve bir şarkısı varsa görünür; duraklatılmış olsa da.
        // İkisi de açık değilse görünmez. Başka bir oynatıcı (örneğin tarayıcı) yalnız çalarken ya da kilit sırasında
        // çaldıysa görünür.
        readonly property bool showMedia: Media.active && (Media.kind === "cider" || Media.kind === "phone" || Media.playing || seenPlaying)
        readonly property string user: Quickshell.env("USER") || ""

        // ---- girdi ----
        // Etkinlik: sayaç sıfırlanır. Ekran kapalıysa yalnız uyandırır ve true döner (tuş parolaya yazılmaz).
        function poke() {
            idle = 0;
            if (!asleep) return false;
            asleep = false;
            Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "on" })']);
            return true;
        }
        function type(ch) { if (busy) return; if (pw.length < 128) pw += ch; phase = "typing"; }
        function backspace() { if (busy) return; pw = pw.slice(0, -1); phase = pw.length ? "typing" : "shown"; }
        function clear() { if (busy) return; pw = ""; phase = "shown"; }
        function submit() {
            if (busy || !pw.length) return;
            phase = "checking"; message = "";
            if (pam.active) pam.abort();
            pam.start();
        }
        function failed(text) {
            pw = ""; fails += 1; message = text || "Yanlış parola. Yeniden deneyin."; phase = "wrong";
            wrongTimer.restart();
        }
        function succeeded() { pw = ""; message = ""; phase = "success"; successTimer.start(); }
        function fallback() { Qt.exit(3); }

        onPhaseChanged: if (phase !== "entering") idle = 0

        // ---- zamanlayıcılar ----
        Timer { interval: 60; running: true; onTriggered: lockCtl.phase = "shown" }                 // açılış animasyonu
        Timer { id: wrongTimer; interval: 1900; onTriggered: if (lockCtl.phase === "wrong") lockCtl.phase = "shown" }
        Timer { id: successTimer; interval: 560; onTriggered: { lockCtl.phase = "unlocked"; quitTimer.start(); } }
        // Kilit yalnız burada açılır. Başlatan betik çıkış koduna değil bu işarete bakar: işaret yoksa
        // (çökme, yükleme hatası, F9) kilit açılmamış sayılır ve hyprlock devreye girer.
        Timer { id: quitTimer; interval: 1150; onTriggered: { okFile.setText("ok"); Quickshell.execDetached(["rm", "-f", Quickshell.env("XDG_RUNTIME_DIR") + "/morningbliss-ekran-acik"]); lock.locked = false; Qt.quit(); } }
        FileView { id: okFile; path: Quickshell.env("XDG_RUNTIME_DIR") + "/morningbliss-kilit-acildi"; blockWrites: true; blockLoading: false; printErrors: false }
        // Boşta kalınca ekranı kapat. Doğrulama ve açılış sırasında sayılmaz.
        Timer {
            interval: 250; repeat: true
            running: lockCtl.offAfter > 0 && !lockCtl.keepAwake && !lockCtl.asleep && !lockCtl.busy
            onTriggered: {
                lockCtl.idle += 0.25;
                if (lockCtl.idle < lockCtl.offAfter) return;
                lockCtl.asleep = true;
                Quickshell.execDetached(["hyprctl", "dispatch", 'hl.dsp.dpms({ action = "off" })']);
            }
        }

        // ---- müzik ----
        readonly property bool playingNow: Media.playing
        onPlayingNowChanged: if (playingNow) seenPlaying = true
        Component.onCompleted: { if (Media.playing) seenPlaying = true; }

        // ---- bildirimler (asıl kabuğun yazdığı dosya) ----
        FileView {
            id: noteFile
            path: Quickshell.env("XDG_RUNTIME_DIR") + "/morningbliss-bildirimler.json"
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: {
                let list = [];
                try { list = JSON.parse(text()) || []; } catch (e) { return; }
                const grew = list.length > 0 && lockCtl.notes.length > 0 && list[0].time !== lockCtl.notes[0].time;
                lockCtl.notes = list;
                if (grew) lockCtl.poke();          // yeni bildirim ekranı uyandırır
            }
        }

        // ---- Caps Lock ve klavye düzeni ----
        function probe() { capsProc.running = true; }
        Process {
            id: capsProc
            command: ["sh", "-c", "cat /sys/class/leds/*::capslock/brightness 2>/dev/null | sort -r | head -n1"]
            stdout: StdioCollector { onStreamFinished: lockCtl.caps = text.trim() === "1" }
        }
        Process {
            running: true
            // Ana klavyenin etkin düzeni ("Turkish", "English (US)" …) kısa koda çevrilir.
            command: ["sh", "-c", "hyprctl devices -j 2>/dev/null | sed -n 's/.*\"active_keymap\": \"\\(.*\\)\".*/\\1/p' | tail -n1"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const n = text.trim();
                    lockCtl.layout = /^turk/i.test(n) ? "TR" : /\(us\)|^english/i.test(n) ? "US" : n.slice(0, 2).toUpperCase();
                }
            }
        }
    }

    // ---- parola doğrulama ----
    PamContext {
        id: pam
        // Deneme kipinde depodaki sahte yapılandırmalar; gerçekte sistemin PAM dizini.
        configDirectory: root.test && Quickshell.env("MB_LOCK_PAM") ? Quickshell.shellPath("lock/pam-deneme") : "/etc/pam.d"
        config: root.test && Quickshell.env("MB_LOCK_PAM") ? Quickshell.env("MB_LOCK_PAM") : "hyprlock"
        onPamMessage: {
            if (responseRequired) respond(lockCtl.pw);
            else if (message && messageIsError) lockCtl.message = message;
        }
        onCompleted: result => {
            if (result === PamResult.Success) lockCtl.succeeded();
            else if (result === PamResult.MaxTries) lockCtl.failed("Çok fazla deneme. Biraz bekleyip yeniden deneyin.");
            else lockCtl.failed("");
        }
        // PAM başlatılamıyorsa bu kilitle açmak mümkün değildir: yedek kilide geç.
        onError: err => { if (err === PamError.StartFailed) lockCtl.fallback(); else lockCtl.failed("Doğrulama hatası. Yeniden deneyin."); }
    }

    WlSessionLock {
        id: lock
        locked: true
        WlSessionLockSurface {
            // Saydam: kilit açılırken halkanın içinden masaüstü görünür (Hyprland: misc.session_lock_xray).
            // LockView kendi siyah zeminini çizer; açılış anına kadar hiçbir şey sızmaz.
            color: "transparent"
            LockView { anchors.fill: parent; ctl: lockCtl }
        }
    }

    // ---- yalnız deneme ----
    IpcHandler {
        target: "kilit"
        enabled: root.test
        function type(text: string): void { if (!lockCtl.poke()) for (const ch of text) lockCtl.type(ch); }
        function enter(): void { lockCtl.submit(); }
        function phase(): string { return lockCtl.phase + " pw=" + lockCtl.pw.length + " fails=" + lockCtl.fails + " asleep=" + lockCtl.asleep + " keep=" + lockCtl.keepAwake + " idle=" + lockCtl.idle + " media=" + lockCtl.showMedia + " notes=" + lockCtl.notes.length; }
        function force(name: string): void { lockCtl.phase = name; }
        function media(): void { lockCtl.seenPlaying = true; }
        function keep(): void { lockCtl.toggleKeep(); }
        function fallback(): void { lockCtl.fallback(); }
        function quit(): void { okFile.setText("ok"); lock.locked = false; Qt.quit(); }
    }
}
