import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.core
import qs.services
import qs.ui

FocusScope {
    id: root
    implicitWidth: 500
    implicitHeight: page.item ? page.item.implicitHeight + 40 : 100
    focus: true
    Component.onCompleted: { Idle.refresh(); Power.refresh(); Extras.watching = true }
    Component.onDestruction: Extras.watching = false

    Loader {
        id: page
        x: 20; y: 20; width: parent.width - 40
        focus: true
        sourceComponent: UI.page === "wifi" ? wifi : UI.page === "bt" ? bt : UI.page === "audio" ? audio : main
        onSourceComponentChanged: slide.restart()
        ParallelAnimation {
            id: slide
            NumberAnimation { target: page; property: "opacity"; from: 0; to: 1; duration: Settings.ms(220) }
            Anim { target: page; property: "x"; from: UI.page === "main" ? 0 : 40; to: 20; len: 320 }
        }
    }

    // ---- building blocks
    component Tile: Hit {
        id: tile
        property string icon: ""
        property string title: ""
        property string sub: ""
        property bool more: false
        signal opened()
        width: (parent.width - 12) / 2; height: 76; radius: 18
        Icon { x: 18; height: parent.height; text: tile.icon; size: 24; color: tile.active ? Theme.inkAccent : Theme.text }
        Column {
            anchors { left: parent.left; leftMargin: 54; right: parent.right; rightMargin: tile.more ? 34 : 12; verticalCenter: parent.verticalCenter }
            Txt { width: parent.width; text: tile.title; bold: true; color: tile.active ? Theme.inkAccent : Theme.text }
            Txt { width: parent.width; visible: text !== ""; text: tile.sub; font.pixelSize: 15; color: tile.active ? Theme.alpha(Theme.inkAccent, 0.75) : Theme.dim }
        }
        IconBtn { visible: tile.more; anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter } implicitWidth: 34; implicitHeight: 52; radius: 12; icon: Icons.right; tint: tile.active ? Theme.inkAccent : Theme.dim; onClicked: tile.opened() }
    }
    component Head: Item {
        id: head
        property string title: ""
        default property alias extra: ex.data
        width: parent.width; height: 46
        IconBtn { id: bk; x: -6; anchors.verticalCenter: parent.verticalCenter; icon: Icons.arrowLeft; size: 22; onClicked: UI.page = "main" }
        Txt { anchors { left: bk.right; leftMargin: 6 } height: parent.height; text: head.title; bold: true; font.pixelSize: 20 }
        Row { id: ex; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6 }
    }
    component Switch: Rectangle {
        id: sw
        property bool checked: false
        signal toggled()
        width: 52; height: 30; radius: 15
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        color: checked ? Theme.accent : Theme.fill3
        border.width: activeFocus ? 2 : 0; border.color: Theme.text
        activeFocusOnTab: true
        Keys.onSpacePressed: toggled()
        Keys.onReturnPressed: toggled()
        Behavior on color { ColorAnimation { duration: Settings.ms(160) } }
        Rectangle { y: 4; x: sw.checked ? 26 : 4; width: 22; height: 22; radius: 11; color: sw.checked ? Theme.inkAccent : Theme.text; Behavior on x { Anim { len: 220 } } }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sw.toggled() }
    }
    component Label: Txt { font.pixelSize: 15; bold: true; color: Theme.dim; topPadding: 4; leftPadding: 4 }
    component Msg: Txt { width: parent ? parent.width : 0; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Theme.dim; topPadding: 26; bottomPadding: 26 }

    // ---- main page
    Component {
        id: main
        Column {
            spacing: 12
            Grid {
                width: parent.width; columns: 2; spacing: 12
                Tile { icon: Net.icon; title: Net.wired ? "Network" : "Wi-Fi"; sub: Net.label; active: Net.wifiOn && !!Net.wifi; more: true; onClicked: Net.wifi ? Net.toggle() : UI.page = "wifi"; onOpened: UI.page = "wifi" }
                Tile {
                    readonly property var a: Bluetooth.defaultAdapter
                    readonly property var con: Bluetooth.devices.values.filter(d => d.connected)
                    icon: !a || !a.enabled ? Icons.btOff : con.length ? Icons.btOn : Icons.bt
                    title: "Bluetooth"; active: !!a && a.enabled; more: true
                    sub: !a ? "No adapter" : !a.enabled ? "Off" : con.length === 1 ? con[0].name : con.length ? con.length + " connected" : "On"
                    onClicked: if (a) a.enabled = !a.enabled
                    onOpened: UI.page = "bt"
                }
                Tile { icon: Notifs.dnd ? Icons.bellOff : Icons.bell; title: "Do not disturb"; sub: Notifs.dnd ? "Urgent only" : "Off"; active: Notifs.dnd; onClicked: Notifs.dnd = !Notifs.dnd }
                Tile { icon: Icons.coffee; title: "Stay awake"; sub: Idle.awake ? "No dim or lock" : "Off"; active: Idle.awake; onClicked: Idle.toggle() }
                Tile { icon: Icons.sleep; title: "Night light"; sub: Extras.night === "off" ? "Off" : Settings.nightFrom + " to " + Settings.nightTo; active: Extras.night === "on"; onClicked: Extras.toggleNight() }
                Tile { visible: Extras.warp !== "absent"; icon: Icons.shield; title: "WARP"; sub: Extras.warp === "on" ? "Connected" : "Off (service stopped)"; active: Extras.warp === "on"; onClicked: Extras.toggleWarp() }
                Tile { visible: Extras.gpu !== ""; icon: Icons.chip; title: "NVIDIA"; sub: Extras.gpu === "asleep" ? "Asleep" : "In use"; active: false; enabled: false }
            }
            Bar { width: parent.width; icon: Audio.icon; value: Audio.volume; off: Audio.muted; live: Audio.ready; opacity: live ? 1 : 0.4; onMoved: v => Audio.setVolume(v); onIconClicked: Audio.toggleMute() }
            Bar { width: parent.width; visible: Bright.available; icon: Bright.icon; value: Bright.value; onMoved: v => Bright.set(v) }
            Rectangle {
                width: parent.width; height: 54; radius: 18; color: Theme.fill1
                Row {
                    id: seg
                    anchors.fill: parent; anchors.margins: 4
                    readonly property var modes: [[PowerProfile.PowerSaver, "Saver", Icons.saver], [PowerProfile.Balanced, "Balanced", Icons.balanced]].concat(Power.hasPerformance ? [[PowerProfile.Performance, "Performance", Icons.perf]] : [])
                    Repeater {
                        model: seg.modes
                        Hit {
                            required property var modelData
                            width: seg.width / seg.modes.length; height: seg.height; radius: 10; flat: true
                            active: Power.profile === modelData[0]
                            onClicked: Power.setProfile(modelData[0])
                            Row {
                                anchors.centerIn: parent; spacing: 6
                                Icon { text: modelData[2]; size: 18; color: parent.parent.active ? Theme.inkAccent : Theme.text }
                                Txt { text: modelData[1]; font.pixelSize: 18; color: parent.parent.active ? Theme.inkAccent : Theme.text }
                            }
                        }
                    }
                }
            }
            Row {
                width: parent.width; spacing: 12
                Repeater {
                    model: [{ i: Icons.chip, n: "CPU" }, { i: Icons.memory, n: "Memory" }]
                    Rectangle {
                        id: st
                        required property var modelData
                        required property int index
                        readonly property real v: index ? Stats.mem : Stats.cpu
                        width: (parent.width - 24) / 3; height: 72; radius: 18; color: Theme.fill1
                        Column {
                            anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter } spacing: 5
                            Item { width: parent.width; height: 20; Txt { height: 20; text: st.modelData.n; font.pixelSize: 15; color: Theme.dim } Txt { anchors.right: parent.right; height: 20; text: Math.round(st.v * 100) + "%"; font.pixelSize: 18; bold: true; font.features: ({ "tnum": 1 }) } }
                            Rectangle { width: parent.width; height: 4; radius: 2; color: Theme.fill2; Rectangle { height: 4; radius: 2; width: parent.width * st.v; color: st.v > 0.9 ? Theme.bad : Theme.accent; Behavior on width { Anim { len: 500 } } } }
                        }
                    }
                }
                Hit {
                    width: (parent.width - 24) / 3; height: 72; radius: 18; active: Power.fanMax; on: Theme.warn; onClicked: Power.toggleFan()
                    Icon { id: fi; x: 15; height: parent.height; text: Icons.fan; size: 24; color: Power.fanMax ? "#14110c" : Theme.text; RotationAnimation on rotation { from: 0; to: 360; duration: 900; loops: Animation.Infinite; running: Power.fanMax && Settings.speed > 0; onStopped: fi.rotation = 0 } }
                    Column { x: 48; anchors.verticalCenter: parent.verticalCenter; Txt { text: "Fan"; font.pixelSize: 15; color: Power.fanMax ? "#14110c" : Theme.dim } Txt { text: Power.fanMax ? "Max" : "Auto"; bold: true; color: Power.fanMax ? "#14110c" : Theme.text } }
                }
            }
            MediaCard { width: parent.width; visible: Media.active }
            Item {
                width: parent.width; height: 44
                Row {
                    visible: Power.hasBattery; height: parent.height; spacing: 8; x: 6
                    Icon { height: parent.height; text: Power.icon; color: Power.color }
                    Txt { height: parent.height; text: Power.percent + "%"; bold: true }
                    Txt { height: parent.height; text: Power.detail; font.pixelSize: 18; color: Theme.dim }
                }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 4
                    IconBtn { icon: Icons.image; enabledHit: !Wallpapers.busy; onClicked: Wallpapers.next() }
                    IconBtn { icon: Icons.lock; onClicked: LockState.lock() }
                    IconBtn { icon: Icons.power; onClicked: UI.open("power") }
                }
            }
        }
    }

    // ---- Wi-Fi
    Component {
        id: wifi
        Column {
            id: wc
            spacing: 12
            property var asking: null
            property var trying: null
            property string error: ""
            property bool forget: false
            function use(n) {
                error = ""; forget = false;
                if (n.connected) { asking = asking === n ? null : n; return }
                if (Net.enterprise(n) && !n.known) { UI.close(); Sys.inTerminal(["nmtui", "connect", n.name]); return }
                if (n.known || !Net.secured(n)) { asking = null; trying = n; n.connect() }
                else asking = asking === n ? null : n;
            }
            Head {
                title: "Wi-Fi"
                IconBtn { icon: Icons.tune; onClicked: { UI.close(); Sys.inTerminal(["nmtui"]) } }
                Switch { visible: !!Net.wifi; checked: Net.wifiOn; onToggled: Net.toggle() }
            }
            Rectangle {
                visible: Net.device !== ""; width: parent.width; height: 40; radius: 13; color: Theme.fill1
                Txt { x: 12; height: parent.height; text: Stats.ip || "Getting address"; font.pixelSize: 15; color: Theme.dim }
                Txt { anchors { right: parent.right; rightMargin: 12 } height: parent.height; text: "↓ " + Stats.rate(Stats.down) + "   ↑ " + Stats.rate(Stats.up); font.pixelSize: 15; color: Theme.dim; font.features: ({ "tnum": 1 }) }
            }
            Msg { visible: !Net.wifi || !Net.wifiOn || Net.networks.length === 0; text: !Net.wifi ? "No Wi-Fi adapter found" : !Net.wifiOn ? "Wi-Fi is off" : "Looking for networks" }
            ListView {
                id: wl
                width: parent.width; height: Math.min(contentHeight, 400)
                visible: Net.wifiOn && count > 0
                clip: true; spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: Net.wifiOn ? Net.networks : [] }
                delegate: Column {
                    id: wn
                    required property var modelData
                    readonly property bool openRow: wc.asking === modelData
                    width: wl.width; spacing: 6
                    Connections {
                        target: wn.modelData
                        function onConnectionFailed(reason) {
                            if (wc.trying !== wn.modelData) return;
                            wc.trying = null;
                            const pw = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout || reason === ConnectionFailReason.WifiClientDisconnected;
                            wc.error = pw ? "Could not connect. Check the password." : "Could not connect to " + wn.modelData.name;
                            wc.forget = wn.modelData.known; wc.asking = wn.modelData;
                        }
                        function onConnectedChanged() { if (wn.modelData.connected) { wc.trying = null; wc.asking = null; wc.error = "" } }
                    }
                    Hit {
                        width: parent.width; height: 52; flat: !wn.modelData.connected
                        onClicked: wc.use(wn.modelData)
                        Icon { x: 12; height: parent.height; text: Net.bars(wn.modelData.signalStrength); color: wn.modelData.connected ? Theme.accent : Theme.text }
                        Txt { anchors { left: parent.left; leftMargin: 48; right: ws.left; rightMargin: 8 } height: parent.height; text: wn.modelData.name; bold: wn.modelData.connected }
                        Row {
                            id: ws
                            anchors { right: parent.right; rightMargin: 12 } height: parent.height; spacing: 8
                            Txt { height: parent.height; font.pixelSize: 15; color: Theme.dim; text: wn.modelData.connected ? "Connected" : wn.modelData.stateChanging || wc.trying === wn.modelData ? "Connecting" : wn.modelData.known ? "Saved" : "" }
                            Icon { visible: Net.secured(wn.modelData); height: parent.height; text: Icons.lock; size: 16; color: Theme.dim }
                        }
                    }
                    Column {
                        visible: wn.openRow; width: parent.width; spacing: 6
                        Field {
                            id: pw
                            visible: !wn.modelData.connected; width: parent.width; secret: true; icon: Icons.key; hint: "Password"
                            onVisibleChanged: if (visible) input.forceActiveFocus()
                            Component.onCompleted: if (visible && wn.openRow) input.forceActiveFocus()
                            onAccepted: { if (text.length < 8) { wc.error = "The password has at least 8 characters."; return } wc.error = ""; wc.trying = wn.modelData; wn.modelData.connectWithPsk(text); text = "" }
                        }
                        Txt { visible: wc.error !== ""; width: parent.width; text: wc.error; wrapMode: Text.Wrap; font.pixelSize: 18; color: Theme.bad; leftPadding: 4 }
                        Row {
                            spacing: 6
                            Hit { visible: wn.modelData.connected; width: 110; height: 34; onClicked: { wn.modelData.disconnect(); wc.asking = null } Txt { anchors.centerIn: parent; text: "Disconnect"; font.pixelSize: 18 } }
                            Hit { visible: wn.modelData.connected || wc.forget; width: 90; height: 34; onClicked: { wn.modelData.forget(); wc.forget = false; wc.error = "" } Txt { anchors.centerIn: parent; text: "Forget"; font.pixelSize: 18; color: Theme.bad } }
                        }
                    }
                }
            }
        }
    }

    // ---- Bluetooth
    Component {
        id: bt
        Column {
            id: bc
            readonly property var a: Bluetooth.defaultAdapter
            readonly property var list: a && a.enabled ? Bluetooth.devices.values.filter(d => d.paired || d.connected || (d.deviceName && !/^([0-9A-F]{2}[-:]){5}/i.test(d.deviceName))).sort((x, y) => (y.connected - x.connected) || (y.paired - x.paired) || x.name.localeCompare(y.name)) : []
            spacing: 8
            Component.onCompleted: if (a && a.enabled) a.discovering = true
            Component.onDestruction: if (a && a.discovering) a.discovering = false
            function icon(d) { const i = d.icon || ""; return /headset|headphone/.test(i) ? Icons.headphones : /audio/.test(i) ? Icons.speaker : /phone/.test(i) ? Icons.phone : /mouse/.test(i) ? Icons.mouse : /keyboard/.test(i) ? Icons.keyboard : /gaming/.test(i) ? Icons.gamepad : /computer/.test(i) ? Icons.laptop : Icons.bt }
            Head { title: "Bluetooth"; Switch { visible: !!bc.a; checked: !!bc.a && bc.a.enabled; onToggled: { bc.a.enabled = !bc.a.enabled; if (!bc.a.discovering) scan.start() } } }
            Timer { id: scan; interval: 1200; onTriggered: if (bc.a && bc.a.enabled) bc.a.discovering = true }
            Msg { visible: bc.list.length === 0; text: !bc.a ? "No Bluetooth adapter found" : !bc.a.enabled ? "Bluetooth is off" : "Looking for devices. Make sure yours is in pairing mode." }
            ListView {
                id: bl
                width: parent.width; height: Math.min(contentHeight, 440); visible: count > 0
                clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: bc.list }
                delegate: Hit {
                    id: bd
                    required property var modelData
                    readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                    property bool wantConnect: false
                    width: bl.width; height: 56; flat: !modelData.connected
                    onClicked: {
                        if (busy) return;
                        if (modelData.connected) modelData.disconnect();
                        else if (modelData.paired) modelData.connect();
                        else { wantConnect = true; modelData.pair() }
                    }
                    Connections { target: bd.modelData; function onPairedChanged() { if (bd.modelData.paired && bd.wantConnect) { bd.wantConnect = false; bd.modelData.trusted = true; bd.modelData.connect() } } }
                    Icon { x: 12; height: parent.height; text: bc.icon(bd.modelData); size: 21; color: bd.modelData.connected ? Theme.accent : Theme.text }
                    Txt { anchors { left: parent.left; leftMargin: 50; right: bs.left; rightMargin: 8 } height: parent.height; text: bd.modelData.name; bold: bd.modelData.connected }
                    Txt { id: bs; anchors { right: bf.visible ? bf.left : parent.right; rightMargin: bf.visible ? 2 : 12 } height: parent.height; font.pixelSize: 15; color: Theme.dim; text: bd.modelData.pairing ? "Pairing" : bd.busy ? "Connecting" : bd.modelData.connected ? (bd.modelData.batteryAvailable ? Math.round(bd.modelData.battery * 100) + "%" : "Connected") : bd.modelData.paired ? "Paired" : "New" }
                    IconBtn { id: bf; visible: bd.modelData.paired && (bd.hovered || hovered); anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } icon: Icons.trash; tint: Theme.bad; onClicked: bd.modelData.forget() }
                }
            }
        }
    }

    // ---- sound
    Component {
        id: audio
        Flickable {
            id: fl
            implicitHeight: Math.min(ac.implicitHeight, 620)
            height: implicitHeight
            contentHeight: ac.implicitHeight
            clip: ac.implicitHeight > 620
            boundsBehavior: Flickable.StopAtBounds
            component Device: Hit {
                property var node
                property bool chosen: false
                width: parent.width; height: 48; flat: !chosen
                Icon { x: 12; height: parent.height; text: parent.chosen ? Icons.checkCircle : /head|ear|bluez/i.test(parent.node.name + parent.node.description) ? Icons.headphones : Icons.speaker; color: parent.chosen ? Theme.accent : Theme.dim }
                Txt { anchors { left: parent.left; leftMargin: 48; right: parent.right; rightMargin: 12 } height: parent.height; text: Audio.label(parent.node); bold: parent.chosen }
            }
            Column {
                id: ac
                width: fl.width
                spacing: 8
                Head { title: "Sound" }
                Bar { width: parent.width; icon: Audio.icon; value: Audio.volume; off: Audio.muted; live: Audio.ready; onMoved: v => Audio.setVolume(v); onIconClicked: Audio.toggleMute() }
                Repeater { model: ScriptModel { values: Audio.sinks } Device { required property var modelData; node: modelData; chosen: Audio.sink === modelData; onClicked: PipewireSet.sink(modelData) } }
                Msg { visible: Audio.sinks.length === 0; text: "No sound output found" }
                Label { visible: Audio.micReady; text: "Microphone" }
                Bar { width: parent.width; visible: Audio.micReady; icon: Audio.micMuted ? Icons.micOff : Icons.mic; value: Audio.mic; off: Audio.micMuted; onMoved: v => Audio.setMic(v); onIconClicked: Audio.toggleMic() }
                Repeater { model: ScriptModel { values: Audio.sources.length > 1 ? Audio.sources : [] } Device { required property var modelData; node: modelData; chosen: Audio.source === modelData; onClicked: PipewireSet.source(modelData) } }
                Label { visible: Audio.streams.length > 0; text: "Apps" }
                Repeater {
                    model: ScriptModel { values: Audio.streams }
                    Item {
                        id: s
                        required property var modelData
                        readonly property var p: modelData.properties || ({})
                        readonly property bool ok: modelData.ready && !!modelData.audio
                        width: parent.width; height: 40
                        Cover { width: 26; height: 26; radius: 6; anchors.verticalCenter: parent.verticalCenter; x: 6; fit: Image.PreserveAspectFit; color: "transparent"; fallback: Icons.music; source: Sys.iconFor(s.p["application.icon-name"] || (s.p["application.process.binary"] || "").toLowerCase(), "") }
                        Txt { x: 44; width: 110; height: parent.height; text: s.p["application.name"] || s.modelData.name; font.pixelSize: 18 }
                        Bar { x: 162; width: parent.width - 162; height: 40; anchors.verticalCenter: parent.verticalCenter; live: s.ok; value: s.ok ? s.modelData.audio.volume : 0; off: s.ok && s.modelData.audio.muted; icon: off ? Icons.volOff : Icons.volMid; onMoved: v => s.modelData.audio.volume = v; onIconClicked: s.modelData.audio.muted = !s.modelData.audio.muted }
                    }
                }
                Hit { width: parent.width; height: 44; onClicked: { UI.close(); Sys.exec(["pavucontrol"]) } Txt { anchors.centerIn: parent; text: "More sound settings"; font.pixelSize: 18; color: Theme.dim } }
            }
        }
    }
}
