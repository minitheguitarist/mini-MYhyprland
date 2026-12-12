pragma Singleton

// Tasarım belirteçleri. Kaynak: generated/tokens.json (node tokens/build.mjs üretir).
// Dosya değişince kendiliğinden yeniden okunur; kabuk yeniden başlamadan renk değiştirir.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var data: ({ base: {}, color: {}, wallpaper: {}, active: {}, name: "" })
    readonly property bool ready: Object.keys(data.color).length > 0
    readonly property string paletteName: data.name

    // Renk belirteci: "#RRGGBB" ya da "#RRGGBBAA" (Qt "#AARRGGBB" bekler).
    function color(key) {
        const hex = data.color[key] ?? data.wallpaper[key];
        if (!hex) return "#FF00FF"; // eksik belirteç göze batsın
        return hex.length === 9 ? "#" + hex.slice(7, 9) + hex.slice(1, 7) : hex;
    }

    // Koyu setten renk (kilit ekranı için): etkin mod açık olsa da koyu paleti verir.
    function dark(key) {
        const hex = (data.dark || data.color)[key];
        if (!hex) return "#FF00FF";
        return hex.length === 9 ? "#" + hex.slice(7, 9) + hex.slice(1, 7) : hex;
    }

    // Temel belirteç (sayı ya da metin).
    function base(key, fallback) {
        const v = data.base[key];
        return v === undefined ? fallback : v;
    }

    function family(key, fallback) { return String(base(key, fallback)).split(",")[0].replace(/"/g, "").trim(); }
    readonly property string fontSans: family("font.family.sans", "Inter")
    readonly property string fontDisplay: family("font.family.display", "Inter Display")
    readonly property string fontMono: family("font.family.mono", "JetBrains Mono")

    FileView {
        id: file
        path: Qt.resolvedUrl("generated/tokens.json")
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            // Üretici dosyayı yazarken yarım okunabilir; kısa süre sonra yeniden dene.
            try { root.data = JSON.parse(text()); }
            catch (e) { retry.restart(); }
        }
        onLoadFailed: console.warn("generated/tokens.json yok. Çalıştırın: node tokens/build.mjs")
    }

    Timer { id: retry; interval: 150; onTriggered: file.reload() }
}
