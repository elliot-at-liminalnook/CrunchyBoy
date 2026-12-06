// Key-binding cheat sheet: Super+/ . Type to search it. The bindings
// themselves live in ~/.config/hypr/hyprland.lua; keep this list in step.
import Quickshell
import Quickshell.Io

Picker {
    id: keys
    title: "Keys"
    implicitHeight: 620
    keepOpen: true
    labelOf: item => item[1]
    detailOf: item => item[0]
    items: [
        ["Super + Space",          "App launcher"],
        ["Super + Return",         "Terminal"],
        ["Super + B",              "Browser"],
        ["Super + E",              "Files"],
        ["Super + C",              "Clipboard history"],
        ["Super + N",              "Wi-Fi and network"],
        ["Super + Shift + B",      "Bluetooth"],
        ["Super + Escape",         "Power menu"],
        ["Super + L",              "Lock the screen"],
        ["Super + /",              "This list"],
        ["Super + Q",              "Close window"],
        ["Super + F",              "Fullscreen"],
        ["Super + V",              "Float / tile window"],
        ["Super + J",              "Flip split direction"],
        ["Super + Arrows",         "Move focus"],
        ["Super + Shift + Arrows", "Move window"],
        ["Super + 1..0",           "Go to workspace"],
        ["Super + Shift + 1..0",   "Send window to workspace"],
        ["Super + Mouse drag",     "Move (left) or resize (right) window"],
        ["Print",                  "Screenshot a region to the clipboard"],
        ["Super + Shift + S",      "Screenshot a region and annotate it"],
        ["Super + R",              "Start / stop screen recording"],
        ["Super + P",              "Pick a colour from the screen"],
        ["Super + Shift + N",      "Night light on / off"],
        ["Super + Shift + E",      "Log out immediately"],
    ]

    IpcHandler {
        target: "keys"
        function toggle(): void { keys.toggle() }
    }
}
