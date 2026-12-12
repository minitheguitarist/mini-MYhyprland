// Morning Bliss kabuğu — giriş noktası (4.1 iskeleti: duvar kâğıdı ve bar).
// Bu dizin ~/.config/quickshell/morningbliss olarak bağlanır.
import QtQuick
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }
    Variants {
        model: Quickshell.screens
        Bar {}
    }
}
