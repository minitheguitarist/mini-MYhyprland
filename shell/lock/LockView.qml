// Kilit ekranının bir ekrandaki görünümü. Durum ve doğrulama kilit.qml'deki "ctl" nesnesindedir.
// Tasarımın kaynağı: prototype/kilit.html. Kilit ekranı etkin mod ne olursa olsun koyudur.
//
// Yerleşim: saat + tarih + kartlar · (çalıyorsa) müzik · (varsa) bildirimler; altta parola.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs
import qs.ui

Item {
    id: view
    required property var ctl

    // ---- ölçü ve renk ----
    readonly property real vh: height / 100
    readonly property real vw: width / 100
    function clamp(a, v, b) { return Math.max(a, Math.min(b, v)); }
    readonly property color ink: "#F6F1F4"
    readonly property color ink2: Qt.rgba(0.965, 0.945, 0.957, 0.72)
    readonly property color ink3: Qt.rgba(0.965, 0.945, 0.957, 0.48)
    readonly property color glass: Qt.rgba(1, 1, 1, 0.07)
    readonly property color glassEdge: Qt.rgba(1, 1, 1, 0.12)
    readonly property color accent: Tokens.dark("accent.primary")
    readonly property color onAccent: Tokens.dark("text.onAccent")

    readonly property bool hasMedia: ctl.showMedia
    readonly property bool hasNotes: ctl.noteMode !== "none" && ctl.notes.length > 0
    readonly property bool gone: ctl.phase === "unlocked"
    readonly property bool entering: ctl.phase === "entering"
    readonly property real pad: clamp(20, 3.4 * vw, 56)
    readonly property real gap: hasNotes ? clamp(20, 3.4 * vw, 64) : clamp(24, 5 * vw, 96)
    readonly property real mediaW: clamp(190, height - 540, 460)
    readonly property real notesW: 320
    readonly property real stageY: height * 0.44
    readonly property real groupW: timeCol.width + (hasMedia ? gap + mediaW : 0) + (hasNotes && hasMedia ? gap + notesW : 0)

    component T: Text {
        color: view.ink
        font.family: Tokens.fontSans
        renderType: Text.NativeRendering
        elide: Text.ElideRight
    }
    component Glass: Rectangle {
        radius: Tokens.base("radius.panel", 22)
        color: view.glass
        border.width: 1; border.color: view.glassEdge
    }

    focus: true
    Keys.onPressed: e => {
        e.accepted = true;
        ctl.probe();
        if (ctl.poke()) return;                              // ilk tuş yalnız ekranı uyandırır
        if (e.key === Qt.Key_F9) { ctl.fallback(); return; }
        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { ctl.submit(); return; }
        if (e.key === Qt.Key_Escape) { ctl.clear(); return; }
        if (e.key === Qt.Key_Backspace) { ctl.backspace(); return; }
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return;
        if (e.text.length === 1 && e.text.charCodeAt(0) >= 32) ctl.type(e.text);
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.AllButtons; onPositionChanged: ctl.poke(); onPressed: m => { ctl.poke(); m.accepted = false; view.forceActiveFocus(); } }

    // ================= örtü: kilit ekranının tamamı =================
    // Kilit açılırken örtü, parola alanından büyüyen bir halkayla silinir (aşağıdaki MultiEffect).
    Item {
        id: veil
        anchors.fill: parent

        Rectangle { anchors.fill: parent; color: "#000" }

        // ---- arka plan: albüm kapağı (bulanık) ya da paletin şafak ışığı ----
        Item {
            id: backdrop
            anchors.centerIn: parent
            width: parent.width * 1.24; height: parent.height * 1.24
            NumberAnimation on rotation { from: -5; to: 6; duration: 46000; loops: Animation.Infinite; easing.type: Easing.InOutSine; running: !view.gone && !ctl.asleep }

            // Görünmeyen bir tuval çizilmez; bu yüzden tuval görünür kalır ve bulanıklık doğrudan üstüne uygulanır.
            Canvas {
                id: aurora
                // Küçük çizilir, büyütülür: bulanık bir ışık için ayrıntı gerekmez.
                width: 96; height: 96
                transformOrigin: Item.TopLeft
                transform: Scale { xScale: backdrop.width / 96; yScale: backdrop.height / 96 }
                opacity: artBg.status === Image.Ready && view.hasMedia ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 900 } }
                layer.enabled: true
                layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 64; saturation: 0.35 }
                onPaint: {
                    const ctx = getContext("2d"), S = 96;
                    ctx.reset(); ctx.fillStyle = "#0a080c"; ctx.fillRect(0, 0, S, S);
                    const blobs = [[0.14, 0.24, "accent.primary", 0.46], [0.86, 0.2, "accent.tertiary", 0.44], [0.24, 0.9, "accent.secondary", 0.5], [0.8, 0.84, "accent.warm", 0.42], [0.52, 0.5, "accent.secondary", 0.3]];
                    for (const b of blobs) {
                        const g = ctx.createRadialGradient(b[0] * S, b[1] * S, 0, b[0] * S, b[1] * S, S * b[3]);
                        g.addColorStop(0, Tokens.dark(b[2])); g.addColorStop(1, "rgba(0,0,0,0)");
                        ctx.globalAlpha = 0.9; ctx.fillStyle = g; ctx.fillRect(0, 0, S, S);
                    }
                }
                Connections { target: Tokens; function onDataChanged() { aurora.requestPaint(); } }
            }

            // Kapak küçük bir dokuya indirilip bulanıklaştırılır, sonra büyütülür: ayrıntı (yazılar) kalmaz, yalnız renk kalır.
            Item {
                id: artBox
                width: 96; height: 96
                transformOrigin: Item.TopLeft
                transform: Scale { xScale: backdrop.width / 96; yScale: backdrop.height / 96 }
                opacity: artBg.status === Image.Ready && view.hasMedia ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 900 } }
                Image { id: artBg; anchors.fill: parent; source: view.hasMedia ? Media.art : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(96, 96); visible: false }
                MultiEffect { anchors.fill: parent; source: artBg; blurEnabled: true; blur: 1; blurMax: 28; saturation: 0.45; brightness: 0.04; autoPaddingEnabled: false }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, view.hasMedia ? 0.16 : 0.34) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, view.hasMedia ? 0.62 : 0.76) }
            }
        }

        // ---- üst satır ----
        Item {
            id: top
            x: view.pad; width: parent.width - view.pad * 2; height: 24
            y: view.clamp(14, 2.4 * view.vh, 26) + (view.entering ? 26 : view.gone ? -40 : 0)
            opacity: view.entering || view.gone ? 0 : 1
            Behavior on y { NumberAnimation { duration: 640; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on opacity { NumberAnimation { duration: 380 } }
            Row {
                anchors.verticalCenter: parent.verticalCenter; spacing: 12
                Icon { name: "lock"; size: 16; line: view.ink2; tone: view.accent; anchors.verticalCenter: parent.verticalCenter }
                T { text: "Kilitli"; color: view.ink2; font.pixelSize: 13; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { visible: ctl.layout !== ""; width: kb.implicitWidth + 14; height: 20; radius: 7; color: view.glass; border.width: 1; border.color: view.glassEdge
                            anchors.verticalCenter: parent.verticalCenter
                            T { id: kb; anchors.centerIn: parent; text: ctl.layout; color: view.ink2; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.8 } }
            }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; spacing: 6
                visible: UPower.displayDevice && UPower.displayDevice.isLaptopBattery
                Icon { name: UPower.onBattery ? "bolt" : "plug"; size: 16; line: view.ink2; tone: view.accent; anchors.verticalCenter: parent.verticalCenter }
                T { text: UPower.displayDevice ? Math.round(UPower.displayDevice.percentage * 100) + "%" : ""; color: view.ink2; font.pixelSize: 13; font.weight: Font.Medium
                    font.features: ({ "tnum": 1 }); anchors.verticalCenter: parent.verticalCenter }
            }
        }

        // ---- saat, tarih, kartlar ----
        Column {
            id: timeCol
            readonly property bool center: !view.hasMedia
            readonly property real restX: view.hasMedia ? (view.width - view.groupW) / 2 : (view.width - width) / 2
            x: restX + (view.gone ? -9 * view.vw : 0)
            y: view.stageY - height / 2 + (view.entering ? 26 : view.gone ? -7 * view.vh : 0)
            scale: view.gone ? 0.9 : 1
            opacity: view.entering || view.gone ? 0 : 1
            spacing: 0
            Behavior on x { NumberAnimation { duration: 620; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on y { NumberAnimation { duration: 640; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on scale { NumberAnimation { duration: 520 } }
            Behavior on opacity { NumberAnimation { duration: 380 } }

            SystemClock { id: clock; precision: SystemClock.Minutes }
            T {
                x: timeCol.center ? (timeCol.width - width) / 2 : 0
                text: Qt.formatTime(clock.date, "HH:mm")
                font.family: Tokens.fontDisplay; font.weight: Font.ExtraLight
                readonly property real px: view.hasMedia ? view.clamp(72, 17 * view.vh, 190) : view.clamp(104, 24 * view.vh, 264)
                property real shownPx: px
                font.pixelSize: shownPx
                font.letterSpacing: -0.045 * shownPx
                font.features: ({ "tnum": 1, "case": 1 })
                lineHeight: 0.92
                Behavior on shownPx { NumberAnimation { duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            }
            Row {
                x: timeCol.center ? (timeCol.width - width) / 2 : 4
                topPadding: view.clamp(6, 1.2 * view.vh, 14)
                spacing: 0
                T { text: Qt.locale("tr_TR").toString(clock.date, "dddd"); color: view.accent; font.weight: Font.DemiBold; font.pixelSize: view.clamp(15, 2.2 * view.vh, 22) }
                T { text: Qt.locale("tr_TR").toString(clock.date, ", d MMMM"); color: view.ink2; font.weight: Font.Medium; font.pixelSize: view.clamp(15, 2.2 * view.vh, 22) }
            }
            Item { width: 1; height: view.clamp(18, 3.6 * view.vh, 40) }
            Row {
                id: cards
                x: timeCol.center ? (timeCol.width - width) / 2 : 0
                spacing: 14

                // takvim
                Glass {
                    id: calCard
                    visible: view.width >= 1180 && view.height >= 640 && !(view.hasNotes && view.hasMedia && view.width < 1560)
                    width: 236; height: Math.max(calCol.implicitHeight, wxCol.implicitHeight) + 28
                    readonly property date now: clock.date
                    readonly property int year: now.getFullYear()
                    readonly property int month: now.getMonth()
                    readonly property int lead: (new Date(year, month, 1).getDay() + 6) % 7
                    readonly property int days: new Date(year, month + 1, 0).getDate()
                    Column {
                        id: calCol
                        x: 16; y: 14; width: parent.width - 32; spacing: 8
                        Row { spacing: 8
                            Icon { name: "calendar"; size: 17; line: view.ink; tone: view.accent }
                            T { text: Qt.locale("tr_TR").standaloneMonthName(calCard.month); font.pixelSize: 13; font.weight: Font.DemiBold }
                            T { text: calCard.year; color: view.ink3; font.pixelSize: 12; anchors.baseline: parent.children[1].baseline } }
                        Grid {
                            columns: 7; rowSpacing: 2; columnSpacing: 0
                            Repeater { model: ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]
                                T { required property string modelData; width: calCol.width / 7; horizontalAlignment: Text.AlignHCenter
                                    text: modelData; color: view.ink3; font.pixelSize: 10; font.weight: Font.DemiBold; bottomPadding: 3 } }
                            Repeater {
                                model: calCard.lead + calCard.days
                                Item {
                                    id: day
                                    required property int index
                                    readonly property int n: index - calCard.lead + 1
                                    readonly property bool today: n === calCard.now.getDate()
                                    width: calCol.width / 7; height: 26
                                    Rectangle { anchors.centerIn: parent; width: 26; height: 26; radius: 13; visible: day.today; color: view.accent }
                                    T { anchors.centerIn: parent; visible: day.n > 0; text: day.n; font.pixelSize: 12; font.features: ({ "tnum": 1 })
                                        font.weight: day.today ? Font.DemiBold : Font.Normal; color: day.today ? view.onAccent : view.ink2 }
                                }
                            }
                        }
                    }
                }

                // hava
                Glass {
                    visible: Weather.ready
                    width: 236; height: Math.max(calCard.visible ? calCol.implicitHeight : 0, wxCol.implicitHeight) + 28
                    Column {
                        id: wxCol
                        x: 16; y: 14; width: parent.width - 32; spacing: 10
                        Item { width: parent.width; height: 18
                            Row { spacing: 8
                                Icon { name: Weather.icon; size: 17; line: view.ink; tone: Tokens.dark("accent.warm") }
                                T { text: "Hava"; font.pixelSize: 13; font.weight: Font.DemiBold } }
                            T { anchors.right: parent.right; width: parent.width - 80; horizontalAlignment: Text.AlignRight; text: Weather.place; color: view.ink3; font.pixelSize: 12 } }
                        Row { spacing: 12
                            T { text: Weather.temp + "°"; font.family: Tokens.fontDisplay; font.pixelSize: 44; font.weight: Font.Light; font.letterSpacing: -1.3; font.features: ({ "tnum": 1 }); lineHeight: 1 }
                            Column { anchors.verticalCenter: parent.verticalCenter
                                T { text: Weather.desc; font.pixelSize: 13; font.weight: Font.Medium; width: wxCol.width - 80 }
                                T { text: Weather.high + "° / " + Weather.low + "°"; color: view.ink3; font.pixelSize: 12; font.features: ({ "tnum": 1 }) } } }
                        Row {
                            Repeater { model: Weather.hours
                                Column { id: hr; required property var modelData; width: wxCol.width / 4; spacing: 4
                                    T { width: hr.width; horizontalAlignment: Text.AlignHCenter; text: hr.modelData.hour; color: view.ink3; font.pixelSize: 11; font.features: ({ "tnum": 1 }) }
                                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: hr.modelData.icon; size: 16; line: view.ink2; tone: Tokens.dark("accent.tertiary") }
                                    T { width: hr.width; horizontalAlignment: Text.AlignHCenter; text: hr.modelData.temp + "°"; color: view.ink2; font.pixelSize: 12; font.features: ({ "tnum": 1 }) } } } }
                        Repeater { model: Weather.others.slice(0, 1)
                            Item { id: ot; required property var modelData; width: wxCol.width; height: 26
                                Rectangle { width: parent.width; height: 1; color: view.glassEdge }
                                Row { y: 9; spacing: 8
                                    Icon { name: ot.modelData.icon; size: 15; line: view.ink2; tone: Tokens.dark("accent.tertiary") }
                                    T { text: ot.modelData.place + " · " + ot.modelData.desc; color: view.ink2; font.pixelSize: 12; width: wxCol.width - 60 } }
                                T { y: 9; anchors.right: parent.right; text: ot.modelData.temp + "°"; font.pixelSize: 12; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) } } }
                    }
                }
            }
        }

        // ---- müzik ----
        Column {
            id: mediaCol
            visible: opacity > 0.01
            width: view.mediaW
            x: timeCol.restX + timeCol.width + view.gap + (view.gone ? 4 * view.vw : 0)
            y: view.stageY - height / 2 + (view.entering ? 26 : view.gone ? -9 * view.vh : 0)
            rotation: view.gone ? 3 : 0
            scale: view.gone ? 0.9 : view.hasMedia ? 1 : 0.92
            opacity: view.hasMedia && !view.entering && !view.gone ? 1 : 0
            spacing: 0
            Behavior on x { NumberAnimation { duration: 620; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on y { NumberAnimation { duration: 660; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on rotation { NumberAnimation { duration: 620 } }
            Behavior on scale { NumberAnimation { duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            Behavior on opacity { NumberAnimation { duration: 380 } }

            Item {
                width: view.mediaW; height: view.mediaW
                // kapağın rengi arkaya ışık olarak yayılır
                MultiEffect { x: parent.width * 0.06; y: parent.height * 0.15; width: parent.width * 0.88; height: parent.height * 0.88
                              source: coverImg; blurEnabled: true; blur: 1; blurMax: 64; saturation: 0.5
                              opacity: Media.playing ? 0.75 : 0.3; Behavior on opacity { NumberAnimation { duration: 600 } } }
                ClippingRectangle {
                    id: cover
                    anchors.fill: parent
                    radius: view.clamp(18, 2.6 * view.vh, 30)
                    color: Qt.rgba(1, 1, 1, 0.06)
                    border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10)
                    scale: Media.playing ? breath.v : 0.93
                    Behavior on scale { enabled: !Media.playing || cover.scale < 0.99; NumberAnimation { duration: 700; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                    QtObject { id: breath; property real v: 1
                        SequentialAnimation on v { running: Media.playing && !ctl.asleep; loops: Animation.Infinite
                            NumberAnimation { to: 1.014; duration: 2600; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 2600; easing.type: Easing.InOutSine } } }
                    Image { id: coverImg; anchors.fill: parent; source: Media.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(920, 920)
                            opacity: Media.playing ? 1 : 0.8; Behavior on opacity { NumberAnimation { duration: 400 } } }
                    Icon { anchors.centerIn: parent; name: "music"; size: parent.width * 0.28; line: view.ink3; tone: view.accent; visible: coverImg.status !== Image.Ready }
                }
            }
            Item { width: 1; height: view.clamp(14, 2.4 * view.vh, 22) }
            Row {
                spacing: 8
                Row { spacing: 2; height: 12; anchors.verticalCenter: parent.verticalCenter
                    Repeater { model: 3
                        Rectangle { id: eq; required property int index; width: 3; radius: 1.5; height: 4; color: view.accent; anchors.bottom: parent.bottom
                            SequentialAnimation on height { running: Media.playing && view.hasMedia && !ctl.asleep; loops: Animation.Infinite
                                NumberAnimation { to: 12; duration: 360 + eq.index * 110; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 3; duration: 400 + eq.index * 90; easing.type: Easing.InOutSine } } } } }
                Icon { name: "music"; size: 15; line: view.ink2; tone: view.accent; anchors.verticalCenter: parent.verticalCenter }
                T { anchors.verticalCenter: parent.verticalCenter; color: view.ink2; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.9; font.capitalization: Font.AllUppercase
                    text: Media.kind === "cider" ? "Cider" : Media.kind === "phone" ? "Telefon · KDE Connect" : Media.source }
            }
            T { width: parent.width; topPadding: 6; text: Media.title; font.family: Tokens.fontDisplay; font.weight: Font.DemiBold
                readonly property real px: view.clamp(20, 3.2 * view.vh, 30)
                font.pixelSize: px; font.letterSpacing: -0.022 * px }
            T { width: parent.width; topPadding: 3; text: Media.artist; color: view.ink2; font.pixelSize: view.clamp(13.5, 1.9 * view.vh, 17) }
            Item { width: 1; height: view.clamp(8, 1.6 * view.vh, 16) }
            Wave {
                width: parent.width; height: 40
                progress: Media.progress
                playing: Media.playing && view.hasMedia && !ctl.asleep && !view.gone
                tint: view.accent; tint2: Tokens.dark("accent.secondary"); track: "#FFFFFF"
                wavelength: 30; maxAmplitude: 5.2; stroke: 3.6; thumb: 7; speed: 0.13
                MouseArea { anchors.fill: parent; cursorShape: Media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: e => { ctl.poke(); Media.seek((e.x - 9) / (width - 18)); } }
            }
            Item { width: parent.width; height: 14
                T { text: Media.clock(Media.position); color: view.ink3; font.pixelSize: 12; font.features: ({ "tnum": 1 }) }
                T { anchors.right: parent.right; text: Media.clock(Media.length); color: view.ink3; font.pixelSize: 12; font.features: ({ "tnum": 1 }) } }
            Item { width: 1; height: view.clamp(4, 1 * view.vh, 12) }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 18
                component Ctl: Rectangle {
                    id: c
                    property string icon: ""
                    property bool main: false
                    signal clicked()
                    width: main ? 58 : 44; height: width; radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: main ? view.accent : ch.hovered ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
                    scale: ct.pressed ? 0.92 : ch.hovered ? 1.1 : 1
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Icon { anchors.centerIn: parent; name: c.icon; size: c.main ? 24 : 20; line: c.main ? view.onAccent : view.ink; tone: line; toneOpacity: c.main ? 0.3 : 0.5 }
                    HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: ct; onTapped: { ctl.poke(); c.clicked(); } }
                }
                Ctl { icon: "prev"; onClicked: if (Media.player) Media.player.previous() }
                Ctl { icon: Media.playing ? "pause" : "play"; main: true; onClicked: if (Media.player) Media.player.togglePlaying() }
                Ctl { icon: "next"; onClicked: if (Media.player) Media.player.next() }
            }
        }

        // ---- bildirimler ----
        Column {
            id: notesCol
            visible: opacity > 0.01
            width: view.notesW
            x: (view.hasMedia ? mediaCol.x + view.mediaW + view.gap : view.width - view.pad - view.notesW) + (view.gone ? 11 * view.vw : 0)
            y: view.stageY - height / 2 + (view.entering ? 26 : view.gone ? -3 * view.vh : 0)
            scale: view.gone ? 0.9 : 1
            opacity: view.hasNotes && !view.entering && !view.gone && view.width >= 1100 ? 1 : 0
            spacing: 8
            Behavior on x { NumberAnimation { duration: 640; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.1 } }
            Behavior on y { NumberAnimation { duration: 680; easing.type: view.gone ? Easing.InCubic : Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on scale { NumberAnimation { duration: 520 } }
            Behavior on opacity { NumberAnimation { duration: 380 } }

            Row { x: 6; spacing: 8
                T { text: "Bildirimler"; color: view.ink2; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.9; font.capitalization: Font.AllUppercase; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: Math.max(20, cnt.implicitWidth + 12); height: 20; radius: 10; color: view.accent
                    T { id: cnt; anchors.centerIn: parent; text: ctl.notes.length; color: view.onAccent; font.pixelSize: 11; font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) } } }
            ListView {
                id: noteList
                width: parent.width
                height: Math.min(contentHeight, Math.min(view.height * 0.6, 600) - 30)
                clip: true; spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: view.hasNotes ? ctl.notes : []
                onMovementStarted: ctl.poke()
                add: Transition { ParallelAnimation {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 260 }
                    NumberAnimation { property: "x"; from: 46; to: 0; duration: 560; easing.type: Easing.OutBack; easing.overshoot: 1.6 } } }
                delegate: Glass {
                    id: note
                    required property var modelData
                    readonly property bool hide: ctl.noteMode === "hidden"
                    readonly property string app: String(modelData.app || "Bildirim")
                    readonly property string glyph: /steam|oyun|game/i.test(app) ? "gamepad" : /takvim|calendar/i.test(app) ? "calendar"
                        : /zen|firefox|chrom|tarayıcı/i.test(app) ? "globe" : /güncelle|update|dnf/i.test(app) ? "restart" : "bell"
                    width: noteList.width; height: noteText.implicitHeight + 23
                    radius: 18
                    Rectangle { x: 11; y: 11; width: 34; height: 34; radius: 11; color: Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.22)
                        Icon { anchors.centerIn: parent; name: note.glyph; size: 18; line: view.ink; tone: view.accent } }
                    Column {
                        id: noteText
                        x: 56; y: 11; width: parent.width - 69; spacing: 1
                        Item { width: parent.width; height: 13
                            T { width: parent.width - 44; text: note.app; color: view.ink3; font.pixelSize: 11; font.weight: Font.DemiBold; font.letterSpacing: 0.7; font.capitalization: Font.AllUppercase }
                            T { anchors.right: parent.right; text: Qt.formatTime(new Date(note.modelData.time), "HH:mm"); color: view.ink3; font.pixelSize: 11; font.features: ({ "tnum": 1 }) } }
                        T { width: parent.width; topPadding: 2; text: note.hide ? "Yeni bildirim" : String(note.modelData.summary || ""); font.pixelSize: 14; font.weight: Font.DemiBold; textFormat: Text.PlainText }
                        T { width: parent.width; visible: !note.hide && text !== ""; text: String(note.modelData.body || ""); color: view.ink2; font.pixelSize: 13
                            textFormat: Text.PlainText; wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1.2 }
                    }
                }
            }
        }

        // ---- parola ----
        Column {
            id: auth
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - view.clamp(26, 6 * view.vh, 68) + (view.entering ? 26 : view.gone ? 30 : 0)
            scale: view.gone ? 0.6 : 1
            opacity: view.entering || view.gone ? 0 : 1
            spacing: 10
            Behavior on y { NumberAnimation { duration: 640; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
            Behavior on scale { NumberAnimation { duration: 260 } }
            Behavior on opacity { NumberAnimation { duration: 260 } }

            Rectangle {
                id: field
                readonly property bool ok: ctl.phase === "success" || ctl.phase === "unlocked"
                readonly property bool live: ctl.phase === "typing" || ctl.phase === "checking"
                anchors.horizontalCenter: parent.horizontalCenter
                width: ok ? 54 : live ? Math.min(400, view.width - 48) : Math.min(360, view.width - 48)
                height: 54; radius: 27
                color: ok ? Qt.rgba(view.accent.r * 0.24, view.accent.g * 0.24, view.accent.b * 0.24, 0.85) : Qt.rgba(0, 0, 0, 0.42)
                border.width: 1
                border.color: ok ? view.accent : ctl.phase === "wrong" ? Tokens.dark("state.danger") : live ? Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.7) : view.glassEdge
                Behavior on width { NumberAnimation { duration: 440; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                Behavior on border.color { ColorAnimation { duration: 160 } }

                // yanlış parolada sallanma
                transform: Translate { id: shake }
                SequentialAnimation {
                    running: ctl.phase === "wrong"
                    NumberAnimation { target: shake; property: "x"; to: -9; duration: 45 }
                    NumberAnimation { target: shake; property: "x"; to: 9; duration: 90 }
                    NumberAnimation { target: shake; property: "x"; to: -9; duration: 90 }
                    NumberAnimation { target: shake; property: "x"; to: 9; duration: 90 }
                    NumberAnimation { target: shake; property: "x"; to: 0; duration: 90 }
                }
                // doğru parolada yayılan iki halka
                Repeater { model: 2
                    Rectangle { id: ring; required property int index
                        anchors.centerIn: parent; width: 54; height: 54; radius: 27; color: "transparent"
                        border.width: 2; border.color: index ? Tokens.dark("accent.secondary") : view.accent
                        opacity: 0; scale: 1
                        ParallelAnimation { running: field.ok
                            SequentialAnimation { PauseAnimation { duration: ring.index * 140 } NumberAnimation { target: ring; property: "scale"; from: 1; to: 3.4; duration: 760; easing.type: Easing.OutCubic } }
                            SequentialAnimation { PauseAnimation { duration: ring.index * 140 } NumberAnimation { target: ring; property: "opacity"; from: 0.9; to: 0; duration: 760 } } } } }

                Rectangle {
                    id: avatar
                    x: 8; anchors.verticalCenter: parent.verticalCenter; width: 38; height: 38; radius: 19
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: view.accent }
                        GradientStop { position: 0.6; color: Tokens.dark("accent.secondary") }
                        GradientStop { position: 1; color: Tokens.dark("accent.tertiary") } }
                    T { anchors.centerIn: parent; visible: !field.ok; text: ctl.user.charAt(0); color: view.onAccent; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Icon { anchors.centerIn: parent; visible: field.ok; name: "check"; size: 20; line: view.onAccent
                           scale: field.ok ? 1 : 0.4; rotation: field.ok ? 0 : -40
                           Behavior on scale { NumberAnimation { duration: 520; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                           Behavior on rotation { NumberAnimation { duration: 520; easing.type: Easing.OutBack } } }
                }
                Row {
                    visible: !field.ok
                    x: 58; anchors.verticalCenter: parent.verticalCenter; spacing: ctl.pw.length > 16 ? 4 : 7
                    width: field.width - 110; clip: true
                    Repeater { model: ctl.pw.length
                        Rectangle { id: dot; width: ctl.pw.length > 16 ? 7 : 9; height: width; radius: width / 2; color: view.ink; anchors.verticalCenter: parent.verticalCenter
                            scale: 0; Component.onCompleted: scale = 1
                            Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.6 } } } }
                }
                T { visible: !field.ok && ctl.pw.length === 0; x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Parolanızı yazın"; color: view.ink3; font.pixelSize: 14 }
                Rectangle {
                    visible: !field.ok
                    anchors.right: parent.right; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter
                    width: 38; height: 38; radius: 19
                    color: ctl.phase === "typing" ? view.accent : "transparent"
                    Icon { anchors.centerIn: parent; name: ctl.phase === "checking" ? "restart" : "arrowRight"; size: 20
                           line: ctl.phase === "typing" ? view.onAccent : ctl.phase === "checking" ? view.accent : view.ink3
                           RotationAnimation on rotation { running: ctl.phase === "checking"; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
                           onNameChanged: rotation = 0 }
                    TapHandler { onTapped: { ctl.poke(); ctl.submit(); } }
                }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 10; height: 17
                T { font.pixelSize: 12; font.weight: ctl.phase === "wrong" || field.ok ? Font.Medium : Font.Normal
                    color: ctl.phase === "wrong" ? Tokens.dark("state.danger") : field.ok ? view.ink : view.ink3
                    text: ctl.phase === "wrong" ? ctl.message : field.ok ? "Hoş geldiniz" : ctl.phase === "checking" ? "Denetleniyor…"
                        : ctl.phase === "typing" ? "Enter ile aç · Esc ile temizle" : "Kilidi açmak için yazmaya başlayın" }
                T { visible: ctl.caps && !field.ok; text: "Caps Lock açık"; color: Tokens.dark("state.warning"); font.pixelSize: 12; font.weight: Font.Medium }
                T { visible: ctl.fails > 0 && !field.ok && ctl.phase !== "checking"; text: "F9: yedek kilit ekranı"; color: view.ink3; font.pixelSize: 12 }
            }
            // "Ekranı açık tut" düğmesi ve, kapalıyken, ekranın kapanmasına kalan süre
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; spacing: 12
                visible: ctl.offAfter > 0 && !ctl.busy
                Rectangle {
                    id: keepBtn
                    width: keepRow.implicitWidth + 22; height: 30; radius: 15
                    color: ctl.keepAwake ? view.accent : kh.hovered ? Qt.rgba(1, 1, 1, 0.14) : view.glass
                    border.width: 1; border.color: ctl.keepAwake ? view.accent : view.glassEdge
                    scale: kt.pressed ? 0.94 : kh.hovered ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
                    Behavior on color { ColorAnimation { duration: 160 } }
                    Row { id: keepRow; anchors.centerIn: parent; spacing: 7
                        Icon { name: "monitor"; size: 16; anchors.verticalCenter: parent.verticalCenter
                               line: ctl.keepAwake ? view.onAccent : view.ink2; tone: line; toneOpacity: ctl.keepAwake ? 0.3 : 0.4 }
                        T { text: "Ekranı açık tut"; font.pixelSize: 12; font.weight: ctl.keepAwake ? Font.DemiBold : Font.Medium
                            color: ctl.keepAwake ? view.onAccent : view.ink2; anchors.verticalCenter: parent.verticalCenter } }
                    HoverHandler { id: kh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: kt; onTapped: { ctl.poke(); ctl.toggleKeep(); } }
                }
                Column {
                    visible: !ctl.keepAwake
                    anchors.verticalCenter: parent.verticalCenter; spacing: 5
                    T { color: view.ink3; font.pixelSize: 11; font.features: ({ "tnum": 1 })
                        text: Math.max(0, Math.ceil(ctl.offAfter - ctl.idle)) + " sn sonra kapanır" }
                    Rectangle { width: 96; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.14)
                        Rectangle { height: 2; radius: 1; color: view.ink2; width: 96 * Math.max(0, 1 - ctl.idle / Math.max(1, ctl.offAfter))
                                    Behavior on width { NumberAnimation { duration: 250 } } } }
                }
                T { visible: ctl.keepAwake; anchors.verticalCenter: parent.verticalCenter; text: "Ekran kapanmayacak"; color: view.ink3; font.pixelSize: 11 }
            }
        }
    }

    // ================= açılış: halka =================
    // Örtü, merkezi parola alanında olan ve büyüyen bir halkanın dışında kalır; halkanın içi saydamdır ve
    // (Hyprland kilit altında masaüstünü çizmeye devam ettiği için) masaüstü görünür.
    Item {
        id: irisMask
        anchors.fill: parent
        property real r: 0
        readonly property real feather: view.width * 0.14
        readonly property int slow: Quickshell.env("MB_LOCK_SLOW") ? 10 : 1   // yalnız deneme: açılışı yavaşlat
        NumberAnimation on r { running: view.gone; from: 0; to: Math.hypot(view.width, view.height); duration: 1050 * irisMask.slow; easing.type: Easing.InOutCubic }
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: view.width / 2; centerY: view.height * 0.88; focalX: centerX; focalY: centerY
                    centerRadius: irisMask.r + irisMask.feather; focalRadius: 0
                    GradientStop { position: 0; color: "#FF000000" }
                    GradientStop { position: Math.max(0, irisMask.r / (irisMask.r + irisMask.feather)); color: "#FF000000" }
                    GradientStop { position: 1; color: "#00000000" }
                }
                startX: 0; startY: 0
                PathLine { x: view.width; y: 0 } PathLine { x: view.width; y: view.height } PathLine { x: 0; y: view.height } PathLine { x: 0; y: 0 }
            }
        }
    }
    // Örtü ve halka birer dokuya alınır (asılları gizlenir); etki ikisini birleştirir.
    // Açılış başlayana kadar dokular kurulmaz: kilit ekranı doğrudan çizilir.
    ShaderEffectSource { id: veilTex; sourceItem: view.gone ? veil : null; hideSource: view.gone; live: true; visible: false; anchors.fill: parent }
    ShaderEffectSource { id: maskTex; sourceItem: irisMask; hideSource: true; live: true; visible: false; anchors.fill: parent }
    MultiEffect {
        anchors.fill: parent
        visible: view.gone
        source: veilTex
        maskEnabled: true
        maskSource: maskTex
        maskInverted: true
        maskThresholdMin: 0.5
        maskSpreadAtMin: 0.45
    }
}
