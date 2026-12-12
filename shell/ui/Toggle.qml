// Anahtar (aç/kapa).
import QtQuick
import qs

Rectangle {
    id: root
    property bool checked: false
    signal toggled()

    implicitWidth: Tokens.base("size.toggle.width", 38)
    implicitHeight: Tokens.base("size.toggle.height", 22)
    radius: height / 2
    color: checked ? Tokens.color("accent.primary") : Tokens.color("surface.overlay")
    Behavior on color { ColorAnimation { duration: 140 } }
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Tokens.color("focus.ring")

    Rectangle {
        width: parent.height - 6; height: width; radius: width / 2
        y: 3
        x: root.checked ? parent.width - width - 3 : 3
        color: root.checked ? Tokens.color("text.onAccent") : Tokens.color("text.secondary")
        Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
    }
    TapHandler { onTapped: root.toggled() }
    Keys.onSpacePressed: root.toggled()
    Keys.onReturnPressed: root.toggled()
}
