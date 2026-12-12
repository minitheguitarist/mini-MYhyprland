// Müzik kartı: bardaki müzik çipine tıklayınca altında açılır. Zeminde albüm kapağı, üstünde kaynak,
// şarkı, dalgalı ilerleme çizgisi (tıklayınca o noktaya atlar) ve denetimler.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.ui

Overlay {
    id: root
    name: "media"
    keyboard: true
    onShownChanged: if (shown) Media.update()

    readonly property bool left: Store.s.barPosition === "left"
    readonly property real barSize: Tokens.base("bar.thickness", 34) + Tokens.base("bar.offset", 6) + 8

    component Ctl: Rectangle {
        id: ctl
        property string icon: ""
        property bool primary: false
        signal clicked()
        implicitWidth: primary ? 40 : 32; implicitHeight: primary ? 40 : 32; radius: width / 2
        color: primary ? Tokens.color("accent.primary") : ch.hovered ? Qt.rgba(1, 1, 1, 0.16) : "transparent"
        scale: ch.hovered ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.4 } }
        Icon { anchors.centerIn: parent; name: ctl.icon; size: 18
               line: ctl.primary ? Tokens.color("text.onAccent") : "#FFFFFF"; tone: line; toneOpacity: ctl.primary ? 0.35 : 0.5 }
        HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: ctl.clicked() }
    }

    ClippingRectangle {
        id: card
        width: 400; height: 196
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shellRaised")
        border.width: 1; border.color: Tokens.color("border.subtle")
        x: root.left ? root.barSize : Math.max(10, Math.min(parent.width - width - 10, Store.mediaAnchor))
        y: root.left ? Math.max(10, Math.min(parent.height - height - 10, Store.mediaAnchor)) : root.barSize

        transformOrigin: root.left ? Item.Left : Item.TopLeft
        scale: root.shown ? 1 : 0.88
        opacity: root.shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
        Behavior on opacity { NumberAnimation { duration: 140 } }
        MouseArea { anchors.fill: parent }   // kart içine tıklama kapatmasın

        // zemin: kapak, bulanık ve karartılmış
        Image {
            id: art
            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(400, 400)
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source: art
            visible: Media.art !== "" && art.status === Image.Ready
            blurEnabled: true; blur: 0.55; blurMax: 32
            saturation: 0.15
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.38) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.78) }
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 2
            RowLayout {
                Layout.fillWidth: true; spacing: 7
                Icon { name: "music"; size: 15; line: "#FFFFFF"; tone: Tokens.color("accent.primary") }
                Label { Layout.fillWidth: true; text: Media.source; size: "xs"; color: Qt.rgba(1, 1, 1, 0.78) }
            }
            Item { Layout.preferredHeight: 6 }
            Label { Layout.fillWidth: true; text: Media.title; size: "xl"; font.weight: Font.DemiBold; color: "#FFFFFF" }
            Label { Layout.fillWidth: true; text: Media.artist; size: "md"; color: Qt.rgba(1, 1, 1, 0.8) }
            Item { Layout.fillHeight: true }
            Wave {
                id: wave
                Layout.fillWidth: true; Layout.preferredHeight: 26
                progress: Media.progress
                playing: Media.playing && root.shown
                tint: Tokens.color("accent.primary")
                track: "#FFFFFF"
                wavelength: 26; maxAmplitude: 4.5; stroke: 3.2; thumb: 6; speed: 0.13
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Media.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: e => Media.seek((e.x - 7) / (width - 14))
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Label { text: Media.clock(Media.position); size: "xs"; numeric: true; color: Qt.rgba(1, 1, 1, 0.75) }
                Item { Layout.fillWidth: true }
                Ctl { icon: "prev"; onClicked: if (Media.player) Media.player.previous() }
                Ctl { icon: Media.playing ? "pause" : "play"; primary: true; onClicked: if (Media.player) Media.player.togglePlaying() }
                Ctl { icon: "next"; onClicked: if (Media.player) Media.player.next() }
                Item { Layout.fillWidth: true }
                Label { text: Media.clock(Media.length); size: "xs"; numeric: true; color: Qt.rgba(1, 1, 1, 0.75) }
            }
        }
    }
}
