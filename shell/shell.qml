// Morning Bliss kabuğu — giriş noktası.
// Bu dizin ~/.config/quickshell/morningbliss olarak bağlanır. Kısayollar Hyprland'den
// `qs -c morningbliss ipc call mb <işlev>` ile gelir (hypr/mb/binds.lua).
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    Variants { model: Quickshell.screens; Wallpaper {} }
    Variants { model: Quickshell.screens; Bar {} }
    Osd {}
    NotificationPopups {}
    ControlPanel {}
    Spotlight {}
    PowerMenu {}

    IpcHandler {
        target: "mb"
        function toggle(name: string): void { Store.toggle(name); }
        function close(): void { Store.close(); }
        function settings(section: string): void { Store.settingsSection = section; Store.open = "settings"; }
        function bar(): void { Store.s.barPosition = Store.s.barPosition === "top" ? "left" : "top"; }
        function brightness(step: string): void { Sys.setBrightness(Sys.brightness + parseFloat(step)); }
        function notifytest(): void { Notifs.popups = [{ appName: "Deneme", summary: "Morning Bliss", body: "Bildirim kartı sağ üstten kayarak gelir.", actions: [], expireTimeout: 0, image: "", appIcon: "" }].concat(Notifs.popups).slice(0, 3); }
        function dnd(): void { Store.dnd = !Store.dnd; }
        function perf(): void { Store.perfOverlay = !Store.perfOverlay; }
        function game(state: string): void { Store.gameMode = state === "toggle" ? !Store.gameMode : state === "on"; }
    }
}
