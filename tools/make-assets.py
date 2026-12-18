#!/usr/bin/env python3
"""Regenerates the wallpapers and GRUB theme images from the palette. Needs: python cairocffi, numpy, Pillow, opencv (optional).
The generated files are committed, so the installer never needs this."""
import math, os, random
import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter

W, H = 1920, 1080
OUT = os.path.join(os.path.dirname(__file__), "..", "theme")
BG = (0x1c, 0x1f, 0x22); PANEL = (0x25, 0x29, 0x2d)
ACCENT = (0x8f, 0xb8, 0xde); GOOD = (0xa9, 0xc2, 0x9b); WARN = (0xe0, 0xb1, 0x6f); TEXT = (0xdc, 0xd7, 0xcb)

def rgb(c, a=1.0): return (c[0] / 255, c[1] / 255, c[2] / 255, a)

def finish(surf, path, blur=0, grain=2.2, seed=1):
    buf = surf.get_data()
    a = np.ndarray((H, W, 4), dtype=np.uint8, buffer=buf).copy()
    im = Image.fromarray(a[:, :, [2, 1, 0]], "RGB")
    if blur: im = im.filter(ImageFilter.GaussianBlur(blur))
    arr = np.asarray(im).astype(np.int16)
    rng = np.random.default_rng(seed)
    arr += rng.normal(0, grain, (H, W, 1)).astype(np.int16)  # fine grain: no banding on the 8-bit panel
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(path)

def base(ctx, top=BG, bottom=(0x23, 0x27, 0x2b)):
    g = cairo.LinearGradient(0, 0, 0, H)
    g.add_color_stop_rgba(0, *rgb(top)); g.add_color_stop_rgba(1, *rgb(bottom))
    ctx.set_source(g); ctx.paint()

def glow(ctx, x, y, r, c, a):
    g = cairo.RadialGradient(x, y, 0, x, y, r)
    g.add_color_stop_rgba(0, *rgb(c, a)); g.add_color_stop_rgba(1, *rgb(c, 0))
    ctx.set_source(g); ctx.arc(x, y, r, 0, 2 * math.pi); ctx.fill()

def mist(path, seed=3):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); base(c)
    glow(c, W * 0.22, H * 0.30, 760, ACCENT, 0.16)
    glow(c, W * 0.80, H * 0.75, 820, GOOD, 0.10)
    glow(c, W * 0.62, H * 0.12, 520, ACCENT, 0.07)
    finish(s, path, blur=30, seed=seed)

def hills(path, seed=5):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); base(c, (0x1f, 0x24, 0x29), (0x1a, 0x1d, 0x20))
    glow(c, W * 0.70, H * 0.28, 300, WARN, 0.10)
    rnd = random.Random(seed)
    layers = [(0.55, ACCENT, 0.10), (0.63, ACCENT, 0.13), (0.71, GOOD, 0.12), (0.80, PANEL, 1.0), (0.90, BG, 1.0)]
    for i, (y0, col, a) in enumerate(layers):
        ph = [rnd.uniform(0, 6.28) for _ in range(3)]
        c.move_to(0, H)
        for x in range(0, W + 8, 8):
            t = x / W
            y = H * y0 + 38 * math.sin(t * 3.1 + ph[0]) + 18 * math.sin(t * 7.3 + ph[1]) + 7 * math.sin(t * 15 + ph[2])
            c.line_to(x, y)
        c.line_to(W, H); c.close_path()
        mix = tuple(int(BG[k] * (1 - a) + col[k] * a) for k in range(3)) if a < 1 else col
        c.set_source_rgba(*rgb(mix)); c.fill()
    finish(s, path, blur=1.2, seed=seed)

def contour(path, seed=7):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); base(c)
    glow(c, W * 0.35, H * 0.55, 900, ACCENT, 0.06)
    rnd = np.random.default_rng(seed)
    # smooth height field from a few gaussian hills, traced as iso-lines
    ys, xs = np.mgrid[0:H:4, 0:W:4].astype(np.float32)
    f = np.zeros_like(xs)
    for _ in range(9):
        cx, cy = rnd.uniform(0, W), rnd.uniform(0, H); r = rnd.uniform(220, 620); a = rnd.uniform(-1, 1)
        f += a * np.exp(-((xs - cx) ** 2 + (ys - cy) ** 2) / (2 * r * r))
    levels = np.linspace(f.min(), f.max(), 34)[1:-1]
    c.set_line_width(1.3)
    for i, lv in enumerate(levels):
        m = f > lv
        edge = m ^ np.roll(m, 1, 0) | m ^ np.roll(m, 1, 1)
        yy, xx = np.nonzero(edge)
        col = ACCENT if i % 6 else GOOD
        c.set_source_rgba(*rgb(col, 0.16 if i % 6 else 0.24))
        for x, y in zip(xx[::1], yy[::1]):
            c.rectangle(x * 4, y * 4, 1.6, 1.6)
        c.fill()
    finish(s, path, blur=0.8, seed=seed)

def dunes(path, seed=9):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); base(c, (0x1c, 0x1f, 0x22), (0x22, 0x25, 0x27))
    for i in range(14):
        y0 = H * (0.18 + i * 0.06)
        g = cairo.LinearGradient(0, y0 - 60, 0, y0 + 80)
        g.add_color_stop_rgba(0, *rgb(WARN if i % 4 == 0 else ACCENT, 0.0))
        g.add_color_stop_rgba(0.5, *rgb(WARN if i % 4 == 0 else ACCENT, 0.035 + 0.004 * i))
        g.add_color_stop_rgba(1, *rgb(BG, 0.0))
        c.set_source(g)
        c.move_to(0, H)
        for x in range(0, W + 10, 10):
            t = x / W
            c.line_to(x, y0 + 50 * math.sin(t * 2.2 + i * 0.7) + 20 * math.sin(t * 5.1 + i))
        c.line_to(W, H); c.close_path(); c.fill()
    finish(s, path, blur=6, seed=seed)

def night(path, seed=11):
    s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H); c = cairo.Context(s); base(c, (0x17, 0x1a, 0x1d), (0x1f, 0x23, 0x27))
    glow(c, W * 0.5, H * 1.15, 1100, ACCENT, 0.13)
    rnd = random.Random(seed)
    for _ in range(260):
        x, y = rnd.uniform(0, W), rnd.uniform(0, H * 0.7); r = rnd.choice([0.6, 0.8, 1.0, 1.3])
        c.set_source_rgba(*rgb(TEXT, rnd.uniform(0.10, 0.35))); c.arc(x, y, r, 0, 6.283); c.fill()
    finish(s, path, blur=0.5, seed=seed)

wp = os.path.join(OUT, "wallpapers")
mist(os.path.join(wp, "01-mist.png")); hills(os.path.join(wp, "02-hills.png")); contour(os.path.join(wp, "03-contour.png"))
dunes(os.path.join(wp, "04-dunes.png")); night(os.path.join(wp, "05-night.png"))

# ---- GRUB: background and the selected-entry box (9-slice, radius 12, accent fill)
g = os.path.join(OUT, "grub")
Image.open(os.path.join(wp, "01-mist.png")).point(lambda v: int(v * 0.85)).save(os.path.join(g, "background.png"))
R = 12
def slice_png(name, w, h, draw):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); c = cairo.Context(s); draw(c); s.write_to_png(os.path.join(g, name))
def corner(name, cx, cy):
    def d(c):
        c.set_source_rgba(*rgb(ACCENT)); c.move_to(cx, cy); c.arc(cx, cy, R, 0, 2 * math.pi); c.fill()
    slice_png(name, R, R, d)
fill = lambda c: (c.set_source_rgba(*rgb(ACCENT)), c.paint())
corner("select_nw.png", R, R); corner("select_ne.png", 0, R); corner("select_sw.png", R, 0); corner("select_se.png", 0, 0)
slice_png("select_n.png", 1, R, fill); slice_png("select_s.png", 1, R, fill)
slice_png("select_w.png", R, 1, fill); slice_png("select_e.png", R, 1, fill); slice_png("select_c.png", 1, 1, fill)
print("assets written")
