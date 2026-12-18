#!/usr/bin/env python3
"""Render the Winarchy 11 "Ribbon Bloom" wallpapers.

An original, procedurally generated abstract: folded translucent ribbons
fanning out of a common root, in the spirit of (but not copied from) the
Windows 11 wallpapers. No third-party artwork is used, so the output can be
redistributed with the project.

  uv run --with numpy --with pillow tools/make-wallpapers.py [out_dir] [width height]
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "themes")
W = int(sys.argv[2]) if len(sys.argv) > 2 else 3840
H = int(sys.argv[3]) if len(sys.argv) > 3 else 2400
S = W / 3840.0  # sizes below are authored at 3840 wide

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)


def lerp(a, b, t):
    return a + (b - a) * t


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def background(top, bottom, glow, glow_pos, glow_r):
    t = (yy / H)[..., None]
    img = lerp(hexrgb(top), hexrgb(bottom), t)
    gx, gy = glow_pos
    d = np.sqrt((xx - gx * W) ** 2 + (yy - gy * H) ** 2) / (glow_r * W)
    g = np.exp(-d * d)[..., None]
    return img * (1 - g * 0.6) + hexrgb(glow) * g * 0.6


def petal_field(cx, cy, angle, length, width, curl, twist):
    """Local ribbon coordinates for one petal.

    Returns (u, t, inside): u in 0..1 along the petal, t in -1..1 across it,
    and a soft coverage mask. The axis bends (curl) and the cross-section
    leans (twist) so each sheet reads as a folded ribbon, not a flat leaf.
    """
    ca, sa = math.cos(angle), math.sin(angle)
    dx, dy = xx - cx, yy - cy
    along = dx * ca + dy * sa
    across = -dx * sa + dy * ca
    u = along / length
    # Bend the axis: a quadratic sweep, strongest at the tip.
    across = across - curl * length * np.clip(u, 0, 1.2) ** 2
    # Half width: closed at the root, full in the upper middle, round tip.
    profile = np.maximum(np.sin(np.clip(u, 0, 1) * math.pi), 0) ** 0.62 * (0.35 + 0.65 * np.clip(u, 0, 1) ** 0.5)
    half = width * profile + 1e-3
    t = across / half + twist * (u - 0.5)
    edge_aa = 1.6 * S / np.maximum(half, 1.0)
    inside = smooth(1.0 + edge_aa, 1.0 - edge_aa, np.abs(t)) * smooth(-0.01, 0.015, u) * smooth(1.0, 0.985, u)
    return np.clip(u, 0, 1), np.clip(t, -1, 1), inside


def blur(mask, radius):
    im = Image.fromarray(np.clip(mask * 255, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(radius)), dtype=np.float32) / 255.0


def render(palette, name):
    img = background(*palette["bg"])
    cx, cy = palette["root"]
    cx *= W
    cy *= H
    deep, mid, light, rim = (hexrgb(c) for c in palette["ribbon"])
    shadow_strength = palette["shadow"]

    rng = np.random.default_rng(11)
    # Petals as (angle deg, length, width, curl, twist); back to front.
    petals = [
        (-150, 1450, 420, 0.10, 0.5),
        (-118, 1650, 470, 0.14, 0.6),
        (-88, 1700, 500, -0.12, -0.5),
        (-60, 1600, 470, -0.16, -0.6),
        (-30, 1400, 420, -0.12, -0.4),
        (-170, 1150, 380, 0.16, 0.6),
        (-10, 1200, 380, -0.18, -0.6),
        (-132, 1250, 380, 0.20, 0.7),
        (-102, 1350, 400, -0.04, 0.4),
        (-75, 1350, 400, 0.06, -0.4),
        (-46, 1200, 360, -0.20, -0.6),
        (-112, 980, 320, 0.16, 0.8),
        (-68, 980, 320, -0.16, -0.8),
        (-90, 820, 290, 0.0, 0.3),
    ]
    layers = 7
    spin = -7.0
    for pi, (ang, length, width, curl, twist) in enumerate(petals):
        depth = pi / (len(petals) - 1)  # 0 back .. 1 front
        for k in range(layers):
            scale = 1.0 - 0.062 * k
            jitter = rng.normal(0, 1.2)
            a = math.radians(ang + spin + jitter + k * (2.2 if curl >= 0 else -2.2))
            u, t, inside = petal_field(cx, cy, a, 1.12 * length * S * scale, 1.05 * width * S * scale,
                                       curl * (1 + 0.15 * k), twist)
            if inside.max() <= 0.001:
                continue
            # Soft contact shadow cast on what lies beneath.
            sh = blur(inside, 26 * S) * shadow_strength * (0.55 + 0.45 * (1 - k / layers))
            oy, ox = int(12 * S), int(6 * S)
            shifted = np.zeros_like(sh)
            shifted[oy:, ox:] = sh[:H - oy, :W - ox]
            sh = shifted
            img = img * (1 - sh[..., None])
            # Ribbon shading: lit on one side of the fold, a bright rim at the
            # leading edge, deeper toward the root.
            fold = 0.5 + 0.5 * t
            base = lerp(deep, mid, (fold ** 1.4)[..., None])
            base = lerp(base, light, (np.clip(u, 0, 1) ** 1.8 * fold)[..., None] * (0.35 + 0.5 * depth))
            rim_w = smooth(0.80, 0.985, t) + 0.5 * smooth(-0.86, -0.99, t)
            col = lerp(base, rim, (rim_w * (0.55 + 0.35 * u))[..., None])
            col = col * (0.82 + 0.18 * depth + 0.06 * k)
            alpha = inside * palette["alpha"] * (0.86 + 0.14 * depth)
            img = img * (1 - alpha[..., None]) + col * alpha[..., None]

    # Gentle vignette and film grain to avoid banding.
    d = np.sqrt(((xx / W - 0.5) * 1.2) ** 2 + ((yy / H - 0.55)) ** 2)
    img = img * (1 - palette["vignette"] * smooth(0.35, 0.95, d))[..., None]
    img = img + rng.normal(0, 1.2 / 255.0, img.shape).astype(np.float32)
    out = Image.fromarray(np.clip(img * 255 + 0.5, 0, 255).astype(np.uint8))
    return out


PALETTES = {
    "winarchy-11-light": {
        "bg": ("#C9DDF0", "#8FB3D9", "#F2F8FF", (0.30, 0.18), 0.55),
        "root": (0.52, 1.02),
        "ribbon": ("#0B3FB0", "#1F6FE8", "#6FC3FF", "#D8F1FF"),
        "alpha": 0.92,
        "shadow": 0.30,
        "vignette": 0.10,
    },
    "winarchy-11-dark": {
        "bg": ("#0B1428", "#050A16", "#173062", (0.70, 0.22), 0.55),
        "root": (0.52, 1.02),
        "ribbon": ("#061A5C", "#0F47C8", "#2E8BFF", "#7AD3FF"),
        "alpha": 0.94,
        "shadow": 0.55,
        "vignette": 0.30,
    },
}

if __name__ == "__main__":
    only = set(sys.argv[4:])
    for slug, pal in PALETTES.items():
        if only and slug not in only:
            continue
        target = OUT / slug / "backgrounds"
        target.mkdir(parents=True, exist_ok=True)
        image = render(pal, slug)
        # A name of its own per theme: the shell keeps the picture it shows
        # when the next theme's has the same name.
        path = target / f"1-ribbon-bloom-{slug.rsplit('-', 1)[1]}.webp"
        image.save(path, quality=93, method=6)
        print(path)
