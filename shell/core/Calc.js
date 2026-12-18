.pragma library
// Small arithmetic parser: + - * / % ^ ( ) and decimals. No eval.
function calc(src) {
    var s = src.replace(/\s+/g, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/,/g, "");
    if (!/^[\d.+\-*\/%^()]+$/.test(s) || !/\d/.test(s) || !/[+\-*\/%^]/.test(s.slice(1))) return null;
    var i = 0;
    function expr() { var v = term(); while (s[i] === "+" || s[i] === "-") { var o = s[i++], r = term(); v = o === "+" ? v + r : v - r } return v }
    function term() { var v = unary(); while (s[i] === "*" || s[i] === "/" || s[i] === "%") { var o = s[i++], r = unary(); v = o === "*" ? v * r : o === "/" ? v / r : v % r } return v }
    function unary() { if (s[i] === "-") { i++; return -unary() } if (s[i] === "+") { i++; return unary() } return power() }
    function power() { var v = atom(); if (s[i] === "^") { i++; return Math.pow(v, unary()) } return v }
    function atom() {
        if (s[i] === "(") { i++; var v = expr(); if (s[i] !== ")") throw 1; i++; return v }
        var m = /^(\d+\.?\d*|\.\d+)/.exec(s.slice(i)); if (!m) throw 1; i += m[0].length; return parseFloat(m[0]);
    }
    try { var r = expr(); if (i !== s.length || !isFinite(r)) return null; return String(parseFloat(r.toPrecision(12))) } catch (e) { return null }
}
