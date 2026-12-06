// Desktop wallpaper, drawn by the shell so it can be themed and animated here.
// Drop images into /usr/share/backgrounds/crunchyboy or change `source`.
import Quickshell
import Quickshell.Wayland
import QtQuick

PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    color: Theme.bg

    Image {
        anchors.fill: parent
        source: Theme.wallpaper
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }
}
