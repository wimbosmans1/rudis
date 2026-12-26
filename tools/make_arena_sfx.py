#!/usr/bin/env python3
"""Makes the arena atmosphere sounds of Rudis from scratch (no recordings).

Run it from the project folder:   python3 tools/make_arena_sfx.py

Writes 16-bit mono WAV files (22050 Hz) into sounds/:
  grunt_effort_1..6.wav      - gladiator effort grunts ("hugh", "hah", "grrh", "hup"...)
  grunt_pain_1..6.wav        - pain groans when hit ("ugh", "aargh", "khh", "ooh"...)
  grunt_ko.wav               - heavier, longer groan when a gladiator falls

Everything is pure maths (glottal pulses, formant resonators, filtered noise),
made for this project, so it is free to use (CC0). The random seed is fixed,
so running the script again gives exactly the same files.

By default only the gladiator grunts are written. Since job 28 the crowd
sounds (crowd_*.wav) are excerpts of real CC0 recordings, made by
tools/make_crowd_from_recordings.py (sources in sounds/CREDITS.md).
The old synthesized crowd can still be written with --synth-crowd, but
that overwrites the recorded crowd sounds.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "sounds")


# ---------------------------------------------------------------- helpers
def write(name, samples, peak=0.6, fade_in=0.004, fade_out=0.03):
    n = len(samples)
    fi = int(fade_in * RATE)
    fo = int(fade_out * RATE)
    s = list(samples)
    for i in range(min(fi, n)):
        s[i] *= i / max(fi, 1)
    for i in range(min(fo, n)):
        s[n - 1 - i] *= i / max(fo, 1)
    top = max(abs(v) for v in s) or 1.0
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, v / top * peak)) * 32767)) for v in s))
    print("wrote", os.path.normpath(path), "%.2f s" % (n / RATE))


class Resonator:
    """Two-pole resonator (one vocal-tract formant)."""

    def __init__(self, freq, bw):
        self.y1 = 0.0
        self.y2 = 0.0
        self.set(freq, bw)

    def set(self, freq, bw):
        r = math.exp(-math.pi * bw / RATE)
        self.a1 = 2.0 * r * math.cos(2.0 * math.pi * freq / RATE)
        self.a2 = -r * r
        self.gain = 1.0 - r

    def step(self, x):
        y = self.gain * x + self.a1 * self.y1 + self.a2 * self.y2
        self.y2 = self.y1
        self.y1 = y
        return y


class Band:
    """Cheap band-pass: low-pass minus a slower low-pass."""

    def __init__(self, lo_cut, hi_cut):
        self.a_lo = math.exp(-2.0 * math.pi * hi_cut / RATE)  # keeps below hi_cut
        self.a_hi = math.exp(-2.0 * math.pi * lo_cut / RATE)  # removes below lo_cut
        self.l1 = 0.0
        self.l2 = 0.0

    def step(self, x):
        self.l1 = self.a_lo * self.l1 + (1 - self.a_lo) * x
        self.l2 = self.a_hi * self.l2 + (1 - self.a_hi) * self.l1
        return self.l1 - self.l2


def lerp(a, b, t):
    return a + (b - a) * t


def curve(points, t):
    """Piecewise-linear curve through [(time 0..1, value), ...]."""
    for i in range(len(points) - 1):
        t0, v0 = points[i]
        t1, v1 = points[i + 1]
        if t <= t1:
            if t1 <= t0:
                return v1
            return lerp(v0, v1, max(0.0, (t - t0) / (t1 - t0)))
    return points[-1][1]


# ---------------------------------------------------------------- voice
def voice(dur, f0, formants, amp, breath=0.08, jitter=0.012, rough=0.0,
          breath_band=(400, 3500), rng=None, open_quotient=0.6):
    """One human-like vocal sound.

    f0, amp: curves [(t, value)]. formants: list of (curve, bandwidth, gain).
    rough: amount of irregular, growly pulse timing (0..1).
    """
    rng = rng or random
    n = int(dur * RATE)
    res = [Resonator(curve(fc, 0.0), bw) for fc, bw, _g in formants]
    gains = [g for _fc, _bw, g in formants]
    bb = Band(*breath_band)
    out = []
    phase = 0.0
    period_scale = 1.0
    pulse_amp = 1.0
    for i in range(n):
        t = i / n
        f = curve(f0, t) * period_scale
        phase += f / RATE
        src = 0.0
        if phase >= 1.0:
            phase -= 1.0
            period_scale = 1.0 + rng.uniform(-jitter, jitter) + rough * rng.uniform(-0.25, 0.12)
            pulse_amp = 1.0 - rough * rng.uniform(0.0, 0.6)
        # Glottal pulse shape: smooth open phase, sharp closure.
        if phase < open_quotient * 0.65:
            src = 0.5 * (1 - math.cos(math.pi * phase / (open_quotient * 0.65)))
        elif phase < open_quotient:
            src = math.cos(0.5 * math.pi * (phase - open_quotient * 0.65) / (open_quotient * 0.35))
        src = (src - 0.35) * pulse_amp
        nz = rng.uniform(-1, 1)
        src += nz * breath * 0.6
        v = 0.0
        for k, r in enumerate(res):
            r.set(curve(formants[k][0], t), formants[k][1])
            v += gains[k] * r.step(src)
        v += bb.step(nz) * breath * 1.5
        out.append(v * curve(amp, t))
    return out


def mix(*parts):
    n = max(len(p) for p in parts)
    out = [0.0] * n
    for p in parts:
        for i, v in enumerate(p):
            out[i] += v
    return out


def place(dst, src, at, gain=1.0):
    start = int(at * RATE)
    if len(dst) < start + len(src):
        dst.extend([0.0] * (start + len(src) - len(dst)))
    for i, v in enumerate(src):
        dst[start + i] += v * gain
    return dst


# Formant sets (F1, F2, F3) for vowels.
def vowel(f1, f2, f3=2600):
    return [([(0, f1), (1, f1)], 90, 1.0), ([(0, f2), (1, f2)], 110, 0.55), ([(0, f3), (1, f3)], 160, 0.22)]


def shifted(form, k):
    return [([(t, v * k) for t, v in fc], bw, g) for fc, bw, g in form]


def effort_grunts():
    specs = [
        # name, dur, f0 curve, vowel, breath, rough, amp
        ("hugh", 0.30, [(0, 118), (0.3, 132), (1, 96)], vowel(330, 850, 2300), 0.10, 0.05,
         [(0, 0), (0.08, 1), (0.55, 0.8), (1, 0)]),
        ("hah", 0.26, [(0, 150), (0.25, 165), (1, 120)], vowel(720, 1250, 2600), 0.16, 0.0,
         [(0, 0), (0.05, 1), (0.5, 0.7), (1, 0)]),
        ("grrh", 0.42, [(0, 92), (0.5, 86), (1, 78)], vowel(480, 1100, 2400), 0.12, 0.55,
         [(0, 0), (0.12, 0.9), (0.7, 0.85), (1, 0)]),
        ("hup", 0.17, [(0, 140), (1, 125)], vowel(420, 950, 2500), 0.22, 0.0,
         [(0, 0), (0.06, 1), (0.45, 0.6), (0.8, 0.15), (1, 0)]),
        ("heh", 0.24, [(0, 128), (0.4, 140), (1, 105)], vowel(520, 1750, 2550), 0.14, 0.1,
         [(0, 0), (0.07, 1), (0.6, 0.65), (1, 0)]),
        ("hoh", 0.34, [(0, 105), (0.3, 112), (1, 84)], vowel(470, 820, 2400), 0.10, 0.2,
         [(0, 0), (0.1, 0.95), (0.6, 0.8), (1, 0)]),
    ]
    for idx, (name, dur, f0, vow, br, rough, amp) in enumerate(specs, start=1):
        rng = random.Random(100 + idx)
        s = voice(dur, f0, vow, amp, breath=br, rough=rough, rng=rng)
        # A short breathy onset ("h") before the voiced part.
        onset = int(0.035 * RATE)
        bb = Band(700, 4000)
        for i in range(min(onset * 2, len(s))):
            s[i] += bb.step(rng.uniform(-1, 1)) * 0.25 * (1 - i / (onset * 2)) * 3.0
        write("grunt_effort_%d.wav" % idx, s, peak=0.62)
        print("   effort", idx, name)


def pain_groans():
    specs = [
        ("ugh", 0.34, [(0, 125), (0.2, 112), (1, 90)], vowel(560, 1050), 0.12, 0.25,
         [(0, 0), (0.04, 1), (0.5, 0.7), (1, 0)]),
        ("aargh", 0.55, [(0, 160), (0.15, 175), (0.6, 140), (1, 100)], vowel(760, 1200), 0.14, 0.45,
         [(0, 0), (0.06, 1), (0.65, 0.85), (1, 0)]),
        ("khh", 0.30, [(0, 110), (1, 95)], vowel(450, 1300, 2300), 0.55, 0.35,
         [(0, 0), (0.05, 0.9), (0.5, 0.6), (1, 0)]),
        ("ooh", 0.46, [(0, 135), (0.4, 128), (1, 108)], vowel(340, 780, 2300), 0.10, 0.05,
         [(0, 0), (0.1, 0.9), (0.6, 0.75), (1, 0)]),
        ("ah", 0.28, [(0, 175), (0.3, 160), (1, 130)], vowel(800, 1300), 0.12, 0.1,
         [(0, 0), (0.03, 1), (0.4, 0.6), (1, 0)]),
        ("eugh", 0.40, [(0, 118), (0.25, 104), (1, 82)], vowel(500, 1600, 2450), 0.16, 0.5,
         [(0, 0), (0.05, 1), (0.55, 0.7), (1, 0)]),
    ]
    for idx, (name, dur, f0, vow, br, rough, amp) in enumerate(specs, start=1):
        rng = random.Random(200 + idx)
        s = voice(dur, f0, vow, amp, breath=br, rough=rough, rng=rng)
        write("grunt_pain_%d.wav" % idx, s, peak=0.66)
        print("   pain", idx, name)
    rng = random.Random(299)
    ko = voice(0.95, [(0, 150), (0.12, 140), (0.5, 105), (1, 70)], vowel(640, 1080),
               [(0, 0), (0.05, 1), (0.35, 0.8), (0.75, 0.45), (1, 0)],
               breath=0.2, rough=0.5, rng=rng)
    write("grunt_ko.wav", ko, peak=0.7, fade_out=0.12)


# ---------------------------------------------------------------- crowd
def crowd_voice(dur, f0, vow, amp, rng, breath=0.12, rough=0.0):
    return voice(dur, f0, vow, amp, breath=breath, rough=rough, rng=rng, jitter=0.02)


def murmur_chunk(total, rng):
    """Warm crowd murmur: soft filtered noise bed + many quiet muttering voices."""
    n = int(total * RATE)
    bed = [0.0] * n
    b1 = Band(180, 1400)
    b2 = Band(900, 3000)
    slow = 0.0
    for i in range(n):
        x = rng.uniform(-1, 1)
        slow = 0.9995 * slow + 0.0005 * rng.uniform(-1, 1)
        swell = 1.0 + 60.0 * slow
        bed[i] = (b1.step(x) * 1.0 + b2.step(x) * 0.25) * swell
    voices = [0.0] * n
    t = 0.0
    while t < total:
        dur = rng.uniform(0.18, 0.55)
        base = rng.uniform(95, 210)
        f0 = [(0, base * rng.uniform(0.95, 1.05)), (0.5, base * rng.uniform(0.9, 1.12)), (1, base * rng.uniform(0.85, 1.0))]
        vow = vowel(rng.choice([380, 500, 650, 720]), rng.choice([900, 1100, 1400, 1700]))
        amp = [(0, 0), (0.25, 1), (0.7, 0.7), (1, 0)]
        v = crowd_voice(dur, f0, vow, amp, rng, breath=0.18)
        place(voices, v, t, rng.uniform(0.25, 0.7))
        t += rng.uniform(0.03, 0.11)
    voices = voices[:n]
    lp = Band(60, 2600)
    out = [lp.step(bed[i] * 0.9 + voices[i] * 0.55) for i in range(n)]
    return out


def crowd_ambient():
    rng = random.Random(7)
    loop = 8.0
    extra = 1.5
    chunk = murmur_chunk(loop + extra, rng)
    n = int(loop * RATE)
    m = int(extra * RATE)
    out = chunk[:n]
    # Crossfade the tail that runs past the loop point into the start.
    for i in range(m):
        a = i / m
        out[i] = out[i] * a + chunk[n + i] * (1 - a)
    write("crowd_ambient.wav", out, peak=0.5, fade_in=0.0, fade_out=0.0)


def cheer(dur, count, rng, heavy=False, start_pitch=1.0):
    """Many voices shouting 'ah/eh' rising then falling: an excited roar."""
    out = [0.0] * int(dur * RATE)
    for k in range(count):
        at = rng.uniform(0.0, dur * (0.25 if not heavy else 0.35))
        vd = rng.uniform(dur * 0.45, dur * 0.8)
        base = rng.uniform(170, 330) * start_pitch
        f0 = [(0, base * 0.9), (0.25, base * 1.18), (0.7, base * 1.05), (1, base * 0.85)]
        vow = vowel(rng.choice([680, 760, 820]), rng.choice([1200, 1350, 1500]))
        amp = [(0, 0), (0.12, 1), (0.6, 0.8), (1, 0)]
        place(out, crowd_voice(vd, f0, vow, amp, rng, breath=0.2, rough=0.15 if heavy else 0.05), at, rng.uniform(0.5, 1.0))
    # Roar noise and hand claps.
    n = len(out)
    rb = Band(500, 3500)
    lb = Band(150, 900)
    for i in range(n):
        t = i / n
        env = curve([(0, 0), (0.1, 1), (0.5, 0.75), (1, 0)], t)
        x = rng.uniform(-1, 1)
        out[i] += (rb.step(x) * 1.6 + lb.step(x) * 1.2) * env * (1.4 if heavy else 1.0)
    claps = int(count * (1.2 if heavy else 0.7))
    for c in range(claps):
        at = rng.uniform(0.05, dur * 0.85)
        cl = int(0.012 * RATE)
        cb = Band(1200, 6000)
        start = int(at * RATE)
        for i in range(cl):
            if start + i < n:
                out[start + i] += cb.step(rng.uniform(-1, 1)) * 3.0 * math.exp(-i / (0.003 * RATE)) * 0.35
    return out


def crowd_hits():
    for idx, (dur, cnt, heavy) in enumerate([(0.85, 14, False), (0.95, 16, False), (1.25, 24, True)], start=1):
        rng = random.Random(300 + idx)
        write("crowd_hit_%d.wav" % idx, cheer(dur, cnt, rng, heavy=heavy), peak=0.62 if not heavy else 0.72, fade_out=0.15)


def ohh(dur, rng, count, falling=True, disappointed=False):
    out = [0.0] * int(dur * RATE)
    for k in range(count):
        at = rng.uniform(0.0, 0.12)
        vd = rng.uniform(dur * 0.6, dur * 0.95)
        base = rng.uniform(150, 280)
        if falling:
            f0 = [(0, base * 1.15), (0.3, base * 1.05), (1, base * (0.7 if disappointed else 0.8))]
        else:
            f0 = [(0, base), (1, base * 0.95)]
        # "ooh": low F1, low F2 with rounded lips.
        vow = vowel(rng.choice([330, 370, 410]), rng.choice([700, 780, 860]), 2300)
        amp = [(0, 0), (0.18, 1), (0.65, 0.75), (1, 0)]
        place(out, crowd_voice(vd, f0, vow, amp, rng, breath=0.1), at, rng.uniform(0.5, 1.0))
    n = len(out)
    nb = Band(250, 1600)
    for i in range(n):
        t = i / n
        out[i] += nb.step(rng.uniform(-1, 1)) * 0.9 * curve([(0, 0), (0.15, 1), (1, 0)], t)
    return out


def crowd_misses():
    rng = random.Random(401)
    write("crowd_miss_1.wav", ohh(1.0, rng, 16, falling=True), peak=0.55, fade_out=0.15)
    rng = random.Random(402)
    # Disappointed groan with a few "aww" voices.
    s = ohh(1.15, rng, 14, falling=True, disappointed=True)
    for k in range(5):
        base = rng.uniform(140, 220)
        v = crowd_voice(0.6, [(0, base * 1.1), (1, base * 0.75)], vowel(600, 950), [(0, 0), (0.2, 1), (1, 0)], rng)
        place(s, v, rng.uniform(0.1, 0.35), 0.6)
    write("crowd_miss_2.wav", s, peak=0.55, fade_out=0.15)


def crowd_blocks():
    for idx in (1, 2):
        rng = random.Random(500 + idx)
        dur = 0.6
        out = [0.0] * int(dur * RATE)
        for k in range(10):
            at = rng.uniform(0.0, 0.08)
            base = rng.uniform(180, 320)
            f0 = [(0, base), (0.3, base * 1.1), (1, base * 0.95)]
            vow = vowel(rng.choice([700, 780]), rng.choice([1250, 1400]))
            place(out, crowd_voice(rng.uniform(0.25, 0.42), f0, vow, [(0, 0), (0.1, 1), (0.5, 0.6), (1, 0)], rng, breath=0.2), at, rng.uniform(0.5, 1.0))
        n = len(out)
        rb = Band(700, 3800)
        for i in range(n):
            t = i / n
            out[i] += rb.step(rng.uniform(-1, 1)) * 1.3 * curve([(0, 0), (0.08, 1), (0.5, 0.4), (1, 0)], t)
        # A couple of appreciative claps.
        cb = Band(1200, 6000)
        for c in range(4 + idx * 2):
            start = int(rng.uniform(0.04, 0.4) * RATE)
            for i in range(int(0.012 * RATE)):
                if start + i < n:
                    out[start + i] += cb.step(rng.uniform(-1, 1)) * 1.1 * math.exp(-i / (0.003 * RATE))
        write("crowd_block_%d.wav" % idx, out, peak=0.52, fade_out=0.1)


def crowd_ko():
    rng = random.Random(600)
    dur = 2.6
    out = cheer(dur, 40, rng, heavy=True)
    n = len(out)
    # Keep the roar sustained instead of fading early.
    for i in range(n):
        t = i / n
        boost = curve([(0, 1.0), (0.15, 1.0), (0.7, 1.25), (1, 1.0)], t)
        out[i] *= boost
    for k in range(18):
        at = rng.uniform(0.3, 1.8)
        base = rng.uniform(200, 360)
        v = crowd_voice(rng.uniform(0.5, 0.9), [(0, base), (0.4, base * 1.15), (1, base * 0.9)],
                        vowel(760, 1300), [(0, 0), (0.15, 1), (0.7, 0.8), (1, 0)], rng, breath=0.2)
        place(out, v, at, rng.uniform(0.4, 0.8))
    write("crowd_ko.wav", out[: int(dur * RATE) + int(0.3 * RATE)], peak=0.78, fade_out=0.4)


if __name__ == "__main__":
    import sys

    os.makedirs(OUT, exist_ok=True)
    if "--synth-crowd" in sys.argv[1:]:
        print("Writing the OLD synthesized crowd sounds (overwrites the job 28 recordings).")
        crowd_ambient()
        crowd_hits()
        crowd_misses()
        crowd_blocks()
        crowd_ko()
    else:
        print("Crowd sounds left untouched (real CC0 recordings, see sounds/CREDITS.md).")
    effort_grunts()
    pain_groans()
