#!/usr/bin/env python3
"""v4.14: per-chapter music loops + turn-handover SFX (numpy).

Craig: "Do 1, 2 and 3" — 3 = one track per chapter. Same rules as the v4.6
buzz fix: integer sample indices, every note eased in and fully out,
44.1 kHz, only soft partials (nothing above ~2.5 kHz to speak of), and a
seamless loop made by folding the tail back onto the start.

Writes art/audio/*.wav; encode to .ogg with ffmpeg (see BUILD_NOTES):
  music_ch1.wav  Forest   — D dorian, harp arpeggios + wooden flute
  music_ch2.wav  The Deep — C minor drone, glass bells, slow and far
  music_ch3.wav  Avenue   — E minor choir pads, processional drum
  music_ch4.wav  The Road — A minor march, plucked ostinato, horn call
  sfx_turn_player.wav     — two-note rising chime (your turn)
  sfx_turn_enemy.wav      — low drum + growl (enemy's turn)
"""
import os, wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(11)

def save(name, x):
    x = np.clip(x, -1.0, 1.0)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("wrote", name, f"{len(x)/SR:.2f}s")

def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)

def env_adsr(n, a, r, sustain_shape="flat", decay=3.0):
    """Eased attack (a s) and eased release (r s); body flat or decaying."""
    t = np.arange(n) / SR
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e = np.ones(n)
    if sustain_shape == "decay":
        e = np.exp(-decay * t)
    att = np.clip(np.arange(n) / na, 0, 1)
    rel = np.clip((n - np.arange(n)) / nr, 0, 1)
    return e * np.sin(att * np.pi / 2) ** 2 * np.sin(rel * np.pi / 2) ** 2

class Track:
    def __init__(self, loop_s, tail_s=3.0):
        self.loop_n = int(loop_s * SR)
        self.buf = np.zeros(self.loop_n + int(tail_s * SR))

    def add(self, start_s, sig):
        i0 = int(round(start_s * SR))
        i1 = min(len(self.buf), i0 + len(sig))
        if i1 > i0:
            self.buf[i0:i1] += sig[: i1 - i0]

    def render(self, peak=0.82):
        out = self.buf[: self.loop_n].copy()
        tail = self.buf[self.loop_n:]
        out[: len(tail)] += tail  # seamless: the tail rings over the top of the loop
        return out * (peak / (np.abs(out).max() or 1.0))

# ---- voices (all soft partials) ----
def pad(f, dur, vol, a=1.2, r=1.6, detune=0.0025, partials=((1, 1.0), (2, 0.28), (3, 0.08))):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for d in (-detune, 0.0, detune):
        for k, amp in partials:
            s += amp * np.sin(2 * np.pi * f * k * (1 + d) * t + rng.uniform(0, 6.28))
    return s / 3.0 * env_adsr(n, a, r) * vol

def choir(f, dur, vol, a=1.4, r=1.8):
    # "aah": a few detuned voices with a soft vowel-ish spread of partials
    return pad(f, dur, vol, a, r, detune=0.004, partials=((1, 1.0), (2, 0.45), (3, 0.22), (4, 0.08)))

def pluck(f, dur, vol, bright=0.35, decay=4.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + bright * np.sin(4 * np.pi * f * t) * np.exp(-6 * t) + 0.12 * np.sin(6 * np.pi * f * t) * np.exp(-9 * t)
    return s * env_adsr(n, 0.005, 0.06, "decay", decay) * vol

def flute(f, dur, vol, vib=5.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    depth = 0.004 * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * f * (t + depth / (2 * np.pi * vib) * np.sin(2 * np.pi * vib * t) * 2 * np.pi * vib / (2 * np.pi))
    s = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)
    breath = np.convolve(rng.uniform(-1, 1, n), np.ones(40) / 40, "same") * 0.03
    return (s + breath) * env_adsr(n, 0.08, 0.25) * vol

def bell(f, dur, vol):
    n = int(dur * SR)
    t = np.arange(n) / SR
    parts = ((1.0, 1.0, 1.6), (2.76, 0.35, 2.8), (5.4, 0.12, 4.5), (0.5, 0.25, 1.0))
    s = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-d * t) for m, a, d in parts)
    return s * env_adsr(n, 0.004, 0.3) * vol

def horn(f, dur, vol):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * f * t) + 0.42 * np.sin(4 * np.pi * f * t) + 0.16 * np.sin(6 * np.pi * f * t) + 0.05 * np.sin(8 * np.pi * f * t)
    return s * env_adsr(n, 0.12, 0.35) * vol

def drum(dur, vol, f0=95.0, f1=48.0, noise_amt=0.25):
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t * 7)
    nz = np.convolve(rng.uniform(-1, 1, n), np.ones(30) / 30, "same") * np.exp(-t * 30) * noise_amt
    return (body + nz) * env_adsr(n, 0.002, 0.08) * vol

# ---------------------------------------------------------------- Ch1 Forest
def ch1():
    bpm = 84.0
    beat = 60 / bpm
    bars = 16  # 4/4
    tr = Track(bars * 4 * beat)
    # Dm  C  Bb  C | Dm  Am  Bb  C  (dorian colour via B natural in melody)
    prog = [(50, [62, 65, 69]), (48, [60, 64, 67]), (46, [58, 62, 65]), (48, [60, 64, 67]),
            (50, [62, 65, 69]), (45, [57, 60, 64]), (46, [58, 62, 65]), (48, [60, 64, 67])]
    for i in range(bars):
        root, ch = prog[i % 8]
        t0 = i * 4 * beat
        tr.add(t0, pad(hz(root - 12), 4 * beat + 1.2, 0.10))
        for m in ch:
            tr.add(t0, pad(hz(m), 4 * beat + 1.2, 0.045))
        arp = [ch[0], ch[1], ch[2], ch[1] + 12 if ch[1] + 12 < 80 else ch[1], ch[2], ch[1], ch[0] + 12, ch[2]]
        for k, m in enumerate(arp):
            tr.add(t0 + k * beat / 2, pluck(hz(m), 1.6, 0.075))
    mel = [  # (beat, midi, beats) — a wandering wooden-flute tune, D dorian
        (0, 74, 2), (2, 76, 1), (3, 77, 1), (4, 76, 3), (8, 72, 2), (10, 74, 2), (12, 71, 4),
        (16, 74, 1.5), (17.5, 76, 0.5), (18, 77, 2), (20, 81, 3), (24, 79, 2), (26, 77, 1), (27, 76, 1), (28, 74, 4),
        (36, 69, 2), (38, 72, 2), (40, 74, 3), (44, 76, 2), (46, 77, 2),
        (48, 79, 2), (50, 77, 1), (51, 76, 1), (52, 74, 2), (54, 71, 2), (56, 72, 2), (58, 74, 6)]
    for b, m, ln in mel:
        tr.add(b * beat, flute(hz(m), ln * beat + 0.15, 0.10))
    return tr.render()

# ---------------------------------------------------------------- Ch2 The Deep
def ch2():
    bpm = 60.0
    beat = 60 / bpm
    bars = 10  # 4/4, 40 s
    tr = Track(bars * 4 * beat, tail_s=5.0)
    # low drone on C and G, always there
    tr.add(0, pad(hz(36), bars * 4 * beat + 4.0, 0.12, a=3.0, r=4.0))
    tr.add(0, pad(hz(43), bars * 4 * beat + 4.0, 0.06, a=3.0, r=4.0))
    prog = [[60, 63, 67], [56, 60, 63], [58, 62, 65], [55, 59, 62], [60, 63, 67]]
    for i in range(5):
        t0 = i * 8 * beat
        for m in prog[i]:
            tr.add(t0, pad(hz(m), 8 * beat + 2.0, 0.035, a=2.2, r=2.6))
    bells = [(0, 79), (3, 75), (5, 74), (8, 72), (12, 75), (14, 79), (17, 80), (20, 79),
             (24, 74), (26, 75), (28, 77), (32, 72), (35, 67), (37, 70)]
    for b, m in bells:
        tr.add(b * beat, bell(hz(m), 3.5, 0.08))
    # a distant water-drip pluck now and then
    for b in (6.5, 15.5, 22.5, 30.5, 38.5):
        tr.add(b * beat, pluck(hz(84), 0.7, 0.03, bright=0.1, decay=7))
    return tr.render(peak=0.78)

# ---------------------------------------------------------------- Ch3 The Avenue
def ch3():
    bpm = 72.0
    beat = 60 / bpm
    bars = 12
    tr = Track(bars * 4 * beat, tail_s=4.0)
    prog = [(40, [64, 67, 71]), (36, [60, 64, 67]), (43, [62, 67, 71]), (38, [62, 66, 69]),
            (40, [64, 67, 71]), (45, [60, 64, 69]), (35, [59, 63, 66]), (40, [64, 67, 71])]
    plan = [0, 1, 2, 3, 4, 5, 6, 7, 0, 1, 6, 7]
    for i, pi in enumerate(plan):
        root, ch = prog[pi]
        t0 = i * 4 * beat
        tr.add(t0, pad(hz(root - 12), 4 * beat + 1.5, 0.11, a=0.6))
        for m in ch:
            tr.add(t0, choir(hz(m), 4 * beat + 1.5, 0.05))
        # processional: soft low drum on 1 and 3, a lighter tap on 4&
        tr.add(t0, drum(1.2, 0.20))
        tr.add(t0 + 2 * beat, drum(1.0, 0.13))
        tr.add(t0 + 3.5 * beat, drum(0.6, 0.06, f0=140, f1=90))
    mel = [(0, 76, 4), (4, 79, 2), (6, 78, 2), (8, 76, 4), (12, 74, 4),
           (16, 76, 3), (19, 79, 1), (20, 83, 4), (24, 81, 2), (26, 79, 2), (28, 78, 4),
           (32, 76, 4), (36, 72, 4), (40, 71, 2), (42, 74, 2), (44, 76, 4)]
    for b, m, ln in mel:
        tr.add(b * beat, choir(hz(m), ln * beat + 0.4, 0.06, a=0.35, r=0.6))
    return tr.render()

# ---------------------------------------------------------------- Ch4 The Road
def ch4():
    bpm = 104.0
    beat = 60 / bpm
    bars = 16
    tr = Track(bars * 4 * beat, tail_s=3.0)
    prog = [(45, [57, 60, 64]), (41, [57, 60, 65]), (43, [55, 59, 62]), (40, [56, 59, 64]),
            (45, [57, 60, 64]), (41, [57, 60, 65]), (38, [57, 62, 65]), (40, [56, 59, 64])]
    for i in range(bars):
        root, ch = prog[i % 8]
        t0 = i * 4 * beat
        tr.add(t0, pad(hz(root - 12), 4 * beat + 0.8, 0.10, a=0.3, r=0.8))
        for m in ch:
            tr.add(t0, pad(hz(m), 4 * beat + 0.8, 0.032, a=0.4, r=0.8))
        # marching drum: 1, 2&, 3, 4 (+ a soft roll into every 4th bar)
        for b, v in ((0, 0.24), (1.5, 0.12), (2, 0.20), (3, 0.14)):
            tr.add(t0 + b * beat, drum(0.9, v))
        if i % 4 == 3:
            for k in range(4):
                tr.add(t0 + (3 + k * 0.25) * beat, drum(0.4, 0.05 + 0.02 * k, f0=150, f1=100))
        # plucked ostinato in eighths
        osti = [ch[0], ch[2], ch[1], ch[2]] * 2
        for k, m in enumerate(osti):
            tr.add(t0 + k * beat / 2, pluck(hz(m + 12), 0.9, 0.05, bright=0.25, decay=6))
    call = [(16, 69, 1.5), (17.5, 72, 0.5), (18, 76, 2), (20, 74, 1), (21, 72, 1), (22, 71, 2),
            (24, 69, 1.5), (25.5, 72, 0.5), (26, 77, 2), (28, 76, 4),
            (48, 76, 1.5), (49.5, 77, 0.5), (50, 79, 2), (52, 81, 2), (54, 79, 1), (55, 77, 1),
            (56, 76, 1.5), (57.5, 74, 0.5), (58, 72, 2), (60, 69, 4)]
    for b, m, ln in call:
        tr.add(b * beat, horn(hz(m - 12), ln * beat + 0.1, 0.10))
    return tr.render()

# ---------------------------------------------------------------- turn SFX
def turn_player():
    out = np.zeros(int(0.9 * SR))
    for st, m, v in ((0.0, 76, 0.30), (0.09, 83, 0.26)):
        sig = bell(hz(m), 0.8, v)
        i0 = int(st * SR)
        out[i0:i0 + len(sig)] += sig[: len(out) - i0]
    return out * (0.7 / np.abs(out).max())

def turn_enemy():
    d = drum(0.7, 0.9, f0=80, f1=40, noise_amt=0.35)
    n = len(d)
    t = np.arange(n) / SR
    growl = (np.sin(2 * np.pi * 55 * t) + 0.3 * np.sin(2 * np.pi * 110 * t)) * env_adsr(n, 0.03, 0.3, "decay", 4.0) * 0.35
    out = d + growl
    return out * (0.75 / np.abs(out).max())

if __name__ == "__main__":
    save("music_ch1.wav", ch1())
    save("music_ch2.wav", ch2())
    save("music_ch3.wav", ch3())
    save("music_ch4.wav", ch4())
    save("sfx_turn_player.wav", turn_player())
    save("sfx_turn_enemy.wav", turn_enemy())
