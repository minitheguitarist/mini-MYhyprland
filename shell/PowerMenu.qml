// Güç menüsü: kilitle, uyku, oturumu kapat, yeniden başlat, kapat. Yıkıcı eylemler ikinci tıklamayla onaylanır.
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.ui

Overlay {
    id: root
    name: "power"
    scrim: "#99000000"
    property string armed: ""
    onShownChanged: { armed = ""; if (shown) first.forceActiveFocus(); }

    readonly property var items: [
        { id: "lock", icon: "lock", title: "Kilitle", cmd: '"${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bin/kilit.sh"', confirm: false },
        { id: "sleep", icon: "sleep", title: "Uyku", cmd: "systemctl suspend", confirm: false },
        { id: "logout", icon: "logout", title: "Oturumu kapat", cmd: "uwsm stop || hyprctl dispatch 'hl.dsp.exit()'", confirm: true },
        { id: "restart", icon: "restart", title: "Yeniden başlat", cmd: "systemctl reboot", confirm: true },
        { id: "off", icon: "power", title: "Kapat", cmd: "systemctl poweroff", confirm: true }
    ]
    function pick(it) {
        if (it.confirm && armed !== it.id) { armed = it.id; return; }
        Store.close();
        Store.run(it.cmd);
    }

    Rectangle {
        anchors.centerIn: parent
        width: row.implicitWidth + 32; height: row.implicitHeight + 32
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.subtle")
        scale: root.shown ? 1 : 0.88
        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.9 } }
        MouseArea { anchors.fill: parent }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 10
            Repeater {
                model: root.items
                Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    readonly property bool arm: root.armed === modelData.id
                    implicitWidth: 112; implicitHeight: 108
                    radius: Tokens.base("radius.card", 16)
                    color: arm ? Tokens.color("state.danger") : hov.hovered || activeFocus ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    activeFocusOnTab: true
                    border.width: activeFocus ? 2 : 0; border.color: Tokens.color("focus.ring")
                    Component.onCompleted: if (index === 0) first.target = cell
                    Column {
                        anchors.centerIn: parent; spacing: 10
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: cell.modelData.icon; size: 30
                               line: cell.arm ? Tokens.color("text.onAccent") : Tokens.color("text.primary")
                               tone: cell.modelData.confirm ? Tokens.color("accent.warm") : Tokens.color("accent.secondary") }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: cell.arm ? "Emin misiniz?" : cell.modelData.title
                                size: "xs"; font.weight: Font.Medium; color: cell.arm ? Tokens.color("text.onAccent") : Tokens.color("text.primary") }
                    }
                    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.pick(cell.modelData) }
                    Keys.onReturnPressed: root.pick(modelData)
                    Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus()
                    Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus()
                    Keys.onEscapePressed: Store.close()
                }
            }
        }
    }
    QtObject { id: first; property Item target: null; function forceActiveFocus() { if (target) target.forceActiveFocus(); } }
}
