#!/usr/bin/env python3
"""Render the Winarchy 11 "Glass Wave" wallpapers.

An original, procedurally generated abstract: sheets of tinted glass that
sweep across the screen and overlap. No third-party artwork is used and no
logo is shown, so the output can be redistributed with the project.

  uv run --with numpy --with pillow tools/make-waves.py [out_dir] [width height]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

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


def blur(mask, radius):
    """Gaussian blur of a 0..1 mask, done small: it is only ever soft."""
    im = Image.fromarray((mask * 255).astype(np.uint8)).resize((W // 4, H // 4))
    im = im.filter(ImageFilter.GaussianBlur(radius * W / 4)).resize((W, H), Image.BICUBIC)
    return np.asarray(im, np.float32) / 255


# Each sheet: upper edge, lower edge, how opaque it is.
SHEETS = [
    ([(-.1, .36), (.2, .30), (.5, .52), (.8, .40), (1.1, .02)],
     [(-.1, .62), (.2, .66), (.5, .90), (.8, .74), (1.1, .30)], .80),
    ([(-.1, .60), (.22, .44), (.48, .50), (.76, .62), (1.1, .34)],
     [(-.1, .98), (.22, .80), (.48, .76), (.76, .88), (1.1, .66)], .74),
    ([(-.1, .84), (.25, .74), (.52, .60), (.78, .66), (1.1, .56)],
     [(-.1, 1.12), (.25, .98), (.52, .84), (.78, .84), (1.1, .84)], .82),
]


def render(p):
    rng = np.random.default_rng(11)
    img = ramp(p["bg"], np.clip(.55 * X + .45 * Y, 0, 1))
    glow = np.exp(-(((X - .72) / .42) ** 2 + ((Y - .16) / .38) ** 2))[..., None]
    img = img * (1 - glow * .55) + rgb(p["glow"]) * glow * .55
    px = 1 / H
    for (up, lo, alpha), cols in zip(SHEETS, p["sheets"]):
        a, b = curve(up), curve(lo)
        t = (Y - a) / (b - a)                                  # 0 top edge, 1 bottom edge
        slope = np.sqrt(1 + (np.gradient(a[0]) * H) ** 2)[None, :]
        inside = smooth(-px, px, (Y - a) / slope) * smooth(-px, px, (b - Y) / slope)
        drop = int(H * .022)
        shadow = np.pad(blur(inside, .018), ((drop, 0), (0, 0)))[:H] * (1 - inside) * p["shadow"]
        img = img * (1 - shadow[..., None])
        # the sheet's colour runs along it, and it curls toward the light at the top
        along = np.clip(X * .8 + .2 * t + .10 * np.sin(X * 7 + t * 2.2), 0, 1)
        col = ramp(cols, along)
        light = rgb(p["rim"])
        sheen = (smooth(.55, 0, t) ** 2 * .42 + .16 * np.exp(-((t - .66 - .12 * np.sin(X * 5)) / .10) ** 2))
        col = col * (1 - sheen[..., None]) + light * sheen[..., None]
        col = col * (1 - (.32 * smooth(.62, 1, t) * p["fold"])[..., None])
        # edges of thick glass: a bright line above, a thin one below
        d1, d2 = (Y - a) / slope, (b - Y) / slope
        rim = np.exp(-(d1 / .0022) ** 2) * (.45 + .5 * np.sin(X * 4 + .6) ** 2) + .45 * np.exp(-(d1 / .012) ** 2)
        rim = np.clip(rim + .5 * np.exp(-(d2 / .0016) ** 2), 0, .95)
        col = col * (1 - rim[..., None]) + light * rim[..., None]
        k = (inside * np.clip(alpha + .2 * t, 0, .97))[..., None]
        img = img * (1 - k) + col * k
    img = img + rng.normal(0, 1.1 / 255, img.shape[:2]).astype(np.float32)[..., None]
    return Image.fromarray(np.clip(img * 255 + .5, 0, 255).astype(np.uint8))


PALETTES = {
    "winarchy-11-dark": dict(
        bg=("#0B1830", "#0D2144", "#123A70"), glow="#1D5BA8", rim="#BFE4FF", shadow=.55, fold=1.0,
        sheets=(("#3FA2FF", "#2F6BFF", "#1D49D8", "#4C8DF5"),
                ("#1B55E8", "#3E8BFF", "#6FB4FF", "#2E63EE"),
                ("#25C0FF", "#1F7CFF", "#1A3FD6", "#2454E8"))),
    "winarchy-11-light": dict(
        bg=("#B9D3FF", "#A9CBFF", "#C4EAFF"), glow="#E4F6FF", rim="#FFFFFF", shadow=.20, fold=.55,
        sheets=(("#A6E4FF", "#8FB6FF", "#A9BCFF", "#C3E6FF"),
                ("#7FB4FF", "#A9CCFF", "#C9E4FF", "#8AB4FF"),
                ("#22C7FF", "#1E9BFF", "#1F6BF2", "#5FA6FF"))),
}

if __name__ == "__main__":
    for slug, pal in PALETTES.items():
        target = OUT / slug / "backgrounds"
        target.mkdir(parents=True, exist_ok=True)
        path = target / f"1-glass-wave-{slug.rsplit('-', 1)[1]}.webp"
        render(pal).save(path, quality=93, method=4)
        print(path)
