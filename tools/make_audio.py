#!/usr/bin/env python3
"""Generates the self-composed music and some effects (needs numpy and ffmpeg)."""
import subprocess, sys, os
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sfx")
rng = np.random.default_rng(7)

def save(name, x):
    x = np.asarray(x, float); x = x / max(1e-6, np.abs(x).max()) * 0.85
    ch = 1 if x.ndim == 1 else 2
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
        os.path.join(OUT, name + ".ogg")], input=(x * 32767).astype("<i2").tobytes()); p.check_returncode()

def t(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.uniform(-1, 1, int(d * SR))
def lp(x, k):
    n = max(1, int(k)); return np.convolve(x, np.ones(n) / n, "same")
def hz(m): return 440 * 2 ** ((m - 69) / 12)

def pluck(m, d):
    x = t(d); f = hz(m)
    return sum(np.sin(2 * np.pi * f * k * x) / k ** 1.4 * np.exp(-x * (2.2 + k * 1.6)) for k in range(1, 8)) * np.minimum(1, x * 300)
def pad(m, d):
    x = t(d); f = hz(m)
    y = sum(np.sin(2 * np.pi * f * k * (1 + c) * x + c * 900) / k ** 1.7 for k in (1, 2, 3, 4) for c in (-.003, 0, .003))
    return y * np.minimum(1, x / .5) * np.minimum(1, (d - x) / .5) * .3
def flute(m, d):
    x = t(d); f = hz(m); v = 1 + .004 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(1, x * 2)
    y = np.sin(2 * np.pi * f * np.cumsum(v) / SR) + .25 * np.sin(4 * np.pi * f * np.cumsum(v) / SR)
    return y * np.minimum(1, x * 14) * np.minimum(1, (d - x) * 9) * .5
def drum(f0, d, n=0.15):
    x = t(d); return np.sin(2 * np.pi * (f0 * x + 25 * (1 - np.exp(-x * 30)) / 30 * 3)) * np.exp(-x * 9) + n * lp(noise(d), 6) * np.exp(-x * 30)
def shaker(d=.09):
    x = t(d); return (noise(d) - lp(noise(d), 4)) * np.exp(-x * 55)

def song(name, bpm, chords, arp, melody, drums):
    b = 60 / bpm; bars = len(chords); L = int(bars * 4 * b * SR)
    mix = np.zeros((L, 2))
    def put(sig, beat, vol, pan=0.0):
        i = int(beat * b * SR); idx = (i + np.arange(len(sig))) % L   # seamless loop
        np.add.at(mix[:, 0], idx, sig * vol * (1 - max(0, pan))); np.add.at(mix[:, 1], idx, sig * vol * (1 + min(0, pan)))
    for i, ch in enumerate(chords):
        for m in ch: put(pad(m, 4 * b + .4), i * 4, .22)
        put(pluck(ch[0] - 12, 2.2), i * 4, .8); put(pluck(ch[0] - 12, 1.2), i * 4 + 2.5, .5)
        for k, a in enumerate(arp):
            if a is not None: put(pluck(ch[a % len(ch)] + 12 * (a // len(ch)), 1.0), i * 4 + k * 4 / len(arp), .34, .35 if k % 2 else -.35)
        for beat, kind, v in drums:
            put({"k": lambda: drum(52, .5), "t": lambda: drum(95, .35, .3), "s": shaker}[kind](), i * 4 + beat, v, .2 if kind == "s" else 0)
    for beat, m, d in melody: put(flute(m, d * b), beat, .5, .1)
    e = np.zeros_like(mix)
    for dl, g in ((.29, .28), (.47, .18)): e += np.roll(mix[:, ::-1], int(dl * SR), 0) * g
    save(name, mix + e)

# A minor, calm: map
A = [57, 60, 64]; F = [53, 57, 60]; C = [55, 60, 64]; G = [55, 59, 62]; D = [57, 62, 65]; E = [56, 59, 64]
song("music_map", 84, [A, F, C, G, A, D, E, E], [0, 1, 2, 4, 2, 1, 3, 2],
     [(0, 76, 2), (2, 74, 1), (3, 72, 1), (4, 69, 3), (8, 72, 1.5), (9.5, 74, .5), (10, 76, 2), (12, 74, 3.5),
      (16, 76, 1.5), (17.5, 77, .5), (18, 79, 1), (19, 76, 1), (20, 77, 2), (22, 74, 2), (24, 71, 2), (26, 74, 1), (27, 72, 1), (28, 71, 3.5)],
     [(0, "k", .5), (2.5, "k", .3), (1, "s", .15), (3, "s", .15)])
# D minor, driving: battle
d = [50, 57, 62]; b_ = [46, 53, 58]; c = [48, 55, 60]; g = [43, 55, 58]; a = [45, 52, 61]
song("music_battle", 132, [d, d, b_, c, d, d, g, a, b_, c, d, d, g, g, a, a], [3, 4, 5, 4, 3, 5, 4, 5],
     [(0, 74, 1.5), (1.5, 77, .5), (2, 81, 2), (4, 79, 1), (5, 77, 1), (6, 74, 2), (8, 77, 1.5), (9.5, 74, .5), (10, 70, 2), (12, 72, 1), (13, 76, 1), (14, 79, 2),
      (16, 81, 1.5), (17.5, 82, .5), (18, 81, 1), (19, 77, 1), (20, 74, 3), (24, 74, 1), (25, 70, 1), (26, 67, 2), (28, 69, 1), (29, 73, 1), (30, 76, 2),
      (32, 77, 2), (34, 74, 2), (36, 76, 2), (38, 79, 2), (40, 81, 3), (43, 79, 1), (44, 77, 2), (46, 74, 2), (48, 70, 2), (50, 74, 2), (52, 79, 2), (54, 77, 2), (56, 76, 4), (60, 73, 3.5)],
     [(0, "k", .95), (.75, "k", .5), (1, "t", .6), (2, "k", .85), (2.5, "k", .5), (3, "t", .65), (3.5, "t", .35)] + [(k / 2, "s", .22) for k in range(8)])

x = t(.16); save("shot", np.sin(2 * np.pi * (300 * x - 500 * x * x)) * np.exp(-x * 38) + .6 * lp(noise(.16), 3) * np.exp(-x * 60))
x = t(.22); save("bone", sum(np.sin(2 * np.pi * f * x) * np.exp(-x * dd) for f, dd in ((820, 60), (1310, 75), (2050, 95))) + np.roll(np.sin(2 * np.pi * 990 * x) * np.exp(-x * 70), int(.05 * SR)) * .6)
save("rune", pluck(84, .5) + np.roll(pluck(91, .5), 1800) * .7 + .15 * noise(.5) * np.exp(-t(.5) * 40))
r = np.zeros(int(.6 * SR))
for k, m in enumerate((69, 73, 76)): s = pluck(m, .45); i = int(k * .055 * SR); r[i:i + len(s)] += s
save("recruit", r)
x = t(.3); save("burst", np.sin(2 * np.pi * (220 * x + 500 * x * x)) * np.exp(-x * 14) + .4 * lp(noise(.3), 9) * np.exp(-x * 16))
x = t(1.1); save("blast", np.sin(2 * np.pi * (70 * x - 18 * x * x)) * np.exp(-x * 4.5) + 1.4 * lp(noise(1.1), 30) * np.exp(-x * 5))
x = t(1.8); save("bell", sum(v * np.sin(2 * np.pi * 392 * f * x) * np.exp(-x * d) for f, v, d in ((.5, .6, 1.6), (1, 1, 2.2), (1.19, .7, 2.8), (1.5, .5, 3.4), (2, .6, 4), (2.74, .35, 6), (4.1, .2, 9))))
x = t(1.8); save("horn", sum(np.sin(2 * np.pi * f * k * x) / k for f in (98, 146.8) for k in range(1, 7)) * np.minimum(1, x * 9) * np.minimum(1, (1.8 - x) * 3))
save("click", pluck(81, .12))
x = t(.35); save("warn", (np.sin(2 * np.pi * 311 * x) + np.sin(2 * np.pi * 329 * x)) * np.minimum(1, x * 60) * np.exp(-x * 7))
def jingle(ns, step, inst, tail):
    r = np.zeros(int((len(ns) * step + tail) * SR))
    for k, ch in enumerate(ns):
        for m in ch: s = inst(m, tail); i = int(k * step * SR); r[i:i + len(s)] += s[:len(r) - i]
    return r
save("win", jingle([(62, 69), (66, 74), (69, 78), (74, 81, 86)], .16, pluck, 1.8))
save("lose", jingle([(62, 65), (60, 63), (58, 62), (50, 57)], .3, pluck, 1.8))
