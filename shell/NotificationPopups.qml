// Bildirim kartları: sağ üstten kayarak gelir, en fazla üç kart yığılır.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.ui

PanelWindow {
    id: root
    screen: Store.focusedScreen
    visible: Notifs.popups.length > 0
    color: "transparent"
    anchors { top: true; right: true }
    margins {
        top: Tokens.base("bar.offset", 6) + (Store.s.barPosition === "top" ? Tokens.base("bar.thickness", 34) + Tokens.base("gap.outer", 10) : 4)
        right: Tokens.base("gap.outer", 10)
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "morningbliss-notifications"
    implicitWidth: Tokens.base("size.notification.width", 368)
    implicitHeight: Math.max(1, list.implicitHeight)

    Column {
        id: list
        width: parent.width
        spacing: 8
        move: Transition { NumberAnimation { properties: "y"; duration: 360; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }

        Repeater {
            model: Notifs.popups
            Rectangle {
                id: card
                required property var modelData
                width: list.width
                implicitHeight: body.implicitHeight + 24
                radius: Tokens.base("radius.panel", 22)
                color: Tokens.color("surface.shell")
                border.width: 1; border.color: Tokens.color("border.subtle")

                // sağdan yayla kayarak giriş
                transform: Translate { id: slide; x: card.width + 20 }
                Component.onCompleted: enter.start()
                NumberAnimation { id: enter; target: slide; property: "x"; to: 0; duration: 520; easing.type: Easing.OutBack; easing.overshoot: 1.4 }

                Timer {
                    interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : Tokens.base("motion.duration.notification", 5500)
                    running: !hov.hovered
                    onTriggered: Notifs.drop(card.modelData)
                }
                RowLayout {
                    id: body
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12; leftMargin: 14; rightMargin: 14 }
                    spacing: 12
                    Rectangle {
                        Layout.alignment: Qt.AlignTop
                        width: 36; height: 36; radius: Tokens.base("radius.control", 11)
                        color: Tokens.color("surface.shellRaised")
                        IconImage {
                            anchors.centerIn: parent; implicitSize: 24
                            visible: source != ""
                            source: card.modelData.image || (card.modelData.appIcon ? Quickshell.iconPath(card.modelData.appIcon, true) : "")
                        }
                        Icon { anchors.centerIn: parent; name: "bell"; visible: !card.modelData.image && !card.modelData.appIcon; tone: Tokens.color("accent.warm") }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Label { Layout.fillWidth: true; text: card.modelData.appName; size: "micro"; tier: "tertiary"; caps: true }
                        Label { Layout.fillWidth: true; text: card.modelData.summary; font.weight: Font.DemiBold }
                        Label {
                            Layout.fillWidth: true; visible: text !== ""
                            text: card.modelData.body; tier: "secondary"; textFormat: Text.PlainText
                            wrapMode: Text.Wrap; maximumLineCount: 3
                        }
                        Flow {
                            Layout.fillWidth: true; Layout.topMargin: 6
                            visible: card.modelData.actions.length > 0
                            spacing: 6
                            Repeater {
                                model: card.modelData.actions
                                Rectangle {
                                    id: act
                                    required property var modelData
                                    width: al.implicitWidth + 22; height: 28
                                    radius: Tokens.base("radius.control", 11)
                                    color: ah.hovered ? Tokens.color("accent.primary") : Tokens.color("surface.shellRaised")
                                    Label { id: al; anchors.centerIn: parent; text: act.modelData.text; size: "xs"; font.weight: Font.Medium
                                            color: ah.hovered ? Tokens.color("text.onAccent") : Tokens.color("text.primary") }
                                    HoverHandler { id: ah; cursorShape: Qt.PointingHandCursor }
                                    // Eylem bildirimi kapatabilir; kart yok olmadan önce bildirimi elde tut.
                                    TapHandler { onTapped: { const n = card.modelData; act.modelData.invoke(); Notifs.drop(n); } }
                                }
                            }
                        }
                    }
                }
                HoverHandler { id: hov }
                TapHandler { onTapped: Notifs.drop(card.modelData) }
            }
        }
    }
}
