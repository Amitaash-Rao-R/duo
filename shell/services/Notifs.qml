pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.core

Singleton {
    id: root
    property alias dnd: store.dnd
    property var queue: []                       // popups waiting, newest first
    readonly property var current: queue.length ? queue[0] : null
    readonly property var all: server.trackedNotifications.values
    readonly property var history: all.filter(n => !brief(n)).reverse()
    readonly property int unread: history.filter(n => !seen[n.id]).length
    property var seen: ({})
    property var times: ({})
    property bool hold: false                    // pointer is on the popup

    // short status messages from the duo CLI: shown small in the OSD island, never kept
    function brief(n: var): bool { return !!n && (n.transient || /^osd/.test(n.appName)) }
    function critical(n: var): bool { return !!n && n.urgency === NotificationUrgency.Critical }
    function markSeen() { const s = {}; for (const n of history) s[n.id] = true; seen = s }
    function age(n: var): string {
        const m = Math.floor((Date.now() - (times[n.id] || Date.now())) / 60000);
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d";
    }
    function plain(s: string): string { return (s || "").replace(/<br\s*\/?>/gi, "\n").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&").trim() }

    function show(n: var) {
        if (brief(n)) {
            const one = (n.summary || "").length <= 2;
            Osd.message(one ? "" : n.summary, plain(n.body), one ? n.summary : "");
            Qt.callLater(() => { if (n) n.expire() });
            return;
        }
        if (dnd && !critical(n) && !brief(n)) return;
        queue = [n].concat(queue.filter(q => q && q !== n && !brief(q))).slice(0, 5);
        life.restart();
    }
    function hide(n: var) {
        queue = queue.filter(q => q && q !== n);
        if (brief(n)) n.expire();
        if (queue.length) life.restart();
    }
    function dismiss(n: var) { queue = queue.filter(q => q && q !== n); if (n) n.dismiss() }
    function dismissCurrent() { if (current) dismiss(current); else if (history.length) dismiss(history[0]) }
    function clear() { for (const n of all.slice()) n.dismiss(); queue = [] }
    function activate(n: var) {
        const d = n.actions.find(a => a.identifier === "default");
        if (d) d.invoke();
        if (d && n.resident) hide(n); else dismiss(n);
    }

    Timer {
        id: life
        readonly property var n: root.current
        interval: !n ? 1000 : n.expireTimeout > 0 ? Math.max(1000, Math.min(20000, n.expireTimeout)) : Settings.toastMs
        running: !!n && !root.critical(n) && !root.hold && UI.panel === "" && !LockState.locked
        onTriggered: root.hide(n)
    }

    NotificationServer {
        id: server
        keepOnReload: true
        persistenceSupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true
        onNotification: n => {
            n.tracked = true;
            const t = Object.assign({}, root.times); t[n.id] = Date.now(); root.times = t;
            if (n.lastGeneration) return;
            root.show(n);
            const h = root.history;
            if (h.length > 60) h[h.length - 1].dismiss();
        }
    }
    // an app can update a notification in place: bring the popup back with the new text
    Instantiator {
        model: server.trackedNotifications
        delegate: Connections {
            required property var modelData
            target: modelData
            function onSummaryChanged() { bump.restart() }
            function onBodyChanged() { bump.restart() }
            function onHintsChanged() { bump.restart() }
            function onClosed() { const n = modelData; root.queue = root.queue.filter(q => q && q !== n) }
            readonly property Timer bump: Timer { interval: 20; onTriggered: if (modelData) root.show(modelData) }
        }
    }
    FileView {
        path: Quickshell.statePath("notifications.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: store; property bool dnd: false }
    }
}
