import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.core
import qs.services
import qs.ui

Scope {
    WlSessionLock {
        id: lock
        locked: LockState.locked
        onSecureChanged: LockState.secure = secure
        WlSessionLockSurface {
            id: s
            color: Theme.bg
            Image {
                id: wp
                anchors.fill: parent
                source: Theme.wallpaper ? "file://" + Theme.wallpaper : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(Math.max(1, s.width), Math.max(1, s.height))
                visible: false
            }
            MultiEffect {
                id: fx
                anchors.fill: parent
                source: wp
                blurEnabled: true; blurMax: 48; blur: 0.75 * root.t
                autoPaddingEnabled: false
                scale: 1 + 0.045 * root.t
                visible: wp.status === Image.Ready
            }
            Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 0.42 * root.t }
            Item {
                id: root
                property real t: 0
                anchors.fill: parent
                focus: true
                Component.onCompleted: { t = 1; pw.forceActiveFocus() }
                Behavior on t { Anim { len: 600 } }
                SystemClock { id: clock; precision: SystemClock.Minutes }
                MouseArea { anchors.fill: parent; onClicked: pw.forceActiveFocus() }

                Column {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.22 - 18 * (1 - root.t)
                    opacity: root.t
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, Settings.clockFormat); font.pixelSize: Math.round(s.height * 0.135); font.weight: Font.DemiBold; font.features: ({ "tnum": 1 }) }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDateTime(clock.date, "dddd, d MMMM"); font.pixelSize: 26 }
                }

                // the top pill, carrying the lock state
                Blob {
                    id: pill
                    anchors.horizontalCenter: parent.horizontalCenter
                    readonly property bool msg: LockState.message !== ""
                    width: msg ? Math.min(560, m.implicitWidth + 74) : 64
                    height: Settings.barHeight
                    Behavior on width { Anim { len: 360 } }
                    Icon { id: li; x: 23; height: parent.height; text: Icons.lock; size: 19; color: LockState.failed ? Theme.bad : Theme.text }
                    Txt { id: m; anchors { left: li.right; leftMargin: 10; right: parent.right; rightMargin: 16 } height: parent.height; text: LockState.message; font.pixelSize: 18; opacity: pill.msg ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Settings.ms(200) } } }
                }

                Rectangle {
                    id: pwBox
                    readonly property int n: pw.text.length
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: nudge
                    property real nudge: 0
                    y: parent.height * 0.70 + 18 * (1 - root.t)
                    opacity: root.t
                    width: Math.max(300, Math.min(560, dots.width + 72)); height: 60; radius: 30
                    color: Theme.alpha(Theme.bg, 0.78)
                    border.width: 1; border.color: LockState.failed ? Theme.bad : Theme.stroke
                    Behavior on width { Anim { len: 240 } }
                    Txt { anchors.centerIn: parent; text: LockState.busy ? "Checking" : "Enter password"; color: Theme.dim; opacity: pwBox.n === 0 ? 1 : 0; font.pixelSize: 20; Behavior on opacity { NumberAnimation { duration: Settings.ms(120) } } }
                    Row {
                        id: dots
                        anchors.centerIn: parent; spacing: 9
                        Repeater {
                            model: Math.min(pwBox.n, 24)
                            Rectangle { width: 10; height: 10; radius: 5; color: Theme.text; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: Settings.ms(180); easing.type: Easing.OutBack } } }
                        }
                    }
                    SequentialAnimation {
                        id: shakeA
                        NumberAnimation { target: pwBox; property: "nudge"; to: 14; duration: 55 } NumberAnimation { target: pwBox; property: "nudge"; to: -11; duration: 75 }
                        NumberAnimation { target: pwBox; property: "nudge"; to: 7; duration: 65 } NumberAnimation { target: pwBox; property: "nudge"; to: 0; duration: 65 }
                    }
                    Connections { target: LockState; function onShake() { shakeA.restart() } }
                }
                TextInput {
                    id: pw
                    width: 1; height: 1; opacity: 0
                    focus: true
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                    readOnly: LockState.busy
                    onTextEdited: { LockState.input = text; if (text) { LockState.failed = false; LockState.message = "" } }
                    Keys.onReturnPressed: LockState.submit()
                    Keys.onEnterPressed: LockState.submit()
                    Keys.onEscapePressed: { LockState.input = ""; LockState.message = ""; LockState.failed = false }
                    Connections { target: LockState; function onInputChanged() { if (pw.text !== LockState.input) pw.text = LockState.input } }
                }
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 }
                    opacity: root.t; spacing: 18
                    Row { visible: Osd.caps; spacing: 6; Icon { text: Icons.caps; color: Theme.warn } Txt { text: "Caps Lock is on"; color: Theme.warn } }
                    Row { visible: Power.hasBattery; spacing: 6; Icon { text: Power.icon; color: Power.color } Txt { text: Power.percent + "%" } }
                    Row { visible: Notifs.unread > 0; spacing: 6; Icon { text: Icons.bell } Txt { text: Notifs.unread + (Notifs.unread === 1 ? " notification" : " notifications") } }
                }
            }
        }
    }
}
