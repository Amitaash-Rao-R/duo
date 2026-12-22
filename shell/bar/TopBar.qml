import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

// Wayland (sway): one layer-shell surface per monitor holds the bar and its panels.
// It is only bar-sized at rest, and covers the screen while a panel is open.
PanelWindow {
    id: win
    required property var modelData
    readonly property string mon: modelData.name
    readonly property bool full: Wm.isFullscreen(mon)
    readonly property int barH: Settings.barHeight

    screen: modelData
    color: "transparent"
    anchors { top: true; left: true; right: true }
    exclusiveZone: barH
    implicitHeight: drops.busy ? modelData.height : barH + Settings.gap
    WlrLayershell.namespace: "duo"
    WlrLayershell.layer: drops.busy || full ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: drops.typing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: drops.typing ? null : resting
    Region {
        id: resting
        regions: [Region { item: win.full ? null : strip }, Region { item: drops.rightBlob.height > 0.5 ? drops.rightBlob : null }]
    }

    MouseArea { anchors.fill: parent; enabled: drops.open; acceptedButtons: Qt.AllButtons; onPressed: UI.close() }

    // Frosted: bar and panels are drawn solid, then made see-through as one picture, so nothing shows twice where they overlap.
    Item {
        anchors.fill: parent
        layer.enabled: Settings.frosted
        opacity: Settings.frosted ? 0.9 : 1
        Strip {
            id: strip
            mon: win.mon
            width: parent.width
            lit: drops.open && UI.onCenter
            y: win.full ? -height - Settings.gap - 24 : 0
            Behavior on y { Anim { len: 300 } }
        }
        Drops {
            id: drops
            anchors.fill: parent
            mon: win.mon
            full: win.full
            edgeY: Math.max(0, strip.y + win.barH)
            clockWidth: strip.clockWidth
            statusWidth: strip.statusWidth
            maxHeight: win.modelData.height - win.barH - 40
        }
    }
}
