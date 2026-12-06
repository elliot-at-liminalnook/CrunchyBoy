// Tokyo Night palette and shared sizes. Edit and save: the shell reloads live.
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property color bg: "#1a1b26"
    readonly property color bgAlt: "#24283b"
    readonly property color fg: "#c0caf5"
    readonly property color dim: "#565f89"
    readonly property color blue: "#7aa2f7"
    readonly property color purple: "#bb9af7"
    readonly property color green: "#9ece6a"
    readonly property color red: "#f7768e"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 13
    readonly property int barHeight: 32

    readonly property url wallpaper: "file:///usr/share/backgrounds/crunchyboy/horizon.png"
}
