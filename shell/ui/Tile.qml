// Tıklanabilir karo: ikon + başlık (+ alt yazı). Kontrol panelinde ve menülerde kullanılır.
import QtQuick
import QtQuick.Layouts
import qs

Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool danger: false
    signal clicked()

    implicitHeight: Tokens.base("size.controlLarge", 52)
    implicitWidth: 180
    radius: title === "" ? height / 2 : Tokens.base("radius.card", 16)
    color: active ? Tokens.color("accent.primary")
         : hov.hovered || activeFocus ? Tokens.color("surface.shellHover") : Tokens.color("surface.shellRaised")
    Behavior on color { ColorAnimation { duration: 120 } }
    scale: tap.pressed ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.5 } }
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0
    border.color: Tokens.color("focus.ring")

    readonly property color ink: active ? Tokens.color("text.onAccent") : danger ? Tokens.color("state.danger") : Tokens.color("text.primary")

    // Başlıksız kullanım: yuvarlak ikon düğmesi (ikon tam ortada).
    readonly property bool iconOnly: title === ""
    Icon {
        visible: root.iconOnly && root.icon !== ""
        anchors.centerIn: parent
        size: Math.min(20, root.height * 0.55)
        name: root.icon; line: root.ink; tone: root.active ? root.ink : Tokens.color("accent.secondary")
    }
    RowLayout {
        visible: !root.iconOnly
        anchors.fill: parent
        anchors.leftMargin: 14; anchors.rightMargin: 12
        spacing: 10
        Icon { name: root.icon; line: root.ink; tone: root.active ? root.ink : Tokens.color("accent.secondary"); visible: root.icon !== "" }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Label { Layout.fillWidth: true; text: root.title; color: root.ink; font.weight: Font.DemiBold }
            Label {
                Layout.fillWidth: true; visible: text !== ""; text: root.subtitle; size: "xs"
                color: root.active ? root.ink : Tokens.color("text.tertiary"); opacity: root.active ? 0.75 : 1
            }
        }
    }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: root.clicked() }
    Keys.onReturnPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()
}
