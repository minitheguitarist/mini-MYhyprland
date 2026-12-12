// Performans göstergesi: CPU, bellek, GPU, VRAM, sıcaklık. (Kare hızı için MangoHud gerekir; kurulu değil.)
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.ui

PanelWindow {
    id: root
    screen: Store.focusedScreen
    visible: Store.perfOverlay
    onVisibleChanged: Sys.watchers += visible ? 1 : (Sys.watchers > 0 ? -1 : 0)
    color: "transparent"
    anchors { top: true; left: true }
    margins { top: 12; left: 12 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "morningbliss-perf"
    implicitWidth: Tokens.base("size.perf.width", 228)
    implicitHeight: g.implicitHeight + 20
    mask: Region {}

    Rectangle {
        anchors.fill: parent
        radius: Tokens.base("radius.card", 16)
        color: Qt.rgba(0, 0, 0, 0.78)
        GridLayout {
            id: g
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; leftMargin: 14; rightMargin: 14 }
            columns: 2; rowSpacing: 3; columnSpacing: 12
            component K: Label { size: "xs"; tier: "tertiary"; font.family: "JetBrains Mono" }
            component V: Label { size: "xs"; font.family: "JetBrains Mono"; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
            K { text: "CPU" }   V { text: "%" + Math.round(Sys.cpu * 100); color: Tokens.color("accent.secondary") }
            K { text: "Bellek" } V { text: Sys.memUsed.toFixed(1) + " GB" }
            K { text: "GPU"; visible: Sys.vramTotal > 0 }   V { visible: Sys.vramTotal > 0; text: "%" + Sys.gpuUtil; color: Tokens.color("accent.primary") }
            K { text: "VRAM"; visible: Sys.vramTotal > 0 }  V { visible: Sys.vramTotal > 0; text: Sys.vramUsed.toFixed(1) + " / " + Sys.vramTotal.toFixed(0) + " GB" }
            K { text: "GPU °C"; visible: Sys.vramTotal > 0 } V { visible: Sys.vramTotal > 0; text: Sys.gpuTemp; color: Sys.gpuTemp > 82 ? Tokens.color("state.danger") : Tokens.color("text.primary") }
        }
    }
}
