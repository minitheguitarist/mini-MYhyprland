// Spotlight: uygulama, kabuk eylemi, hesap ve web araması. Super'e tek basışla açılır.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.ui

Overlay {
    id: root
    name: "spotlight"
    scrim: Tokens.color("wallpaper.scrim")
    onShownChanged: if (shown) { input.text = ""; sel = 0; input.forceActiveFocus(); }

    property int sel: 0
    readonly property var actions: [
        { kind: "action", name: "Ayarlar", hint: "Görünüm, duvar kâğıdı, profiller", icon: "settings", run: () => { Store.settingsSection = "gorunum"; Store.open = "settings"; } },
        { kind: "action", name: "Duvar kâğıdı", hint: "skwd-wall seçicisi · Super+W", icon: "image", run: () => { Store.close(); Store.run("skwd-wall-v2"); } },
        { kind: "action", name: "Genel bakış", hint: "Super+D", icon: "overview", run: () => Store.open = "overview" },
        { kind: "action", name: "Kilitle", hint: "Super+L", icon: "lock", run: () => { Store.close(); Store.run("hyprlock"); } },
        { kind: "action", name: "Güç menüsü", hint: "Kapat, yeniden başlat, uyku", icon: "power", run: () => Store.open = "power" },
        { kind: "action", name: "Oyun modu", hint: "Super+G", icon: "gamepad", run: () => { Store.close(); Store.gameMode = !Store.gameMode; } },
        { kind: "action", name: "Rahatsız etme", hint: "Bildirimleri sustur", icon: "bellOff", run: () => { Store.close(); Store.dnd = !Store.dnd; } },
        { kind: "action", name: "Barı taşı", hint: "Üst ↔ sol", icon: "barLeft", run: () => { Store.close(); Store.s.barPosition = Store.s.barPosition === "top" ? "left" : "top"; } }
    ]

    function norm(s) { return String(s || "").toLocaleLowerCase("tr").replace(/ı/g, "i"); }
    function calc(q) {
        if (!/^[\d\s+\-*/().,%^]+$/.test(q) || !/\d/.test(q) || !/[+\-*/%^]/.test(q)) return null;
        try {
            const v = Function('"use strict"; return (' + q.replace(/,/g, ".").replace(/\^/g, "**") + ")")();
            return (typeof v === "number" && isFinite(v)) ? String(Math.round(v * 1e10) / 1e10) : null;
        } catch (e) { return null; }
    }
    readonly property var results: {
        const q = norm(input.text.trim());
        const out = [];
        if (q === "") {
            // Boşken: sık kullanılanlar
            const fav = ["kitty", "zen", "zed", "dolphin", "steam", "my-dot"];
            for (const f of fav) {
                const e = DesktopEntries.applications.values.find(a => norm(a.id).includes(f) || norm(a.name).startsWith(f));
                if (e) out.push({ kind: "app", name: e.name, hint: e.genericName || e.comment, entry: e });
            }
            return out.concat(actions.slice(0, 3));
        }
        const c = calc(input.text.trim());
        if (c !== null) out.push({ kind: "calc", name: c, hint: "Hesap — Enter ile kopyala", icon: "calc" });
        const apps = [];
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay) continue;
            const n = norm(e.name);
            let score = n.startsWith(q) ? 3 : n.includes(q) ? 2
                : (norm(e.genericName).includes(q) || (e.keywords || []).some(k => norm(k).includes(q))) ? 1 : 0;
            if (score) apps.push({ score: score, kind: "app", name: e.name, hint: e.genericName || e.comment, entry: e });
        }
        apps.sort((a, b) => b.score - a.score || a.name.localeCompare(b.name));
        for (const a of apps.slice(0, 7)) out.push(a);
        for (const a of actions) if (norm(a.name).includes(q)) out.push(a);
        out.push({ kind: "web", name: "Web'de ara: " + input.text.trim(), hint: "Varsayılan tarayıcı", icon: "globe" });
        return out.slice(0, 9);
    }
    function activate(r) {
        if (!r) return;
        if (r.kind === "app") { Store.close(); r.entry.execute(); }
        else if (r.kind === "action") r.run();
        else if (r.kind === "calc") { Quickshell.clipboardText = r.name; Store.close(); }
        else if (r.kind === "web") { Store.close(); Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(input.text.trim())]); }
    }

    Rectangle {
        id: sheet
        width: Tokens.base("size.spotlight.width", 640)
        height: field.height + (root.results.length ? list.implicitHeight + 16 : 0)
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.22
        radius: Tokens.base("radius.panel", 22)
        color: Tokens.color("surface.shell")
        border.width: 1; border.color: Tokens.color("border.strong")
        clip: true
        scale: root.shown ? 1 : 0.92
        opacity: root.shown ? 1 : 0
        Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutBack; easing.overshoot: 1.8 } }
        Behavior on opacity { NumberAnimation { duration: 120 } }
        Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
        MouseArea { anchors.fill: parent }

        RowLayout {
            id: field
            width: parent.width; height: 58
            spacing: 12
            Icon { Layout.leftMargin: 20; name: "search"; size: 22 }
            TextInput {
                id: input
                Layout.fillWidth: true; Layout.rightMargin: 20
                font.family: Tokens.fontSans
                font.pixelSize: Tokens.base("font.size.xl", 18)
                color: Tokens.color("text.primary")
                selectionColor: Tokens.color("accent.primary")
                selectedTextColor: Tokens.color("text.onAccent")
                clip: true
                onTextChanged: root.sel = 0
                Keys.onDownPressed: root.sel = Math.min(root.results.length - 1, root.sel + 1)
                Keys.onUpPressed: root.sel = Math.max(0, root.sel - 1)
                Keys.onTabPressed: root.sel = (root.sel + 1) % Math.max(1, root.results.length)
                Keys.onReturnPressed: root.activate(root.results[root.sel])
                Keys.onEnterPressed: root.activate(root.results[root.sel])
                Keys.onEscapePressed: Store.close()
                Label { visible: input.text === ""; text: "Ara ya da hesapla"; size: "xl"; tier: "tertiary" }
            }
        }
        Column {
            id: list
            y: field.height
            x: 8; width: parent.width - 16
            spacing: 2
            Repeater {
                model: root.results
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width; height: 46
                    radius: Tokens.base("radius.control", 11)
                    color: root.sel === index ? Tokens.color("surface.shellHover") : "transparent"
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 14; spacing: 12
                        IconImage {
                            visible: row.modelData.kind === "app"; implicitSize: 28
                            source: row.modelData.kind === "app" ? Quickshell.iconPath(row.modelData.entry.icon, "application-x-executable") : ""
                        }
                        Icon { visible: row.modelData.kind !== "app"; name: row.modelData.icon || ""; size: 24; Layout.leftMargin: 2; Layout.rightMargin: 2 }
                        Label { text: row.modelData.name; size: "md"; font.weight: Font.Medium; Layout.maximumWidth: 330 }
                        Label { Layout.fillWidth: true; text: row.modelData.hint || ""; tier: "tertiary"; size: "xs" }
                        Label { visible: root.sel === row.index; text: "↵"; tier: "tertiary" }
                    }
                    HoverHandler { onHoveredChanged: if (hovered) root.sel = row.index; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.activate(row.modelData) }
                }
            }
        }
    }
}
