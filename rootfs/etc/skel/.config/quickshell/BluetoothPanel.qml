// Bluetooth panel: Super+Shift+B. Enter on a device pairs it, then connects
// or disconnects it. Put the device in pairing mode first (DualSense: hold
// Create + PS until the light bar flashes). Terminal fallback: bluetui.
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

Picker {
    id: bt
    title: "Bluetooth"
    keepOpen: true
    readonly property var adapter: Bluetooth.defaultAdapter

    note: "No Bluetooth adapter found"
    items: {
        if (!adapter) return []
        const rows = [{ power: true, name: "Bluetooth: " + (adapter.enabled ? "on" : "off") }]
        if (!adapter.enabled) return rows
        rows.push({ scan: true, name: "Look for new devices: " + (adapter.discovering ? "searching..." : "off") })
        const rank = d => d.connected ? 0 : d.paired ? 1 : 2
        return rows.concat(Bluetooth.devices.values
            .filter(d => d.paired || d.name !== d.address)
            .sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name)))
    }
    detailOf: d => d.power || d.scan ? "Enter to switch"
        : d.pairing ? "pairing..."
        : d.connected ? "connected" + (d.batteryAvailable ? "   " + Math.round(d.battery * 100) + "%" : "")
        : d.paired ? "paired" : "new"

    onVisibleChanged: if (!visible && adapter && adapter.discovering) adapter.discovering = false
    onChosen: d => {
        if (d.power) adapter.enabled = !adapter.enabled
        else if (d.scan) adapter.discovering = !adapter.discovering
        else if (d.connected) d.disconnect()
        else if (d.paired) d.connect()
        else { d.trusted = true; d.pair() }
    }

    IpcHandler {
        target: "bluetooth"
        function toggle(): void { bt.toggle() }
    }
}
