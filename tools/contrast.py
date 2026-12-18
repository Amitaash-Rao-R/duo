#!/usr/bin/env python3
"""Prints WCAG 2.x contrast ratios for the palette (theme/palette.json). AA needs 4.5 (text) / 3.0 (large text, UI parts); AAA 7.0."""
import json, os, sys
P = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "theme", "palette.json")))
def lum(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = [x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in c]
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
def ratio(a, b):
    la, lb = sorted([lum(a), lum(b)], reverse=True)
    return (la + 0.05) / (lb + 0.05)
def grade(r): return "AAA" if r >= 7 else "AA" if r >= 4.5 else "AA-large" if r >= 3 else "FAIL"
rows = []
for name in ["text", "dim", "accent", "good", "warn", "bad"]:
    for back in ["bg", "panel"]:
        rows.append((f"{name} on {back}", P[name], P[back]))
rows += [("inkAccent on accent", P["inkAccent"], P["accent"]), ("inkBad on bad", P["inkBad"], P["bad"]), ("text on selection", P["text"], P["selection"])]
for k, v in P["term"].items():
    if k != "black": rows.append((f"terminal {k} on bg", v, P["bg"]))
worst = 99
for label, fg, bg in rows:
    r = ratio(fg, bg); worst = min(worst, r)
    print(f"{label:28s} {fg} on {bg}  {r:5.2f}  {grade(r)}")
print(f"\nlowest: {worst:.2f}")
sys.exit(0 if worst >= 4.5 else 1)
