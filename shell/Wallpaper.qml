// Duvar kâğıdı: paletin prosedürel sahnesi (saten bantlar ve cam kıvrımlar), belirteç renkleriyle çizilir.
// Sabit modda bir kez çizilir. Hareketli modda aynı çizim çok yavaş kayar ve nefes alır; pilde
// (ayar açıksa) ve oyun modunda durur.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.ui
import "WallpaperPaint.js" as Paint

PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    visible: !Store.skwd   // skwd-wall seçiliyken arka planı o çizer

    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "morningbliss-wallpaper"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: Tokens.color("surface.shell")

    readonly property bool moving: visible && Store.s.wallpaperMode === "animated" && !Store.gameMode
        && !(Sys.onBattery && Store.s.mobileStillWallpaper)
    readonly property string scene: (Tokens.data.scene || "satin")
    readonly property var colors: Tokens.data.wallpaper || ({})
    onColorsChanged: canvas.requestPaint()
    onSceneChanged: canvas.requestPaint()

    Item {
        id: stage
        anchors.fill: parent
        // Kayma payı: çizim ekrandan %6 büyük.
        Canvas {
            id: canvas
            width: Math.ceil(parent.width * 1.06)
            height: Math.ceil(parent.height * 1.06)
            x: (parent.width - width) / 2 + drift.dx
            y: (parent.height - height) / 2 + drift.dy
            scale: 1 + drift.breath
            renderStrategy: Canvas.Threaded
            visible: Tokens.ready
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                if (Object.keys(root.colors).length) Paint.paint(ctx, width, height, root.scene, root.colors, 0, 1);
            }
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
        }
        QtObject {
            id: drift
            property real phase: 0
            readonly property real dx: Math.sin(phase) * stage.width * 0.022
            readonly property real dy: Math.cos(phase * 0.8) * stage.height * 0.022
            readonly property real breath: (Math.sin(phase * 0.5) + 1) * 0.006
            NumberAnimation on phase {
                running: root.moving
                from: 0; to: Math.PI * 20
                duration: Tokens.base("motion.wallpaper.periodSeconds", 70) * 10000
                loops: Animation.Infinite
            }
        }
    }
    // Koyu modda duvar kâğıdını hafifçe kısan örtü.
    Rectangle { anchors.fill: parent; color: Tokens.color("wallpaper.scrim") }
}
