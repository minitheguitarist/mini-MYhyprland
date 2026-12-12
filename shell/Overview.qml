// Genel bakış (yerleşim A): solda saat, takvim, sistem ve müzik; ortada 3×3 çalışma alanı; sağda uygulamalar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.ui

Overlay {
    id: root
    name: "overview"
    scrim: Qt.rgba(0, 0, 0, 0.86)
    onShownChanged: {
        Sys.watchers += shown ? 1 : (Sys.watchers > 0 ? -1 : 0);
        if (shown) { Hyprland.refreshToplevels(); query.text = ""; query.forceActiveFocus(); }
    }

    readonly property var monitor: Hyprland.focusedMonitor
    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int offset: activeId > 10 ? 10 : 0
    readonly property date now: clock.date
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function go(ws) { Store.close(); Hyprland.dispatch("hl.dsp.focus({ workspace = " + ws + " })"); }

    component Card: Rectangle {
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shellRaised")
        border.width: 1; border.color: Tokens.color("border.subtle")
    }
    component Meter: RowLayout {
        property string label: ""
        property real value: 0
        property string text: ""
        property color tint: Tokens.color("accent.secondary")
        spacing: 10
        Label { text: parent.label; size: "xs"; tier: "secondary"; Layout.preferredWidth: 46 }
        Rectangle {
            Layout.fillWidth: true; height: 5; radius: 2.5; color: Tokens.color("surface.overlay")
            Rectangle { height: parent.height; radius: 2.5; color: parent.parent.tint
                        width: parent.width * Math.max(0, Math.min(1, parent.parent.value))
                        Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } } }
        }
        Label { text: parent.text; size: "xs"; tier: "tertiary"; numeric: true; Layout.preferredWidth: 78; horizontalAlignment: Text.AlignRight }
    }

    RowLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: 36
        anchors.topMargin: 56
        spacing: 28
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 1.04
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Behavior on scale { NumberAnimation { duration: 460; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }

        // ---- sol: widget'lar ----
        ColumnLayout {
            Layout.preferredWidth: Tokens.base("size.widget.width", 300)
            Layout.maximumWidth: Tokens.base("size.widget.width", 300)
            Layout.fillHeight: true
            spacing: 14
            Label { text: Qt.formatTime(root.now, "HH:mm"); size: "display"; numeric: true; font.weight: Font.Light }
            Label { text: Qt.locale("tr_TR").toString(root.now, "d MMMM dddd"); size: "md"; tier: "secondary" }

            Card {
                Layout.fillWidth: true
                implicitHeight: cal.implicitHeight + 28
                ColumnLayout {
                    id: cal
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 6
                    readonly property int year: root.now.getFullYear()
                    readonly property int month: root.now.getMonth()
                    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
                    readonly property int days: new Date(year, month + 1, 0).getDate()
                    RowLayout { spacing: 8
                        Icon { name: "calendar"; size: 18; tone: Tokens.color("accent.primary") }
                        Label { text: Qt.locale("tr_TR").standaloneMonthName(cal.month); font.weight: Font.DemiBold } }
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 7; rowSpacing: 2; columnSpacing: 0
                        Repeater { model: ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]
                            Label { required property string modelData; text: modelData; size: "micro"; tier: "tertiary"
                                    Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter } }
                        Repeater {
                            model: cal.lead + cal.days
                            Item {
                                id: day
                                required property int index
                                readonly property int n: index - cal.lead + 1
                                readonly property bool today: n === root.now.getDate()
                                Layout.fillWidth: true; implicitHeight: 28
                                Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; visible: day.today; color: Tokens.color("accent.primary") }
                                Label { anchors.centerIn: parent; visible: day.n > 0; text: day.n; size: "xs"; numeric: true
                                        font.weight: day.today ? Font.DemiBold : Font.Normal
                                        color: day.today ? Tokens.color("text.onAccent") : Tokens.color("text.secondary") }
                            }
                        }
                    }
                }
            }
            Card {
                Layout.fillWidth: true
                visible: Weather.ready
                implicitHeight: wx.implicitHeight + 28
                ColumnLayout {
                    id: wx
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 10
                    RowLayout { Layout.fillWidth: true; spacing: 8
                        Icon { name: Weather.icon; size: 18; tone: Tokens.color("accent.warm") }
                        Label { text: "Hava"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        Label { text: Weather.place; size: "xs"; tier: "tertiary" } }
                    RowLayout { Layout.fillWidth: true; spacing: 12
                        Label { text: Weather.temp + "°"; size: "title"; numeric: true; font.weight: Font.Light }
                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                            Label { Layout.fillWidth: true; text: Weather.desc; font.weight: Font.Medium }
                            Label { Layout.fillWidth: true; text: "En yüksek " + Weather.high + "° · en düşük " + Weather.low + "°"; size: "xs"; tier: "tertiary"; numeric: true } } }
                    Row { Layout.fillWidth: true
                        Repeater { model: Weather.hours
                            Column { id: hr; required property var modelData
                                width: wx.width / 4; spacing: 3
                                Label { width: hr.width; horizontalAlignment: Text.AlignHCenter; text: hr.modelData.hour; size: "micro"; tier: "tertiary"; numeric: true }
                                Icon { anchors.horizontalCenter: parent.horizontalCenter; name: hr.modelData.icon; size: 16; tone: Tokens.color("accent.tertiary") }
                                Label { width: hr.width; horizontalAlignment: Text.AlignHCenter; text: hr.modelData.temp + "°"; size: "xs"; tier: "secondary"; numeric: true } } } }
                    // diğer konumlar
                    Rectangle { Layout.fillWidth: true; height: 1; color: Tokens.color("border.subtle"); visible: Weather.others.length > 0 }
                    Repeater { model: Weather.others
                        RowLayout { id: ot; required property var modelData
                            Layout.fillWidth: true; spacing: 8
                            Icon { name: ot.modelData.icon; size: 16; tone: Tokens.color("accent.tertiary") }
                            ColumnLayout { Layout.fillWidth: true; spacing: 0
                                Label { Layout.fillWidth: true; text: ot.modelData.place; size: "xs"; font.weight: Font.Medium }
                                Label { Layout.fillWidth: true; text: ot.modelData.desc + " · " + ot.modelData.high + "° / " + ot.modelData.low + "°"; size: "micro"; tier: "tertiary"; numeric: true } }
                            Label { text: ot.modelData.temp + "°"; size: "lg"; numeric: true } } }
                }
            }
            Card {
                Layout.fillWidth: true
                implicitHeight: sysCol.implicitHeight + 28
                ColumnLayout {
                    id: sysCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                    spacing: 8
                    RowLayout { Layout.fillWidth: true; spacing: 8
                        Icon { name: "cpu"; size: 18 }
                        Label { text: "Sistem"; font.weight: Font.DemiBold; Layout.fillWidth: true }
                        Label { text: (Sys.gpuMode !== "?" ? Sys.gpuMode + " · " : "") + (Sys.onBattery ? "Pilde" : "Prizde"); size: "xs"; tier: "tertiary" } }
                    Meter { Layout.fillWidth: true; label: "CPU"; value: Sys.cpu; text: "%" + Math.round(Sys.cpu * 100) }
                    Meter { Layout.fillWidth: true; label: "Bellek"; value: Sys.memUsed / Sys.memTotal; text: Sys.memUsed.toFixed(1) + " / " + Sys.memTotal.toFixed(0) + " GB"; tint: Tokens.color("accent.tertiary") }
                    Meter { Layout.fillWidth: true; visible: Sys.vramTotal > 0; label: "VRAM"; value: Sys.vramTotal ? Sys.vramUsed / Sys.vramTotal : 0; text: Sys.vramUsed.toFixed(1) + " / " + Sys.vramTotal.toFixed(0) + " GB"; tint: Tokens.color("accent.warm") }
                    Meter { Layout.fillWidth: true; visible: Sys.hasBattery; label: "Pil"; value: Sys.batteryPercent / 100; text: "%" + Sys.batteryPercent; tint: Tokens.color("accent.primary") }
                }
            }
            Card {
                Layout.fillWidth: true
                visible: Media.active
                implicitHeight: 72
                clip: true
                Rectangle { height: 3; anchors.bottom: parent.bottom; width: parent.width * Media.progress; color: Tokens.color("accent.primary") }
                RowLayout {
                    anchors.fill: parent; anchors.margins: 12; spacing: 10
                    Rectangle { width: 46; height: 46; radius: 10; color: Tokens.color("surface.overlay"); clip: true
                        Image { anchors.fill: parent; source: Media.art; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                        Icon { anchors.centerIn: parent; name: "music"; visible: Media.art === "" } }
                    ColumnLayout { Layout.fillWidth: true; spacing: 0
                        Label { Layout.fillWidth: true; text: Media.title; font.weight: Font.DemiBold }
                        Label { Layout.fillWidth: true; text: Media.artist; size: "xs"; tier: "secondary" } }
                    Tile { implicitWidth: 34; implicitHeight: 34; icon: Media.playing ? "pause" : "play"; active: true; onClicked: Media.player.togglePlaying() }
                }
            }
            Item { Layout.fillHeight: true }
        }

        // ---- orta: 3×3 çalışma alanı ----
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 3; rowSpacing: 14; columnSpacing: 14
            Repeater {
                model: 9
                Rectangle {
                    id: cell
                    required property int index
                    readonly property int wsId: root.offset + index + 1
                    readonly property bool active: root.activeId === wsId
                    readonly property var wins: Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id === wsId)
                    readonly property real mw: root.monitor ? root.monitor.width / root.monitor.scale : 1920
                    readonly property real mh: root.monitor ? root.monitor.height / root.monitor.scale : 1080
                    Layout.fillWidth: true; Layout.fillHeight: true
                    radius: Tokens.base("radius.card", 16)
                    color: chov.hovered ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
                    border.width: active ? 2 : 1
                    border.color: active ? Tokens.color("accent.primary") : Tokens.color("border.subtle")
                    scale: chov.hovered ? 1.02 : 1
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                    clip: true

                    Label { x: 12; y: 8; text: cell.index + 1; numeric: true; font.weight: Font.DemiBold; z: 2
                            color: cell.active ? Tokens.color("accent.ink") : Tokens.color("text.tertiary") }
                    // pencereler: gerçek konum ve boyutlarıyla küçültülmüş
                    Repeater {
                        model: cell.wins
                        Rectangle {
                            id: w
                            required property var modelData
                            readonly property var ipc: modelData.lastIpcObject || ({})
                            readonly property real sx: cell.width / cell.mw
                            readonly property real sy: cell.height / cell.mh
                            readonly property real mx: root.monitor ? root.monitor.x : 0
                            readonly property real my: root.monitor ? root.monitor.y : 0
                            x: ipc.at ? (ipc.at[0] - mx) * sx + 2 : 8
                            y: ipc.at ? (ipc.at[1] - my) * sy + 2 : 8
                            width: ipc.size ? Math.max(24, ipc.size[0] * sx - 4) : cell.width / 2
                            height: ipc.size ? Math.max(18, ipc.size[1] * sy - 4) : cell.height / 2
                            radius: 7
                            color: Tokens.color("surface.base")
                            border.width: 1
                            border.color: modelData.activated ? Tokens.color("accent.secondary") : Tokens.color("border.strong")
                            Column {
                                anchors.centerIn: parent; spacing: 3; width: parent.width - 8
                                IconImage { anchors.horizontalCenter: parent.horizontalCenter
                                    implicitSize: Math.max(14, Math.min(34, parent.parent.height * 0.42))
                                    source: Quickshell.iconPath(w.ipc.class ? String(w.ipc.class).toLowerCase() : "", "application-x-executable") }
                                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: w.height > 52
                                        text: w.modelData.title; size: "micro"; tier: "secondary" }
                            }
                        }
                    }
                    Label { anchors.centerIn: parent; visible: cell.wins.length === 0; text: "Boş"; size: "xs"; tier: "tertiary" }
                    HoverHandler { id: chov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.go(cell.wsId) }
                }
            }
        }

        // ---- sağ: uygulamalar ----
        ColumnLayout {
            Layout.preferredWidth: 320
            Layout.maximumWidth: 320
            Layout.fillHeight: true
            spacing: 12
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40
                radius: Tokens.base("radius.control", 11); color: Tokens.color("surface.shellRaised")
                border.width: query.activeFocus ? 1 : 0; border.color: Tokens.color("border.strong")
                RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                    Icon { name: "search"; size: 18 }
                    TextInput { id: query; Layout.fillWidth: true; color: Tokens.color("text.primary"); clip: true
                        font.family: Tokens.fontSans; font.pixelSize: Tokens.base("font.size.md", 13.5)
                        Keys.onEscapePressed: Store.close()
                        Keys.onReturnPressed: if (apps.count > 0) { Store.close(); apps.itemAtIndex(0).entry.execute(); }
                        Label { visible: query.text === ""; text: "Uygulama ara"; tier: "tertiary"; size: "md" } }
                }
            }
            GridView {
                id: apps
                Layout.fillWidth: true; Layout.fillHeight: true
                clip: true
                cellWidth: width / 4; cellHeight: 88
                model: {
                    const q = query.text.toLocaleLowerCase("tr");
                    return DesktopEntries.applications.values
                        .filter(e => !e.noDisplay && (q === "" || e.name.toLocaleLowerCase("tr").includes(q)))
                        .sort((a, b) => a.name.localeCompare(b.name));
                }
                delegate: Item {
                    id: app
                    required property var modelData
                    readonly property var entry: modelData
                    width: apps.cellWidth; height: apps.cellHeight
                    Rectangle { anchors.fill: parent; anchors.margins: 3; radius: Tokens.base("radius.control", 11)
                                color: ah.hovered ? Tokens.color("surface.shellHover") : "transparent" }
                    Column { anchors.centerIn: parent; spacing: 5; width: parent.width - 8
                        IconImage { anchors.horizontalCenter: parent.horizontalCenter; implicitSize: Tokens.base("size.appIcon", 44) - 6
                                    source: Quickshell.iconPath(app.modelData.icon, "application-x-executable")
                                    scale: ah.hovered ? 1.1 : 1
                                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.5 } } }
                        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: app.modelData.name; size: "micro"; tier: "secondary" } }
                    HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: { Store.close(); app.modelData.execute(); } }
                }
            }
        }
    }
}
