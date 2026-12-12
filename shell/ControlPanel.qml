// Kontrol paneli: Wi-Fi, Bluetooth, rahatsız etme, gece ışığı, ses, parlaklık, güç profili, müzik, bildirim geçmişi.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.ui

Overlay {
    id: root
    name: "panel"
    onShownChanged: if (shown) { Sys.refresh(); Store.missed = 0; }

    readonly property var wifiDevice: {
        for (const d of Networking.devices.values) if (d.type === DeviceType.Wifi) return d;
        return null;
    }
    readonly property string wifiName: {
        if (!wifiDevice) return "";
        for (const n of wifiDevice.networks.values) if (n.connected) return n.name;
        return "";
    }
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property string btName: {
        for (const d of Bluetooth.devices.values) if (d.connected) return d.name;
        return "";
    }

    Rectangle {
        id: sheet
        width: Tokens.base("size.panel.width", 392)
        readonly property real topOffset: Tokens.base("bar.thickness", 34) + Tokens.base("bar.offset", 6) + 8
        height: Math.min(parent.height - topOffset - 12, col.implicitHeight + 32)
        x: Store.s.barPosition === "left" ? Tokens.base("bar.thickness", 34) + 16 : parent.width - width - Tokens.base("gap.outer", 10)
        y: Store.s.barPosition === "left" ? parent.height - height - 12 : topOffset
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.subtle")
        clip: true

        transformOrigin: Store.s.barPosition === "left" ? Item.BottomLeft : Item.TopRight
        scale: root.shown ? 1 : 0.9
        opacity: root.shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.7 } }
        Behavior on opacity { NumberAnimation { duration: 140 } }
        MouseArea { anchors.fill: parent }   // panel içine tıklama kapatmasın

        Flickable {
            anchors.fill: parent
            anchors.margins: 16
            contentHeight: col.implicitHeight
            clip: true
            ColumnLayout {
                id: col
                width: parent.width
                spacing: 10

                GridLayout {
                    Layout.fillWidth: true
                    columns: 2; rowSpacing: 8; columnSpacing: 8
                    Tile {
                        Layout.fillWidth: true
                        icon: Networking.wifiEnabled ? "wifi" : "wifiOff"; title: "Wi-Fi"
                        subtitle: !Networking.wifiEnabled ? "Kapalı" : root.wifiName || "Bağlı değil"
                        active: Networking.wifiEnabled
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                    Tile {
                        Layout.fillWidth: true
                        icon: "bluetooth"; title: "Bluetooth"
                        subtitle: !root.bt ? "Yok" : !root.bt.enabled ? "Kapalı" : root.btName || "Açık"
                        active: root.bt !== null && root.bt.enabled
                        onClicked: if (root.bt) root.bt.enabled = !root.bt.enabled
                    }
                    Tile {
                        Layout.fillWidth: true
                        icon: Store.dnd ? "bellOff" : "bell"; title: "Rahatsız etme"
                        subtitle: Store.dnd ? "Bildirimler susturuldu" : "Kapalı"
                        active: Store.dnd
                        onClicked: Store.dnd = !Store.dnd
                    }
                    Tile {
                        Layout.fillWidth: true
                        icon: "moon"; title: "Gece ışığı"
                        subtitle: Store.s.nightLight ? "Açık" : "Kapalı"
                        active: Store.s.nightLight
                        onClicked: Store.s.nightLight = !Store.s.nightLight
                    }
                }

                // ses: kaydırıcı + çıkış aygıtı seçimi
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Slide { Layout.fillWidth: true; icon: Sys.muted ? "volumeMute" : "volume"; value: Sys.muted ? 0 : Sys.volume; onMoved: v => Sys.setVolume(v) }
                    Tile { id: sinkBtn; property bool open: false
                           implicitWidth: 40; implicitHeight: 40; icon: open ? "chevronDown" : "chevronRight"; active: open; onClicked: open = !open }
                }
                Rectangle {
                    Layout.fillWidth: true
                    visible: sinkBtn.open
                    implicitHeight: sinkCol.implicitHeight + 12
                    radius: Tokens.base("radius.card", 16)
                    color: Tokens.color("surface.shellRaised")
                    ColumnLayout {
                        id: sinkCol
                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                        spacing: 2
                        Label { text: "Ses çıkışı"; size: "micro"; caps: true; tier: "tertiary"; Layout.leftMargin: 10; Layout.topMargin: 4 }
                        Repeater {
                            model: Sys.sinks
                            Rectangle {
                                id: sk
                                required property var modelData
                                readonly property bool on: Sys.sink !== null && modelData.id === Sys.sink.id
                                Layout.fillWidth: true; implicitHeight: 34; radius: 10
                                color: skh.hovered ? Tokens.color("surface.shellHover") : "transparent"
                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                                    Icon { name: "volume"; size: 16; tone: Tokens.color("accent.secondary") }
                                    Label { Layout.fillWidth: true; text: Sys.sinkLabel(sk.modelData); font.weight: sk.on ? Font.DemiBold : Font.Normal
                                            tier: sk.on ? "primary" : "secondary" }
                                    Icon { name: "check"; size: 16; visible: sk.on; line: Tokens.color("accent.primary") }
                                }
                                HoverHandler { id: skh; cursorShape: Qt.PointingHandCursor }
                                TapHandler { onTapped: Sys.setSink(sk.modelData) }
                            }
                        }
                    }
                }
                // parlaklık: birden çok ekran varsa hangisi olduğu seçilir
                Seg {
                    Layout.fillWidth: true
                    visible: Sys.displays.length > 1
                    options: Sys.displays.map(d => [d.name, d.label])
                    value: Sys.target ? Sys.target.name : ""
                    onPicked: v => Sys.brightTarget = v
                }
                Slide { Layout.fillWidth: true; icon: "sun"; value: Sys.brightness; onMoved: v => Sys.setBrightness(v) }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Seg {
                        Layout.fillWidth: true
                        options: [["Quiet", "Sessiz"], ["Balanced", "Dengeli"], ["Performance", "Performans"]]
                        value: Sys.powerProfile
                        onPicked: v => Sys.setPowerProfile(v)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label { text: Sys.hasBattery ? (Sys.onBattery ? "Pilde · %" : "Prizde · %") + Sys.batteryPercent : "Prizde"; tier: "secondary"; size: "xs"; numeric: true }
                    Label { text: "·  " + Sys.gpuMode; tier: "tertiary"; size: "xs" }
                    Item { Layout.fillWidth: true }
                    Tile { implicitWidth: 44; implicitHeight: 36; icon: "settings"; onClicked: { Store.settingsSection = "gorunum"; Store.open = "settings"; } }
                    Tile { implicitWidth: 44; implicitHeight: 36; icon: "lock"; onClicked: { Store.close(); Store.run("hyprlock"); } }
                    Tile { implicitWidth: 44; implicitHeight: 36; icon: "power"; onClicked: Store.open = "power" }
                }

                // ---- müzik ----
                Rectangle {
                    Layout.fillWidth: true
                    visible: Media.active
                    implicitHeight: 76
                    radius: Tokens.base("radius.card", 16)
                    color: Tokens.color("surface.shellRaised")
                    clip: true
                    Rectangle { height: 3; anchors.bottom: parent.bottom; width: parent.width * Media.progress; color: Tokens.color("accent.primary")
                                Behavior on width { NumberAnimation { duration: 1000 } } }
                    RowLayout {
                        anchors.fill: parent; anchors.margins: 12; spacing: 12
                        Rectangle {
                            width: 52; height: 52; radius: Tokens.base("radius.control", 11); color: Tokens.color("surface.overlay"); clip: true
                            Image { anchors.fill: parent; source: Media.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: status === Image.Ready }
                            Icon { anchors.centerIn: parent; name: "music"; visible: Media.art === "" }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Label { Layout.fillWidth: true; text: Media.title; font.weight: Font.DemiBold }
                            Label { Layout.fillWidth: true; text: Media.artist; tier: "secondary"; size: "xs" }
                        }
                        Tile { implicitWidth: 36; implicitHeight: 36; icon: "prev"; onClicked: Media.player.previous() }
                        Tile { implicitWidth: 36; implicitHeight: 36; icon: Media.playing ? "pause" : "play"; active: true; onClicked: Media.player.togglePlaying() }
                        Tile { implicitWidth: 36; implicitHeight: 36; icon: "next"; onClicked: Media.player.next() }
                    }
                }

                // ---- bildirim geçmişi ----
                RowLayout {
                    Layout.fillWidth: true; Layout.topMargin: 4
                    Label { text: "Bildirimler"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                    Label {
                        visible: Notifs.history.length > 0
                        text: "Temizle"; size: "xs"; color: Tokens.color("accent.ink")
                        TapHandler { onTapped: Notifs.clearHistory() }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
                Label { visible: Notifs.history.length === 0; text: "Yeni bildirim yok"; tier: "tertiary"; size: "xs" }
                Repeater {
                    model: Notifs.history.slice(0, 8)
                    Rectangle {
                        id: h
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: hc.implicitHeight + 18
                        radius: Tokens.base("radius.card", 16)
                        color: Tokens.color("surface.shellRaised")
                        ColumnLayout {
                            id: hc
                            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9; leftMargin: 12; rightMargin: 12 }
                            spacing: 1
                            RowLayout {
                                Layout.fillWidth: true
                                Label { Layout.fillWidth: true; text: h.modelData.app; size: "micro"; tier: "tertiary" }
                                Label { text: Qt.formatTime(h.modelData.time, "HH:mm"); size: "micro"; tier: "tertiary"; numeric: true }
                            }
                            Label { Layout.fillWidth: true; text: h.modelData.summary; font.weight: Font.Medium }
                            Label { Layout.fillWidth: true; visible: text !== ""; text: h.modelData.body; tier: "secondary"; size: "xs"; textFormat: Text.PlainText; maximumLineCount: 2; wrapMode: Text.Wrap }
                        }
                    }
                }
            }
        }
    }
}
