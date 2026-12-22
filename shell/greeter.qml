//@ pragma UseQApplication
//@ pragma IconTheme Papirus-Dark
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Greetd
import qs.core
import qs.ui

// Login screen. Runs as the "greeter" user inside a minimal sway (see /etc/greetd), and looks like the lock screen.
// Session list and user come from /etc/duo/greeter.json; the last choice is kept in /var/cache/duo-greeter.
ShellRoot {
    id: shell
    property var cfg: ({ user: "", sessions: [] })
    property int pick: 0
    property string message: ""
    property bool failed: false
    property bool busy: false
    property string pending: ""
    readonly property var sess: cfg.sessions[pick] ?? null
    signal shake()

    FileView {
        id: cfgFile
        path: "/etc/duo/greeter.json"
        blockLoading: true
        onLoaded: {
            try { shell.cfg = JSON.parse(text()) } catch (e) { shell.message = "greeter.json is not valid JSON" }
            const i = shell.cfg.sessions.findIndex(s => s.id === last.text().trim());
            if (i >= 0) shell.pick = i;
        }
    }
    // your wallpaper and clock format, copied here by "duo look" (this screen cannot read your home folder)
    FileView { id: look; path: "/var/lib/duo/look/clock"; blockLoading: true; printErrors: false }
    readonly property string clockFormat: look.text().trim() || "HH:mm"
    FileView { id: last; path: "/var/cache/duo-greeter/last-session"; blockLoading: true; printErrors: false }

    function submit(pw: string) {
        if (busy || !sess) return;
        busy = true; failed = false; message = ""; pending = pw;
        Greetd.createSession(cfg.user);
    }
    Connections {
        target: Greetd
        function onAuthMessage(text: string, error: bool, responseRequired: bool, echoResponse: bool) {
            if (responseRequired) { Greetd.respond(shell.pending); shell.pending = "" }
            else if (text) shell.message = text.replace(/\s+/g, " ").trim();
        }
        function onAuthFailure(text: string) {
            shell.pending = ""; shell.busy = false; shell.failed = true;
            shell.message = "Wrong password";
            shell.shake();
            Greetd.cancelSession();
        }
        function onReadyToLaunch() {
            remember.setText(shell.sess.id + "\n");
            Greetd.launch(shell.sess.command, shell.sess.env || []);
        }
        function onError(text: string) { shell.busy = false; shell.failed = true; shell.message = text || "greetd error"; shell.shake() }
    }
    FileView { id: remember; path: "/var/cache/duo-greeter/last-session"; printErrors: false }

    PanelWindow {
        id: win
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Theme.bg
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "duo-greeter"

        Image {
            id: wp
            anchors.fill: parent
            source: "file:///var/lib/duo/look/wallpaper.png"
            onStatusChanged: if (status === Image.Error) source = "file:///usr/local/share/duo/wallpapers/greeter.png"
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(Math.max(1, win.width), Math.max(1, win.height))
            visible: false
        }
        MultiEffect { anchors.fill: parent; source: wp; blurEnabled: true; blurMax: 48; blur: 0.6; autoPaddingEnabled: false; visible: wp.status === Image.Ready }
        Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 0.45 }

        Item {
            id: root
            anchors.fill: parent
            property real t: 0
            Component.onCompleted: { t = 1; pw.forceActiveFocus() }
            Behavior on t { Anim { len: 600 } }
            SystemClock { id: clock; precision: SystemClock.Minutes }
            MouseArea { anchors.fill: parent; onClicked: pw.forceActiveFocus() }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.22 - 18 * (1 - root.t)
                opacity: root.t
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, shell.clockFormat); font.pixelSize: Math.round(win.height * 0.135); font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, "dddd, d MMMM"); font.pixelSize: 26 }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * 0.70 - pill.y + 18 * (1 - root.t)      // the password box sits exactly where the lock screen has it
                opacity: root.t
                spacing: 18

                Txt { anchors.horizontalCenter: parent.horizontalCenter; text: shell.cfg.user; font.pixelSize: 22; bold: true }

                // session switch: Tab, arrows or click
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: segRow.implicitWidth + 8; height: 48; radius: 24
                    color: Theme.alpha(Theme.bg, 0.78); border.width: 1; border.color: Theme.stroke
                    Row {
                        id: segRow
                        anchors.centerIn: parent
                        Repeater {
                            model: shell.cfg.sessions
                            Rectangle {
                                required property var modelData
                                required property int index
                                readonly property bool on: shell.pick === index
                                width: lbl.implicitWidth + 36; height: 40; radius: 20
                                color: on ? Theme.accent : "transparent"
                                Behavior on color { ColorAnimation { duration: 160 } }
                                Txt { id: lbl; anchors.centerIn: parent; text: modelData.name; font.pixelSize: 18; bold: parent.on; color: parent.on ? Theme.inkAccent : Theme.text }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { shell.pick = index; pw.forceActiveFocus() } }
                            }
                        }
                    }
                }

                Rectangle {
                    id: pill
                    readonly property int n: pw.text.length
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: nudge
                    property real nudge: 0
                    width: Math.max(320, Math.min(560, dots.width + 72)); height: 60; radius: 30
                    color: Theme.alpha(Theme.bg, 0.78)
                    border.width: pw.activeFocus ? 2 : 1; border.color: shell.failed ? Theme.bad : pw.activeFocus ? Theme.accent : Theme.stroke
                    Behavior on width { Anim { len: 240 } }
                    Txt { anchors.centerIn: parent; text: shell.busy ? "Signing in" : "Password"; color: Theme.dim; opacity: pill.n === 0 ? 1 : 0; font.pixelSize: 20 }
                    Row {
                        id: dots
                        anchors.centerIn: parent; spacing: 9
                        Repeater { model: Math.min(pill.n, 24); Rectangle { width: 10; height: 10; radius: 5; color: Theme.text } }
                    }
                    SequentialAnimation {
                        id: shakeA
                        NumberAnimation { target: pill; property: "nudge"; to: 14; duration: 55 } NumberAnimation { target: pill; property: "nudge"; to: -11; duration: 75 }
                        NumberAnimation { target: pill; property: "nudge"; to: 7; duration: 65 } NumberAnimation { target: pill; property: "nudge"; to: 0; duration: 65 }
                    }
                    Connections { target: shell; function onShake() { shakeA.restart(); pw.text = "" } }
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: shell.message; color: shell.failed ? Theme.bad : Theme.dim; font.pixelSize: 18
                    opacity: text ? 1 : 0
                }
            }

            TextInput {
                id: pw
                width: 1; height: 1; opacity: 0
                focus: true
                echoMode: TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                readOnly: shell.busy
                onTextEdited: if (text) { shell.failed = false; shell.message = "" }
                Keys.onReturnPressed: shell.submit(text)
                Keys.onEnterPressed: shell.submit(text)
                Keys.onTabPressed: shell.pick = (shell.pick + 1) % Math.max(1, shell.cfg.sessions.length)
                Keys.onLeftPressed: shell.pick = Math.max(0, shell.pick - 1)
                Keys.onRightPressed: shell.pick = Math.min(shell.cfg.sessions.length - 1, shell.pick + 1)
                Keys.onEscapePressed: { text = ""; shell.message = ""; shell.failed = false }
            }

            // reboot / power off, bottom right
            Row {
                anchors { right: parent.right; bottom: parent.bottom; margins: 28 }
                spacing: 12
                opacity: root.t
                Repeater {
                    model: [{ i: Icons.reboot, c: "reboot", n: "Restart" }, { i: Icons.power, c: "poweroff", n: "Shut down" }]
                    Rectangle {
                        required property var modelData
                        width: 52; height: 52; radius: 26
                        color: ma.containsMouse ? Theme.fill3 : Theme.alpha(Theme.bg, 0.78)
                        border.width: 1; border.color: Theme.stroke
                        Icon { anchors.centerIn: parent; text: parent.modelData.i; size: 22 }
                        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["systemctl", parent.modelData.c]) }
                    }
                }
            }
            Row {
                anchors { left: parent.left; bottom: parent.bottom; margins: 34 }
                spacing: 16; opacity: root.t
                Keycap { keys: "Tab"; label: "Switch session" }
                Keycap { keys: "Ctrl Alt F2"; label: "Text console" }
            }
        }
    }
}
