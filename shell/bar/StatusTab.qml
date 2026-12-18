import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import qs.core
import qs.services
import qs.ui

Item {
    id: root
    property string mon: ""
    readonly property int btCount: Bluetooth.devices.values.filter(d => d.connected).length
    implicitWidth: row.implicitWidth + 24

    component Cell: Hit {
        property alias icon: ic.text
        property alias tint: ic.color
        property string label: ""
        property string page: "main"
        flat: true
        activeFocusOnTab: false
        radius: 11
        anchors.verticalCenter: parent.verticalCenter
        height: root.height - 14
        width: (label ? txt.x + txt.implicitWidth : ic.x + ic.width) + 9
        onClicked: UI.toggle("control", page)
        Icon { id: ic; x: 10; height: parent.height; size: 21 }
        Txt { id: txt; x: ic.x + ic.width + 6; height: parent.height; text: parent.label; font.pixelSize: 18; font.features: ({ "tnum": 1 }) }
    }

    Row {
        id: row
        anchors.right: parent.right
        anchors.rightMargin: 12
        height: parent.height
        spacing: 2
        Repeater {
            model: SystemTray.items
            delegate: Hit {
                id: item
                required property var modelData
                visible: modelData.status !== Status.Passive
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: root.height - 14; radius: 11
                flat: true
                activeFocusOnTab: false
                buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                Cover { anchors.centerIn: parent; width: 22; height: 22; radius: 4; fit: Image.PreserveAspectFit; color: "transparent"; iconSize: 15; fallback: Icons.app; source: item.modelData.icon }
                function menu() {
                    if (UI.panel === "tray" && UI.tray === modelData) UI.close();
                    else { UI.open("tray"); UI.tray = modelData }
                }
                onClicked: ev => {
                    if (ev.button === Qt.MiddleButton) modelData.secondaryActivate();
                    else if (modelData.hasMenu && (ev.button === Qt.RightButton || modelData.onlyMenu)) menu();
                    else modelData.activate();
                }
                onWheel: ev => modelData.scroll(ev.angleDelta.y, false)
            }
        }
        Cell { visible: Idle.awake; icon: Icons.coffee; tint: Theme.warn }
        Cell { visible: Notifs.dnd; icon: Icons.bellOff; tint: Theme.warn }
        Cell { visible: Audio.micReady && Audio.micMuted; icon: Icons.micOff; tint: Theme.warn; page: "audio" }
        Cell { visible: root.btCount > 0; icon: Icons.btOn; label: root.btCount > 1 ? root.btCount : ""; page: "bt" }
        Cell { icon: Net.icon; page: "wifi"; tint: Net.device ? Theme.text : Theme.dim }
        Cell {
            icon: Audio.icon; page: "audio"
            tint: Audio.muted ? Theme.dim : Theme.text
            onWheel: ev => Audio.setVolume(Audio.volume + (ev.angleDelta.y > 0 ? 0.05 : -0.05))
        }
        Cell { icon: Power.hasBattery ? Power.icon : Icons.tune; tint: Power.hasBattery ? Power.color : Theme.text; label: Power.hasBattery ? Power.percent + "%" : "" }
    }
}
