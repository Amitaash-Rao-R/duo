pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.core

Singleton {
    id: root
    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool wifiOn: Networking.wifiEnabled
    readonly property var active: wifi ? (wifi.networks.values.find(n => n.connected) ?? null) : null
    readonly property var networks: wifi ? wifi.networks.values.filter(n => n.name).sort((a, b) =>
        (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    readonly property string icon: wired ? Icons.ethernet : !wifiOn || !wifi ? Icons.wifiOff : active ? bars(active.signalStrength) : Icons.wifiNone
    readonly property string label: wired ? "Wired" : !wifi ? "No adapter" : !wifiOn ? "Off" : active ? active.name : "No network"
    readonly property string device: wired ? wired.name : active && wifi ? wifi.name : ""

    function bars(s: real): string { const v = s <= 1 ? s * 100 : s; return v > 78 ? Icons.wifi4 : v > 55 ? Icons.wifi3 : v > 32 ? Icons.wifi2 : v > 10 ? Icons.wifi1 : Icons.wifi0 }
    function secured(n: var): bool { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe }
    function enterprise(n: var): bool { return n.security === WifiSecurityType.Wpa2Eap || n.security === WifiSecurityType.WpaEap || n.security === WifiSecurityType.Wpa3SuiteB192 }
    function toggle() { Networking.wifiEnabled = !Networking.wifiEnabled }

    // scan only while the Wi-Fi page is open
    readonly property bool scan: UI.panel === "control" && UI.page === "wifi" && wifiOn
    Binding { target: root.wifi; property: "scannerEnabled"; value: root.scan; when: !!root.wifi; restoreMode: Binding.RestoreNone }
}
