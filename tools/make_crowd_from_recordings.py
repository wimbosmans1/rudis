#!/usr/bin/env python3
"""Builds Rudis' crowd sounds from real CC0 recordings (job 28).

The crowd sounds of job 25 were synthesized and sounded noisy on phone
speakers, so they are replaced by excerpts of real, CC0 crowd recordings
from Freesound. Every source, its author and its license are listed in
sounds/CREDITS.md.

Usage (from the project folder):
    python3 tools/make_crowd_from_recordings.py <folder with the source files>

The folder must hold the Freesound "HQ preview" MP3 of every source, named
by its sound id: 829454.mp3, 829453.mp3, 511788.mp3, 619007.mp3,
324897.mp3, 439258.mp3 and 324898.mp3 (download pages are in CREDITS.md).

Writes 16-bit mono WAV files (22050 Hz) into sounds/:
  crowd_ambient.wav      - seamless loop of stadium crowd murmur
  crowd_hit_1..3.wav     - cheers on a clean hit (3 = heavy / signature)
  crowd_miss_1..2.wav    - disappointed "oh" / "aww" on a miss
  crowd_block_1..2.wav   - short gasp / shock on a block
  crowd_ko.wav           - big sustained stadium roar at the knock-out

Processing per clip: downmix to mono, resample to 22050 Hz, gentle
high-pass at 70 Hz (removes rumble), short fades, peak normalisation.
The ambient loop is made seamless with an equal-power crossfade.
The gladiator grunts (grunt_*.wav) are never touched by this script.
"""
import os
import subprocess
import sys
import wave

import numpy as np

RATE = 22050
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "sounds")


def load(folder, sid):
    path = os.path.join(folder, "%d.mp3" % sid)
    if not os.path.exists(path):
        path = os.path.join(folder, "%d.ogg" % sid)
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-af", "highpass=f=70:poles=2",
         "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
        check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def cut(x, start, end):
    return x[int(round(start * RATE)):int(round(end * RATE))].copy()


def fade(x, fade_in, fade_out):
    n_in = min(int(fade_in * RATE), len(x))
    n_out = min(int(fade_out * RATE), len(x))
    if n_in > 0:
        x[:n_in] *= np.sin(np.linspace(0, np.pi / 2, n_in)) ** 2
    if n_out > 0:
        x[len(x) - n_out:] *= np.cos(np.linspace(0, np.pi / 2, n_out)) ** 2
    return x


def normalise(x, peak_db, rms_db=None):
    """Scales to the peak; if rms_db is given, also keeps the RMS at or below it."""
    peak = np.max(np.abs(x)) + 1e-12
    x = x * (10 ** (peak_db / 20) / peak)
    if rms_db is not None:
        rms = np.sqrt(np.mean(x ** 2))
        target = 10 ** (rms_db / 20)
        if rms > target:
            x = x * (target / rms)
    return x


def write(name, x):
    pcm = np.clip(np.round(x * 32767), -32768, 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print("wrote sounds/%s (%.2f s)" % (name, len(x) / RATE))


def seamless_loop(x, length, crossfade):
    """x holds `length` + `crossfade` seconds. The tail after `length` is
    crossfaded into the head, so the end flows straight back into the start."""
    n = int(round(length * RATE))
    c = int(round(crossfade * RATE))
    body = x[:n].copy()
    tail = x[n:n + c]
    t = np.linspace(0, np.pi / 2, c)
    body[:c] = tail * np.cos(t) + body[:c] * np.sin(t)
    return body


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    src = sys.argv[1]
    os.makedirs(OUT, exist_ok=True)

    ambience = load(src, 829454)   # Millerntor Stadium general ambience
    excited = load(src, 829453)    # Millerntor Stadium excited reactions
    yahoo = load(src, 511788)      # large crowd cheering "yahoo"
    oh = load(src, 619007)         # crowd disappointed "oh"
    aww = load(src, 324897)        # small crowd "aww" reactions
    gasp = load(src, 439258)       # small crowd gasping in surprise
    shock = load(src, 324898)      # crowd being shocked

    # Ambient murmur: steady stretch around 0:50 - 0:59 of the stadium ambience.
    loop = seamless_loop(cut(ambience, 50.0, 59.0), 8.0, 1.0)
    write("crowd_ambient.wav", normalise(loop, -6.0, -22.0))

    # Cheers on a clean hit.
    write("crowd_hit_1.wav", normalise(fade(cut(excited, 7.00, 9.10), 0.04, 0.55), -4.0))
    write("crowd_hit_2.wav", normalise(fade(cut(yahoo, 0.15, 2.25), 0.02, 0.45), -4.0))
    # Bigger roar for heavy / signature hits.
    write("crowd_hit_3.wav", normalise(fade(cut(excited, 34.25, 36.45), 0.08, 0.60), -3.0))

    # Disappointed reactions on a miss.
    write("crowd_miss_1.wav", normalise(fade(cut(oh, 0.30, 1.85), 0.03, 0.30), -5.0))
    write("crowd_miss_2.wav", normalise(fade(cut(aww, 7.22, 9.02), 0.05, 0.35), -5.0))

    # Short sharp reactions on a block.
    write("crowd_block_1.wav", normalise(fade(cut(gasp, 5.40, 6.60), 0.015, 0.30), -5.5))
    write("crowd_block_2.wav", normalise(fade(cut(shock, 0.62, 2.12), 0.02, 0.35), -5.5))

    # Big sustained roar at the knock-out.
    write("crowd_ko.wav", normalise(fade(cut(excited, 34.20, 37.70), 0.10, 0.90), -2.0))


if __name__ == "__main__":
    main()
