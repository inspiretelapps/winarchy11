#!/usr/bin/env python3
"""Render the Winarchy 11 "Glass Wave" wallpapers.

An original, procedurally generated abstract: a large sheet of tinted glass
over a deep blue ribbon, with Winarchy's own mark (the Omarchy symbol in four
blocks, as on the Start button) showing softly through it. No third-party artwork or Microsoft
logo is used, so the output can be redistributed with the project.

  uv run --with numpy --with pillow tools/make-waves.py [out_dir] [width height]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "themes")
W = int(sys.argv[2]) if len(sys.argv) > 2 else 3840
H = int(sys.argv[3]) if len(sys.argv) > 3 else 2400
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
X, Y = xx / W, yy / H


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ramp(stops, t):
    """Colour along t (0..1) through evenly spaced stops."""
    c = np.stack([rgb(s) for s in stops])
    p = np.linspace(0, 1, len(stops))
    return np.stack([np.interp(t, p, c[:, i]) for i in range(3)], -1).astype(np.float32)


def curve(points):
    """A smooth curve y(x) through the points (natural cubic spline)."""
    px, py = np.array(points, np.float64).T
    n = len(px)
    h = np.diff(px)
    A = np.eye(n)
    r = np.zeros(n)
    for i in range(1, n - 1):
        A[i, i - 1:i + 2] = h[i - 1], 2 * (h[i - 1] + h[i]), h[i]
        r[i] = 6 * ((py[i + 1] - py[i]) / h[i] - (py[i] - py[i - 1]) / h[i - 1])
    m = np.linalg.solve(A, r)
    x = np.arange(W) / W
    k = np.clip(np.searchsorted(px, x) - 1, 0, n - 2)
    a, b = px[k + 1] - x, x - px[k]
    y = (m[k] * a**3 + m[k + 1] * b**3) / (6 * h[k]) \
        + (py[k] / h[k] - m[k] * h[k] / 6) * a + (py[k + 1] / h[k] - m[k + 1] * h[k] / 6) * b
    return y.astype(np.float32)[None, :]


# A large sheet of clear glass hangs from the top, its lower edge folding over
# to the right. A ribbon runs behind it: crisp where it is bare, out of
# focus where the glass covers it. A second, thinner sheet crosses in front.
# Curves are (x, y) points, in fractions of the screen.
GLASS = [(-.1, .44), (.12, .635), (.34, .70), (.58, .585), (.80, .47), (1.1, .50)]
INNER = [(-.1, .44), (.12, .625), (.34, .655), (.58, .495), (.80, .335), (1.1, .27)]
RIBBON = [(-.1, .60), (.12, .80), (.34, .885), (.58, .80), (.80, .685), (1.1, .74)]
RIBBON_TOP = [(-.1, .30), (.12, .47), (.34, .56), (.58, .49), (.80, .39), (1.1, .42)]
FRONT = [(-.1, 1.30), (.25, 1.12), (.50, .955), (.72, .83), (.90, .795), (1.1, .85)]


def over(img, col, k):
    return img * (1 - k[..., None]) + col * k[..., None]


def spot(cx, cy, rx, ry, turn=0.0):
    """A soft pool of light: an ellipse with no visible edge."""
    c, s = np.cos(turn), np.sin(turn)
    dx, dy = (X - cx), (Y - cy) * H / W
    u, v = dx * c + dy * s, -dx * s + dy * c
    return np.exp(-((u / rx) ** 2 + (v / ry) ** 2))


# Winarchy's mark on its 52-unit grid (plugins/winarchy.taskbar/start-*.svg).
MARK = [
    [(24, 0), (24, 14), (14, 14), (14, 24), (0, 24), (0, 0)],
    [(5, 5), (5, 19), (9, 19), (9, 9), (19, 9), (19, 5)],
    [(38, 24), (38, 14), (34, 14), (34, 9), (43, 9), (43, 24), (47, 24), (47, 5), (28, 5), (28, 0), (52, 0), (52, 24)],
    [(0, 52), (0, 28), (14, 28), (14, 38), (24, 38), (24, 52)],
    [(9, 43), (9, 33), (5, 33), (5, 47), (19, 47), (19, 43)],
    [(28, 43), (28, 38), (38, 38), (38, 28), (43, 28), (43, 43)],
    [(32, 52), (32, 47), (47, 47), (47, 28), (52, 28), (52, 52)],
]
HOLES = (1, 4)  # these two are cut out of the block before them


def mark(cx, cy, size, turn, blur):
    """The mark as a 0..1 mask: tilted, bent like the glass, out of focus."""
    n, pad = 20, 16                                # pixels per unit, margin in units
    im = Image.new("L", ((52 + 2 * pad) * n,) * 2)
    d = ImageDraw.Draw(im)
    for i, poly in enumerate(MARK):
        d.polygon([((x + pad) * n, (y + pad) * n) for x, y in poly], fill=0 if i in HOLES else 255)
    m = np.asarray(im.filter(ImageFilter.GaussianBlur(blur * n)), np.float32) / 255
    dx, dy = (X - cx) * W / H, Y - cy
    dy = dy + .22 * dx * dx - .05 * dx             # the sheet's own curve
    c, s = np.cos(turn), np.sin(turn)
    u, v = (dx * c + dy * s) / size, (-dx * s + dy * c) / size
    u = u * (1 + .22 * v)                          # leaning away at the top
    a, b = ((u + .5) * 52 + pad) * n, ((v + .5) * 52 + pad) * n
    size_px = m.shape[0]
    ok = (a > 0) & (b > 0) & (a < size_px - 1) & (b < size_px - 1)
    ai, bi = np.clip(a, 0, size_px - 1).astype(int), np.clip(b, 0, size_px - 1).astype(int)
    return m[bi, ai] * ok


def render(p):
    rng = np.random.default_rng(11)
    px = 1 / H

    def dist(points):
        c = curve(points)
        slope = np.sqrt(1 + (np.gradient(c[0]) * H) ** 2)[None, :]
        return (c - Y) / slope                     # positive above the curve

    glass, inner = dist(GLASS), dist(INNER)
    bg = ramp(p["bg"], np.clip(.85 - .75 * X + .25 * Y, 0, 1))
    bg = over(bg, rgb(p["bg_glow"]), .55 * spot(.04, .98, .42, .30))

    def ribbons(img, soft):
        """The ribbon, with edges `soft` screen heights wide."""
        low, top = dist(RIBBON), dist(RIBBON_TOP)
        t = np.clip(low / np.maximum(low - top, 1e-3), 0, 1)
        col = ramp(p["ribbon"], np.clip(1.02 - X * .95 - .10 * t, 0, 1))
        # it twists away from the light around the left third
        turn = np.exp(-((X - .30 - .16 * t) / .15) ** 2) * smooth(.0, .75, t)
        col = over(col, rgb(p["turn"]), .75 * turn)
        return over(img, col, smooth(-soft, soft, low) * smooth(soft, -soft, top))

    bare = ribbons(bg, 1.6 * px)
    # Through the glass everything softens, the more the further from its edge.
    near, far = ribbons(bg, .014), ribbons(bg, .055)
    seen = over(near, far, smooth(.0, .16, glass))

    col = ramp(p["glass"], np.clip(.62 * (1 - X) + .55 * Y, 0, 1))
    for (cx, cy, rx, ry, turn, k), c in zip(POOLS, p["pools"]):
        col = over(col, rgb(c), k * spot(cx, cy, rx, ry, turn))
    sheet = over(seen, col, np.full_like(X, 1.0) * p["tint"])
    # The mark, sharper toward the sheet's edge and softer up into the light.
    where = (.50, .205, .84, -.30)
    k = np.clip(mark(*where, .40) + (mark(*where, 1.3) - mark(*where, .40)) * smooth(.42, -.05, Y), 0, 1)
    lit = ramp(p["mark"], np.clip(.15 + .9 * (Y * 1.1 + (X - .47) * .8), 0, 1))
    fade = .50 + .50 * smooth(-.10, .55, Y + .35 * (X - .5))
    sheet = over(sheet, lit, k * fade * p["mark_k"])
    img = over(bare, sheet, smooth(-1.2 * px, 1.2 * px, glass))

    # The fold: the sheet turned over, brightest along the crease.
    fold = smooth(-1.2 * px, 1.2 * px, glass) * smooth(1.5 * px, -1.5 * px, inner)
    f = np.clip(glass / np.maximum(glass - inner, 1e-3), 0, 1)
    img = over(img, rgb(p["edge"]), fold * p["fold"] * (.12 + .88 * f ** 1.6) * smooth(.12, .80, X))
    run = .25 + .75 * np.exp(-((X - .42) / .22) ** 2)
    img = over(img, rgb(p["edge"]), .85 * run * np.exp(-(glass / (1.2 * px)) ** 2))
    img = over(img, rgb(p["edge"]), .70 * smooth(.25, .75, X) * np.exp(-(inner / (1.2 * px)) ** 2))

    # The thin sheet in front, clearest at its edge.
    front = -dist(FRONT)
    k = smooth(-1.2 * px, 1.2 * px, front)
    img = over(img, rgb(p["front"]), k * p["front_k"] * (1 - .75 * smooth(0, .30, front)))
    img = over(img, rgb(p["edge"]), .55 * np.exp(-((X - .70) / .24) ** 2) * np.exp(-(front / (1.1 * px)) ** 2))

    img = img + rng.normal(0, .8 / 255, img.shape[:2]).astype(np.float32)[..., None]
    return Image.fromarray(np.clip(img * 255 + .5, 0, 255).astype(np.uint8))


# centre x, y, radius along and across, turn, strength
POOLS = [
    (.99, .00, .36, .17, -.45, .75),
    (.58, .22, .42, .09, -.50, .50),
    (.14, .12, .36, .11, .40, .55),
    (.36, .52, .30, .08, -.15, .40),
    (.34, .00, .30, .07, .25, .45),
]

PALETTES = {
    "winarchy-11-dark": dict(
        bg=("#0B1A35", "#0E2140", "#143763", "#1C4B8A"), bg_glow="#1F5597",
        ribbon=("#45B4FF", "#2F74FA", "#2553E2", "#2148D0", "#2F6BF5"), turn="#141F7E",
        glass=("#4FA0FF", "#3F86FB", "#4C8AF2", "#5F9BFA"), tint=.74,
        pools=("#8FBEFF", "#3F7DE8", "#86AEFB", "#6BA8FF", "#3C78E0"), edge="#D6E6FF", fold=.50,
        mark=("#A9CBFF", "#8DB8FF", "#B7D6FF"), mark_k=.50,
        front="#5B9BFF", front_k=.34),
    "winarchy-11-light": dict(
        bg=("#7FAAFF", "#8DB6FF", "#A2D0FF", "#B0E4FF"), bg_glow="#BDEBFF",
        ribbon=("#1CC6FF", "#0C94FF", "#0878F2", "#0B62E6", "#2A84FA"), turn="#0A3CBE",
        glass=("#A6E2FF", "#9EC8FF", "#AEC6FF", "#C2DEFF"), tint=.62,
        pools=("#E6FFFF", "#9CBEFF", "#CCDDFF", "#C0E6FF", "#A4BEFF"), edge="#F6FDFF", fold=.62,
        mark=("#E9F8FF", "#DCEBFF", "#F2FCFF"), mark_k=.66,
        front="#D2F0FF", front_k=.46),
}

if __name__ == "__main__":
    for slug, pal in PALETTES.items():
        target = OUT / slug / "backgrounds"
        target.mkdir(parents=True, exist_ok=True)
        path = target / f"1-glass-wave-{slug.rsplit('-', 1)[1]}.webp"
        render(pal).save(path, quality=93, method=4)
        print(path)
