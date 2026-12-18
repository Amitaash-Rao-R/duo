.pragma library
// Higher is better, 0 = no match. Every word of the query has to match somewhere.
function one(q, t) {
    if (!t) return 0;
    var i = t.indexOf(q);
    if (i === 0) return t.length === q.length ? 120 : 100;
    if (i > 0) return /[\s\-_.\/(]/.test(t[i - 1]) ? 80 : 55;
    var pos = 0, gaps = 0, last = -1;
    for (var k = 0; k < q.length; k++) {
        pos = t.indexOf(q[k], pos);
        if (pos < 0) return 0;
        if (last >= 0) gaps += pos - last - 1;
        last = pos++;
    }
    return q.length < 2 ? 0 : Math.max(0, 34 - gaps * 3);
}
function score(query, fields) {
    var words = query.toLowerCase().trim().split(/\s+/), total = 0;
    for (var w = 0; w < words.length; w++) {
        if (!words[w]) continue;
        var best = 0;
        for (var f = 0; f < fields.length; f++)
            best = Math.max(best, one(words[w], (fields[f][0] || "").toLowerCase()) * fields[f][1]);
        if (best <= 0) return 0;
        total += best;
    }
    return total;
}
