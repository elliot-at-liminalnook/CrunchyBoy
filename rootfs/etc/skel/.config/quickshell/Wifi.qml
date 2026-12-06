// Wi-Fi panel: Super+N. Enter joins a network (asking for the password the
// first time) or disconnects from the current one. NetworkManager remembers
// networks and reconnects on its own. Terminal fallback: nmtui.
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Picker {
    id: wifi
    keepOpen: true
    property var pending: null

    readonly property var adapter: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    function open_(net) { return WifiSecurityType.toString(net.security) === "Open" }

    title: "Wi-Fi" + (wired ? "   (wired connection active)" : "")
    note: "No Wi-Fi adapter found"
    items: {
        if (!adapter) return []
        const rows = [{ toggle: true, name: "Wi-Fi: " + (Networking.wifiEnabled ? "on" : "off") }]
        if (!Networking.wifiEnabled) return rows
        const nets = adapter.networks.values.filter(n => n.name !== "")
            .sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength))
        return rows.concat(nets)
    }
    detailOf: n => n.toggle ? "Enter to switch"
        : (n.connected ? "connected   " : n.known ? "saved   " : open_(n) ? "open   " : "")
          + Math.round(n.signalStrength * 100) + "%"

    onOpened: if (adapter) adapter.scannerEnabled = true
    onVisibleChanged: if (!visible && adapter) adapter.scannerEnabled = false
    onChosen: n => {
        if (n.toggle) Networking.wifiEnabled = !Networking.wifiEnabled
        else if (n.connected) n.disconnect()
        else if (n.known || open_(n)) n.connect()
        else { pending = n; question("Password for " + n.name, true) }
    }
    onAnswered: text => { if (pending && text !== "") pending.connectWithPsk(text); pending = null }

    IpcHandler {
        target: "wifi"
        function toggle(): void { wifi.toggle() }
    }
}
