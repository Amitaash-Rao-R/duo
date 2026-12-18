pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/Fuzzy.js" as Fuzzy

Singleton {
    id: root
    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay)

    function rank(a: var): real {
        const u = use.apps[a.id];
        if (!u) return 0;
        const days = (Date.now() - u.t) / 86400000;
        return Math.min(u.n, 40) * (days < 1 ? 2 : days < 7 ? 1 : 0.4);
    }
    function search(q: string): var {
        if (!q.trim()) return apps.slice().sort((a, b) => rank(b) - rank(a) || a.name.localeCompare(b.name));
        return apps.map(a => ({ a, s: Fuzzy.score(q, [[a.name, 1], [a.genericName, 0.6], [(a.keywords || []).join(" "), 0.5], [a.id, 0.4]]) }))
            .filter(x => x.s > 0).sort((x, y) => (y.s + Math.min(rank(y.a), 25)) - (x.s + Math.min(rank(x.a), 25)) || x.a.name.localeCompare(y.a.name)).map(x => x.a);
    }
    function launch(a: var, gpu: bool) {
        const all = Object.assign({}, use.apps), u = all[a.id] || { n: 0 };
        all[a.id] = { n: u.n + 1, t: Date.now() };
        use.apps = all;
        let cmd = Array.from(a.command);
        if (gpu) cmd = ["prime-run"].concat(cmd);
        if (a.runInTerminal) cmd = [Settings.terminal, "-e"].concat(cmd);
        Quickshell.execDetached({ command: cmd, workingDirectory: a.workingDirectory || Sys.home });
    }
    FileView {
        path: Quickshell.statePath("launcher.json")
        printErrors: false
        onAdapterUpdated: writeAdapter()
        JsonAdapter { id: use; property var apps: ({}) }
    }
}
