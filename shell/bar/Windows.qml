import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

// Workspaces, then the windows on this workspace. The focused window shows its title; click focuses, middle-click closes.
Item {
    id: root
    property string mon: ""
    property real maxWidth: 700
    readonly property var spaces: Wm.workspacesOn(mon)
    readonly property var wins: Wm.windowsOn(mon)
    readonly property var focusedId: Wm.focusedId
    implicitWidth: row.implicitWidth + 16

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property real acc: 0
        onWheel: ev => { acc += ev.angleDelta.y; if (Math.abs(acc) >= 120) { Wm.dispatch(acc > 0 ? "workspace prev_on_output" : "workspace next_on_output"); acc = 0 } }
    }
    Row {
        id: row
        x: 12
        height: parent.height
        spacing: 8
        Row {
            id: tags
            height: parent.height
            leftPadding: 4; rightPadding: 4
            Repeater {
                model: root.spaces
                delegate: Item {
                    id: tag
                    required property var modelData
                    readonly property var t: modelData
                    readonly property bool on: t.visible
                    readonly property bool used: t.used
                    width: pill.width + 10; height: parent.height
                    Rectangle {
                        id: pill
                        anchors.centerIn: parent
                        height: tag.on ? 28 : tag.used ? 10 : 7
                        width: tag.on ? 38 : height
                        radius: height / 2
                        color: tag.t.urgent ? Theme.bad : tag.on ? Theme.accent : tag.used ? Theme.alpha(Theme.text, ma.containsMouse ? 0.95 : 0.7) : Theme.alpha(Theme.text, ma.containsMouse ? 0.5 : 0.22)
                        Behavior on width { Anim { len: 300 } }
                        Behavior on height { Anim { len: 300 } }
                        Behavior on color { ColorAnimation { duration: Settings.ms(200) } }
                        Txt { anchors.centerIn: parent; text: tag.t.num; bold: true; font.pixelSize: 15; color: Theme.inkAccent; opacity: tag.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Settings.ms(140) } } }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: ev => ev.button === Qt.RightButton ? Wm.sendTo(tag.t.num) : Wm.goTo(tag.t.num)
                    }
                }
            }
        }
        Rectangle { visible: root.wins.length > 0; anchors.verticalCenter: parent.verticalCenter; width: 1; height: 22; color: Theme.fill3 }
        Row {
            id: chips
            height: parent.height
            spacing: 4
            readonly property real titleMax: Math.max(90, Math.min(380, root.maxWidth - tags.width - 40 - (root.wins.length - 1) * 46 - 70))
            Repeater {
                model: ScriptModel { values: root.wins; objectProp: "id" }
                delegate: Hit {
                    id: chip
                    required property var modelData
                    readonly property bool on: modelData.id === root.focusedId
                    readonly property var entry: DesktopEntries.heuristicLookup(modelData.app || "")
                    anchors.verticalCenter: parent.verticalCenter
                    height: root.height - 14
                    width: on && Settings.showTitle ? Math.min(ttl.implicitWidth, chips.titleMax) + 58 : 42
                    radius: 11
                    flat: !on
                    activeFocusOnTab: false
                    buttons: Qt.LeftButton | Qt.MiddleButton
                    clip: true
                    Behavior on width { Anim { len: 320 } }
                    onClicked: ev => ev.button === Qt.MiddleButton ? Wm.close(modelData.id) : Wm.focus(modelData.id)
                    Cover {
                        x: 9; anchors.verticalCenter: parent.verticalCenter
                        width: 24; height: 24; radius: 5; iconSize: 19
                        color: "transparent"; fit: Image.PreserveAspectFit
                        source: Sys.iconFor(chip.entry ? chip.entry.icon : chip.modelData.app, "")
                        fallback: Icons.app
                        opacity: chip.on || chip.hovered ? 1 : 0.72
                    }
                    Txt {
                        id: ttl
                        x: 42; height: parent.height
                        width: Math.min(implicitWidth, chips.titleMax)
                        text: chip.modelData.title || (chip.entry ? chip.entry.name : chip.modelData.app)
                        font.pixelSize: 18
                        opacity: chip.on ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Settings.ms(180) } }
                    }
                }
            }
        }
        Txt {
            visible: root.wins.length === 0
            height: parent.height
            leftPadding: 6
            text: ({ splith: "Tiling", splitv: "Tiling", tabbed: "Tabbed", stacked: "Stacked" })[Wm.layoutOn(root.mon)] ?? ""
            font.pixelSize: 15; color: Theme.dim
        }
    }
}
