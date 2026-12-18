import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services

// Wayland: the OSD island in its own overlay surface. The surface only exists while something shows, and never takes clicks.
Scope {
    Variants {
        model: Quickshell.screens
        delegate: LazyLoader {
            id: ld
            required property var modelData
            active: Osd.alive && (Wm.focusedMonitor === modelData.name || Wm.focusedMonitor === "")
            PanelWindow {
                id: w
                screen: ld.modelData
                anchors.bottom: true
                exclusionMode: ExclusionMode.Ignore
                implicitWidth: 640; implicitHeight: 130
                color: "transparent"
                mask: Region {}
                WlrLayershell.namespace: "duo-osd"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                Island { id: island; Component.onCompleted: ready = true }
            }
        }
    }
}
