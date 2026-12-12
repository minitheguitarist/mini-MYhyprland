// Duvar kâğıdı (sabit mod, iskelet): paletin gök renklerinden yumuşak bir gradyan.
// Prototipteki prosedürel sahneler ve hareketli mod sonraki alt aşamada taşınacak.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.ui

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "morningbliss-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Tokens.color("surface.shell")

    Rectangle {
        anchors.fill: parent
        visible: Tokens.ready
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Tokens.color("wallpaper.sky.0") }
            GradientStop { position: 0.38; color: Tokens.color("wallpaper.sky.1") }
            GradientStop { position: 0.72; color: Tokens.color("wallpaper.sky.2") }
            GradientStop { position: 1.0; color: Tokens.color("wallpaper.sky.3") }
        }
    }
    // Koyu modda duvar kâğıdını hafifçe kısan örtü.
    Rectangle { anchors.fill: parent; color: Tokens.color("wallpaper.scrim") }
}
