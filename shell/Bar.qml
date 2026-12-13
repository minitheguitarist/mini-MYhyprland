// Bar: yüzen, opak siyah. Üstte yatay ya da solda dikey. Tam ekranda Hyprland katmanı kendisi gizler.
// İçerik: çalışma alanları (romen rakamı) · çalan müzik (kapak, dalgalı ilerleme) · saat · hava · klavye, ağ, ses, pil.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import Quickshell.Widgets
import qs.ui

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property bool vertical: Store.s.barPosition === "left"
    // Tepside gösterilmeyenler: barın kendi simgesiyle aynı işi görenler (ağ yöneticisi → Wi-Fi simgesi).
    readonly property var trayHidden: ["nm-applet", "nm_applet"]
    readonly property var trayItems: SystemTray.items.values.filter(i => !trayHidden.some(h => String(i.id || "").toLowerCase().includes(h)))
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
                    readonly property var roman: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]
                    readonly property real len: root.vertical ? (active ? 30 : 22) : Math.max(22, num.implicitWidth + 12) + (active ? 8 : 0)

                    implicitWidth: root.vertical ? 22 : len
                    implicitHeight: root.vertical ? len : 22
                    radius: Tokens.base("radius.chip", 7)
                    color: active ? Tokens.color("accent.primary") : hover.hovered ? Tokens.color("surface.shellHover") : "transparent"
                    Behavior on implicitWidth { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Behavior on implicitHeight { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Label {
                        id: num
                        anchors.centerIn: parent
                        text: chip.roman[chip.index]
                        size: root.vertical ? "micro" : "xs"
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

        // ---- çalan müzik: kapak, ad ve dalgalı ilerleme çizgisi ----
        Rectangle {
            id: music
            visible: Media.active
            width: root.vertical ? 26 : musicRow.implicitWidth + 16
            height: 24
            radius: 12
            color: mhov.hovered ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
            x: root.vertical ? (parent.width - width) / 2 : spaces.x + spaces.width + 12
            y: root.vertical ? spaces.y + spaces.height + 10 : (parent.height - height) / 2
            Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

            RowLayout {
                id: musicRow
                anchors.verticalCenter: parent.verticalCenter
                x: root.vertical ? (parent.width - 18) / 2 : 4
                spacing: 8
                // kapak (yoksa nota ikonu); çalarken hafifçe nefes alır
                ClippingRectangle {
                    id: cover
                    Layout.preferredWidth: 18; Layout.preferredHeight: 18; radius: 9
                    Layout.alignment: Qt.AlignVCenter
                    color: Tokens.color("surface.overlay")
                    Image { anchors.fill: parent; source: Media.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64) }
                    Icon { anchors.centerIn: parent; name: "music"; size: 13; visible: Media.art === "" }
                    SequentialAnimation on scale {
                        running: Media.playing && root.visible
                        loops: Animation.Infinite
                        NumberAnimation { to: 1.1; duration: 900; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                    }
                }
                Label {
                    visible: !root.vertical
                    Layout.maximumWidth: 200
                    text: Media.artist ? Media.title + " — " + Media.artist : Media.title
                    size: "xs"
                    tier: Media.playing ? "primary" : "secondary"
                }
                Wave {
                    visible: !root.vertical
                    Layout.preferredWidth: 92; Layout.preferredHeight: 14
                    Layout.alignment: Qt.AlignVCenter
                    progress: Media.progress
                    playing: Media.playing && root.visible
                }
            }
            HoverHandler { id: mhov; cursorShape: Qt.PointingHandCursor }
            // Tıklama müzik kartını açar; orta tuş çal/duraklat.
            TapHandler { onTapped: { Store.mediaAnchor = root.vertical ? music.y + root.gap : music.x + root.gap; Store.toggle("media"); } }
            TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: if (Media.player) Media.player.togglePlaying() }
            WheelHandler { onWheel: e => { if (!Media.player) return; if (e.angleDelta.y < 0) Media.player.next(); else Media.player.previous(); } }
        }

        // ---- saat (orta) ----
        Column {
            id: center
            anchors.centerIn: parent
            spacing: -2
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 9
                Label {
                    text: root.vertical ? Qt.formatDateTime(clock.date, "HH") : Qt.formatDateTime(clock.date, "HH:mm")
                    numeric: true; font.weight: Font.DemiBold
                    anchors.verticalCenter: parent.verticalCenter
                }
                // tarih: saatin yanında; tıklayınca takvimli genel bakış
                Rectangle { visible: !root.vertical; width: 3; height: 3; radius: 1.5; color: Tokens.color("text.tertiary"); anchors.verticalCenter: parent.verticalCenter }
                Label {
                    visible: !root.vertical
                    text: Qt.locale("tr_TR").toString(clock.date, "d MMMM ddd")
                    size: "xs"; numeric: true; tier: "secondary"
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Label {
                visible: root.vertical
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDateTime(clock.date, "mm")
                numeric: true; font.weight: Font.DemiBold
                tier: "secondary"
            }
        }

        Item {
            anchors.fill: center; anchors.margins: -6
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Store.toggle("overview") }
        }

        // ---- sistem tepsisi: arka planda çalışan uygulamalar (Cider, Steam, …) ----
        // Sol tık: uygulamayı öne getirir. Sağ tık: uygulamanın menüsü. Orta tık: ikincil eylem. Tekerlek: uygulamaya iletilir.
        Grid {
            id: tray
            visible: root.trayItems.length > 0
            flow: root.vertical ? Grid.TopToBottom : Grid.LeftToRight
            rows: root.vertical ? -1 : 1
            columns: root.vertical ? 1 : -1
            spacing: 4
            x: root.vertical ? (parent.width - width) / 2 : (wx.visible ? wx.x : status.x) - width - 8
            y: root.vertical ? (wx.visible ? wx.y : status.y) - height - 8 : (parent.height - height) / 2
            Repeater {
                model: root.trayItems
                Rectangle {
                    id: ti
                    required property var modelData
                    width: 24; height: 24; radius: 8
                    color: th.hovered || (Store.open === "tray" && Store.trayItem === modelData) ? Tokens.color("surface.shellHover") : "transparent"
                    scale: th.hovered ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    IconImage { anchors.centerIn: parent; source: ti.modelData.icon; implicitSize: 16
                                opacity: ti.modelData.status === Status.Passive ? 0.6 : 1 }
                    Rectangle { visible: ti.modelData.status === Status.NeedsAttention; width: 6; height: 6; radius: 3; color: Tokens.color("accent.warm")
                                anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 2 }
                    function menu() {
                        const p = ti.mapToItem(body, ti.width / 2, ti.height / 2);
                        Store.trayAnchor = (root.vertical ? p.y : p.x) + root.gap;
                        if (Store.open === "tray" && Store.trayItem === ti.modelData) { Store.close(); return; }
                        Store.trayItem = ti.modelData; Store.open = "tray";
                    }
                    HoverHandler { id: th; cursorShape: Qt.PointingHandCursor }
                    TapHandler { acceptedButtons: Qt.LeftButton; onTapped: { if (ti.modelData.onlyMenu) ti.menu(); else ti.modelData.activate(); } }
                    TapHandler { acceptedButtons: Qt.RightButton; onTapped: ti.menu() }
                    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: ti.modelData.secondaryActivate() }
                    WheelHandler { onWheel: e => ti.modelData.scroll(e.angleDelta.y, false) }
                }
            }
        }

        // ---- hava durumu: tıklayınca genel bakış ----
        Rectangle {
            id: wx
            visible: Weather.ready
            width: root.vertical ? 26 : wxRow.implicitWidth + 16
            height: root.vertical ? wxCol.implicitHeight + 10 : 24
            radius: 12
            color: whov.hovered ? Tokens.color("surface.shellHover") : "transparent"
            x: root.vertical ? (parent.width - width) / 2 : status.x - width - 4
            y: root.vertical ? status.y - height - 4 : (parent.height - height) / 2
            Row {
                id: wxRow
                visible: !root.vertical
                anchors.centerIn: parent; spacing: 6
                Icon { name: Weather.icon; size: 16; tone: Tokens.color("accent.warm"); anchors.verticalCenter: parent.verticalCenter }
                Label { text: Weather.temp + "°"; size: "xs"; numeric: true; font.weight: Font.Medium; tier: "secondary"; anchors.verticalCenter: parent.verticalCenter }
            }
            Column {
                id: wxCol
                visible: root.vertical
                anchors.centerIn: parent; spacing: 2
                Icon { name: Weather.icon; size: 16; tone: Tokens.color("accent.warm"); anchors.horizontalCenter: parent.horizontalCenter }
                Label { text: Weather.temp + "°"; size: "micro"; numeric: true; tier: "secondary"; anchors.horizontalCenter: parent.horizontalCenter }
            }
            HoverHandler { id: whov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Store.toggle("overview") }
        }

        // ---- durum (son): tıklayınca kontrol paneli ----
        Rectangle {
            id: status
            width: root.vertical ? 26 : statusGrid.implicitWidth + 18
            height: root.vertical ? statusGrid.implicitHeight + 16 : 24
            radius: 12
            color: shov.hovered || Store.open === "panel" ? Tokens.color("surface.shellHover") : "transparent"
            x: root.vertical ? (parent.width - width) / 2 : parent.width - width - 36
            y: root.vertical ? parent.height - height - 36 : (parent.height - height) / 2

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

        // ---- güç menüsü (en uçta) ----
        Rectangle {
            id: pwr
            width: 24; height: 24; radius: 12
            color: phov.hovered || Store.open === "power" ? Tokens.color("surface.shellHover") : "transparent"
            x: root.vertical ? (parent.width - width) / 2 : parent.width - width - 6
            y: root.vertical ? parent.height - height - 6 : (parent.height - height) / 2
            Icon { anchors.centerIn: parent; name: "power"; size: 16; tone: Tokens.color("accent.warm") }
            HoverHandler { id: phov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Store.toggle("power") }
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
