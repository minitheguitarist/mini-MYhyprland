// Bar: yüzen, opak siyah. Üstte yatay ya da solda dikey. Tam ekranda Hyprland katmanı kendisi gizler.
// İçerik: çalışma alanları · çalan müzik (ilerleme animasyonlu) · saat · klavye, ağ, ses, pil.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Wayland
import qs.ui

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property bool vertical: Store.s.barPosition === "left"
    readonly property var monitor: Hyprland.monitorFor(screen)
    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    // Ekran başına alan seti: dahili 1–9, harici 11–19 (hypr/mb/workspaces.lua ile aynı kural).
    readonly property int offset: activeId > 10 ? 10 : 0
    readonly property real thick: Tokens.base("bar.thickness", 34)
    readonly property real gap: Tokens.base("gap.outer", 10)
    readonly property real off: Tokens.base("bar.offset", 6)

    visible: !Store.gameMode
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "morningbliss-bar"
    anchors { top: true; left: true; right: !vertical; bottom: vertical }
    margins {
        top: vertical ? gap : off
        left: vertical ? off : gap
        right: vertical ? 0 : gap
        bottom: vertical ? gap : 0
    }
    implicitHeight: thick
    implicitWidth: thick
    color: "transparent"

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Tokens.base("radius.bar", 13)
        color: Tokens.color("surface.shell")
        border.width: 1
        border.color: Tokens.color("border.subtle")

        // ---- çalışma alanları (baş) ----
        GridLayout {
            id: spaces
            flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
            rows: root.vertical ? 9 : 1
            columns: root.vertical ? 1 : 9
            rowSpacing: 2; columnSpacing: 2
            x: root.vertical ? (parent.width - width) / 2 : 8
            y: root.vertical ? 8 : (parent.height - height) / 2

            Repeater {
                model: 9
                Rectangle {
                    id: chip
                    required property int index
                    readonly property int wsId: root.offset + index + 1
                    readonly property bool active: root.activeId === wsId
                    readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId)
                    readonly property real len: active ? 30 : 22

                    implicitWidth: root.vertical ? 22 : len
                    implicitHeight: root.vertical ? len : 22
                    radius: Tokens.base("radius.chip", 7)
                    color: active ? Tokens.color("accent.primary") : hover.hovered ? Tokens.color("surface.shellHover") : "transparent"
                    Behavior on implicitWidth { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Behavior on implicitHeight { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Label {
                        anchors.centerIn: parent
                        text: chip.index + 1
                        size: "xs"; numeric: true
                        font.weight: chip.active ? Font.DemiBold : Font.Medium
                        color: chip.active ? Tokens.color("text.onAccent")
                             : chip.occupied ? Tokens.color("text.primary") : Tokens.color("text.tertiary")
                    }
                    // Dolu ama etkin olmayan alan: küçük nokta
                    Rectangle {
                        visible: chip.occupied && !chip.active
                        width: 3; height: 3; radius: 1.5
                        color: Tokens.color("accent.secondary")
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom; anchors.bottomMargin: 1
                    }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Hyprland.dispatch("hl.dsp.focus({ workspace = " + chip.wsId + " })") }
                }
            }
        }

        // ---- çalan müzik ----
        Rectangle {
            id: music
            visible: Media.active
            readonly property real len: root.vertical ? 26 : Math.min(260, musicRow.implicitWidth + 20)
            width: root.vertical ? 26 : len
            height: 24
            radius: 12
            clip: true
            color: mhov.hovered ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
            x: root.vertical ? (parent.width - width) / 2 : spaces.x + spaces.width + 12
            y: root.vertical ? spaces.y + spaces.height + 10 : (parent.height - height) / 2

            // ilerleme: zemin boyunca dolan pastel şerit
            Rectangle {
                height: parent.height
                width: parent.width * Media.progress
                color: Tokens.color("accent.secondary")
                opacity: 0.28
                Behavior on width { NumberAnimation { duration: 1000 } }
            }
            RowLayout {
                id: musicRow
                anchors.verticalCenter: parent.verticalCenter
                x: root.vertical ? (parent.width - 16) / 2 : 10
                spacing: 7
                // çalarken oynayan üç çubuk
                Row {
                    spacing: 2
                    Layout.alignment: Qt.AlignVCenter
                    Repeater {
                        model: 3
                        Rectangle {
                            id: eq
                            required property int index
                            width: 3; radius: 1.5
                            height: 5
                            anchors.verticalCenter: parent.verticalCenter
                            color: Tokens.color("accent.primary")
                            SequentialAnimation on height {
                                running: Media.playing && root.visible
                                loops: Animation.Infinite
                                NumberAnimation { to: 13; duration: 380 + eq.index * 130; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 4; duration: 420 + eq.index * 90; easing.type: Easing.InOutSine }
                            }
                        }
                    }
                }
                Label {
                    visible: !root.vertical
                    Layout.maximumWidth: 210
                    text: Media.artist ? Media.title + " — " + Media.artist : Media.title
                    size: "xs"
                    tier: "secondary"
                }
            }
            HoverHandler { id: mhov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: if (Media.player) Media.player.togglePlaying() }
        }

        // ---- saat (orta) ----
        Column {
            anchors.centerIn: parent
            spacing: -2
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.vertical ? Qt.formatDateTime(clock.date, "HH") : Qt.formatDateTime(clock.date, "HH:mm")
                numeric: true; font.weight: Font.DemiBold
            }
            Label {
                visible: root.vertical
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "mm")
                numeric: true; font.weight: Font.DemiBold
                tier: "secondary"
            }
        }

        // ---- durum (son): tıklayınca kontrol paneli ----
        Rectangle {
            id: status
            width: root.vertical ? 26 : statusGrid.implicitWidth + 18
            height: root.vertical ? statusGrid.implicitHeight + 16 : 24
            radius: 12
            color: shov.hovered || Store.open === "panel" ? Tokens.color("surface.shellHover") : "transparent"
            x: root.vertical ? (parent.width - width) / 2 : parent.width - width - 6
            y: root.vertical ? parent.height - height - 6 : (parent.height - height) / 2

            GridLayout {
                id: statusGrid
                anchors.centerIn: parent
                flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
                rows: root.vertical ? 6 : 1
                columns: root.vertical ? 1 : 6
                rowSpacing: 8; columnSpacing: 9

                Label { text: Sys.kbLayout; size: "micro"; caps: true; font.weight: Font.DemiBold; tier: "secondary"; Layout.alignment: Qt.AlignCenter }
                Rectangle {
                    visible: Store.dnd || Store.missed > 0
                    Layout.alignment: Qt.AlignCenter
                    width: 16; height: 16; color: "transparent"
                    Icon { anchors.centerIn: parent; name: Store.dnd ? "bellOff" : "bell"; size: 16; tone: Tokens.color("accent.warm") }
                }
                Icon {
                    Layout.alignment: Qt.AlignCenter
                    name: Networking.wifiEnabled ? "wifi" : "wifiOff"; size: 16
                    tone: Tokens.color("accent.tertiary")
                }
                Icon {
                    Layout.alignment: Qt.AlignCenter
                    name: Sys.muted ? "volumeMute" : "volume"; size: 16
                    tone: Tokens.color("accent.secondary")
                }
                Icon {
                    visible: Sys.hasBattery
                    Layout.alignment: Qt.AlignCenter
                    name: Sys.onBattery ? "bolt" : "plug"; size: 16
                    tone: Sys.batteryPercent <= 15 && Sys.onBattery ? Tokens.color("state.danger") : Tokens.color("accent.primary")
                    toneOpacity: 0.7
                }
                Label {
                    visible: Sys.hasBattery
                    Layout.alignment: Qt.AlignCenter
                    text: Sys.batteryPercent + (root.vertical ? "" : "%")
                    size: "xs"; numeric: true; font.weight: Font.Medium
                    color: Sys.batteryPercent <= 15 && Sys.onBattery ? Tokens.color("state.danger") : Tokens.color("text.secondary")
                }
            }
            HoverHandler { id: shov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Store.toggle("panel") }
            WheelHandler { onWheel: e => Sys.setVolume(Sys.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
