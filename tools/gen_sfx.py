"""Generate placeholder comedy SFX as 16-bit mono WAVs into ../sfx/. Stdlib only."""
import math
import os
import random
import struct
import wave

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "sfx")
random.seed(42)


def write_wav(name, samples):
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack("<h", max(-32767, min(32767, int(s * 32767)))) for s in samples
        )
        w.writeframes(frames)
    print("wrote", path, len(samples) / SR, "s")


def env_exp(t, dur, k=6.0):
    return math.exp(-k * t / dur)


def boing():
    dur = 0.5
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = 380 * (120 / 380) ** (t / dur)
        vib = 1.0 + 0.25 * (t / dur) * math.sin(2 * math.pi * 9 * t)
        phase += 2 * math.pi * f * vib / SR
        s = math.sin(phase) + 0.3 * math.sin(2 * phase)
        out.append(0.7 * s * env_exp(t, dur, 4.5))
    return out


def slap():
    dur = 0.09
    n = int(SR * dur)
    out, prev = [], 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1, 1)
        prev = prev * 0.55 + x * 0.45  # crude lowpass
        out.append(0.95 * prev * env_exp(t, dur, 7.0))
    return out


def splat():
    dur = 0.16
    n = int(SR * dur)
    out, prev = [], 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1, 1)
        prev = prev * 0.85 + x * 0.15  # heavy lowpass = wet
        blip = 0.4 * math.sin(2 * math.pi * (300 - 200 * t / dur) * t)
        out.append((0.9 * prev + blip) * env_exp(t, dur, 5.0))
    return out


def crack():
    dur = 0.3
    n = int(SR * dur)
    out, prev = [], 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1, 1)
        prev = prev * 0.3 + x * 0.7
        noise = prev * env_exp(t, dur, 14.0)
        thump = 0.8 * math.sin(2 * math.pi * 75 * t) * env_exp(t, dur, 6.0)
        out.append(0.85 * (noise + thump))
    return out


def whoosh():
    dur = 0.25
    n = int(SR * dur)
    out, prev = [], 0.0
    for i in range(n):
        t = i / SR
        x = random.uniform(-1, 1)
        prev = prev * 0.8 + x * 0.2
        amp = math.sin(math.pi * t / dur) ** 2
        out.append(0.55 * prev * amp)
    return out


def pop():
    dur = 0.08
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = 650 * (200 / 650) ** (t / dur)
        phase += 2 * math.pi * f / SR
        out.append(0.65 * math.sin(phase) * env_exp(t, dur, 5.0))
    return out


def trombone():
    notes = [233.0, 220.0, 207.0, 98.0]
    durs = [0.28, 0.28, 0.28, 0.7]
    out = []
    phase = 0.0
    for f, d in zip(notes, durs):
        n = int(SR * d)
        for i in range(n):
            t = i / SR
            wah = 1.0 + 0.04 * math.sin(2 * math.pi * 5.5 * t)
            phase += 2 * math.pi * f * wah / SR
            s = math.tanh(1.8 * math.sin(phase) + 0.6 * math.sin(2 * phase))
            a = min(1.0, t / 0.02) * (env_exp(t, d, 2.0) if f < 100 else 1.0)
            out.append(0.5 * s * a)
    return out


def win():
    notes = [261.6, 329.6, 392.0, 523.3, 659.3, 784.0]
    out = []
    for idx, f in enumerate(notes):
        d = 0.12 if idx < len(notes) - 1 else 0.5
        n = int(SR * d)
        phase = 0.0
        for i in range(n):
            t = i / SR
            phase += 2 * math.pi * f / SR
            s = math.sin(phase) + 0.4 * math.sin(2 * phase)
            out.append(0.45 * s * env_exp(t, d, 3.0))
    return out


def boing_big():
    dur = 0.7
    n = int(SR * dur)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = 260 * (70 / 260) ** (t / dur)
        vib = 1.0 + 0.35 * (t / dur) * math.sin(2 * math.pi * 7 * t)
        phase += 2 * math.pi * f * vib / SR
        s = math.sin(phase) + 0.4 * math.sin(2 * phase) + 0.15 * math.sin(3 * phase)
        out.append(0.8 * s * env_exp(t, dur, 3.5))
    return out


os.makedirs(OUT, exist_ok=True)
write_wav("boing", boing())
write_wav("boing_big", boing_big())
write_wav("slap", slap())
write_wav("splat", splat())
write_wav("crack", crack())
write_wav("whoosh", whoosh())
write_wav("pop", pop())
write_wav("trombone", trombone())
write_wav("win", win())
