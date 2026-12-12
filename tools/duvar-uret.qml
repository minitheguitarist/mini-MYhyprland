// Paletlerin prosedürel sahnelerini PNG olarak yazar. tools/duvar-uret.sh çalıştırır; elle çağırmayın.
// Argümanlar: <wallpapers.json> <çıktı dizini> <genişlik> <yükseklik>
import QtQuick
import "../shell/WallpaperPaint.js" as Paint

Window {
    id: root
    width: 64; height: 64; visible: true
    readonly property var args: Qt.application.arguments.slice(-4)
    property var jobs: []
    property int index: -1

    function next() {
        index += 1;
        if (index >= jobs.length) { Qt.quit(); return; }
        canvas.requestPaint();
    }
    Component.onCompleted: {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", "file://" + args[0], false);
        xhr.send();
        jobs = JSON.parse(xhr.responseText);
        next();
    }
    Canvas {
        id: canvas
        width: Number(root.args[2]); height: Number(root.args[3])
        renderTarget: Canvas.Image
        onPaint: {
            if (root.index < 0) return;
            const job = root.jobs[root.index], ctx = getContext("2d");
            ctx.reset();
            Paint.paint(ctx, width, height, job.scene, job.colors, 0, 1);
        }
        // save() çizim olayını yeniden tetikler; kaydetme olayın dışında, bir kez yapılır.
        onPainted: if (root.index >= 0 && !saver.running) saver.start()
    }
    Timer {
        id: saver
        interval: 1
        onTriggered: {
            const out = root.args[1] + "/" + root.jobs[root.index].file + ".png";
            console.log((canvas.save(out) ? "Yazıldı: " : "YAZILAMADI: ") + out);
            root.next();
        }
    }
}
