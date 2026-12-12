// Bir tepsi menüsünün (ya da alt menüsünün) satırları. Alt menü, satırın altında açılır (aynı bileşen, iç içe).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.ui

Column {
    id: list
    property var handle: null          // QsMenuHandle: tepsi öğesinin menüsü ya da alt menüsü olan bir satır
    property int depth: 0
    signal picked()
    width: parent ? parent.width : 240
    spacing: 1

    QsMenuOpener { id: opener; menu: list.handle }

    Repeater {
        model: opener.children
        Column {
            id: row
            required property var modelData
            property bool open: false
            // Menü metinlerindeki klavye kısaltması işaretleri ("_Aç", "&Aç") gösterilmez.
            readonly property string label: String(modelData.text || "").replace(/_(?=\S)/g, "").replace(/&(?=\S)/g, "")
            width: list.width

            Rectangle { visible: row.modelData.isSeparator; width: parent.width - 16; x: 8; height: 1; color: Tokens.color("border.subtle") }
            Item { visible: row.modelData.isSeparator; width: 1; height: 3 }

            Rectangle {
                visible: !row.modelData.isSeparator
                width: parent.width; height: 32; radius: 9
                color: rh.hovered && row.modelData.enabled ? Tokens.color("surface.shellHover") : "transparent"
                opacity: row.modelData.enabled ? 1 : 0.42
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 10 + list.depth * 12; anchors.rightMargin: 8; spacing: 9
                    // onay kutusu / seçenek düğmesi
                    Rectangle {
                        visible: row.modelData.buttonType !== QsMenuButtonType.None
                        Layout.preferredWidth: 14; Layout.preferredHeight: 14
                        radius: row.modelData.buttonType === QsMenuButtonType.RadioButton ? 7 : 4
                        color: row.modelData.checkState !== Qt.Unchecked ? Tokens.color("accent.primary") : "transparent"
                        border.width: 1.5; border.color: row.modelData.checkState !== Qt.Unchecked ? Tokens.color("accent.primary") : Tokens.color("text.tertiary")
                        Icon { anchors.centerIn: parent; name: "check"; size: 11; line: Tokens.color("text.onAccent"); visible: row.modelData.checkState !== Qt.Unchecked }
                    }
                    IconImage { visible: String(row.modelData.icon || "") !== ""; source: row.modelData.icon || ""; implicitSize: 16 }
                    Label { Layout.fillWidth: true; text: row.label; size: "sm" }
                    Icon { visible: row.modelData.hasChildren; name: row.open ? "chevronDown" : "chevronRight"; size: 14; line: Tokens.color("text.tertiary") }
                }
                HoverHandler { id: rh; cursorShape: row.modelData.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler {
                    enabled: row.modelData.enabled
                    onTapped: {
                        if (row.modelData.hasChildren) { row.open = !row.open; return; }
                        row.modelData.triggered();
                        list.picked();
                    }
                }
            }
            Loader {
                active: row.open && row.modelData.hasChildren
                visible: active
                width: parent.width
                source: "TrayMenuList.qml"
                onLoaded: { item.handle = row.modelData; item.depth = list.depth + 1; item.picked.connect(list.picked); }
            }
        }
    }
}
