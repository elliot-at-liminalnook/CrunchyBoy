// Volume read-out that appears briefly at the bottom of the screen whenever
// the volume changes (media keys, scrolling on the bar, or an app).
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick

PanelWindow {
    id: osd

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    property bool armed: false   // ignore the changes that happen while logging in

    anchors.bottom: true
    margins.bottom: 80
    implicitWidth: 320
    implicitHeight: 54
    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay

    PwObjectTracker { objects: [osd.sink] }
    Timer { running: true; interval: 4000; onTriggered: osd.armed = true }
    Timer { id: hide; interval: 1500; onTriggered: osd.visible = false }
    Connections {
        target: osd.audio
        function onVolumeChanged() { osd.show() }
        function onMutedChanged() { osd.show() }
    }
    function show() {
        if (!armed) return
        visible = true
        hide.restart()
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.bg
        border { color: Theme.purple; width: 2 }

        Text {
            id: label
            anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
            text: osd.audio && osd.audio.muted ? "muted" : "vol"
            color: osd.audio && osd.audio.muted ? Theme.red : Theme.purple
            font { family: Theme.font; pixelSize: Theme.fontSize; bold: true }
        }
        Rectangle {
            id: track
            anchors { left: label.right; leftMargin: 12; right: value.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            height: 8
            radius: 4
            color: Theme.bgAlt
            Rectangle {
                width: parent.width * Math.min(1, osd.audio ? osd.audio.volume : 0)
                height: parent.height
                radius: 4
                color: osd.audio && osd.audio.muted ? Theme.dim : Theme.blue
            }
        }
        Text {
            id: value
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            text: Math.round((osd.audio ? osd.audio.volume : 0) * 100) + "%"
            color: Theme.fg
            font { family: Theme.font; pixelSize: Theme.fontSize }
        }
    }
}
