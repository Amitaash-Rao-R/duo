.pragma library
// Reads i3/sway "bindsym" lines. A comment "#> Category|What it does" right above a bind names it;
// binds without one are left out of the list, so the list only shows what was meant to be shown.
var K = { Return: "Enter", space: "Space", slash: "/", Tab: "Tab", Print: "PrtSc", backslash: "\\", Escape: "Esc", period: ".", comma: ",", equal: "=", minus: "-",
    Left: "←", Right: "→", Up: "↑", Down: "↓", grave: "`", BackSpace: "Backspace", Delete: "Del",
    XF86AudioRaiseVolume: "Volume +", XF86AudioLowerVolume: "Volume −", XF86AudioMute: "Mute", XF86AudioMicMute: "Mic mute", XF86AudioPlay: "Play", XF86AudioNext: "Next", XF86AudioPrev: "Previous",
    XF86MonBrightnessUp: "Brightness +", XF86MonBrightnessDown: "Brightness −" };
var M = { mod4: "Super", "$mod": "Super", mod1: "Alt", shift: "Shift", control: "Ctrl", ctrl: "Ctrl" };
function parse(text) {
    var out = [], seen = {}, note = "", vars = {}, L = text.split("\n");
    for (var i = 0; i < L.length; i++) {
        var line = L[i].trim();
        var v = line.match(/^set\s+(\$\S+)\s+(\S+)/);
        if (v) { vars[v[1]] = v[2]; continue }
        if (line.slice(0, 3) === "#> ") { note = line.slice(3); continue }
        var m = line.match(/^bindsym\s+((?:--\S+\s+)*)(\S+)\s+(.+)$/);
        if (!m) { if (line && line[0] !== "#") note = ""; continue }
        if (!note) continue;
        var keys = m[2].split("+").map(function (k) {
            var r = vars[k] || k, low = r.toLowerCase();
            if (M[low]) return M[low];
            if (M[k.toLowerCase()]) return M[k.toLowerCase()];
            return K[r] || (r.length === 1 ? r.toUpperCase() : r);
        });
        var d = note.split("|"), id = keys.join("+");
        note = "";
        if (seen[id]) continue;
        seen[id] = 1;
        out.push({ keys: keys, cmd: m[3].trim(), cat: (d[1] ? d[0] : "Other").trim(), desc: (d[1] || d[0]).trim() });
    }
    return out;
}
