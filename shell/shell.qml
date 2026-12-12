// Morning Bliss kabuğu — giriş noktası.
// Bu dizin ~/.config/quickshell/morningbliss olarak bağlanır. Kısayollar Hyprland'den
// `qs -c morningbliss ipc call mb <işlev>` ile gelir (hypr/mb/binds.lua).
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Widgets {} }
    Variants { model: Quickshell.screens; Bar {} }
    Logic {}
    Osd {}
    NotificationPopups {}
    ControlPanel {}
    MediaCard {}
    Spotlight {}
    PowerMenu {}
    Overview {}
    PerfOverlay {}
    Settings {}

    IpcHandler {
        target: "mb"
        function toggle(name: string): void { Store.toggle(name); }
        function panel(section: string): void { Store.panelSection = section; Store.open = "panel"; }
        function close(): void { Store.close(); }
        function settings(section: string): void { Store.settingsSection = section; Store.open = "settings"; }
        function bar(): void { Store.s.barPosition = Store.s.barPosition === "top" ? "left" : "top"; }
        function brightness(step: string): void { Sys.setBrightness(Sys.brightness + parseFloat(step)); }
        function notifytest(): void { Notifs.show("Deneme bildirimi", "Bildirim kartı sağ üstten kayarak gelir.", [{ text: "Tamam", invoke: () => {} }]); }
        function gameauto(state: string): void { if (Store.s.gameAuto) Store.gameMode = state === "on"; }
        function dnd(): void { Store.dnd = !Store.dnd; }
        function perf(): void { Store.perfOverlay = !Store.perfOverlay; }
        function game(state: string): void { Store.gameMode = state === "toggle" ? !Store.gameMode : state === "on"; }
    }
}
