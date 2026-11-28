#!/usr/bin/env python3
"""Original procedural music and sound effects for 烬翼突击.

Waveforms are synthesized here and encoded to Ogg Vorbis. No borrowed audio.
"""

from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "audio"
SR = 44100


def env_ads(n, a=0.01, d=0.08, s=0.55):
    t = np.arange(n) / SR
    dur = n / SR
    att = np.minimum(t / max(a, 1e-4), 1.0)
    rel_t = np.maximum(dur - t, 0)
    rel = np.minimum(rel_t / max(d, 1e-4), 1.0)
    return (att * (s + (1 - s) * rel)).astype(np.float32)


def tone(freq, dur, kind="sine", amp=0.2):
    n = max(1, int(SR * dur))
    t = np.arange(n) / SR
    if kind == "saw":
        w = 2.0 * ((t * freq) % 1.0) - 1.0
        w = np.convolve(w, np.ones(14) / 14, mode="same")
    elif kind == "square":
        w = np.sign(np.sin(2 * np.pi * freq * t + 1e-8))
        w = np.convolve(w, np.ones(10) / 10, mode="same")
    elif kind == "tri":
        w = 2.0 * np.abs(2.0 * ((t * freq) % 1.0) - 1.0) - 1.0
    else:
        w = np.sin(2 * np.pi * freq * t)
    e = env_ads(n, 0.012, min(0.08, dur * 0.45), 0.7)
    # Release tail.
    rel = np.linspace(1.0, 0.0, n) ** 0.6
    return (w * e * rel * amp).astype(np.float32)


def noise(dur, amp=0.3, decay=8.0):
    n = max(1, int(SR * dur))
    t = np.arange(n) / SR
    w = np.random.uniform(-1, 1, n).astype(np.float32)
    w = np.convolve(w, np.ones(8) / 8, mode="same")
    return (w * np.exp(-t * decay) * amp).astype(np.float32)


def place(buf, snd, t):
    i = int(t * SR)
    if i >= len(buf) or i < 0:
        return
    end = min(len(buf), i + len(snd))
    buf[i:end] += snd[: end - i]


def write_wav(path: Path, data: np.ndarray):
    data = np.clip(data, -1, 1)
    if data.ndim == 1:
        pcm = (data * 32767).astype(np.int16)
        with wave.open(str(path), "w") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(pcm.tobytes())
    else:
        pcm = (data * 32767).astype(np.int16)
        interleaved = pcm.reshape(-1)
        with wave.open(str(path), "w") as w:
            w.setnchannels(data.shape[1])
            w.setsampwidth(2)
            w.setframerate(SR)
            w.writeframes(interleaved.tobytes())


def to_ogg(wav_path: Path, ogg_path: Path, q=4):
    subprocess.check_call(
        ["ffmpeg", "-y", "-v", "error", "-i", str(wav_path), "-c:a", "libvorbis", "-q:a", str(q), str(ogg_path)]
    )
    wav_path.unlink(missing_ok=True)


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-8
    return (x / m * peak).astype(np.float32)


def sfx_shoot():
    n = int(SR * 0.07)
    t = np.arange(n) / SR
    f = np.linspace(1400, 420, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    w = np.sin(phase) * np.exp(-t * 28)
    w += np.random.uniform(-1, 1, n) * np.exp(-t * 60) * 0.15
    return norm(w.astype(np.float32), 0.7)


def sfx_missile():
    n = int(SR * 0.28)
    t = np.arange(n) / SR
    f = np.linspace(220, 90, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    w = np.sin(phase) * np.exp(-t * 6) * 0.5
    nz = np.random.uniform(-1, 1, n)
    nz = np.convolve(nz, np.ones(40) / 40, mode="same")
    w += nz * np.exp(-t * 5) * 0.45
    return norm(w.astype(np.float32), 0.8)


def sfx_laser():
    n = int(SR * 0.22)
    t = np.arange(n) / SR
    f = np.linspace(280, 1200, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    w = np.sin(phase)
    w = np.convolve(w, np.ones(6) / 6, mode="same")
    w *= np.sin(np.pi * np.clip(t / 0.22, 0, 1)) * 0.7
    return norm(w.astype(np.float32), 0.75)


def sfx_explosion(big=False):
    dur = 0.7 if big else 0.38
    n = int(SR * dur)
    t = np.arange(n) / SR
    nz = np.random.uniform(-1, 1, n)
    k = 90 if big else 40
    nz = np.convolve(nz, np.ones(k) / k, mode="same")
    f = np.linspace(160 if big else 220, 36, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    w = nz * np.exp(-t * (3.2 if big else 7.0))
    w += np.sin(phase) * np.exp(-t * (2.4 if big else 5.0)) * 0.8
    if big:
        w += np.sin(2 * np.pi * 48 * t) * np.exp(-t * 3) * 0.4
    return norm(w.astype(np.float32), 0.95)


def sfx_hit():
    n = int(SR * 0.12)
    t = np.arange(n) / SR
    nz = np.random.uniform(-1, 1, n) * np.exp(-t * 30)
    w = np.sign(np.sin(2 * np.pi * 140 * t)) * np.exp(-t * 22) * 0.4
    return norm((nz * 0.7 + w).astype(np.float32), 0.8)


def sfx_pickup():
    notes = [784, 988, 1318, 1568]
    buf = np.zeros(int(SR * 0.42), np.float32)
    for i, f in enumerate(notes):
        place(buf, tone(f, 0.12, "sine", 0.35), i * 0.06)
    return norm(buf, 0.8)


def sfx_bomb():
    n = int(SR * 0.9)
    t = np.arange(n) / SR
    f = np.linspace(90, 28, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    nz = np.random.uniform(-1, 1, n)
    nz = np.convolve(nz, np.ones(70) / 70, mode="same")
    w = nz * np.exp(-t * 2.2) + np.sin(phase) * np.exp(-t * 1.6) * 0.9
    w += np.sin(2 * np.pi * np.linspace(600, 80, n) * t) * np.exp(-t * 4) * 0.25
    return norm(w.astype(np.float32), 0.95)


def sfx_warning():
    buf = np.zeros(int(SR * 1.3), np.float32)
    for i in range(6):
        f = 520 if i % 2 == 0 else 780
        place(buf, tone(f, 0.16, "square", 0.28), i * 0.18)
    return norm(buf, 0.7)


def sfx_ui():
    a = tone(880, 0.08, "sine", 0.4)
    b = tone(1320, 0.08, "sine", 0.22)
    n = max(len(a), len(b))
    if len(a) < n:
        a = np.pad(a, (0, n - len(a)))
    if len(b) < n:
        b = np.pad(b, (0, n - len(b)))
    return norm(a + b, 0.6)


def sfx_die():
    n = int(SR * 0.55)
    t = np.arange(n) / SR
    f = np.linspace(440, 60, n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    w = np.sin(phase) * np.exp(-t * 3.5)
    nz = np.convolve(np.random.uniform(-1, 1, n), np.ones(24) / 24, mode="same")
    w += nz * np.exp(-t * 6) * 0.5
    return norm(w.astype(np.float32), 0.85)


def music(style: str) -> np.ndarray:
    if style == "space":
        bpm = 136
        roots = [164.81, 196.00, 220.00, 246.94]  # E G A B
        scale = [329.63, 392.00, 440.00, 493.88, 587.33, 659.25, 783.99, 880.00]
    elif style == "title":
        bpm = 92
        roots = [146.83, 116.54, 174.61, 130.81]  # D Bb F C
        scale = [293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 698.46]
    else:
        bpm = 126
        roots = [146.83, 116.54, 174.61, 130.81]
        scale = [293.66, 349.23, 392.00, 440.00, 523.25, 587.33, 698.46, 880.00]
    beat = 60.0 / bpm
    bars = 16
    dur = bars * 4 * beat
    buf = np.zeros(int(SR * (dur + 0.4)), np.float32)
    rng = np.random.default_rng(7 if style != "space" else 3)

    for bar in range(bars):
        root = roots[bar % 4]
        t0 = bar * 4 * beat
        # Bass
        for step in range(8):
            if style == "title" and step % 2 == 1:
                continue
            f = root if step % 4 != 2 else root * 1.5
            place(buf, tone(f / (2 if style != "title" else 1), beat * 0.45, "tri", 0.22 if style != "title" else 0.16), t0 + step * beat * 0.5)
        # Pad
        for mult, amp in ((1.0, 0.07), (1.25, 0.05), (1.5, 0.045)):
            place(buf, tone(root * mult * 2, beat * 3.6, "sine", amp), t0)
        # Drums
        if style != "title":
            for step in range(4):
                tt = t0 + step * beat
                kick_n = int(SR * 0.12)
                kt = np.arange(kick_n) / SR
                kf = np.linspace(150, 42, kick_n)
                kick = np.sin(2 * np.pi * np.cumsum(kf) / SR) * np.exp(-kt * 16) * 0.55
                if step in (0, 2) or (style == "space" and step == 3 and bar % 2 == 0):
                    place(buf, kick.astype(np.float32), tt)
                if step in (1, 3):
                    place(buf, noise(0.12, 0.28, 18), tt)
                if step % 1 == 0:
                    place(buf, noise(0.03, 0.08, 40), tt)
                    place(buf, noise(0.03, 0.06, 48), tt + beat * 0.5)
        # Arp
        if style != "title":
            for step in range(8):
                f = scale[(bar * 3 + step) % len(scale)]
                if style == "space":
                    f = scale[(bar + step * 2) % len(scale)]
                place(buf, tone(f, beat * 0.28, "square", 0.055), t0 + step * beat * 0.5)
        # Lead
        lead_pat = [
            (0.0, 0, 0.7),
            (1.0, 2, 0.5),
            (2.0, 4, 0.9),
            (3.0, 3, 0.6),
            (3.5, 1, 0.4),
        ]
        if bar % 8 >= 4:
            lead_pat = [
                (0.0, 4, 0.6),
                (0.75, 5, 0.5),
                (1.5, 4, 0.7),
                (2.5, 2, 0.8),
                (3.25, 0, 0.5),
            ]
        if style == "title" and bar % 2 == 1:
            continue
        for beat_at, degree, length in lead_pat:
            if style == "title" and beat_at > 2:
                continue
            f = scale[degree % len(scale)]
            kind = "sine" if style == "title" else "tri"
            amp = 0.1 if style == "title" else 0.13
            if rng.random() < 0.15 and style != "title":
                f *= 2
            place(buf, tone(f, beat * length, kind, amp), t0 + beat_at * beat)

    # Equal-power-ish loop crossfade.
    fade_n = int(0.12 * SR)
    head = buf[:fade_n].copy()
    tail = buf[int(dur * SR) : int(dur * SR) + fade_n]
    if len(tail) < fade_n:
        tail = np.pad(tail, (0, fade_n - len(tail)))
    ramp = np.linspace(0, 1, fade_n).astype(np.float32)
    buf[:fade_n] = tail * (1 - ramp) + head * ramp
    buf = buf[: int(dur * SR)]
    # Soft clip.
    buf = np.tanh(buf * 1.4).astype(np.float32)
    stereo = np.stack([buf, buf * 0.98], axis=1)
    return norm(stereo, 0.85)


def save_sfx(name, data, q=3):
    wav = OUT / f"{name}.wav"
    ogg = OUT / f"{name}.ogg"
    write_wav(wav, data)
    to_ogg(wav, ogg, q)
    print(name, ogg.stat().st_size)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    np.random.seed(1)
    save_sfx("shoot", sfx_shoot(), 2)
    save_sfx("missile", sfx_missile(), 2)
    save_sfx("laser", sfx_laser(), 2)
    save_sfx("explosion", sfx_explosion(False), 3)
    save_sfx("explosion_big", sfx_explosion(True), 3)
    save_sfx("hit", sfx_hit(), 2)
    save_sfx("pickup", sfx_pickup(), 3)
    save_sfx("bomb", sfx_bomb(), 3)
    save_sfx("warning", sfx_warning(), 3)
    save_sfx("ui", sfx_ui(), 2)
    save_sfx("die", sfx_die(), 3)
    for style, name in (("cloud", "bgm_cloud"), ("space", "bgm_space"), ("title", "bgm_title")):
        print("mix", name)
        data = music(style)
        save_sfx(name, data, 5)


if __name__ == "__main__":
    main()
