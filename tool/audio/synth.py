#!/usr/bin/env python3
"""Builds every sound of Evolution Inc from scratch (docs/design/09-sound.md).

    python3 tool/audio/synth.py            # writes assets/audio/
    python3 tool/audio/check.py            # measures what it wrote

Needs numpy and ffmpeg. No samples: everything is sine and triangle partials
plus filtered noise from fixed seeds, so the same versions of numpy and ffmpeg
give the same files, byte for byte.

One scale for everything: D E G A C (no semitone, no tritone), so any two
sounds agree when they overlap. Round (sine) voices are the player's, angular
(triangle) voices the rivals', noise is the world's.
"""

import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[2] / 'assets' / 'audio'

EFFECT_LUFS = -20.0  # loudest 400 ms of every effect (BS.1770 momentary)
LOOP_LUFS = -24.0  # whole loop (BS.1770 integrated)
PEAK_DB = -2.0  # before encoding, so the decoded file stays under -1 dBFS

# The five notes, in the octaves a phone speaker can play.
A3, C4, D4, E4, G4, A4 = 220.00, 261.63, 293.66, 329.63, 392.00, 440.00
C5, D5, E5, G5, A5 = 523.25, 587.33, 659.26, 783.99, 880.00
C6, D6, E6, G6, A6 = 1046.50, 1174.66, 1318.51, 1567.98, 1760.00


# --- Building blocks --------------------------------------------------------

def secs(d):
    return np.arange(int(round(d * SR))) / SR


def silence(d):
    return np.zeros(int(round(d * SR)))


def put(buf, x, at, gain=1.0):
    """Adds x into buf at a time in seconds; what doesn't fit is an error."""
    i = int(round(at * SR))
    if i + len(x) > len(buf):
        raise ValueError(f'sound runs {(i + len(x) - len(buf)) / SR:.3f} s past its end')
    buf[i:i + len(x)] += gain * x


def ease(n):
    """A smooth 0 to 1 ramp (raised cosine), flat at both ends."""
    return 0.5 - 0.5 * np.cos(np.pi * np.arange(n) / max(1, n))


def edges(x, fade_in, fade_out):
    x = x.copy()
    a, b = int(fade_in * SR), int(fade_out * SR)
    x[:a] *= ease(a)
    x[len(x) - b:] *= ease(b)[::-1]
    return x


# The player's voice: nearly pure, with a short touch of glass at the start.
ROUND = [(1, 1.0, 1.0), (2, 0.30, 0.7), (3, 0.10, 0.5), (2.76, 0.07, 0.16), (5.4, 0.03, 0.08)]
# Softer, for low or sad notes that a phone speaker must still carry.
WARM = [(1, 1.0, 1.0), (2, 0.42, 0.85), (3, 0.16, 0.7), (4, 0.05, 0.5)]
# Glass: thin and high, for bonuses and cold.
GLASS = [(1, 1.0, 1.0), (2.0, 0.12, 0.5), (2.76, 0.10, 0.35)]


def pin(f, d, decay, voice=ROUND, attack=0.004):
    """A struck tone. decay: seconds to fall by 60 dB; each partial its own."""
    t = secs(d)
    x = sum(a * np.exp(-6.91 * t / (decay * k)) * np.sin(2 * np.pi * f * r * t)
            for r, a, k in voice if f * r < 9000)
    return edges(x, attack, min(0.03, d / 4))


def triangle(f, d, decay, attack=0.006, top=5000):
    """The rivals' voice: a triangle wave, band limited."""
    t = secs(d)
    x = sum((-1) ** (n // 2) * np.sin(2 * np.pi * f * n * t) / n ** 1.7
            for n in range(1, 40, 2) if f * n < top)
    return edges(x * np.exp(-6.91 * t / decay), attack, min(0.03, d / 4))


def swell(f, d, peak=0.5, detune=0.0012, voice=WARM):
    """A tone that breathes in and out, two strings slightly apart."""
    t = secs(d)
    x = sum(a * np.sin(2 * np.pi * f * r * (1 + s * detune) * t + 1.3 * r + s)
            for r, a, _ in voice for s in (-1, 1) if f * r < 9000)
    n = len(t)
    up = int(n * peak)
    return 0.5 * x * np.concatenate([ease(up), ease(n - up)[::-1]])


def glide(f0, f1, d, voice=WARM, start=0.25, end=0.7):
    """A tone that holds f0, slides, and lands on f1."""
    t = secs(d)
    s = np.clip((t / d - start) / (end - start), 0, 1)
    s = s * s * (3 - 2 * s)
    phase = 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** s) / SR
    return sum(a * np.sin(r * phase) for r, a, _ in voice)


def noise(d, low, high, seed):
    """Noise between two frequencies, with soft shoulders."""
    n = int(round(d * SR))
    spec = np.fft.rfft(np.random.RandomState(seed).standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= 1 / np.sqrt(1 + (low / np.maximum(f, 1)) ** 8) / np.sqrt(1 + (f / high) ** 8)
    x = np.fft.irfft(spec, n)
    return x / np.sqrt(np.mean(x ** 2))


def band(x, low=150.0, high=5500.0):
    """Drops what a phone can't play and what would sound harsh; no DC."""
    n = len(x)
    pad = np.concatenate([x, np.zeros(SR // 4)])
    f = np.fft.rfftfreq(len(pad), 1 / SR)
    spec = np.fft.rfft(pad) / np.sqrt(1 + (low / np.maximum(f, 1e-6)) ** 6) / np.sqrt(1 + (f / high) ** 6)
    return np.fft.irfft(spec, len(pad))[:n]


def space(x, wet=0.18, time=0.7, seed=7):
    """One small dark room for every sound, so they live in the same place."""
    t = secs(time)
    ir = noise(time, 300, 2600, seed) * np.exp(-6.91 * t / time) * np.minimum(1, t / 0.012)
    ir /= np.sqrt(np.sum(ir ** 2))
    size = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:len(x)]
    return x + wet * y


# --- What the player's hand does --------------------------------------------

def ui_tap():
    """A pencil touching paper."""
    t = secs(0.06)
    x = noise(0.06, 1100, 3200, 1) * np.exp(-t / 0.007) * 0.35
    return x + pin(D6, 0.06, 0.07, GLASS, 0.002) * 0.6


def ui_select():
    x = silence(0.26)
    put(x, pin(D5, 0.25, 0.30), 0)
    put(x, ui_tap(), 0, 0.25)
    return x


def ui_open():
    x = silence(0.32)
    put(x, pin(A4, 0.20, 0.22), 0, 0.7)
    put(x, pin(D5, 0.25, 0.28), 0.06)
    return x


def ui_close():
    x = silence(0.30)
    put(x, pin(D5, 0.18, 0.18), 0, 0.7)
    put(x, pin(A4, 0.23, 0.24, WARM), 0.06)
    return x


def ui_refused():
    """Two dull knocks: no."""
    x = silence(0.26)
    for at, g in ((0, 1.0), (0.095, 0.8)):
        put(x, pin(A3, 0.16, 0.24, [(1, 1, 1), (2, .7, .8), (3, .35, .6), (4.2, .15, .3)]), at, g)
    return x


# --- Genes ------------------------------------------------------------------

def gene_develop():
    """Something is set in place and begins."""
    x = silence(0.80)
    put(x, pin(D4, 0.60, 0.55, WARM), 0)
    put(x, pin(A4, 0.60, 0.60), 0.09, 0.9)
    put(x, swell(D5, 0.62, 0.35), 0.13, 0.30)
    return space(x)


def gene_ready():
    """The same gesture, finished: it opens upwards."""
    x = silence(1.15)
    put(x, pin(A4, 0.70, 0.60), 0, 0.8)
    put(x, pin(D5, 0.80, 0.75), 0.11, 0.9)
    put(x, pin(G5, 0.90, 0.95), 0.22, 0.8)
    return space(x, 0.22)


def gene_drop():
    x = silence(0.75)
    put(x, pin(A4, 0.40, 0.35), 0, 0.8)
    put(x, pin(E4, 0.45, 0.40, WARM), 0.11, 0.9)
    put(x, pin(D4, 0.50, 0.50, WARM), 0.22, 0.9)
    return space(band(x, high=2600))


# --- Bonuses ----------------------------------------------------------------

def bonus_appear():
    """A glint. Soft attack: nothing to turn your head for."""
    x = silence(0.65)
    put(x, swell(D6, 0.50, 0.18, voice=GLASS), 0)
    put(x, swell(A5, 0.45, 0.25, voice=GLASS), 0.05, 0.5)
    return space(x, 0.25)


def bonus_collect(low, high):
    x = silence(0.55)
    put(x, pin(low, 0.28, 0.22, GLASS), 0, 0.8)
    put(x, pin(high, 0.42, 0.40, GLASS), 0.065)
    put(x, pin(low / 2, 0.35, 0.28), 0, 0.55)
    return space(x, 0.16, 0.5)


# --- The world --------------------------------------------------------------

def region_settled():
    """A circle that grows until it fills its place."""
    x = silence(1.5)
    put(x, swell(D4, 1.15, 0.40), 0, 0.9)
    put(x, swell(A4, 1.10, 0.45), 0.12, 0.7)
    put(x, pin(D5, 0.95, 0.90), 0.38, 0.65)
    put(x, pin(E5, 0.85, 0.80), 0.52, 0.45)
    return space(x, 0.25, 0.9)


def region_lost():
    """The same place, emptying."""
    x = silence(1.6)
    put(x, pin(G4, 0.80, 0.80, WARM), 0, 0.9)
    put(x, pin(E4, 0.90, 0.90, WARM), 0.26, 0.9)
    put(x, pin(C4, 1.00, 1.20, WARM), 0.54)
    return space(band(x, high=1800), 0.30, 1.0)


def warning():
    """A question asked twice."""
    x = silence(1.7)
    for at, g in ((0, 0.8), (0.52, 1.0)):
        put(x, pin(A4, 0.75, 0.70, WARM), at, g)
        put(x, pin(C5, 0.90, 0.95, WARM), at + 0.15, g)
        put(x, pin(C5 * 1.004, 0.90, 0.95, WARM), at + 0.15, g * 0.5)
    return space(x, 0.22, 0.8)


def event_cold():
    """Frost spreading: thin glass over a held breath."""
    x = silence(2.6)
    t = secs(2.3)
    put(x, noise(2.3, 2200, 4200, 21) * np.exp(-((t - 0.8) / 0.55) ** 2), 0, 0.09)
    for i, f in enumerate((A6, E6, G6, D6, E6, A5, C6, G5)):
        put(x, pin(f, 0.9, 0.75, GLASS), 0.04 + 0.13 * i + 0.012 * i * i, 0.60)
    put(x, swell(A4, 2.3, 0.35), 0.1, 0.22)
    put(x, swell(E5, 2.2, 0.35), 0.1, 0.25)
    return edges(space(x, 0.30, 1.1), 0.02, 0.15)


def event_heat():
    """Hot air over ground: a warm chord that shimmers."""
    x = silence(2.6)
    t = secs(2.4)
    shimmer = 1 + 0.30 * np.sin(2 * np.pi * (4.0 + 0.9 * t) * t)
    for f, g in ((D4, 1.0), (A4, 0.8), (C5, 0.45)):
        put(x, swell(f, 2.4, 0.45, 0.004) * shimmer, 0, g)
    put(x, noise(2.4, 350, 1100, 22) * np.exp(-((t - 1.1) / 0.6) ** 2) * shimmer, 0, 0.16)
    return edges(space(x, 0.2, 0.9), 0.02, 0.15)


def event_impact():
    """A blow, then what it threw up comes down."""
    x = silence(1.9)
    t = secs(0.9)
    # Falls to D4 and holds: low enough to weigh, high enough for a phone.
    phase = 2 * np.pi * np.cumsum(D4 + 330 * np.exp(-t / 0.035)) / SR
    body = np.sin(phase) + 0.55 * np.sin(phase / 2 * 3) + 0.4 * np.sin(2 * phase)
    put(x, edges(body * np.exp(-6.91 * t / 0.75), 0.003, 0.05), 0)
    put(x, edges(noise(0.7, 200, 1300, 23) * np.exp(-secs(0.7) / 0.09), 0.003, 0.05), 0, 0.45)
    r = np.random.RandomState(24)
    for i in range(16):
        at = 0.16 + 1.15 * r.random_sample() ** 1.4
        f = (D4, A4, D5, E5, A5)[r.randint(5)]
        put(x, pin(f, 0.18, 0.09, WARM), at, 0.22 * (1.45 - at))
    return space(x, 0.35, 0.9)


def event_shift():
    """Ground or water moving: one line that slides to a new place."""
    x = silence(1.9)
    d = 1.6
    t = secs(d)
    env = np.minimum(1, t / 0.25) * np.minimum(1, (d - t) / 0.6)
    env = env * env * (3 - 2 * env)
    put(x, (glide(D4, A4, d) + 0.5 * glide(G4, D5, d)) * env, 0)
    put(x, noise(d, 300, 900, 25) * env * np.sin(np.pi * t / d) ** 2, 0, 0.28)
    return edges(space(x, 0.25, 0.8), 0.01, 0.1)


def rival_arrives():
    """Three corners, like the shape on the map."""
    x = silence(1.7)
    for at, f, g in ((0, E4, 0.8), (0.17, G4, 0.8), (0.34, D4, 1.0)):
        put(x, triangle(f, 1.1, 1.0), at, g)
    put(x, triangle(A3, 1.1, 1.1), 0.34, 0.6)
    return space(band(x, 170, 3200), 0.24, 0.8)


def offer():
    """A spiral that doesn't close: it ends where it could go on."""
    x = silence(1.6)
    at = 0.0
    for i, f in enumerate((D5, A5, E5, G5, C5, E5)):
        put(x, pin(f, 0.7, 0.55, GLASS), at, 0.75)
        put(x, pin(f * 1.005, 0.7, 0.45, GLASS), at + 0.012, 0.35)
        at += 0.075 + 0.022 * i
    put(x, swell(E4, 1.3, 0.45), 0.1, 0.35)
    return space(x, 0.28, 0.9)


# --- The era's big moments --------------------------------------------------

def stage_reached():
    x = silence(3.0)
    for i, f in enumerate((D4, G4, A4, D5)):
        put(x, pin(f, 1.8, 1.7, WARM), 0.17 * i, 0.75)
    put(x, pin(E5, 1.9, 1.9), 0.80, 0.55)
    for f, g in ((D4, 0.45), (A4, 0.40), (D5, 0.30)):
        put(x, swell(f, 2.4, 0.40), 0.40, g)
    return edges(space(x, 0.30, 1.2), 0.001, 0.25)


def civilization():
    """Every voice of the player at once, arriving one by one."""
    x = silence(6.2)
    line = ((0, D4), (0.30, A4), (0.60, D5), (0.90, E5), (1.20, G5), (1.62, A5), (2.20, D6))
    for at, f in line:
        put(x, pin(f, 2.6, 2.6, WARM if f < 500 else ROUND), at, 0.62)
    for at, f in ((2.75, A5), (3.05, G5), (3.35, D5)):
        put(x, pin(f, 2.2, 2.0), at, 0.30)
    for f, g in ((D4, 0.65), (A4, 0.60), (D5, 0.50), (E5, 0.25), (G5, 0.18)):
        put(x, swell(f, 5.0, 0.42), 0.60, g)
    return edges(space(x, 0.35, 1.5), 0.001, 0.6)


def extinction():
    """A chord that loses its voices, highest first, until one is left."""
    x = silence(4.4)
    for f, d, g in ((A5, 1.0, 0.25), (E5, 1.5, 0.40), (C5, 2.1, 0.55), (G4, 2.7, 0.65)):
        t = secs(d)
        put(x, swell(f, d, 0.12) * (1 - 0.2 * t / d), 0, g)
    d = 3.9
    t = secs(d)
    fall = glide(E4, D4, d, start=0.35, end=0.55)
    put(x, fall * np.minimum(1, t / 0.12) * np.exp(-t / 1.7), 0, 0.8)
    return edges(space(band(x, high=2400), 0.32, 1.3), 0.02, 0.5)


def era_end():
    """The notebook closes: two chords, and rest."""
    x = silence(3.8)
    for f, g in ((G4, 0.8), (C5, 0.55), (E5, 0.45)):
        put(x, pin(f, 1.6, 1.6, WARM), 0, g)
    for f, g in ((D4, 0.9), (A4, 0.65), (D5, 0.55)):
        put(x, pin(f, 2.7, 2.6, WARM), 0.75, g)
        put(x, swell(f, 2.6, 0.3), 0.75, g * 0.4)
    return edges(space(x, 0.32, 1.3), 0.001, 0.4)


# --- Ambience ---------------------------------------------------------------
# Both loops are phrases with a rest after each one, and the file ends in one
# of those rests. The moment a phone needs to go back to the start falls in
# silence and sounds like any other rest: no player has to be gapless.

def phrases(length, table, voice, detune, pulse=None):
    """table: a list per phrase of (start in the phrase, length, note, gain)."""
    x = silence(length)
    every = length / len(table)
    for i, breaths in enumerate(table):
        for at, d, f, g in breaths:
            tone = swell(f, d, 0.45, detune, voice)
            put(x, tone if pulse is None else tone * pulse(secs(d)), i * every + at, g)
    return x


def rests(length, count):
    """0 between phrases, 1 in the middle of each."""
    return np.sin(np.pi * secs(length) * count / length) ** 2


def ambient_calm():
    x = phrases(72, (
        ((0.2, 16, D4, 0.8), (1.5, 15, A4, 0.55), (7, 13, E5, 0.40), (10, 12.2, D4, 0.6)),
        ((0.2, 15, G4, 0.7), (1.5, 15, D5, 0.45), (8, 13.8, A4, 0.6), (9, 11.5, E5, 0.30)),
        ((0.2, 16, C4, 0.7), (1.5, 14, G4, 0.55), (7, 13, D5, 0.40), (9, 13.2, D4, 0.7)),
    ), WARM, 0.0008)
    # Far points of light, never on a beat.
    for at, f, g in ((9.3, A5, 0.13), (14.8, D6, 0.08), (31.1, G5, 0.13), (38.6, E6, 0.06),
                     (55.2, A5, 0.12), (61.7, C6, 0.08)):
        put(x, pin(f, 3.0, 2.8, GLASS, 0.03), at, g)
    air = noise(72, 350, 1000, 31) * rests(72, 3)
    return edges(space(x, 0.35, 1.6, 8) + 0.03 * air, 0.2, 0.5)


def ambient_tense():
    """The same place holding its breath: seconds rub, a slow pulse, wind."""
    rub = [(1, 1, 1), (2, 0.45, 1), (3, 0.3, 1), (5, 0.08, 1)]
    x = phrases(64, (
        ((0.2, 14.0, D4, 0.8), (1.0, 13.0, E4, 0.5), (3.0, 11.5, A4, 0.28)),
        ((0.2, 14.0, C4, 0.8), (1.0, 13.0, D4, 0.5), (3.0, 11.5, G4, 0.28)),
        ((0.2, 14.0, G4, 0.6), (1.0, 13.0, A4, 0.45), (3.0, 11.5, D5, 0.25)),
        ((0.2, 14.0, D4, 0.8), (1.0, 13.0, C4, 0.5), (3.0, 11.5, A4, 0.28)),
    ), rub, 0.0022, lambda t: 0.66 + 0.34 * np.sin(2 * np.pi * 0.8 * t - np.pi / 2))
    wind = noise(64, 500, 1500, 32) * rests(64, 4) ** 2
    return edges(space(x, 0.3, 1.4, 9) + 0.11 * wind, 0.2, 0.5)


# --- Loudness and files -----------------------------------------------------

def k_weighted(x):
    """ITU-R BS.1770 K-weighting, applied in the frequency domain."""
    pad = np.concatenate([np.zeros(SR // 2), x, np.zeros(SR // 2)])
    z = np.exp(-2j * np.pi * np.fft.rfftfreq(len(pad), 1 / SR) / SR)

    def biquad(b, a):
        return (b[0] + b[1] * z + b[2] * z * z) / (1 + a[0] * z + a[1] * z * z)

    g, q, k = 10 ** (3.999843853973347 / 20), 0.7071752369554196, np.tan(np.pi * 1681.974450955533 / SR)
    vb, n = g ** 0.4996667741545416, 1 + k / q + k * k
    shelf = biquad(((g + vb * k / q + k * k) / n, 2 * (k * k - g) / n, (g - vb * k / q + k * k) / n),
                   (2 * (k * k - 1) / n, (1 - k / q + k * k) / n))
    q, k = 0.5003270373238773, np.tan(np.pi * 38.13547087602444 / SR)
    n = 1 + k / q + k * k
    cut = biquad((1, -2, 1), (2 * (k * k - 1) / n, (1 - k / q + k * k) / n))
    return np.fft.irfft(np.fft.rfft(pad) * shelf * cut, len(pad))


def loudest(x):
    """The loudest 400 ms, in LUFS (short sounds count their silence)."""
    c = np.concatenate([[0.0], np.cumsum(k_weighted(x) ** 2)])
    w = int(0.4 * SR)
    return -0.691 + 10 * np.log10(np.max(c[w:] - c[:-w]) / w)


def average(x):
    """Integrated loudness: the average of what isn't silence."""
    c = np.concatenate([[0.0], np.cumsum(k_weighted(x) ** 2)])
    w = int(0.4 * SR)
    at = np.arange(0, len(c) - w, SR // 10)
    power = (c[at + w] - c[at]) / w
    for gate in (-70.0, None):  # absolute, then 10 LU under the average
        gate = gate if gate is not None else -0.691 + 10 * np.log10(np.mean(power)) - 10
        power = power[power > 10 ** ((gate + 0.691) / 10)]
    return -0.691 + 10 * np.log10(np.mean(power))


def finish(x, target, measure):
    x = band(x)
    x = edges(x, 0.002, 0.012)
    gain = 10 ** ((target - measure(x)) / 20)
    return x * min(gain, 10 ** (PEAK_DB / 20) / np.max(np.abs(x)))


def write_wav(path, x):
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(np.round(x * 32767).astype('<i2').tobytes())


def write(name, x, kbps):
    """Short sounds as WAV (they start at once); the rest as AAC."""
    if kbps is None:
        write_wav(OUT / f'{name}.wav', x)
        return
    pcm = np.round(x * 32767).astype('<i2').tobytes()
    # ffmpeg's default AAC coder spoils the first 100 ms of a struck tone
    # (error 13 dB under the sound); «fast» keeps it 45 dB under or better.
    subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'aac',
         '-aac_coder', 'fast', '-b:a', f'{kbps}k', '-bitexact', '-map_metadata', '-1', '-movflags', '+faststart', str(OUT / f'{name}.m4a')],
        input=pcm, check=True)


EFFECTS = [  # name, sound, kbps (None: WAV)
    ('ui_tap', ui_tap, None),
    ('ui_select', ui_select, None),
    ('ui_open', ui_open, None),
    ('ui_close', ui_close, None),
    ('ui_refused', ui_refused, None),
    ('gene_develop', gene_develop, 96),
    ('gene_ready', gene_ready, 96),
    ('gene_drop', gene_drop, 96),
    ('bonus_appear', bonus_appear, 96),
    ('bonus_collect_1', lambda: bonus_collect(A5, D6), 96),
    ('bonus_collect_2', lambda: bonus_collect(C6, E6), 96),
    ('bonus_collect_3', lambda: bonus_collect(D6, G6), 96),
    ('region_settled', region_settled, 96),
    ('region_lost', region_lost, 96),
    ('warning', warning, 96),
    ('event_cold', event_cold, 96),
    ('event_heat', event_heat, 96),
    ('event_impact', event_impact, 96),
    ('event_shift', event_shift, 96),
    ('rival_arrives', rival_arrives, 96),
    ('offer', offer, 96),
    ('stage_reached', stage_reached, 96),
    ('civilization', civilization, 96),
    ('extinction', extinction, 96),
    ('era_end', era_end, 96),
]
LOOPS = [('ambient_calm', ambient_calm, 48), ('ambient_tense', ambient_tense, 48)]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    only = set(sys.argv[1:])  # names, to rebuild a few while designing
    for table, target, measure in ((EFFECTS, EFFECT_LUFS, loudest), (LOOPS, LOOP_LUFS, average)):
        for name, sound, kbps in table:
            if only and name not in only:
                continue
            x = finish(sound(), target, measure)
            write(name, x, kbps)
            print(f'{name:16} {len(x) / SR:6.2f} s  {measure(x):6.1f} LUFS  peak {20 * np.log10(np.max(np.abs(x))):5.1f} dBFS')


if __name__ == '__main__':
    main()
