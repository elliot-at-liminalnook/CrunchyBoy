// Notification pop-ups, top right. Click one to dismiss it; ordinary ones
// leave after a few seconds, urgent ones stay until clicked.
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: popups

    anchors { top: true; right: true }
    margins { top: 8; right: 8 }
    implicitWidth: 400
    implicitHeight: Math.max(1, column.implicitHeight)
    visible: server.trackedNotifications.values.length > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => n.tracked = true
    }

    ColumnLayout {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: server.trackedNotifications
            Rectangle {
                id: card
                required property var modelData
                readonly property bool urgent: modelData.urgency === NotificationUrgency.Critical
                Layout.fillWidth: true
                implicitHeight: content.implicitHeight + 24
                radius: 10
                color: Theme.bg
                border { color: urgent ? Theme.red : Theme.purple; width: 2 }

                Timer {
                    running: !card.urgent
                    interval: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 6000
                    onTriggered: card.modelData.expire()
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: card.modelData.dismiss()
                }
                ColumnLayout {
                    id: content
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 4

                    Text {
                        visible: text !== ""
                        text: card.modelData.appName
                        color: Theme.dim
                        font { family: Theme.font; pixelSize: Theme.fontSize - 2 }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: card.modelData.summary
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: Theme.fg
                        font { family: Theme.font; pixelSize: Theme.fontSize; bold: true }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: card.modelData.body
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        maximumLineCount: 6
                        elide: Text.ElideRight
                        color: Theme.fg
                        font { family: Theme.font; pixelSize: Theme.fontSize }
                    }
                    RowLayout {
                        visible: card.modelData.actions.length > 0
                        spacing: 8
                        Repeater {
                            model: card.modelData.actions
                            Rectangle {
                                required property var modelData
                                implicitWidth: label.implicitWidth + 20
                                implicitHeight: 26
                                radius: 6
                                color: Theme.bgAlt
                                Text {
                                    id: label
                                    anchors.centerIn: parent
                                    text: parent.modelData.text
                                    color: Theme.blue
                                    font { family: Theme.font; pixelSize: Theme.fontSize - 1 }
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: parent.modelData.invoke()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
