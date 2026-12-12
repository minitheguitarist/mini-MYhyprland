// Tepsi simgesinin sağ tık menüsü: uygulamanın kendi menüsü, kabuğun görünümüyle. Simgenin altında açılır;
// dışına tıklayınca ya da Esc ile kapanır.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.ui

Overlay {
    id: root
    name: "tray"
    readonly property var item: Store.trayItem
    readonly property bool left: Store.s.barPosition === "left"
    readonly property real barSize: Tokens.base("bar.thickness", 34) + Tokens.base("bar.offset", 6) + 8
    onShownChanged: if (!shown) Store.trayItem = null

    Rectangle {
        id: card
        width: 264
        height: Math.min(parent.height - root.barSize - 20, col.implicitHeight + 16)
        radius: Tokens.base("radius.card", 16)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.subtle")
        x: root.left ? root.barSize : Math.max(10, Math.min(parent.width - width - 10, Store.trayAnchor - width / 2))
        y: root.left ? Math.max(10, Math.min(parent.height - height - 10, Store.trayAnchor - 20)) : root.barSize
        clip: true

        transformOrigin: root.left ? Item.Left : Item.Top
        scale: root.shown ? 1 : 0.9
        opacity: root.shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        MouseArea { anchors.fill: parent }

        Flickable {
            anchors.fill: parent; anchors.margins: 8
            contentHeight: col.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: col
                width: parent.width
                spacing: 4
                Label { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.topMargin: 2; visible: text !== ""
                        text: root.item ? (root.item.tooltipTitle || root.item.title || root.item.id || "") : ""; size: "micro"; caps: true; tier: "tertiary" }
                Loader {
                    Layout.fillWidth: true
                    active: root.shown && root.item !== null && root.item.hasMenu
                    source: "TrayMenuList.qml"
                    onLoaded: { item.handle = root.item.menu; item.picked.connect(Store.close); }
                }
                Label { visible: root.item !== null && !root.item.hasMenu; Layout.margins: 10; text: "Bu uygulamanın menüsü yok."; tier: "secondary" }
            }
        }
    }
}
