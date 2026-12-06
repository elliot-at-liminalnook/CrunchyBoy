// Clipboard history: Super+C. Everything copied is remembered by cliphist
// (started in ~/.config/hypr/hyprland.lua); Enter copies an old entry again.
import Quickshell
import Quickshell.Io

Picker {
    id: clip
    title: "Clipboard history"
    note: "Nothing copied yet"
    labelOf: line => line.substring(line.indexOf("\t") + 1)
    onOpened: history.running = true
    onChosen: line => Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | cliphist decode | wl-copy", "sh", line])

    Process {
        id: history
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: clip.items = text.split("\n").filter(l => l !== "")
        }
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void { clip.toggle() }
    }
}
