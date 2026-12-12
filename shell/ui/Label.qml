// Kabuk metni. Yazı tipi rolü boyuta göre seçilir:
//   20 px'in altı  → Inter (metin kesimi), küçük boyutta hafif açık harf arası
//   20 px ve üstü  → Inter Display (başlık kesimi), sıkı harf arası
// numeric: sayılar eş genişlikte (saat, yüzde, ölçüm) ve iki nokta sayı hizasında.
// caps: büyük harfli etiket; noktalama büyük harfe göre hizalanır, harf arası açılır.
import QtQuick
import qs

Text {
    id: root
    property string size: "sm"        // micro xs sm md lg xl xxl title display hero
    property string tier: "primary"   // primary | secondary | tertiary
    property bool numeric: false
    property bool caps: false
    property bool mono: false

    readonly property real px: Tokens.base("font.size." + size, 12.5)
    readonly property bool display: !mono && px >= Tokens.base("font.display.minSize", 20)
    readonly property real tracking: caps ? Tokens.base("font.tracking.caps", 0.08)
        : mono ? 0
        : px >= 100 ? Tokens.base("font.tracking.hero", -0.035)
        : display ? Tokens.base("font.tracking.display", -0.02)
        : px >= 15 ? Tokens.base("font.tracking.tight", -0.011)
        : px < 12 ? Tokens.base("font.tracking.small", 0.006)
        : 0

    font.family: mono ? Tokens.fontMono : display ? Tokens.fontDisplay : Tokens.fontSans
    font.pixelSize: px
    font.letterSpacing: px * tracking
    font.capitalization: caps ? Font.AllUppercase : Font.MixedCase
    font.features: numeric ? ({ "tnum": 1, "case": 1 }) : caps ? ({ "case": 1 }) : ({})
    color: Tokens.color("text." + tier)
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
