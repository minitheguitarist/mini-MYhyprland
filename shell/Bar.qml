// Bar (iskelet): yüzen, opak siyah, tam genişlik. Şimdilik çalışma alanları ve saat.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property var monitor: Hyprland.monitorFor(screen)
    // Ekran başına alan seti: dahili 1–9, harici 11–19 (hypr/mb/workspaces.lua ile aynı kural).
    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property int offset: activeId > 10 ? 10 : 0

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "morningbliss-bar"
    anchors { top: true; left: true; right: true }
    margins {
        top: Tokens.base("bar.offset", 6)
        left: Tokens.base("gap.outer", 10)
        right: Tokens.base("gap.outer", 10)
    }
    implicitHeight: Tokens.base("bar.thickness", 34)
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        radius: Tokens.base("radius.bar", 13)
        color: Tokens.color("surface.shell")
        border.width: 1
        border.color: Tokens.color("border.subtle")

        RowLayout {
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: 9
                Rectangle {
                    id: chip
                    required property int index
                    readonly property int wsId: root.offset + index + 1
                    readonly property bool active: root.activeId === wsId
                    readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId)

                    implicitWidth: active ? 30 : 22
                    implicitHeight: 22
                    radius: Tokens.base("radius.chip", 7)
                    color: active ? Tokens.color("accent.primary") : hover.hovered ? Tokens.color("surface.shellHover") : "transparent"
                    Behavior on implicitWidth { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
                    Behavior on color { ColorAnimation { duration: 140 } }

                    Text {
                        anchors.centerIn: parent
                        text: chip.index + 1
                        font.family: Tokens.fontSans
                        font.pixelSize: Tokens.base("font.size.xs", 11.5)
                        font.weight: chip.active ? Font.DemiBold : Font.Medium
                        color: chip.active ? Tokens.color("text.onAccent")
                             : chip.occupied ? Tokens.color("text.primary") : Tokens.color("text.tertiary")
                    }
                    HoverHandler { id: hover }
                    TapHandler { onTapped: Hyprland.dispatch("hl.dsp.focus({ workspace = " + chip.wsId + " })") }
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.family: Tokens.fontSans
            font.pixelSize: Tokens.base("font.size.sm", 12.5)
            font.weight: Font.DemiBold
            color: Tokens.color("text.primary")
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: Tokens.paletteName
            font.family: Tokens.fontSans
            font.pixelSize: Tokens.base("font.size.xs", 11.5)
            color: Tokens.color("text.tertiary")
        }
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
}
