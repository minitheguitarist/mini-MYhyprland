// Kaydırıcı: solda ikon, dolgu vurgu renginde.
import QtQuick
import qs

Rectangle {
    id: root
    property real value: 0      // 0..1
    property string icon: ""
    signal moved(real v)

    implicitHeight: Tokens.base("size.slider", 40)
    implicitWidth: 240
    radius: Tokens.base("radius.control", 11)
    color: Tokens.color("surface.shellRaised")
    clip: true

    Rectangle {
        width: Math.max(parent.height, parent.width * root.value)
        height: parent.height
        radius: parent.radius
        color: Tokens.color("accent.primary")
        Behavior on width { NumberAnimation { duration: 90 } }
    }
    Icon {
        x: 11; anchors.verticalCenter: parent.verticalCenter
        name: root.icon; size: 18
        line: Tokens.color("text.onAccent"); tone: Tokens.color("text.onAccent"); toneOpacity: 0.25
    }
    MouseArea {
        anchors.fill: parent
        function set(mx) { root.moved(Math.max(0, Math.min(1, mx / width))); }
        onPressed: e => set(e.x)
        onPositionChanged: e => { if (pressed) set(e.x); }
        onWheel: w => root.moved(Math.max(0, Math.min(1, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
