// App launcher. Super+Space toggles it (see ~/.config/hypr/hyprland.lua):
// type to filter, Up/Down to choose, Enter to launch, Escape to close.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: launcher

    visible: false
    color: "transparent"
    implicitWidth: 560
    implicitHeight: 420
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function toggle() {
        visible = !visible
        if (visible) {
            input.text = ""
            list.currentIndex = 0
            input.forceActiveFocus()
        }
    }

    function launch(entry) {
        if (!entry) return
        entry.execute()
        visible = false
    }

    readonly property var matches: {
        const query = input.text.toLowerCase()
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && e.name.toLowerCase().includes(query))
            .sort((a, b) => a.name.localeCompare(b.name))
    }

    IpcHandler {
        target: "launcher"
        function toggle(): void { launcher.toggle() }
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.bg
        border { color: Theme.blue; width: 2 }

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: 8
                color: Theme.bgAlt

                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg
                    font { family: Theme.font; pixelSize: Theme.fontSize + 2 }
                    onTextChanged: list.currentIndex = 0
                    Keys.onEscapePressed: launcher.visible = false
                    Keys.onReturnPressed: launcher.launch(launcher.matches[list.currentIndex])
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: launcher.matches
                highlightMoveDuration: 0

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 34
                    radius: 6
                    color: ListView.isCurrentItem ? Theme.bgAlt : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: parent.modelData.name
                        color: parent.ListView.isCurrentItem ? Theme.blue : Theme.fg
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: launcher.launch(parent.modelData)
                    }
                }
            }
        }
    }
}
