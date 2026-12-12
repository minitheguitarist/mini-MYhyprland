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

    // ---- parlaklık (brightnessctl) ----
    property real brightness: 1
    function setBrightness(v) {
        brightness = Math.max(0.02, Math.min(1, v));
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(brightness * 100) + "%"]);
    }
    function refreshBrightness() { brightProc.running = true; }
    Process {
        id: brightProc
        command: ["brightnessctl", "-m", "info"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/,(\d+)%/);
                if (m) root.brightness = parseInt(m[1]) / 100;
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

    // ---- güç profili (asusd) ----
    property string powerProfile: "Balanced"   // Quiet | Balanced | Performance
    function setPowerProfile(p) {
        powerProfile = p;
        Quickshell.execDetached(["asusctl", "profile", "set", p]);
    }
    Process {
        id: profProc
        command: ["sh", "-c", "asusctl profile get 2>/dev/null | sed -n 's/^Active profile: //p'"]
        running: true
        stdout: StdioCollector { onStreamFinished: if (text.trim()) root.powerProfile = text.trim() }
    }
    function refresh() { profProc.running = true; brightProc.running = true; }
}
