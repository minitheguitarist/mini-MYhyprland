// Masaüstü widget'ı (yerleşim A): sol altta büyük saat ve tarih. Pencerelerin altında, duvar kâğıdının üstünde durur.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.ui

PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    visible: Store.s.widgets && !Store.gameMode
    color: "transparent"
    anchors { left: true; bottom: true }
    margins { left: 44 + (Store.s.barPosition === "left" ? Tokens.base("bar.thickness", 34) : 0); bottom: 40 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "morningbliss-widgets"
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight
    mask: Region {}   // tıklamalar duvar kâğıdına geçsin

    SystemClock { id: clock; precision: SystemClock.Minutes }
    // Kendi sahnemizde mürekkep rengi paletten gelir. skwd-wall'da görsel bilinmez: açık metin ve yumuşak gölge.
    readonly property color ink: Store.skwd ? "#F6F1F4" : Tokens.color("wallpaper.ink")
    readonly property color inkSoft: Store.skwd ? "#ECE4EA" : Tokens.color("wallpaper.inkSoft")
    Column {
        id: col
        layer.enabled: Store.skwd
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.55; shadowBlur: 0.7; shadowVerticalOffset: 2; autoPaddingEnabled: true }
        spacing: -6
        Label {
            text: Qt.formatTime(clock.date, "HH:mm")
            size: "hero"; numeric: true; font.weight: Font.Light
            color: root.ink; opacity: Store.skwd ? 0.95 : 0.82
        }
        Label {
            x: 6
            text: Qt.locale("tr_TR").toString(clock.date, "d MMMM dddd")
            size: "xl"; font.weight: Font.Medium
            color: root.inkSoft
        }
        Item { width: 1; height: 16; visible: Weather.ready }
        Row {
            x: 6; spacing: 8; visible: Weather.ready
            Icon { name: Weather.icon; size: 20; anchors.verticalCenter: parent.verticalCenter
                   line: root.inkSoft; tone: root.ink }
            Label { text: Weather.temp + "° · " + Weather.desc; size: "lg"; numeric: true; font.weight: Font.Medium
                    color: root.inkSoft }
        }
    }
}
