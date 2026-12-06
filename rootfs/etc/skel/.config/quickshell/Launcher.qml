// App launcher: Super+Space.
import Quickshell
import Quickshell.Io

Picker {
    id: launcher
    note: "No matching apps"
    // Helper entries that other packages install and nobody launches by hand.
    readonly property var hidden: ["Avahi", "Qt V4L2", "Qt ", "Bulk Rename", "About Xfce", "Print Settings help", "Hardware Locality", "CMake", "Electron"]
    items: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && !hidden.some(h => e.name.startsWith(h)))
        .sort((a, b) => a.name.localeCompare(b.name))
    detailOf: e => e.genericName || ""
    onChosen: entry => entry.execute()

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle() }
    }
}
