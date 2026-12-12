pragma Singleton

// Sistem bilgisi ve donanım denetimi: ses, pil, parlaklık, klavye düzeni, CPU/bellek, GPU, güç profili.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
    id: root

    // ---- ses ----
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
    readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
    function setVolume(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }

    // ---- pil ----
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.isLaptopBattery
    readonly property int batteryPercent: battery ? Math.round(battery.percentage * 100) : 0
    readonly property bool onBattery: UPower.onBattery
    readonly property bool charging: battery && battery.state === UPowerDeviceState.Charging

    // ---- ses çıkışları ----
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)
    function sinkLabel(n) { return n ? (n.description || n.nickname || n.name || "Ses çıkışı") : ""; }
    function setSink(n) { Pipewire.preferredDefaultAudioSink = n; }

    // ---- parlaklık ----
    // Dahili ekran: brightnessctl. Harici ekran: DDC/CI (ddcutil); ekran ya da izin desteklemiyorsa listede görünmez.
    // displays: [{ name, label, bus }]  — bus < 0 ise dahili.
    property var ddc: ({})            // bağlayıcı adı → i2c veri yolu numarası
    readonly property var displays: {
        const out = [];
        for (const m of Hyprland.monitors.values) {
            if (m.name.startsWith("eDP")) out.unshift({ name: m.name, label: "Dahili", bus: -1 });
            else if (ddc[m.name] !== undefined) out.push({ name: m.name, label: m.model || m.name, bus: ddc[m.name] });
        }
        return out;
    }
    property string brightTarget: ""
    readonly property var target: {
        for (const d of displays) if (d.name === brightTarget) return d;
        return displays.length ? displays[0] : null;
    }
    property var levels: ({})         // ekran adı → 0..1
    readonly property real brightness: target && levels[target.name] !== undefined ? levels[target.name] : 1
    function level(name, v) { const l = Object.assign({}, levels); l[name] = v; levels = l; }
    function setBrightness(v) {
        if (!target) return;
        v = Math.max(0.02, Math.min(1, v));
        level(target.name, v);
        if (target.bus < 0) Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(v * 100) + "%"]);
        else ddcWrite.restart();   // DDC yavaştır: son değeri kısa bir beklemeyle gönder
    }
    function refreshBrightness() { brightProc.running = true; ddcDetect.running = true; }
    onTargetChanged: if (target && target.bus >= 0 && levels[target.name] === undefined) ddcRead.running = true
    Process {
        id: brightProc
        command: ["brightnessctl", "-m", "info"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/,(\d+)%/);
                if (!m) return;
                for (const mon of Hyprland.monitors.values) if (mon.name.startsWith("eDP")) root.level(mon.name, parseInt(m[1]) / 100);
            }
        }
    }
    // Harici ekranları bul: "I2C bus: /dev/i2c-N" ve "DRM connector: cardX-HDMI-A-1" çiftleri.
    Process {
        id: ddcDetect
        command: ["sh", "-c", "command -v ddcutil >/dev/null && ddcutil detect --brief 2>/dev/null"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                let bus = -1;
                for (const line of text.split("\n")) {
                    const b = line.match(/I2C bus:\s*\/dev\/i2c-(\d+)/);
                    if (b) { bus = parseInt(b[1]); continue; }
                    const c = line.match(/DRM connector:\s*card\d+-(\S+)/);
                    if (c && bus >= 0 && !c[1].startsWith("eDP")) map[c[1]] = bus;
                }
                root.ddc = map;
            }
        }
    }
    Connections { target: Hyprland.monitors; function onValuesChanged() { ddcDetect.running = true; } }
    Process {
        id: ddcRead
        command: ["ddcutil", "--bus", String(root.target ? root.target.bus : 0), "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/VCP 10 C (\d+) (\d+)/);
                if (m && root.target && root.target.bus >= 0) root.level(root.target.name, parseInt(m[1]) / Math.max(1, parseInt(m[2])));
            }
        }
    }
    Timer {
        id: ddcWrite
        interval: 180
        onTriggered: if (root.target && root.target.bus >= 0)
            Quickshell.execDetached(["ddcutil", "--bus", String(root.target.bus), "setvcp", "10", String(Math.round(root.brightness * 100)), "--noverify"])
    }

    // ---- EDID'deki ek kipler ----
    // Bazı monitörler en yüksek kipini hatalı işaretler (örneğin "3B" bayrağıyla) ve çekirdek o kipi listeden atar;
    // monitör 144 Hz olduğu halde en çok 120 Hz görünür. EDID'deki ayrıntılı zamanlamalar burada okunur ve
    // Ayarlar → Ekranlar'da eksik olanlar elle tanımlı kip (modeline) olarak sunulur. edid-decode yoksa liste boş kalır.
    property var edidModes: ({})      // bağlayıcı adı → [{ res, hz, mode }]
    function refreshEdid() { edidProc.running = true; }
    Process {
        id: edidProc
        running: true
        command: ["sh", "-c", "command -v edid-decode >/dev/null || exit 0; for f in /sys/class/drm/card*-*/edid; do " +
            "c=$(basename $(dirname $f)); c=${c#card*-}; edid-decode \"$f\" 2>/dev/null | awk -v c=\"$c\" '" +
            "/DTD [0-9]+:/ { split($3,r,\"x\"); w=r[1]; h=r[2]; hz=$4; clk=0; for(i=1;i<=NF;i++) if($i==\"MHz\") clk=$(i-1); " +
            "if ((getline) <= 0 || $1 != \"Hfront\") next; hf=$2; hs=$4; hb=$6; hp=$8; " +
            "if ((getline) <= 0 || $1 != \"Vfront\") next; vf=$2; vs=$4; vb=$6; vp=$8; " +
            "printf \"%s %dx%d %.2f modeline %.2f %d %d %d %d %d %d %d %d %shsync %svsync\\n\", c,w,h,hz,clk,w,w+hf,w+hf+hs,w+hf+hs+hb,h,h+vf,h+vf+vs,h+vf+vs+vb,(hp==\"P\"?\"+\":\"-\"),(vp==\"P\"?\"+\":\"-\") }'; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^(\S+) (\d+x\d+) ([\d.]+) (modeline .+)$/);
                    if (!m) continue;
                    (map[m[1]] = map[m[1]] || []).push({ res: m[2], hz: parseFloat(m[3]), mode: m[4] });
                }
                root.edidModes = map;
            }
        }
    }

    // ---- klavye düzeni ----
    property string kbLayout: "TR"
    function shortLayout(name) {
        const n = String(name).toLowerCase();
        return n.startsWith("turk") ? "TR" : n.startsWith("eng") ? "US" : String(name).slice(0, 2).toUpperCase();
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") root.kbLayout = root.shortLayout(event.data.split(",").pop());
        }
    }
    Process {
        command: ["sh", "-c", "hyprctl devices -j | sed -n 's/.*\"active_keymap\": \"\\(.*\\)\".*/\\1/p' | tail -n1"]
        running: true
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.kbLayout = root.shortLayout(text.trim()) }
    }

    // ---- CPU / bellek / GPU: yalnız bir gösterge açıkken yoklanır ----
    property int watchers: 0
    property real cpu: 0
    property real memUsed: 0
    property real memTotal: 1
    property real vramUsed: 0
    property real vramTotal: 0
    property int gpuTemp: 0
    property int gpuUtil: 0
    property var _prev: null
    Timer {
        interval: 2000
        running: root.watchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: { stat.reload(); mem.reload(); if (root.dgpu) nv.running = true; }
    }
    FileView {
        id: stat
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const p = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = p[3] + p[4], total = p.reduce((a, b) => a + b, 0);
            if (root._prev) {
                const dt = total - root._prev.total, di = idle - root._prev.idle;
                if (dt > 0) root.cpu = 1 - di / dt;
            }
            root._prev = { idle: idle, total: total };
        }
    }
    FileView {
        id: mem
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: {
            const t = text();
            const total = parseInt((t.match(/MemTotal:\s+(\d+)/) || [0, 1])[1]);
            const avail = parseInt((t.match(/MemAvailable:\s+(\d+)/) || [0, 0])[1]);
            root.memTotal = total / 1048576;
            root.memUsed = (total - avail) / 1048576;
        }
    }
    Process {
        id: nv
        command: ["nvidia-smi", "--query-gpu=memory.used,memory.total,temperature.gpu,utilization.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(",").map(x => parseFloat(x));
                if (p.length >= 4 && !isNaN(p[0])) { root.vramUsed = p[0] / 1024; root.vramTotal = p[1] / 1024; root.gpuTemp = p[2]; root.gpuUtil = p[3]; }
            }
        }
    }

    // ---- GPU modu (docs/05-temel-olcum.md §4) ----
    property string gpuMode: "?"
    readonly property bool dgpu: gpuMode !== "iGPU"
    Process {
        command: ["sh", "-c", "cat /sys/devices/platform/asus-nb-wmi/gpu_mux_mode /sys/devices/platform/asus-nb-wmi/dgpu_disable 2>/dev/null | tr '\\n' ' '"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/);
                if (p.length < 2) { root.gpuMode = "?"; return; }
                root.gpuMode = p[0] === "0" ? "dGPU" : p[1] === "1" ? "iGPU" : "Hibrit";
            }
        }
    }

    // ---- güç profili ----
    // ASUS makinelerde asusd (asusctl), diğerlerinde power-profiles-daemon (powerprofilesctl). İkisi de yoksa
    // powerBackend boş kalır ve kontrol paneli seçimi göstermez.
    property string powerBackend: ""           // "", asus, ppd
    property string powerProfile: "Balanced"   // Quiet | Balanced | Performance
    readonly property var ppdNames: ({ "power-saver": "Quiet", "balanced": "Balanced", "performance": "Performance" })
    function setPowerProfile(p) {
        powerProfile = p;
        if (powerBackend === "asus") Quickshell.execDetached(["asusctl", "profile", "set", p]);
        else if (powerBackend === "ppd")
            Quickshell.execDetached(["powerprofilesctl", "set", p === "Quiet" ? "power-saver" : p === "Performance" ? "performance" : "balanced"]);
    }
    Process {
        id: profProc
        command: ["sh", "-c", "if command -v asusctl >/dev/null; then echo asus; asusctl profile get 2>/dev/null | sed -n 's/^Active profile: //p'; " +
                              "elif command -v powerprofilesctl >/dev/null; then echo ppd; powerprofilesctl get 2>/dev/null; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                root.powerBackend = l[0] || "";
                const v = (l[1] || "").trim();
                if (v) root.powerProfile = root.ppdNames[v] || v;
            }
        }
    }
    function refresh() { profProc.running = true; refreshBrightness(); }
}
