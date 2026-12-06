// Power menu: Super+Escape, or the power symbol at the right of the bar.
import Quickshell
import Quickshell.Io

Picker {
    id: power
    title: "Power"
    implicitHeight: 280
    items: [
        { name: "Lock",      hint: "Super + L", command: ["hyprlock"] },
        { name: "Log out",   hint: "",          command: ["uwsm", "stop"] },
        { name: "Restart",   hint: "",          command: ["systemctl", "reboot"] },
        { name: "Shut down", hint: "",          command: ["systemctl", "poweroff"] },
    ]
    detailOf: item => item.hint
    onChosen: item => Quickshell.execDetached(item.command)

    IpcHandler {
        target: "power"
        function toggle(): void { power.toggle() }
    }
}
