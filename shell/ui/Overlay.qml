// Tam ekran katman tabanı: odaktaki ekranda açılır, dışına tıklayınca ya da Esc ile kapanır.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

PanelWindow {
    id: root
    property string name: ""            // Store.open ile eşleşen ad
    property color scrim: "transparent"
    property bool keyboard: true
    default property alias content: holder.data
    readonly property bool shown: Store.open === name

    screen: Store.focusedScreen
    visible: shown
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "morningbliss-" + name
    WlrLayershell.keyboardFocus: keyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        color: root.scrim
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Tokens.base("motion.duration.fade", 200) } }
        MouseArea { anchors.fill: parent; onClicked: Store.close() }
    }
    Item {
        id: holder
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Store.close()
    }
}
