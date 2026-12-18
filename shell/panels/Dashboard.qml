import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.ui

// Left: time, calendar, media. Right: notifications.
FocusScope {
    id: root
    implicitWidth: 900
    implicitHeight: cal.implicitHeight + 40 + (Media.active ? 108 : 0)
    focus: true
    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int off: 0
    readonly property date first: new Date(clock.date.getFullYear(), clock.date.getMonth() + off, 1)
    Component.onDestruction: Notifs.markSeen()
    Keys.onPressed: ev => {
        if (ev.key === Qt.Key_Left || ev.key === Qt.Key_PageUp) off--;
        else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_PageDown) off++;
        else if (ev.key === Qt.Key_Home) off = 0;
        else if (ev.key === Qt.Key_Delete) Notifs.clear();
        else return;
        ev.accepted = true;
    }
    Column {
        id: cal
        x: 20; y: 20; width: 392
        spacing: 12
        Row {
            width: parent.width; height: 68; spacing: 16
            Txt { id: big; height: parent.height; text: Qt.formatDateTime(clock.date, Settings.clockFormat); font.pixelSize: 60; font.weight: Font.Medium; font.features: ({ "tnum": 1 }) }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Txt { text: Qt.formatDateTime(clock.date, "dddd"); bold: true }
                Txt { text: Qt.formatDateTime(clock.date, "d MMMM yyyy"); color: Theme.dim; font.pixelSize: 18 }
            }
        }
        Item {
            width: parent.width; height: 36
            Txt { height: parent.height; x: 12; text: Qt.formatDateTime(root.first, "MMMM yyyy"); bold: true; MouseArea { anchors.fill: parent; onClicked: root.off = 0 } }
            Row { anchors.right: parent.right; IconBtn { icon: Icons.left; implicitHeight: 36; onClicked: root.off-- } IconBtn { icon: Icons.right; implicitHeight: 36; onClicked: root.off++ } }
        }
        Grid {
            id: grid
            columns: 7
            readonly property int lead: (root.first.getDay() + 6) % 7
            readonly property int cw: 56
            readonly property int rh: 42
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]
                Txt { required property string modelData; width: grid.cw; height: 28; horizontalAlignment: Text.AlignHCenter; text: modelData; font.pixelSize: 15; color: Theme.dim }
            }
            Repeater {
                model: 42
                Item {
                    id: d
                    required property int index
                    readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), index - grid.lead + 1)
                    readonly property bool inMonth: day.getMonth() === root.first.getMonth()
                    readonly property bool today: day.toDateString() === clock.date.toDateString()
                    width: grid.cw; height: grid.rh
                    Rectangle { visible: d.today; anchors.centerIn: parent; height: 34; width: 40; radius: height / 2; color: Theme.accent }
                    Txt { anchors.centerIn: parent; text: d.day.getDate(); font.pixelSize: 18; font.features: ({ "tnum": 1 }); bold: d.today; color: d.today ? Theme.inkAccent : Theme.text; opacity: d.inMonth ? 1 : 0.28 }
                }
            }
            WheelHandler { onWheel: ev => root.off += ev.angleDelta.y < 0 ? 1 : -1 }
        }
    }
    MediaCard { visible: Media.active; x: 20; width: 392; anchors.bottom: parent.bottom; anchors.bottomMargin: 20; height: 96 }

    Item {
        anchors { left: cal.right; leftMargin: 32; right: parent.right; rightMargin: 20; top: parent.top; topMargin: 20; bottom: parent.bottom; bottomMargin: 20 }
        Txt { height: 40; text: "Notifications"; bold: true; font.pixelSize: 20 }
        Row {
            anchors.right: parent.right
            IconBtn { icon: Notifs.dnd ? Icons.bellOff : Icons.bell; tint: Notifs.dnd ? Theme.warn : Theme.text; onClicked: Notifs.dnd = !Notifs.dnd }
            IconBtn { visible: Notifs.history.length > 0; icon: Icons.clearAll; onClicked: Notifs.clear() }
        }
        Column {
            visible: Notifs.history.length === 0
            anchors.centerIn: parent; spacing: 8
            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: Notifs.dnd ? Icons.bellOff : Icons.bell; size: 34; color: Theme.dim }
            Txt { text: Notifs.dnd ? "Do not disturb is on" : "No notifications"; color: Theme.dim }
        }
        ListView {
            id: nl
            anchors { fill: parent; topMargin: 50 }
            clip: true; spacing: 12
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: Notifs.history }
            remove: Transition { ParallelAnimation { NumberAnimation { property: "opacity"; to: 0; duration: Settings.ms(140) } Anim { property: "x"; to: 60; len: 200 } } }
            displaced: Transition { Anim { property: "y"; len: 260 } }
            delegate: Hit {
                id: nd
                required property var modelData
                width: nl.width; height: Math.max(78, nt.implicitHeight + 28); radius: 16
                onClicked: { const n = modelData; UI.close(); Notifs.activate(n) }
                Cover { id: np; x: 13; y: 13; width: 44; height: 44; radius: 12; iconSize: 22; fallback: Icons.bell; source: nd.modelData ? (nd.modelData.image || Sys.iconFor(nd.modelData.appIcon || nd.modelData.desktopEntry, "")) : ""; fit: nd.modelData && nd.modelData.image ? Image.PreserveAspectCrop : Image.PreserveAspectFit }
                Column {
                    id: nt
                    anchors { left: np.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Item {
                        width: parent.width; height: 24
                        Txt { anchors { left: parent.left; right: when.left; rightMargin: 8 } height: 24; text: nd.modelData ? nd.modelData.summary || nd.modelData.appName : ""; bold: true }
                        Txt { id: when; anchors.right: parent.right; height: 24; visible: !nd.hovered && !nx.hovered; text: { clock.date; return nd.modelData ? Notifs.age(nd.modelData) : "" } font.pixelSize: 15; color: Theme.dim }
                    }
                    Txt { width: parent.width; visible: text !== ""; text: nd.modelData ? Notifs.plain(nd.modelData.body) : ""; wrapMode: Text.Wrap; maximumLineCount: 2; font.pixelSize: 18; color: Theme.dim }
                }
                IconBtn { id: nx; visible: nd.hovered || hovered; anchors { right: parent.right; top: parent.top; margins: 4 } implicitWidth: 28; implicitHeight: 28; size: 17; icon: Icons.close; activeFocusOnTab: false; onClicked: Notifs.dismiss(nd.modelData) }
            }
        }
    }
}
