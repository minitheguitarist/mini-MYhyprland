// İki tonlu ikon: "f" pastel dolgu, "l" çizgi. Veri: IconData.js (prototipteki set).
import QtQuick
import qs
import "../IconData.js" as IconData

Item {
    id: root
    property string name: ""
    property real size: Tokens.base("size.icon.md", 20)
    property color line: Tokens.color("text.primary")
    property color tone: Tokens.color("accent.secondary")
    property real toneOpacity: 0.45

    implicitWidth: size
    implicitHeight: size

    function hex(c) { return encodeURIComponent(Qt.rgba(c.r, c.g, c.b, 1).toString().slice(0, 7)); }

    Image {
        anchors.fill: parent
        sourceSize: Qt.size(Math.ceil(root.size * 2), Math.ceil(root.size * 2))
        smooth: true
        visible: IconData.data[root.name] !== undefined
        source: {
            const d = IconData.data[root.name];
            if (!d) return "";
            const sw = Tokens.base("size.iconStroke", 1.6);
            const fill = d.f ? "<path d='" + d.f + "' fill='" + root.hex(root.tone) + "' fill-opacity='" + root.toneOpacity + "'/>" : "";
            return "data:image/svg+xml;utf8,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'>" + fill +
                "<path d='" + d.l + "' fill='none' stroke='" + root.hex(root.line) + "' stroke-opacity='" + root.line.a +
                "' stroke-width='" + sw + "' stroke-linecap='round' stroke-linejoin='round'/></svg>";
        }
    }
}
