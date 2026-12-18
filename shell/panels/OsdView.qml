import QtQuick
import qs.core
import qs.services
import qs.ui

Item {
    id: root
    readonly property string kind: Osd.kind
    readonly property bool level: kind === "volume" || kind === "brightness"
    readonly property real v: kind === "volume" ? Audio.volume : Bright.value
    readonly property bool off: kind === "volume" && Audio.muted
    readonly property var hex: kind === "msg" ? (Osd.title + " " + Osd.body).match(/#[0-9a-fA-F]{6}\b/) : null
    implicitWidth: level ? 380 : row.implicitWidth + 56
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 16
        Rectangle { visible: !!root.hex; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; radius: 12; color: root.hex ? root.hex[0] : "transparent"; border.width: 1; border.color: Theme.stroke }
        Icon {
            visible: !root.hex && text !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: 26; size: 22
            text: root.kind === "volume" ? Audio.icon : root.kind === "brightness" ? Bright.icon : root.kind === "mic" ? (Audio.micMuted ? Icons.micOff : Icons.mic) : root.kind === "caps" ? Icons.caps : root.kind === "num" ? Icons.num : Osd.glyph
            color: root.off ? Theme.dim : Theme.accent
        }
        Rectangle {
            visible: root.level
            anchors.verticalCenter: parent.verticalCenter
            width: 230; height: 8; radius: 4; color: Theme.fill2
            Rectangle {
                height: parent.height; radius: 4
                width: root.v <= 0 ? 0 : Math.max(8, parent.width * root.v)
                color: root.off ? Theme.dim : Theme.accent
                Behavior on width { Anim { len: 180 } }
                Behavior on color { ColorAnimation { duration: Settings.ms(120) } }
            }
        }
        Txt {
            visible: root.level
            anchors.verticalCenter: parent.verticalCenter
            width: 50; horizontalAlignment: Text.AlignRight
            text: root.off ? "Muted" : Math.round(root.v * 100)
            elide: Text.ElideNone
            font.pixelSize: root.off ? 18 : 20; bold: true; font.features: ({ "tnum": 1 })
        }
        Txt {
            visible: !root.level && text !== ""
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 18; bold: true
            text: root.kind === "mic" ? (Audio.micMuted ? "Microphone muted" : "Microphone on") : root.kind === "caps" ? (Osd.caps ? "Caps Lock on" : "Caps Lock off") : root.kind === "num" ? (Osd.num ? "Num Lock on" : "Num Lock off") : Osd.title
        }
        Txt {
            visible: root.kind === "msg" && Osd.body !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 460)
            text: Osd.body; font.pixelSize: 18
            color: Osd.title ? Theme.dim : Theme.text
        }
    }
}
