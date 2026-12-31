#!/usr/bin/env python3
"""Synthesize all M0 v0.2 audio: short SFX + a seamless ambient music loop.
Pure stdlib (math/struct/wave). Output: art/audio/*.wav, 22050 Hz mono 16-bit.
"""
import math, struct, wave, os, random

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "art", "audio")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def save(name, samples, rate=SR):
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples)
        w.writeframes(frames)
    print("wrote", name, f"{len(samples)/rate:.2f}s")

def tone(freq, dur, vol=0.5, kind="sine", slide_to=None, decay=6.0):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = freq if slide_to is None else freq + (slide_to - freq) * (i / n)
        ph = 2 * math.pi * f * t
        v = math.sin(ph)
        if kind == "tri":
            v = 2 * abs(2 * ((f * t) % 1) - 1) - 1
        env = math.exp(-decay * t / dur * 2.2)
        out.append(v * vol * env)
    return out

def mix(*tracks):
    n = max(len(t) for t in tracks)
    out = [0.0] * n
    for t in tracks:
        for i, s in enumerate(t):
            out[i] += s
    return out

def pad(samples, start, dur):
    n = int(SR * dur)
    out = [0.0] * int(SR * start)
    out.extend(samples[:n])
    return out

def noise(dur, vol=0.5, decay=8.0, lowpass=0.35):
    n = int(SR * dur)
    out = []
    last = 0.0
    for i in range(n):
        white = random.uniform(-1, 1)
        last = last + lowpass * (white - last)
        env = math.exp(-decay * (i / n))
        out.append(last * vol * env * 2.2)
    return out

# --- SFX ---
save("sfx_click.wav", tone(660, 0.07, 0.35, decay=10.0))
save("sfx_nomatch.wav", tone(160, 0.16, 0.45, slide_to=110, decay=5.0))
save("sfx_match.wav", mix(tone(523.25, 0.22, 0.4), pad(tone(783.99, 0.2, 0.3), 0.05, 0.2)))
save("sfx_shatter.wav", mix(noise(0.28, 0.55), tone(140, 0.25, 0.4, slide_to=70, decay=6.0)))
save("sfx_spell.wav", tone(320, 0.35, 0.45, kind="tri", slide_to=880, decay=3.5))
save("sfx_heal.wav", mix(tone(659.25, 0.3, 0.32), pad(tone(987.77, 0.3, 0.26), 0.08, 0.3)))
save("sfx_slam.wav", mix(noise(0.3, 0.6, lowpass=0.18), tone(90, 0.32, 0.6, slide_to=45, decay=5.0)))
save("sfx_hurt.wav", tone(220, 0.18, 0.4, kind="tri", slide_to=140, decay=6.0))
save("sfx_victory.wav", mix(
    pad(tone(523.25, 0.5, 0.35), 0.0, 0.5), pad(tone(659.25, 0.5, 0.35), 0.12, 0.5),
    pad(tone(783.99, 0.7, 0.38), 0.24, 0.7), pad(tone(1046.5, 0.9, 0.34), 0.36, 0.9)))
save("sfx_defeat.wav", mix(
    pad(tone(392.0, 0.6, 0.36), 0.0, 0.6), pad(tone(329.63, 0.6, 0.36), 0.18, 0.6),
    pad(tone(261.63, 1.0, 0.38), 0.36, 1.0)))
# Relic unleash (Dec 2026 rebuild): a rising shimmer over a low boom.
save("sfx_relic.wav", mix(
    tone(110, 0.5, 0.5, slide_to=55, decay=4.0), noise(0.35, 0.3, lowpass=0.5),
    pad(tone(659.25, 0.4, 0.22, kind="tri", slide_to=1318.5, decay=3.0), 0.04, 0.4),
    pad(tone(987.77, 0.45, 0.2, slide_to=1975.5, decay=3.0), 0.1, 0.45)))

# --- Music: 24s seamless loop, Am - F - C - G pads + sparse plucks ---
# v4.6 fix (Craig: "a strange buzzing sound in the music"): the old loop
# placed every sample at buf[int(t * SR)] with t a float, so rounding
# wrote thousands of samples twice and skipped others (5-16k holes per
# chord) — a grainy buzz — and every chord note was cut off at 60%
# volume, a click every 6 s. Now: integer sample indices, notes that fade
# fully to silence, 44.1 kHz.
MSR = 44100
LOOP = 24.0
FADE = 1.0
total = LOOP + FADE
n = int(MSR * total)
buf = [0.0] * n
TWO_PI = 2 * math.pi

def note_env(local):
    """0..1 over a note's life: 1 s eased attack, eased release over the last quarter."""
    a = min(1.0, local * 6.0)
    r = min(1.0, max(0.0, (1.0 - local) / 0.25))
    return (math.sin(a * math.pi / 2) ** 2) * (math.sin(r * math.pi / 2) ** 2)

chords = [  # (root freq, [chord freqs]) each 6 seconds
    (110.00, [220.00, 261.63, 329.63]),   # Am
    (87.31,  [174.61, 220.00, 261.63]),   # F
    (130.81, [196.00, 261.63, 329.63]),   # C
    (98.00,  [196.00, 246.94, 293.66]),   # G
]
NOTE_LEN = 6.6
for ci, (root, freqs) in enumerate(chords):
    s0 = int(ci * 6.0 * MSR)
    ln = int(NOTE_LEN * MSR)
    for f in freqs + [root]:
        vol = 0.055 if f != root else 0.075
        for i in range(ln):
            idx = s0 + i
            if idx >= n:
                break
            t = idx / MSR
            e = note_env(i / ln) * vol
            buf[idx] += (math.sin(TWO_PI * f * t) + 0.3 * math.sin(TWO_PI * 2 * f * t)) * e
# sparse pluck melody over the top (pentatonic, deterministic)
melody = [(0.0, 440.0), (1.5, 523.25), (3.0, 659.25), (4.5, 523.25),
          (6.0, 349.23), (7.5, 440.0), (9.0, 523.25), (10.5, 440.0),
          (12.0, 392.0), (13.5, 523.25), (15.0, 659.25), (16.5, 783.99),
          (18.0, 392.0), (19.5, 493.88), (21.0, 587.33), (22.5, 493.88)]
PL = 1.4
for start, f in melody:
    s0 = int(start * MSR)
    ln = int(PL * MSR)
    for i in range(ln):
        idx = s0 + i
        if idx >= n:
            break
        t = i / MSR
        attack = min(1.0, t / 0.006)  # 6 ms: no click on the pluck
        tail = min(1.0, (ln - i) / (0.05 * MSR))  # and none at its end
        e = math.exp(-2.6 * t / PL * 2.2) * attack * tail * 0.11
        buf[idx] += math.sin(TWO_PI * f * t) * e
# seamless loop: fold the extra FADE seconds back onto the start
loop_n = int(MSR * LOOP)
out = buf[:loop_n]
for i in range(n - loop_n):
    out[i] += buf[loop_n + i]
peak = max(abs(x) for x in out) or 1.0
scale = min(1.0, 0.85 / peak)
save("music_loop.wav", [x * scale for x in out], rate=MSR)
print("done")
