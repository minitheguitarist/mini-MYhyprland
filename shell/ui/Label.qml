// Kabuk metni: yazı tipi ve varsayılan renk belirteçten.
import QtQuick
import qs

Text {
    property string size: "sm"   // micro xs sm md lg xl xxl title display
    property string tier: "primary"   // primary | secondary | tertiary
    font.family: Tokens.fontSans
    font.pixelSize: Tokens.base("font.size." + size, 12.5)
    color: Tokens.color("text." + tier)
    elide: Text.ElideRight
    renderType: Text.NativeRendering
}
