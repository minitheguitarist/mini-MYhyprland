// Bölmeli seçim (radyo grubu).
import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root
    property var options: []     // [[değer, etiket], ...]
    property string value: ""
    signal picked(string v)

    implicitHeight: 34
    implicitWidth: row.implicitWidth + 6
    radius: Tokens.base("radius.control", 11)
    color: Tokens.color("surface.shellRaised")

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.margins: 3
        spacing: 2
        Repeater {
            model: root.options
            Rectangle {
                id: cell
                required property var modelData
                readonly property bool on: root.value === modelData[0]
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitWidth: lbl.implicitWidth + 24
                radius: Tokens.base("radius.control", 11) - 3
                color: on ? Tokens.color("accent.primary") : hov.hovered ? Tokens.color("surface.shellHover") : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
                Label {
                    id: lbl
                    anchors.centerIn: parent
                    text: cell.modelData[1]
                    font.weight: cell.on ? Font.DemiBold : Font.Medium
                    color: cell.on ? Tokens.color("text.onAccent") : Tokens.color("text.secondary")
                }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.picked(cell.modelData[0]) }
            }
        }
    }
}
