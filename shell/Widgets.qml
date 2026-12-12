// Masaüstü widget'ı (yerleşim A): sol altta büyük saat ve tarih. Pencerelerin altında, duvar kâğıdının üstünde durur.
import QtQuick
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
    Column {
        id: col
        spacing: -6
        Label {
            text: Qt.formatTime(clock.date, "HH:mm")
            size: "hero"; numeric: true; font.weight: Font.Light
            color: Tokens.color("wallpaper.ink"); opacity: 0.82
        }
        Label {
            x: 6
            text: Qt.locale("tr_TR").toString(clock.date, "d MMMM dddd")
            size: "xl"; font.weight: Font.Medium
            color: Tokens.color("wallpaper.inkSoft")
        }
        Item { width: 1; height: 16; visible: Weather.ready }
        Row {
            x: 6; spacing: 8; visible: Weather.ready
            Icon { name: Weather.icon; size: 20; anchors.verticalCenter: parent.verticalCenter
                   line: Tokens.color("wallpaper.inkSoft"); tone: Tokens.color("wallpaper.ink") }
            Label { text: Weather.temp + "° · " + Weather.desc; size: "lg"; numeric: true; font.weight: Font.Medium
                    color: Tokens.color("wallpaper.inkSoft") }
        }
    }
}
