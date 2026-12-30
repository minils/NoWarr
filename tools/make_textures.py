#!/usr/bin/env python3
"""Generates the seamless surface textures in assets/tex/detail_*.png (needs numpy and pillow).
Red and green hold the surface normal, blue holds the brightness (0.5 = unchanged)."""
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(7)
fy = np.fft.fftfreq(N)[:, None] * N
fx = np.fft.fftfreq(N)[None, :] * N


def noise(lo, hi, slope=1.0, stretch=(1.0, 1.0)):
    """Band-limited noise that tiles, scaled to 0..1"""
    f = np.hypot(fx * stretch[0], fy * stretch[1])
    amp = np.where((f >= lo) & (f <= hi), 1.0 / np.maximum(f, 1) ** slope, 0)
    a = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * amp).real
    lo_v, hi_v = np.percentile(a, [1, 99])
    return np.clip((a - lo_v) / (hi_v - lo_v), 0, 1)


def cells(count, warp=0.0):
    """Tiling Voronoi pattern: distance to the nearest point, distance to the border, cell id"""
    pts = rng.random((count, 2)) * N
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    if warp:
        x = x + (noise(3, 24) - 0.5) * warp
        y = y + (noise(3, 24) - 0.5) * warp
    d1 = np.full((N, N), 1e9, np.float32); d2 = d1.copy(); idx = np.zeros((N, N), int)
    for i, (px, py) in enumerate(pts):
        dx = np.abs(x - px) % N; dx = np.minimum(dx, N - dx)
        dy = np.abs(y - py) % N; dy = np.minimum(dy, N - dy)
        d = np.hypot(dx, dy)
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d)); idx = np.where(near, i, idx); d1 = np.where(near, d, d1)
    return d1, d2 - d1, idx


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def save(name, height, value, bump):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * bump
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * bump
    l = np.sqrt(gx * gx + gy * gy + 1)
    value = value - value.mean() + 0.5
    rgb = np.stack([-gx / l * 0.5 + 0.5, -gy / l * 0.5 + 0.5, np.clip(value, 0.05, 0.98)], -1)
    Image.fromarray((rgb * 255).astype(np.uint8)).save(f"assets/tex/detail_{name}.png", optimize=True)


def stone():
    big, fine = noise(2, 20, 1.3), noise(20, 300, 0.9)
    _, edge, idx = cells(26, 90)
    crack = 1 - smooth(1.0, 7.0, edge)
    crack *= smooth(0.45, 0.65, noise(2, 8))            # cracks fade in and out
    pits = smooth(0.72, 0.9, noise(30, 90, 0.5))
    facet = rng.random(26)[idx]
    h = big * 0.9 + fine * 0.35 - crack * 0.55 - pits * 0.3
    save("stone", h, 0.5 + (big - 0.5) * 0.34 + (fine - 0.5) * 0.3 + (facet - 0.5) * 0.1 - crack * 0.32 - pits * 0.14, 9)


def earth():
    big, fine = noise(2, 16, 1.2), noise(40, 400, 0.6)
    h = big * 0.5 + fine * 0.22
    v = 0.42 + (big - 0.5) * 0.36 + (fine - 0.5) * 0.26
    for count, size, keep in ((900, 15, 0.5), (240, 30, 0.42)):     # small gravel, then larger cobbles
        d, edge, idx = cells(count, 10)
        r = rng.random(count); on = r[idx] < keep
        dome = np.sqrt(np.clip(1 - (d / (size * (0.65 + r[idx]))) ** 2, 0, 1)) * smooth(0, 5, edge) * on
        shade = 0.46 + rng.random(count)[idx] * 0.3
        body = smooth(0.0, 0.25, dome)
        h = h * (1 - body) + (0.55 + dome * 0.7 + fine * 0.1) * body
        v = v * (1 - body) + (shade * (0.72 + dome * 0.4) + (fine - 0.5) * 0.12) * body
        v -= smooth(0.0, 0.02, dome) * (1 - body) * 0.12
    save("earth", h, v, 6)


def leaf():
    """Overlapping blades and leaves, for grass and tree crowns"""
    h = noise(3, 20) * 0.2; v = 0.24 + noise(2, 12) * 0.12
    for i in range(7000):
        t = i / 7000
        cx, cy = rng.random(2) * N
        ang = rng.normal(0, 0.55); ln = rng.uniform(26, 56); wd = rng.uniform(4.0, 8.0)
        r = int(ln) + 2
        ys, xs = np.mgrid[-r:r + 1, -r:r + 1]
        u = (xs * np.sin(ang) - ys * np.cos(ang)) / ln; w = (xs * np.cos(ang) + ys * np.sin(ang)) / wd
        prof = 1 - np.abs(w) / np.maximum(np.sqrt(np.clip(1 - u * u, 0, 1)) * (1 - 0.35 * u), 1e-3)
        m = (prof > 0) & (np.abs(u) < 1)
        iy = (ys[m] + int(cy)) % N; ix = (xs[m] + int(cx)) % N
        h[iy, ix] = 0.2 + t * 0.6 + np.minimum(prof[m], 0.6) * 0.3
        v[iy, ix] = 0.2 + t * 0.32 + (u[m] + 1) * 0.1 + rng.uniform(-0.05, 0.05) + np.minimum(prof[m], 0.5) * 0.1
    save("leaf", h, v, 5)


def cloud():
    """Soft wisps for mist, clouds and water: three noise layers"""
    a, b, c = noise(2, 24, 1.6), noise(3, 60, 1.4), noise(8, 120, 1.1)
    Image.fromarray((np.stack([a, b, c], -1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save("assets/tex/noise.png", optimize=True)


if __name__ == "__main__":
    stone(); earth(); leaf(); cloud()
