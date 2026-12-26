#!/usr/bin/env python3
"""
Original Roman arena theme for Rudis (Job 27): sounds/roman_theme.ogg

No SoundFont / FluidSynth is installed on the build box, so every instrument
is synthesized here from pure maths (original composition, free to use):
  - brass / horns : band-limited saw + pulse with a brass formant EQ,
                    breathy attack and light vibrato
  - lyre / harp   : Karplus-Strong plucked strings
  - frame drums   : membrane thump (pitch-dropping sine) + skin noise
  - timpani       : tuned low membrane with a long ring
  - low strings   : detuned saws through a warm low-pass, slow bow attack
Mode: E Phrygian (E F G A B C D), heroic and unmistakably "ancient".
100 BPM, 4/4, 24 bars = 57.6 s, rendered with a tail that is crossfaded
into the start so the loop is seamless.

Re-run:  python3 tools/make_roman_music.py
"""
import os
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, lfilter

SR = 32000
BPM = 100.0
BEAT = 60.0 / BPM
BARS = 24
BAR = 4 * BEAT
LENGTH = BARS * BAR
TAIL = 1.2  # seconds rendered past the end, crossfaded into the start
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "sounds")

rng = np.random.default_rng(27)


def hz(midi):
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def t_of(bar, beat):
    return (bar * 4 + beat) * BEAT


def env_adsr(n, a, d, s, r, hold):
    t = np.arange(n) / SR
    e = np.ones(n) * s
    att = t < a
    e[att] = t[att] / max(a, 1e-4)
    dec = (t >= a) & (t < a + d)
    e[dec] = 1.0 - (1.0 - s) * (t[dec] - a) / max(d, 1e-4)
    rel_start = hold
    rel = t >= rel_start
    e[rel] = e[rel] * np.clip(1.0 - (t[rel] - rel_start) / max(r, 1e-4), 0.0, 1.0)
    return e


def saw(phase):
    return 2.0 * (phase - np.floor(phase + 0.5))


def brass(midi, dur, vel=1.0, bright=1.0):
    rel = 0.18
    n = int((dur + rel) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    vib = 1.0 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    drift = 1.0 + 0.0025 * np.sin(2 * np.pi * 0.7 * t + rng.uniform(0, 6))
    ph = np.cumsum(f * vib * drift) / SR
    x = 0.65 * saw(ph) + 0.35 * saw(ph + 0.5) * 0.8 + 0.25 * np.sign(np.sin(2 * np.pi * (ph + 0.003)))
    # Brass formant: resonant band around 900-1400 Hz plus body.
    sos = butter(2, [350, 2600 * bright], btype="band", fs=SR, output="sos")
    x = sosfilt(sos, x) * 1.6 + 0.35 * sosfilt(butter(2, 700, fs=SR, output="sos"), x)
    breath = rng.standard_normal(n) * 0.03 * np.exp(-t * 18)
    e = env_adsr(n, 0.045, 0.12, 0.82, rel, dur)
    swell = 0.85 + 0.15 * np.clip(t / max(dur, 0.1), 0, 1)
    return (x + breath) * e * swell * vel


def horn(midi, dur, vel=1.0):
    """Softer, rounder horn for sustained harmony."""
    rel = 0.35
    n = int((dur + rel) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    ph = np.cumsum(f * (1.0 + 0.003 * np.sin(2 * np.pi * 4.6 * t))) / SR
    x = saw(ph) + 0.5 * saw(ph * 1.003)
    x = sosfilt(butter(2, 1400, fs=SR, output="sos"), x)
    e = env_adsr(n, 0.12, 0.2, 0.85, rel, dur)
    return x * e * vel


def pluck(midi, dur, vel=1.0, damp=0.996):
    n = int(dur * SR)
    f = hz(midi)
    N = max(2, int(round(SR / f)))
    buf = rng.uniform(-1, 1, N)
    buf = np.convolve(buf, [0.5, 0.5], mode="same")  # softer fingertip pluck
    out = np.zeros(n)
    idx = 0
    prev = 0.0
    for i in range(n):
        cur = buf[idx]
        out[i] = cur
        buf[idx] = damp * 0.5 * (cur + prev)
        prev = cur
        idx = (idx + 1) % N
    t = np.arange(n) / SR
    out *= np.clip(1.0 - (t - (dur - 0.05)) / 0.05, 0, 1)
    # small body resonance
    out += 0.25 * sosfilt(butter(2, [180, 500], btype="band", fs=SR, output="sos"), out)
    return out * vel


def frame_drum(vel=1.0, low=False):
    dur = 0.45 if low else 0.28
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = 95.0 if low else 170.0
    f = f0 * (1.0 + 0.6 * np.exp(-t * 40))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (9 if low else 16))
    skin = rng.standard_normal(n)
    skin = sosfilt(butter(2, [900, 5000], btype="band", fs=SR, output="sos"), skin) * np.exp(-t * 28)
    return (body * 0.9 + skin * 0.45) * vel


def timpani(midi, vel=1.0):
    dur = 1.6
    n = int(dur * SR)
    t = np.arange(n) / SR
    f0 = hz(midi)
    f = f0 * (1.0 + 0.25 * np.exp(-t * 25))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.6)
    body += 0.35 * np.sin(2 * np.pi * 1.5 * np.cumsum(f) / SR) * np.exp(-t * 4.5)
    hit = rng.standard_normal(n)
    hit = sosfilt(butter(2, [200, 1800], btype="band", fs=SR, output="sos"), hit) * np.exp(-t * 30)
    return (body + hit * 0.3) * vel


def strings(midi, dur, vel=1.0):
    rel = 0.5
    n = int((dur + rel) * SR)
    t = np.arange(n) / SR
    f = hz(midi)
    x = np.zeros(n)
    for det in (-0.006, -0.002, 0.003, 0.007):
        ph = np.cumsum(f * (1 + det) * (1 + 0.002 * np.sin(2 * np.pi * 5.0 * t + det * 300))) / SR
        x += saw(ph + rng.uniform(0, 1))
    x = sosfilt(butter(2, 900, fs=SR, output="sos"), x / 4.0)
    e = env_adsr(n, 0.35, 0.3, 0.9, rel, dur)
    return x * e * vel


# ---------------------------------------------------------------- score
# E Phrygian degrees
E2, F2, G2, A2, B2, C3, D3 = 40, 41, 43, 45, 47, 48, 50
E3, F3, G3, A3, B3, C4, D4 = 52, 53, 55, 57, 59, 60, 62
E4, F4, G4, A4, B4, C5, D5, E5 = 64, 65, 67, 69, 71, 72, 74, 76

# Harmony per bar: (bass root, chord tones for horns/lyre)
def chord(root):
    table = {
        E2: (E3, G3, B3), F2: (F3, A3, C4), G2: (G3, B3, D4), A2: (A3, C4, E4),
        C3: (C4, E4, G4), D3: (D4, F4, A4), B2: (B3, D4, F4),
    }
    return table[root]

PROG_A = [E2, E2, F2, E2, E2, D3, F2, E2]
PROG_B = [C3, D3, E2, F2, C3, D3, F2, E2]
PROG = PROG_A + PROG_B + PROG_A

# Melody: list of (beat offset, duration in beats, midi) per bar. None = rest.
MEL_A = [
    [(0, 1.5, E4), (1.5, 0.5, F4), (2, 1, G4), (3, 1, E4)],
    [(0, 1, A4), (1, 0.5, G4), (1.5, 0.5, F4), (2, 2, E4)],
    [(0, 1, F4), (1, 1, G4), (2, 1, A4), (3, 0.5, B4), (3.5, 0.5, A4)],
    [(0, 1.5, G4), (1.5, 0.5, F4), (2, 2, E4)],
    [(0, 1, B4), (1, 1, C5), (2, 1.5, B4), (3.5, 0.5, A4)],
    [(0, 1, A4), (1, 1, B4), (2, 0.5, A4), (2.5, 0.5, G4), (3, 1, F4)],
    [(0, 1.5, G4), (1.5, 0.5, A4), (2, 1, B4), (3, 1, C5)],
    [(0, 1, B4), (1, 1, A4), (2, 2, E4)],  # bar 8 ends on E, leads to section B
]
MEL_B = [
    [(0, 2, G4), (2, 1, C5), (3, 1, B4)],
    [(0, 1.5, A4), (1.5, 0.5, B4), (2, 2, D5)],
    [(0, 1, E5), (1, 0.5, D5), (1.5, 0.5, C5), (2, 1, B4), (3, 1, A4)],
    [(0, 1, C5), (1, 1, B4), (2, 1, A4), (3, 1, G4)],
    [(0, 1, G4), (1, 1, A4), (2, 2, C5)],
    [(0, 1.5, D5), (1.5, 0.5, C5), (2, 1, B4), (3, 1, A4)],
    [(0, 1, A4), (1, 1, G4), (2, 1, F4), (3, 1, G4)],
    [(0, 1, F4), (1, 1, G4), (2, 1.5, F4), (3.5, 0.5, E4)],
]
MEL_C = [
    [(0, 1.5, E4), (1.5, 0.5, F4), (2, 1, G4), (3, 1, B4)],
    [(0, 1, A4), (1, 0.5, B4), (1.5, 0.5, C5), (2, 2, B4)],
    [(0, 1, F4), (1, 1, A4), (2, 1, C5), (3, 1, B4)],
    [(0, 1.5, G4), (1.5, 0.5, F4), (2, 2, E4)],
    [(0, 1, B4), (1, 1, E5), (2, 1.5, D5), (3.5, 0.5, C5)],
    [(0, 1, C5), (1, 1, B4), (2, 0.5, A4), (2.5, 0.5, G4), (3, 1, A4)],
    [(0, 1.5, B4), (1.5, 0.5, A4), (2, 1, G4), (3, 1, F4)],
    [(0, 1, G4), (1, 1, F4), (2, 2, E4)],  # resolves to E, loops back to bar 1
]
MEL = MEL_A + MEL_B + MEL_C

total_n = int((LENGTH + TAIL) * SR) + SR
L = np.zeros(total_n)
R = np.zeros(total_n)


def add(buf_l, buf_r, start, sig, pan=0.0, gain=1.0):
    i = int(round(start * SR))
    if i >= total_n:
        return
    sig = sig[: total_n - i]
    gl = np.cos((pan + 1) * np.pi / 4)
    gr = np.sin((pan + 1) * np.pi / 4)
    buf_l[i:i + len(sig)] += sig * gl * gain
    buf_r[i:i + len(sig)] += sig * gr * gain


for bar in range(BARS):
    root = PROG[bar]
    tones = chord(root)
    section = bar // 8  # 0 A, 1 B, 2 A'
    intro = bar < 2

    # Low strings: sustained root + fifth, one octave down feel.
    add(L, R, t_of(bar, 0), strings(root, BAR * 0.98, 0.55), -0.35)
    add(L, R, t_of(bar, 0), strings(root + 7 if root + 7 < 52 else root + 7 - 12, BAR * 0.98, 0.35), 0.35)

    # Horns: sustained chord, softer in the intro.
    hv = 0.16 if intro else 0.22
    for k, m in enumerate(tones):
        add(L, R, t_of(bar, 0), horn(m, BAR * 0.95, hv), -0.2 + 0.2 * k)

    # Lyre arpeggios: eighth notes up and down the chord (+ octave).
    arp = [tones[0], tones[1], tones[2], tones[0] + 12, tones[2], tones[1], tones[0] + 12, tones[2]]
    if section == 1:
        arp = [tones[0] + 12, tones[2], tones[1] + 12, tones[2] + 12, tones[0] + 12, tones[1], tones[2], tones[1] + 12]
    for k in range(8):
        m = arp[k]
        v = 0.34 if k % 2 == 0 else 0.26
        add(L, R, t_of(bar, k * 0.5), pluck(m, 1.1, v), 0.45)

    # Frame drum march: DUM on 1 and 3, lighter taps.
    pattern = [(0, 1.0, True), (0.75, 0.45, False), (1.5, 0.6, False), (2, 0.9, True),
               (2.5, 0.4, False), (3, 0.55, False), (3.5, 0.65, False)]
    if bar % 4 == 3:
        pattern += [(3.75, 0.5, False)]
    dv = 0.55 if intro else 0.7
    for beat, v, low in pattern:
        add(L, R, t_of(bar, beat), frame_drum(v * dv, low), -0.15 if low else 0.1)

    # Timpani on the downbeat of each phrase and cadences.
    if bar % 4 == 0 or bar in (7, 15, 23):
        add(L, R, t_of(bar, 0), timpani(E2 if root != F2 else F2, 0.75), -0.05)
    if bar in (7, 15):
        add(L, R, t_of(bar, 2), timpani(B2, 0.5), 0.0)
        add(L, R, t_of(bar, 3), timpani(E2, 0.6), 0.0)

    # Brass melody (silent in the 2-bar intro, doubled an octave lower in A').
    if not intro:
        for beat, dur, m in MEL[bar]:
            d = dur * BEAT * 0.92
            add(L, R, t_of(bar, beat), brass(m, d, 0.55), 0.05)
            if section == 2:
                add(L, R, t_of(bar, beat), brass(m - 12, d, 0.28, bright=0.8), -0.25)

# Intro: a short horn call instead of the melody.
for beat, dur, m in [(0, 1.5, E4), (1.5, 0.5, F4), (2, 2, G4), (4, 1, F4), (5, 1, E4), (6, 2, E4)]:
    add(L, R, t_of(0, beat), horn(m + 0, dur * BEAT * 0.95, 0.35), 0.1)

# Seamless loop: the music rendered past the end (note releases, drum rings)
# belongs at the start of the next pass, so add it onto the start.
loop_n = int(round(LENGTH * SR))
over = total_n - loop_n
for ch_name in ("L", "R"):
    ch = L if ch_name == "L" else R
    ch[:over] += ch[loop_n:loop_n + over]
    ch = ch[:loop_n].copy()
    if ch_name == "L":
        L = ch
    else:
        R = ch

# Warm EQ for phone speakers: trim rumble below 45 Hz, soften harsh highs.
L = sosfilt(butter(2, 45, btype="high", fs=SR, output="sos"), L)
R = sosfilt(butter(2, 45, btype="high", fs=SR, output="sos"), R)
L = sosfilt(butter(2, 7500, btype="low", fs=SR, output="sos"), L)
R = sosfilt(butter(2, 7500, btype="low", fs=SR, output="sos"), R)

# Small stereo room. Reflections are computed on two passes laid end to end
# and the second pass is kept, so the reverb tail wraps around the loop.
def room(x):
    xx = np.concatenate([x, x])
    y = xx.copy()
    for delay_ms, g in ((23, 0.16), (37, 0.12), (53, 0.09), (79, 0.06)):
        d = int(SR * delay_ms / 1000)
        y[d:] += g * xx[:-d]
    return y[loop_n:]
L = room(L)
R = room(R)

peak = max(np.max(np.abs(L)), np.max(np.abs(R)))
L = L / peak * 0.80
R = R / peak * 0.80
# gentle soft clip
L = np.tanh(L * 1.1) / np.tanh(1.1) * 0.89
R = np.tanh(R * 1.1) / np.tanh(1.1) * 0.89
import wave
wav_path = "/tmp/roman_theme.wav"
stereo = np.empty(loop_n * 2)
stereo[0::2] = L
stereo[1::2] = R
with wave.open(wav_path, "wb") as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(SR)
    w.writeframes((stereo * 32767).astype("<i2").tobytes())

ogg_path = os.path.join(OUT_DIR, "roman_theme.ogg")
subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", wav_path,
                "-c:a", "libvorbis", "-q:a", "3", "-ar", "32000", ogg_path], check=True)
print("wrote", ogg_path, os.path.getsize(ogg_path), "bytes; length %.2f s" % (loop_n / SR))
seam = abs(L[0] - L[-1]) + abs(R[0] - R[-1])
print("loop seam jump %.4f, rms %.3f" % (seam, np.sqrt(np.mean(L ** 2))))
