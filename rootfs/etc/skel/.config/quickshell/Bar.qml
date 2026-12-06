import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: Theme.bg

    SystemClock { id: clock; precision: SystemClock.Minutes }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    // Small clickable label used on the right of the bar.
    component Label: Text {
        signal clicked()
        color: Theme.fg
        font { family: Theme.font; pixelSize: Theme.fontSize }
        MouseArea { anchors.fill: parent; onClicked: parent.clicked() }
    }
    function panel(name) { Quickshell.execDetached(["qs", "ipc", "call", name, "toggle"]) }

    // Pending system updates, checked a minute after login and then hourly.
    property int updates: 0
    Process {
        id: updateCheck
        command: ["sh", "-c", "checkupdates 2>/dev/null | wc -l"]
        stdout: StdioCollector { onStreamFinished: bar.updates = parseInt(text) || 0 }
    }
    Timer { running: true; interval: 60000; onTriggered: updateCheck.running = true }
    Timer { running: true; repeat: true; interval: 3600000; onTriggered: updateCheck.running = true }

    // Set by crunchyboy-record while a screen recording is running.
    property bool recording: false
    IpcHandler {
        target: "bar"
        function recording(on: bool): void { bar.recording = on }
        function checkUpdates(): void { updateCheck.running = true }
    }

    // Left: workspaces
    RowLayout {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4

        Repeater {
            model: Hyprland.workspaces
            Rectangle {
                required property var modelData
                readonly property bool active: Hyprland.focusedWorkspace === modelData
                visible: modelData.id > 0
                implicitWidth: 26
                implicitHeight: 22
                radius: 6
                color: active ? Theme.blue : Theme.bgAlt

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.id
                    color: parent.active ? Theme.bg : Theme.fg
                    font { family: Theme.font; pixelSize: Theme.fontSize; bold: parent.active }
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: parent.modelData.activate()
                }
            }
        }
    }

    // Centre: clock
    Text {
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "ddd d MMM   HH:mm")
        color: Theme.fg
        font { family: Theme.font; pixelSize: Theme.fontSize }
    }

    // Right: tray icons, volume
    RowLayout {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 10

        Repeater {
            model: SystemTray.items
            Image {
                required property var modelData
                source: modelData.icon
                sourceSize { width: 18; height: 18 }
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: event => event.button === Qt.LeftButton
                        ? parent.modelData.activate()
                        : parent.modelData.secondaryActivate()
                }
            }
        }

        Label {
            visible: bar.recording
            text: "● rec"
            color: Theme.red
            onClicked: Quickshell.execDetached(["crunchyboy-record"])
        }
        Label {
            visible: bar.updates > 0
            text: "↑ " + bar.updates
            color: Theme.green
            onClicked: Quickshell.execDetached(["ghostty", "-e", "crunchyboy-update"])
        }
        Label {
            readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
            readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
            readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
            text: wired ? "wired" : net ? "wifi " + net.name : "offline"
            color: wired || net ? Theme.blue : Theme.dim
            onClicked: bar.panel("wifi")
        }
        Label {
            readonly property int connected: Bluetooth.devices.values.filter(d => d.connected).length
            visible: Bluetooth.defaultAdapter !== null
            text: connected > 0 ? "bt " + connected : "bt"
            color: connected > 0 ? Theme.blue : Theme.dim
            onClicked: bar.panel("bluetooth")
        }

        Text {
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property bool ready: sink !== null && sink.audio !== null
            text: !ready ? "vol --"
                : sink.audio.muted ? "muted"
                : "vol " + Math.round(sink.audio.volume * 100) + "%"
            color: ready && sink.audio.muted ? Theme.red : Theme.purple
            font { family: Theme.font; pixelSize: Theme.fontSize }

            MouseArea {
                anchors.fill: parent
                onClicked: if (parent.ready) parent.sink.audio.muted = !parent.sink.audio.muted
                onWheel: wheel => {
                    if (!parent.ready) return
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                    parent.sink.audio.volume = Math.max(0, Math.min(1, parent.sink.audio.volume + step))
                }
            }
        }
    
        Label {
            text: "⏻"
            color: Theme.red
            onClicked: bar.panel("power")
        }
    }
}
