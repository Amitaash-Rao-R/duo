pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.core

Singleton {
    id: root
    readonly property UPowerDevice bat: UPower.displayDevice
    readonly property bool hasBattery: !!bat && bat.ready && bat.isLaptopBattery
    readonly property int percent: hasBattery ? Math.round(bat.percentage * (bat.percentage <= 1 ? 100 : 1)) : 0
    readonly property bool charging: hasBattery && (bat.state === UPowerDeviceState.Charging || bat.state === UPowerDeviceState.FullyCharged || bat.state === UPowerDeviceState.PendingCharge)
    readonly property bool plugged: hasBattery && !UPower.onBattery
    readonly property string icon: {
        const i = Math.max(0, Math.min(10, Math.round(percent / 10)));
        return plugged ? Icons.batCharge[i] : percent <= 12 ? Icons.batAlert : Icons.bat[i];
    }
    readonly property color color: plugged ? Theme.good : percent <= 12 ? Theme.bad : percent <= 25 ? Theme.warn : Theme.text
    readonly property string detail: {
        if (!hasBattery) return "";
        const f = s => { const h = Math.floor(s / 3600), m = Math.round(s % 3600 / 60); return h ? h + " h " + m + " min" : m + " min" };
        if (bat.state === UPowerDeviceState.FullyCharged) return "Fully charged";
        if (plugged) return bat.timeToFull > 0 ? f(bat.timeToFull) + " until full" : "Plugged in";
        return bat.timeToEmpty > 0 ? f(bat.timeToEmpty) + " left" : "On battery";
    }
    readonly property int profile: PowerProfiles.profile
    readonly property bool hasPerformance: PowerProfiles.hasPerformanceProfile
    function setProfile(p: int) { PowerProfiles.profile = p }

    // one warning per level, reset when plugged in
    property int warned: 100
    onPluggedChanged: if (plugged) warned = 100
    onPercentChanged: {
        if (!hasBattery || plugged || percent <= 0) return;
        for (const lvl of [5, 12, 20])
            if (percent <= lvl) {
                if (warned > lvl) { warned = lvl; Sys.notify("Battery at " + percent + "%", detail, "Battery", lvl <= 12) }
                return;
            }
    }

    // fan: "duo fan" knows the HP full-speed switch
    property bool fanMax: false
    property bool fanKnown: false
    function toggleFan() { fanFlip.running = true }
    function refresh() { fan.running = true }
    Process { id: fanFlip; command: ["duo", "fan", "toggle"]; onExited: root.refresh() }
    Process {
        id: fan
        running: true
        command: ["duo", "fan", "status"]
        stdout: StdioCollector { onStreamFinished: { const t = text.trim(); root.fanKnown = t === "max" || t === "auto"; root.fanMax = t === "max" } }
    }
}
