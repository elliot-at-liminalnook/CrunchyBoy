// A centred, keyboard-driven list: type to filter, Up/Down to choose, Enter
// to pick, Escape to close. The launcher, clipboard history, power menu,
// Wi-Fi, Bluetooth and key-binding panels are all one of these.
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: picker

    property string title: ""
    property var items: []                       // anything; see labelOf/detailOf
    property var labelOf: item => item.name      // left-hand text, also what filtering matches
    property var detailOf: item => ""            // dim right-hand text
    property bool keepOpen: false                // stay open after a pick
    property string ask: ""                      // non-empty: ask a question instead of listing
    property bool askSecret: false
    property string note: ""                     // shown when the list is empty
    signal opened()
    signal chosen(var item)
    signal answered(string text)

    readonly property var matches: {
        const query = input.text.toLowerCase()
        if (ask !== "") return []
        return items.filter(i => String(labelOf(i)).toLowerCase().includes(query))
    }

    function open() {
        ask = ""
        input.text = ""
        list.currentIndex = 0
        visible = true
        input.forceActiveFocus()
        opened()
    }
    function close() { visible = false }
    function toggle() { visible ? close() : open() }
    function pick(item) {
        if (item === undefined || item === null) return
        if (!keepOpen) close()
        chosen(item)
    }
    function question(text, secret) {
        askSecret = secret
        ask = text
        input.text = ""
        input.forceActiveFocus()
    }

    visible: false
    color: "transparent"
    implicitWidth: 600
    implicitHeight: 460
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.bg
        border { color: Theme.blue; width: 2 }

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 10

            Text {
                visible: picker.title !== "" || picker.ask !== ""
                text: picker.ask !== "" ? picker.ask : picker.title
                color: picker.ask !== "" ? Theme.purple : Theme.dim
                font { family: Theme.font; pixelSize: Theme.fontSize; bold: true }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 38
                radius: 8
                color: Theme.bgAlt

                Text {
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: ">"
                    color: Theme.purple
                    font { family: Theme.font; pixelSize: Theme.fontSize + 2; bold: true }
                }
                TextInput {
                    id: input
                    anchors { fill: parent; leftMargin: 32; rightMargin: 12 }
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.fg
                    echoMode: picker.ask !== "" && picker.askSecret ? TextInput.Password : TextInput.Normal
                    font { family: Theme.font; pixelSize: Theme.fontSize + 2 }
                    onTextChanged: list.currentIndex = 0
                    Keys.onEscapePressed: picker.ask !== "" ? picker.ask = "" : picker.close()
                    Keys.onReturnPressed: {
                        if (picker.ask !== "") {
                            const answer = text
                            picker.ask = ""
                            text = ""
                            picker.answered(answer)
                        } else {
                            picker.pick(picker.matches[list.currentIndex])
                        }
                    }
                    Keys.onDownPressed: list.incrementCurrentIndex()
                    Keys.onUpPressed: list.decrementCurrentIndex()
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: picker.matches
                highlightMoveDuration: 0

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    width: list.width
                    height: 34
                    radius: 6
                    color: ListView.isCurrentItem ? Theme.bgAlt : "transparent"

                    Text {
                        anchors { left: parent.left; leftMargin: 12; right: detail.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: picker.labelOf(row.modelData)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: row.ListView.isCurrentItem ? Theme.blue : Theme.fg
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    Text {
                        id: detail
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: picker.detailOf(row.modelData)
                        textFormat: Text.PlainText
                        color: Theme.dim
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: picker.pick(row.modelData)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: list.count === 0 && picker.ask === "" && picker.note !== ""
                    text: picker.note
                    color: Theme.dim
                    font { family: Theme.font; pixelSize: Theme.fontSize }
                }
            }
        }
    }
}
