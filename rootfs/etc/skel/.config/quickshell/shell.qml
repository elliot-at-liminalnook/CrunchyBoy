// CrunchyBoy desktop shell. Everything on screen that is not an app window
// is defined in this folder; save a file and the shell reloads.
// Docs: https://quickshell.org/docs
import Quickshell

ShellRoot {
    Variants {
        model: Quickshell.screens
        Wallpaper {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Notifications {}
    Osd {}

    // Panels, each opened with a key (see Keys.qml) or from the bar.
    Launcher {}
    Clipboard {}
    PowerMenu {}
    Keys {}
    Wifi {}
    BluetoothPanel {}
}
