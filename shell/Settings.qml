// Ayar ekranı: görünüm, duvar kâğıdı, profiller (mobil anahtarları), oyun modu, kısayollar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.ui

Overlay {
    id: root
    name: "settings"
    onShownChanged: if (shown) { Hyprland.refreshMonitors(); Sys.refreshEdid(); }
    // Kip ya da konum değişince ekran bilgisi kısa bir gecikmeyle yeniden okunur.
    Connections { target: Store.s; function onDisplaysChanged() { reread.restart(); } }
    Timer { id: reread; interval: 1500; onTriggered: Hyprland.refreshMonitors() }
    scrim: "#8C000000"

    readonly property var sections: [
        ["gorunum", "contrast", "Görünüm"], ["duvar", "image", "Duvar kâğıdı"], ["ekran", "monitor", "Ekranlar"], ["kilit", "lock", "Kilit ekranı"], ["profil", "laptop", "Profiller"],
        ["oyun", "gamepad", "Oyun modu"], ["kisayol", "keyboard", "Kısayollar"]
    ]
    readonly property var active: Tokens.data.active || ({})
    readonly property var keys: [
        ["Super", "Spotlight"], ["Super + D", "Genel bakış"], ["Super + Enter", "Terminal"], ["Super + E", "Dosya yöneticisi"],
        ["Super + Q", "Pencereyi kapat"], ["Super + F", "Tam ekran"], ["Super + Space", "Yüzen / döşeme"],
        ["Super + Shift + Q", "Pencereyi zorla kapat"], ["Super + Shift + I", "Bölme yönü"], ["Super + J / K", "Sonraki / önceki pencere"], ["Super + 1–9", "Çalışma alanı"],
        ["Super + ← / →", "Önceki / sonraki alan"], ["Super + Tab, Alt + Tab", "Son kullanılan alan"], ["Super + tekerlek", "Alanlar arasında gezin"], ["Dört parmak yukarı", "Genel bakış"], ["Super + Shift + 1–9", "Pencereyi taşı ve git"],
        ["Super + Alt + 1–9", "Pencereyi sessizce taşı"], ["Super + ↑ / ↓", "Parlaklık"], ["Super + Shift + ↑ / ↓", "Ses"],
        ["Super + L", "Kilitle"], ["Super + N", "Kontrol paneli"], ["Super + A", "AI paneli (MY-DOT)"], ["Super + I", "Ayarlar"], ["Super + W", "Duvar kâğıdı seçici"],
        ["Super + G", "Oyun modu"], ["Super + Shift + G", "Performans göstergesi"], ["Super + Ctrl + G", "Kare hızı (FPS)"], ["Super + Shift + B", "Barı taşı"],
        ["Super + Shift + Space", "Klavye düzeni"], ["Super + Shift + E", "Güç menüsü"], ["Super + Alt + D", "Monitör profili"],
        ["Super + Shift + R", "Yapılandırmayı yenile"], ["Super + Ctrl + Shift + E", "Oturumu kapat (acil)"]
    ]

    component Row2: RowLayout {
        property string title: ""
        property string desc: ""
        default property alias control: slot.data
        Layout.fillWidth: true
        spacing: 16
        ColumnLayout {
            Layout.fillWidth: true; spacing: 1
            Label { Layout.fillWidth: true; text: parent.parent.title; size: "md"; font.weight: Font.Medium }
            Label { Layout.fillWidth: true; visible: text !== ""; text: parent.parent.desc; size: "xs"; tier: "tertiary"; wrapMode: Text.Wrap; maximumLineCount: 3 }
        }
        RowLayout { id: slot; spacing: 8 }
    }
    component H: Label { size: "xxl"; font.weight: Font.DemiBold; Layout.bottomMargin: 6 }
    component Sub: Label { size: "lg"; font.weight: Font.DemiBold; Layout.topMargin: 10 }
    component Btn: Rectangle {
        id: btn
        property string text: ""
        property bool primary: false
        signal clicked()
        implicitWidth: bl.implicitWidth + 28; implicitHeight: 32; radius: 16
        color: primary ? Tokens.color("accent.primary") : bh.hovered ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
        border.width: primary ? 0 : 1; border.color: Tokens.color("border.subtle")
        scale: bh.hovered ? 1.04 : 1
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
        Label { id: bl; anchors.centerIn: parent; text: btn.text; font.weight: Font.Medium; color: btn.primary ? Tokens.color("text.onAccent") : Tokens.color("text.primary") }
        HoverHandler { id: bh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: btn.clicked() }
    }
    component Note: Label { Layout.fillWidth: true; size: "xs"; tier: "tertiary"; wrapMode: Text.Wrap; maximumLineCount: 4 }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, Tokens.base("size.settings.width", 920))
        height: Math.min(parent.height - 48, Tokens.base("size.settings.height", 620))
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.subtle")
        clip: true
        scale: root.shown ? 1 : 0.94
        opacity: root.shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 440; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
        Behavior on opacity { NumberAnimation { duration: 130 } }
        MouseArea { anchors.fill: parent }

        RowLayout {
            anchors.fill: parent
            spacing: 0
            // ---- bölümler ----
            Rectangle {
                Layout.fillHeight: true; Layout.preferredWidth: 210
                color: Tokens.color("surface.shellRaised")
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 14; spacing: 4
                    Label { text: "Ayarlar"; size: "lg"; font.weight: Font.DemiBold; Layout.margins: 8; Layout.bottomMargin: 12 }
                    Repeater {
                        model: root.sections
                        Rectangle {
                            id: nav
                            required property var modelData
                            readonly property bool on: Store.settingsSection === modelData[0]
                            Layout.fillWidth: true; implicitHeight: 38
                            radius: Tokens.base("radius.control", 11)
                            color: on ? Tokens.color("surface.overlay") : nh.hovered ? Tokens.color("surface.shellHover") : "transparent"
                            RowLayout { anchors.fill: parent; anchors.leftMargin: 10; spacing: 10
                                Icon { name: nav.modelData[1]; size: 18; tone: nav.on ? Tokens.color("accent.primary") : Tokens.color("accent.secondary") }
                                Label { Layout.fillWidth: true; text: nav.modelData[2]; font.weight: nav.on ? Font.DemiBold : Font.Normal
                                        tier: nav.on ? "primary" : "secondary" } }
                            HoverHandler { id: nh; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Store.settingsSection = nav.modelData[0] }
                        }
                    }
                    Item { Layout.fillHeight: true }
                    Label { text: Tokens.paletteName + " · " + (root.active.mode === "light" ? "açık" : "koyu") + " · " + (root.active.saturation === "vivid" ? "canlı" : "yumuşak")
                            size: "micro"; tier: "tertiary"; Layout.margins: 8 }
                }
            }
            // ---- içerik ----
            Flickable {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.margins: 28
                contentHeight: stack.implicitHeight
                clip: true
                StackLayout {
                    id: stack
                    width: parent.width
                    currentIndex: Math.max(0, root.sections.findIndex(s => s[0] === Store.settingsSection))

                    ColumnLayout {   // Görünüm
                        spacing: 16
                        H { text: "Görünüm" }
                        Row2 { title: "Mod"; desc: "Koyu mod birincil: kabuk yüzeyleri OLED için tam siyah."
                            Seg { options: [["dark", "Koyu"], ["light", "Açık"]]; value: root.active.mode || "dark"; onPicked: v => Store.setTheme("mode", v) } }
                        Row2 { title: "Doygunluk"; desc: "Yumuşak: sakin pastel. Canlı: şeker pastel. Yalnız vurgular ve duvar kâğıdı değişir."
                            Seg { options: [["soft", "Yumuşak"], ["vivid", "Canlı"]]; value: root.active.saturation || "soft"; onPicked: v => Store.setTheme("saturation", v) } }
                        Row2 { title: "Odak imleci izler"; desc: "İmleç hangi pencerenin üzerindeyse o etkin olur; tıklamak gerekmez."
                            Toggle { checked: Store.s.followMouse; onToggled: Store.s.followMouse = !Store.s.followMouse } }
                        Row2 { title: "Bar konumu"; desc: "Üstte yatay ya da solda dikey. Kısayol: Super + Shift + B"
                            Seg { options: [["top", "Üst"], ["left", "Sol"]]; value: Store.s.barPosition; onPicked: v => Store.s.barPosition = v } }
                        Row2 { title: "Masaüstü saati"; desc: "Sol altta büyük saat ve tarih."
                            Toggle { checked: Store.s.widgets; onToggled: Store.s.widgets = !Store.s.widgets } }
                        Row2 { title: "Hava durumu"; desc: Weather.place !== "" ? "Konum: " + Weather.locs.map(l => l.name).join(" · ") + ". Değiştirmek için: tools/kur.sh konum, eklemek için: tools/kur.sh konumekle" : "Konum seçilmedi. Seçmek için: tools/kur.sh konum"
                            Toggle { checked: Store.s.weather; onToggled: Store.s.weather = !Store.s.weather } }
                        Row2 { title: "Gece ışığı"; desc: "Ekranı sıcak tona kaydırır."
                            Toggle { checked: Store.s.nightLight; onToggled: Store.s.nightLight = !Store.s.nightLight } }
                    }
                    ColumnLayout {   // Duvar kâğıdı
                        spacing: 16
                        H { text: "Duvar kâğıdı" }
                        Row2 { title: "Kaynak"; desc: Store.skwdAvailable ? "skwd-wall: kendi görselleriniz, videolar ve canlı sahneler. Yerleşik: paletin çizilmiş sahnesi." : "skwd-wall kurulu değil; yerleşik sahne kullanılıyor."
                            Seg { options: [["skwd", "skwd-wall"], ["builtin", "Yerleşik"]]; value: Store.skwd ? "skwd" : "builtin"; onPicked: v => Store.s.wallpaperSource = v } }
                        Row2 { visible: Store.skwd; title: "Seçici"; desc: "Görsel, video ya da canlı sahne seçin. Kısayol: Super + W"
                            Btn { text: "Rastgele"; onClicked: Store.run("skwd-helm random") }
                            Btn { text: "Seçiciyi aç"; primary: true; onClicked: Store.pickWallpaper() } }
                        Row2 { visible: !Store.skwd; title: "Mod"; desc: "Hareketli: sahne çok yavaş akar (pilde ve oyunda durur). Güne göre: saat dilimine göre palet seçer."
                            Seg { options: [["animated", "Hareketli"], ["manual", "Elle"], ["auto", "Güne göre"]]; value: Store.s.wallpaperMode; onPicked: v => Store.s.wallpaperMode = v } }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 4; columnSpacing: 12; rowSpacing: 12
                            Repeater {
                                model: Tokens.data.palettes || []
                                Rectangle {
                                    id: pc
                                    required property var modelData
                                    readonly property bool on: root.active.palette === modelData.id
                                    Layout.fillWidth: true; implicitHeight: 118
                                    radius: Tokens.base("radius.card", 16)
                                    color: Tokens.color("surface.shellRaised")
                                    border.width: on ? 2 : 1
                                    border.color: on ? Tokens.color("accent.primary") : Tokens.color("border.subtle")
                                    clip: true
                                    scale: ph.hovered ? 1.03 : 1
                                    Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                                    Rectangle {
                                        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                                        height: 74; radius: 11
                                        gradient: Gradient { orientation: Gradient.Horizontal
                                            GradientStop { position: 0; color: pc.modelData.swatch[0] }
                                            GradientStop { position: 0.35; color: pc.modelData.swatch[1] }
                                            GradientStop { position: 0.7; color: pc.modelData.swatch[2] }
                                            GradientStop { position: 1; color: pc.modelData.swatch[3] } }
                                    }
                                    Label { anchors { left: parent.left; bottom: parent.bottom; margins: 10 } text: pc.modelData.name; font.weight: Font.DemiBold }
                                    Label { anchors { right: parent.right; bottom: parent.bottom; margins: 10 } text: pc.modelData.hours; size: "micro"; tier: "tertiary" }
                                    HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: { if (Store.s.wallpaperMode === "auto") Store.s.wallpaperMode = "manual"; Store.setTheme("palette", pc.modelData.id); } }
                                }
                            }
                        }
                        Note { text: Store.skwd ? "Palet barın, panellerin ve pencere kenarlıklarının rengini belirler; görselden bağımsızdır. Paletlerin sahneleri skwd-wall kitaplığında \"Morning Bliss\" klasöründe durur." : "Palet değişince bar, paneller ve pencere kenarlıkları birlikte değişir. Güne göre modunda palet saat dilimine göre kendiliğinden seçilir." }
                    }
                    ColumnLayout {   // Ekranlar
                        spacing: 14
                        H { text: "Ekranlar" }
                        Repeater {
                            model: Hyprland.monitors.values
                            Rectangle {
                                id: mon
                                required property var modelData
                                readonly property var ipc: modelData.lastIpcObject || ({})
                                readonly property bool internal: modelData.name.startsWith("eDP")
                                readonly property var pref: Store.displayPrefs[Store.displayKey(modelData)] || ({})
                                readonly property string res: (ipc.width || modelData.width) + "x" + (ipc.height || modelData.height)
                                // Bu çözünürlükteki yenileme hızları: yuvarlanmış her değer için en yüksek gerçek kip, en çok beş seçenek.
                                readonly property var rates: {
                                    const best = {};
                                    for (const raw of (ipc.availableModes || [])) {
                                        const m = String(raw).replace("Hz", ""), at = m.indexOf("@");
                                        if (at < 0 || m.slice(0, at) !== res) continue;
                                        const hz = parseFloat(m.slice(at + 1)), k = Math.round(hz);
                                        if (!best[k] || hz > best[k].hz) best[k] = { hz: hz, mode: m };
                                    }
                                    // Monitörün bildirdiği ama sistemin listeye almadığı kipler (bkz. Sys.edidModes).
                                    for (const e of (Sys.edidModes[modelData.name] || [])) {
                                        const k = Math.round(e.hz);
                                        if (e.res === res && !best[k]) best[k] = { hz: e.hz, mode: e.mode };
                                    }
                                    return Object.keys(best).map(Number).sort((a, b) => b - a).slice(0, 5).map(k => [best[k].mode, k + " Hz"]);
                                }
                                readonly property string current: {
                                    const cur = Math.round(ipc.refreshRate || 0);
                                    for (const r of rates) if (parseInt(r[1]) === cur) return r[0];
                                    return "";
                                }
                                Layout.fillWidth: true
                                implicitHeight: monCol.implicitHeight + 28
                                radius: Tokens.base("radius.card", 16)
                                color: Tokens.color("surface.shellRaised")
                                border.width: 1; border.color: Tokens.color("border.subtle")
                                ColumnLayout {
                                    id: monCol
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                                    spacing: 12
                                    RowLayout { Layout.fillWidth: true; spacing: 10
                                        Icon { name: mon.internal ? "laptop" : "monitor"; size: 20; tone: Tokens.color("accent.primary") }
                                        ColumnLayout { Layout.fillWidth: true; spacing: 0
                                            Label { Layout.fillWidth: true; text: mon.internal ? "Dahili ekran" : (mon.ipc.model || mon.modelData.name); size: "md"; font.weight: Font.DemiBold }
                                            Label { Layout.fillWidth: true; size: "xs"; tier: "tertiary"; numeric: true
                                                    text: mon.modelData.name + " · " + mon.res + " · " + Math.round(mon.ipc.refreshRate || 0) + " Hz" } } }
                                    Row2 { title: "Yenileme hızı"; visible: mon.rates.length > 1
                                           desc: mon.internal && Store.s.mobile60hz ? "Pilde 60 Hz ayarı açıksa pilde bu seçim yerine 60 Hz kullanılır." : ""
                                        Seg { options: mon.rates; value: mon.pref.mode || mon.current; onPicked: v => Store.setDisplay(mon.modelData, "mode", v) } }
                                    Row2 { title: "Konum"; desc: "Dahili ekrana göre nerede duruyor?"; visible: !mon.internal
                                        Seg { options: [["left", "Solda"], ["right", "Sağda"], ["above", "Üstte"], ["below", "Altta"]]
                                              value: mon.pref.side || "right"; onPicked: v => Store.setDisplay(mon.modelData, "side", v) } }
                                }
                            }
                        }
                        Note { text: "Seçimler ekranın markasına ve modeline göre saklanır; aynı monitörü yeniden taktığınızda kendiliğinden uygulanır. Kip değişince ekran bir an kararabilir." }
                    }
                    ColumnLayout {   // Kilit ekranı
                        spacing: 16
                        H { text: "Kilit ekranı" }
                        Row2 { title: "Bildirimler"; desc: "Kilitliyken bildirimler görünsün mü? İçerik gizliyken yalnız uygulama adı ve saat görünür."
                            Seg { options: [["show", "Göster"], ["hidden", "İçerik gizli"], ["none", "Yok"]]; value: Store.s.lockNotes; onPicked: v => Store.s.lockNotes = v } }
                        Row2 { title: "Ekranı kapat"; desc: "Kilitledikten sonra ekran bu süre boşta kalınca kapanır; bir tuş uyandırır. Kilit ekranındaki \"Ekranı açık tut\" düğmesi bunu o an için durdurur."
                            Seg { options: [["10", "10 sn"], ["30", "30 sn"], ["60", "1 dk"], ["0", "Kapatma"]]; value: String(Store.s.lockOffAfter); onPicked: v => Store.s.lockOffAfter = parseInt(v) } }
                        Row2 { title: "Açılışta masaüstünü göster"; desc: "Kilit açılırken halkanın içinden masaüstü görünür. Kapalıyken kilit altında hiçbir şey çizilmez (daha sıkı, açılış sade)."
                            Toggle { checked: Store.s.lockReveal; onToggled: Store.s.lockReveal = !Store.s.lockReveal } }
                        Note { text: "Super + L kilitler. Müzik çalıyorsa (önce Cider, yoksa telefon) kapağı ve denetimleriyle görünür. Kilit ekranı açılamazsa ya da takılırsa yedek kilit (hyprlock) devreye girer; parola yanlış girildikten sonra F9 ile de yedeğe geçilebilir." }
                    }
                    ColumnLayout {   // Profiller
                        spacing: 16
                        H { text: "Profiller" }
                        RowLayout { Layout.fillWidth: true; spacing: 10
                            Repeater {
                                model: [["mobil", "laptop", "Mobil", "Pilde, dahili ekran"], ["prizde", "plug", "Prizde", "Prizde, dahili ekran"],
                                        ["masa", "monitor", "Masa", "Yalnız harici ekran"], ["cift", "dual", "Çift ekran", "Dahili + harici"]]
                                Tile { required property var modelData; Layout.fillWidth: true; implicitHeight: 62
                                       icon: modelData[1]; title: modelData[2]; subtitle: modelData[3]; active: Store.profile === modelData[0]
                                       // Masa: yalnız harici ekran; Çift ekran: ikisi de; Mobil/Prizde: otomatik (harici ekran yoksa dahili ekran zaten tek ekrandır).
                                       onClicked: Store.s.displayOverride = modelData[0] === "masa" ? "harici" : modelData[0] === "cift" ? "cift" : "auto" }
                            }
                        }
                        Note { text: "Profil kendiliğinden seçilir: bağlı ekranlara ve güç kaynağına göre; bir karta tıklayarak da seçebilirsiniz (Masa: dahili ekran kapanır, yalnız harici kalır). GPU modu: " + Sys.gpuMode + " (masaüstü yalnız gösterir; geçiş masaüstünün dışında yapılır)." }
                        Row2 { title: "Ekranlar"; desc: "Otomatik: kapak kapalıyken ve harici ekran bağlıyken dahili ekran kapanır."
                            Seg { options: [["auto", "Otomatik"], ["cift", "İkisi de"], ["harici", "Yalnız harici"]]; value: Store.s.displayOverride; onPicked: v => Store.s.displayOverride = v } }
                        Sub { text: "Mobil profil" }
                        Note { text: "Her satır ayrı bir anahtar; yalnız pilde ve dahili ekranda uygulanır. Animasyonlar kalır." }
                        Row2 { title: "Ekran 60 Hz'e iner"; desc: "Pilde 120 Hz yerine 60 Hz."
                            Toggle { checked: Store.s.mobile60hz; onToggled: Store.s.mobile60hz = !Store.s.mobile60hz } }
                        Row2 { title: "Hareketli duvar kâğıdı durur"; desc: "Pilde hareketli mod duraklar."
                            Toggle { checked: Store.s.mobileStillWallpaper; onToggled: Store.s.mobileStillWallpaper = !Store.s.mobileStillWallpaper } }
                        Row2 { title: "Cam ve gölge azalır"; desc: "Odak dışı pencerelerde bulanıklık hafifler, gölgeler kalkar."
                            Toggle { checked: Store.s.mobileReduceGlass; onToggled: Store.s.mobileReduceGlass = !Store.s.mobileReduceGlass } }
                    }
                    ColumnLayout {   // Oyun
                        spacing: 16
                        H { text: "Oyun modu" }
                        Note { text: "Açıkken efektler, animasyonlar ve boşluklar kapanır; bar kaybolur; bildirimler susar ve çıkışta özetlenir; hareketli duvar kâğıdı durur. MY-DOT modeli çalışıyorsa kapatmak isteyip istemediğiniz sorulur." }
                        Row2 { title: "Oyun açılınca kendiliğinden"; desc: "Steam oyunları, gamescope ve oyun olarak işaretli pencereler algılanır."
                            Toggle { checked: Store.s.gameAuto; onToggled: Store.s.gameAuto = !Store.s.gameAuto } }
                        Row2 { title: "Performans göstergesi"; desc: "CPU, bellek, GPU, VRAM, sıcaklık. Kısayol: Super + Shift + G"
                            Toggle { checked: Store.perfOverlay; onToggled: Store.perfOverlay = !Store.perfOverlay } }
                        Row2 { title: "Oyun modu"; desc: "Kısayol: Super + G"
                            Toggle { checked: Store.gameMode; onToggled: Store.gameMode = !Store.gameMode } }
                    }
                    ColumnLayout {   // Kısayollar
                        spacing: 6
                        H { text: "Kısayollar" }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2; columnSpacing: 28; rowSpacing: 6
                            Repeater {
                                model: root.keys
                                RowLayout {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Label { Layout.fillWidth: true; text: modelData[1]; tier: "secondary" }
                                    Rectangle { implicitWidth: kl.implicitWidth + 14; implicitHeight: 22; radius: Tokens.base("radius.chip", 7); color: Tokens.color("surface.shellRaised")
                                        Label { id: kl; anchors.centerIn: parent; text: modelData[0]; size: "xs"; font.weight: Font.Medium } }
                                }
                            }
                        }
                    }
                }
            }
        }
        Tile { anchors { right: parent.right; top: parent.top; margins: 12 } implicitWidth: 34; implicitHeight: 34; icon: "close"; onClicked: Store.close() }
    }
}
