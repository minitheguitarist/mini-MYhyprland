// OSD: ses ve parlaklık değişince alt ortada kısa süre görünür.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.ui

PanelWindow {
    id: root
    property string icon: "volume"
    property real value: 0
    property bool ready: false

    function show(ic, v) {
        if (!ready || Store.open === "panel") return;
        icon = ic; value = v; visible = true; hide.restart();
    }
    Connections {
        target: Sys
        function onVolumeChanged() { root.show(Sys.muted ? "volumeMute" : "volume", Sys.volume); }
        function onMutedChanged() { root.show(Sys.muted ? "volumeMute" : "volume", Sys.muted ? 0 : Sys.volume); }
        function onBrightnessChanged() { root.show("sun", Sys.brightness); }
    }
    // Açılışta ilk değerler okunurken OSD çıkmasın.
    Timer { interval: 1500; running: true; onTriggered: root.ready = true }
    Timer { id: hide; interval: Tokens.base("motion.duration.osd", 1500); onTriggered: root.visible = false }

    screen: Store.focusedScreen
    visible: false
    color: "transparent"
    anchors { bottom: true }
    margins.bottom: 64
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "morningbliss-osd"
    implicitWidth: Tokens.base("size.osd.width", 280)
    implicitHeight: 52

    Rectangle {
        anchors.fill: parent
        radius: Tokens.base("radius.card", 16)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.subtle")
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16; anchors.rightMargin: 16
            spacing: 12
            Icon { name: root.icon }
            Rectangle {
                Layout.fillWidth: true
                height: 6; radius: 3
                color: Tokens.color("surface.overlay")
                Rectangle {
                    height: parent.height; radius: 3
                    width: parent.width * Math.max(0, Math.min(1, root.value))
                    color: Tokens.color("accent.primary")
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }
                }
            }
            Label { text: Math.round(root.value * 100); tier: "secondary"; numeric: true; Layout.preferredWidth: 26; horizontalAlignment: Text.AlignRight }
        }
    }
}
