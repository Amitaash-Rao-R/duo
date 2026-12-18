import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.bar

// X11 (i3): the bar is a dock window exactly as tall as the bar plus its curved corners; i3 keeps windows out of it.
// Panels live in an overlay window just under it. The overlay only exists while something shows, takes the keyboard
// while a panel is open, and lets clicks through everywhere else (toasts only catch clicks on themselves).
Scope {
    id: root
    required property var modelData
    readonly property string mon: modelData.name
    readonly property int barH: Settings.barHeight

    PanelWindow {
        id: barWin
        screen: root.modelData
        anchors { top: true; left: true; right: true }
        implicitHeight: root.barH + Settings.gap
        exclusiveZone: root.barH + Settings.gap
        color: "transparent"
        focusable: false
        Strip {
            id: strip
            mon: root.mon
            width: parent.width
            lit: drops.open && UI.onCenter
        }
    }

    PopupWindow {
        id: over
        anchor.window: barWin
        anchor.rect.x: 0
        anchor.rect.y: root.barH
        implicitWidth: root.modelData.width
        implicitHeight: root.modelData.height - root.barH
        visible: drops.busy
        grabFocus: true
        color: "transparent"
        // a toast must not block the screen: show and catch only the panel area (with room for its shadow)
        mask: drops.typing ? null : toastArea
        Region { id: toastArea; x: drops.centerBlob.x - 60; y: 0; width: drops.centerBlob.width + 120; height: drops.centerBlob.height + 70 }

        MouseArea { anchors.fill: parent; enabled: drops.open; acceptedButtons: Qt.AllButtons; onPressed: UI.close() }
        Drops {
            id: drops
            anchors.fill: parent
            mon: root.mon
            full: Wm.isFullscreen(root.mon)
            edgeY: 0
            clockWidth: strip.clockWidth
            statusWidth: strip.statusWidth
            maxHeight: root.modelData.height - root.barH - 40
        }

        // X11 popups do not get the keyboard on their own: bypass the window manager and take focus while typing.
        readonly property var qwin: drops.Window.window
        property bool hadFocus: false
        Timer {
            id: grab
            interval: 30
            onTriggered: {
                const w = over.qwin;
                if (!w || !drops.typing) return;
                w.flags = w.flags | Qt.X11BypassWindowManagerHint;
                w.requestActivate();
                drops.forceActiveFocus();
            }
        }
        Connections {
            target: drops
            function onTypingChanged() {
                if (drops.typing) grab.restart();
                else {
                    over.hadFocus = false;
                    // hand the keyboard back to the window i3 had focused
                    if (Wm.focusedId >= 0) Wm.focus(Wm.focusedId);
                }
            }
        }
        onVisibleChanged: if (visible && drops.typing) grab.restart()
        Connections {
            target: over.qwin
            ignoreUnknownSignals: true
            function onActiveChanged() {
                if (over.qwin.active) over.hadFocus = true;
                else if (over.hadFocus && drops.open) UI.close();   // clicked into another window
            }
        }
    }

    // the OSD island, near the bottom edge
    PopupWindow {
        id: osd
        anchor.window: barWin
        anchor.rect.x: (root.modelData.width - 640) / 2
        anchor.rect.y: root.modelData.height - 130
        implicitWidth: 640; implicitHeight: 130
        visible: Osd.alive && (Wm.focusedMonitor === root.mon || Wm.focusedMonitor === "")
        grabFocus: false
        color: "transparent"
        mask: Region { x: island.x - 40; y: island.restY - 30; width: island.width + 80; height: 130 - island.restY + 30 }
        Island { id: island; ready: osd.visible }
    }
}
