// CrunchyBoy desktop shell: a top bar on every monitor plus an app launcher.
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

    Launcher {}
}
