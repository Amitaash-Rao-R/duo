import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

// Wayland: the wallpaper, cross-faded when it changes. (i3 uses xwallpaper through "duo wallpaper".)
PanelWindow {
    id: root
    required property var modelData
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.bg
    mask: Region {}
    WlrLayershell.namespace: "duo-wallpaper"
    WlrLayershell.layer: WlrLayer.Background
    property bool flip: false
    readonly property string want: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
    onWantChanged: swap()
    Component.onCompleted: swap()
    function swap() {
        const back = flip ? a : b;
        if (!want || (flip ? b : a).source == want) return;
        back.source = want;
        if (back.status === Image.Ready) flip = !flip;
    }
    component Pic: Image {
        property bool front: false
        anchors.fill: parent
        asynchronous: true; cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.modelData.width * root.devicePixelRatio, root.modelData.height * root.devicePixelRatio)
        opacity: front ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Settings.ms(700); easing.type: Easing.InOutQuad; onRunningChanged: if (!running && !front) source = "" } }
        onStatusChanged: if (status === Image.Ready && !front) root.flip = !root.flip
    }
    Pic { id: a; front: root.flip }
    Pic { id: b; front: !root.flip }
}
