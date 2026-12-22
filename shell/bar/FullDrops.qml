import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Wayland: panels opened while a window is fullscreen. They hang from the top edge of the screen, without the bar, in a
// surface of their own that exists only while something shows.
Scope {
    Variants {
        model: Quickshell.screens
        delegate: LazyLoader {
            id: ld
            required property var modelData
            readonly property string mon: modelData.name
            readonly property bool want: Wm.isFullscreen(mon) && ((UI.screen === mon && UI.panel !== "")
                || (Auth.active && (Wm.focusedMonitor === mon || Wm.focusedMonitor === "")))
            property bool alive: false          // stays true until the panel has closed
            onWantChanged: if (want) alive = true; else if (!item || !item.busy) alive = false
            active: alive
            PanelWindow {
                id: win
                readonly property alias busy: drops.busy
                screen: ld.modelData
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.namespace: "duo"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: ld.want ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                mask: ld.want ? null : nothing
                Region { id: nothing }
                MouseArea { anchors.fill: parent; enabled: drops.open; acceptedButtons: Qt.AllButtons; onPressed: UI.close() }
                Item {
                    anchors.fill: parent
                    layer.enabled: Settings.frosted
                    opacity: Settings.frosted ? 0.9 : 1
                    Drops {
                        id: drops
                        property bool ready: false          // one step later, so the panel grows instead of being there at once
                        anchors.fill: parent
                        mon: ld.mon
                        full: true
                        live: ready && ld.want
                        maxHeight: ld.modelData.height - 40
                        onBusyChanged: if (!busy) Qt.callLater(() => { if (!ld.want) ld.alive = false })
                        Component.onCompleted: Qt.callLater(() => ready = true)
                    }
                }
            }
        }
    }
}
