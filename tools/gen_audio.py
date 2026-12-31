#!/usr/bin/env python3
"""Procedural SFX synthesizer for Creatrez.

Uses only Python standard library modules (wave, math, struct, random) to
generate clean, punchy 44.1 kHz 16-bit mono WAV files in assets/audio/.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave
from typing import Callable, List

SAMPLE_RATE = 44100
REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "audio")


def note_freq(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def clamp(x: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def soft_clip(x: float, drive: float = 1.2) -> float:
    return math.tanh(x * drive) / math.tanh(drive)


def adsr(t: float, dur: float, attack: float = 0.01, decay: float = 0.08, sustain: float = 0.6, release: float = 0.1) -> float:
    if t < 0.0 or t >= dur:
        return 0.0
    if t < attack:
        return t / max(attack, 1e-6)
    rel_start = max(attack, dur - release)
    if t < attack + decay and t < rel_start:
        return 1.0 - (1.0 - sustain) * ((t - attack) / max(decay, 1e-6))
    if t < rel_start:
        return sustain
    val_at_rel = sustain
    if rel_start < attack + decay:
        val_at_rel = 1.0 - (1.0 - sustain) * ((rel_start - attack) / max(decay, 1e-6))
    return val_at_rel * max(0.0, 1.0 - (t - rel_start) / max(release, 1e-6))


def osc_sine(phase: float) -> float:
    return math.sin(2.0 * math.pi * phase)


def osc_tri(phase: float) -> float:
    p = phase % 1.0
    return 4.0 * abs(p - 0.5) - 1.0


def osc_saw(phase: float) -> float:
    p = phase % 1.0
    return 2.0 * p - 1.0


def osc_square(phase: float, duty: float = 0.5) -> float:
    return 1.0 if (phase % 1.0) < duty else -1.0


def mix_into(buf: List[float], start_sec: float, samples: List[float], gain: float = 1.0) -> None:
    idx0 = int(start_sec * SAMPLE_RATE)
    for i, s in enumerate(samples):
        j = idx0 + i
        if 0 <= j < len(buf):
            buf[j] += s * gain


def add_delay(buf: List[float], delay_sec: float = 0.11, feedback: float = 0.32, wet: float = 0.25) -> List[float]:
    d = int(delay_sec * SAMPLE_RATE)
    out = buf[:]
    if d <= 0:
        return out
    for i in range(d, len(out)):
        out[i] += out[i - d] * feedback * wet
    return out


def normalize(buf: List[float], peak: float = 0.88) -> List[float]:
    m = max((abs(x) for x in buf), default=0.0)
    if m < 1e-9:
        return buf
    scale = peak / m
    return [soft_clip(x * scale, 1.15) * peak for x in buf]


def write_wav(filename: str, samples: List[float]) -> str:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    norm = normalize(samples, 0.88)
    frames = bytearray()
    for s in norm:
        pcm = int(clamp(s, -1.0, 1.0) * 32767.0)
        frames.extend(struct.pack("<h", pcm))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(frames))
    return path


def synth_tone(
    dur: float,
    freq_fn: Callable[[float], float],
    wave_fn: Callable[[float], float] = osc_sine,
    env_fn: Callable[[float], float] | None = None,
) -> List[float]:
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = freq_fn(t)
        phase += f / SAMPLE_RATE
        env = env_fn(t) if env_fn else adsr(t, dur, 0.008, 0.06, 0.65, 0.08)
        out[i] = wave_fn(phase) * env
    return out


def synth_noise(dur: float, env_fn: Callable[[float], float], lp_alpha: float = 0.35, seed: int = 1) -> List[float]:
    rng = random.Random(seed)
    n = int(dur * SAMPLE_RATE)
    out = [0.0] * n
    y = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        x = rng.uniform(-1.0, 1.0)
        y = y + lp_alpha * (x - y)
        out[i] = y * env_fn(t)
    return out


# === Combat Hits ===

def make_hit_normal() -> List[float]:
    dur = 0.24
    buf = [0.0] * int(dur * SAMPLE_RATE)
    thump = synth_tone(
        0.18,
        lambda t: 210.0 * math.exp(-t * 18.0) + 58.0,
        lambda p: 0.75 * osc_sine(p) + 0.25 * osc_tri(p * 1.5),
        lambda t: math.exp(-t * 20.0) * min(1.0, t / 0.004),
    )
    snap = synth_noise(0.08, lambda t: math.exp(-t * 55.0), lp_alpha=0.55, seed=101)
    mix_into(buf, 0.0, thump, 0.9)
    mix_into(buf, 0.0, snap, 0.55)
    return buf


def make_hit_super() -> List[float]:
    dur = 0.42
    buf = [0.0] * int(dur * SAMPLE_RATE)
    sub = synth_tone(
        0.34,
        lambda t: 280.0 * math.exp(-t * 14.0) + 46.0,
        lambda p: 0.65 * osc_sine(p) + 0.35 * osc_saw(p * 0.5),
        lambda t: math.exp(-t * 11.0) * min(1.0, t / 0.004),
    )
    crunch = synth_noise(0.22, lambda t: math.exp(-t * 18.0), lp_alpha=0.68, seed=202)
    zing = synth_tone(
        0.32,
        lambda t: 520.0 + 780.0 * math.exp(-t * 9.0),
        lambda p: 0.5 * osc_square(p, 0.3) + 0.5 * osc_tri(p * 2.0),
        lambda t: math.exp(-t * 10.0) * min(1.0, t / 0.005),
    )
    mix_into(buf, 0.0, sub, 0.95)
    mix_into(buf, 0.0, crunch, 0.6)
    mix_into(buf, 0.015, zing, 0.42)
    return add_delay(buf, 0.06, 0.28, 0.2)


def make_hit_resist() -> List[float]:
    dur = 0.22
    buf = [0.0] * int(dur * SAMPLE_RATE)
    thud = synth_tone(
        0.16,
        lambda t: 135.0 * math.exp(-t * 16.0) + 48.0,
        osc_sine,
        lambda t: math.exp(-t * 24.0) * min(1.0, t / 0.006),
    )
    dull = synth_noise(0.06, lambda t: math.exp(-t * 48.0), lp_alpha=0.16, seed=303)
    mix_into(buf, 0.0, thud, 0.72)
    mix_into(buf, 0.0, dull, 0.28)
    return buf


# === Flagship Gimmick Stings ===

def make_mega_evolve() -> List[float]:
    dur = 1.65
    buf = [0.0] * int(dur * SAMPLE_RATE)
    # Shimmering ascending chord arpeggio (D major 9 sparkle)
    notes = [62, 66, 69, 73, 74, 78, 81, 85, 86]
    for i, m in enumerate(notes):
        f = note_freq(m)
        tone = synth_tone(
            0.55,
            lambda t, freq=f: freq * (1.0 + 0.004 * math.sin(2.0 * math.pi * 6.5 * t)),
            lambda p: 0.6 * osc_sine(p) + 0.25 * osc_tri(p * 2.0) + 0.15 * osc_sine(p * 3.0),
            lambda t: adsr(t, 0.55, 0.02, 0.12, 0.5, 0.25),
        )
        mix_into(buf, i * 0.075, tone, 0.24 + i * 0.015)
    # Golden bloom swell at the climax
    for m in (50, 57, 62, 66, 69, 73):
        f = note_freq(m)
        pad = synth_tone(
            1.1,
            lambda t, freq=f: freq,
            lambda p: 0.7 * osc_sine(p) + 0.3 * osc_tri(p * 1.003),
            lambda t: adsr(t, 1.1, 0.18, 0.2, 0.65, 0.42),
        )
        mix_into(buf, 0.45, pad, 0.16)
    shimmer = synth_noise(0.95, lambda t: math.sin(math.pi * min(1.0, t / 0.95)) * 0.5, lp_alpha=0.82, seed=404)
    mix_into(buf, 0.35, shimmer, 0.12)
    return add_delay(buf, 0.12, 0.38, 0.32)


def make_z_move() -> List[float]:
    dur = 1.5
    buf = [0.0] * int(dur * SAMPLE_RATE)
    # Rising power charge
    riser = synth_tone(
        0.58,
        lambda t: 180.0 * (2.0 ** (t * 4.2)),
        lambda p: 0.55 * osc_saw(p) + 0.45 * osc_sine(p * 2.0),
        lambda t: (t / 0.58) ** 1.4,
    )
    mix_into(buf, 0.0, riser, 0.42)
    # Dramatic resonant power burst
    boom = synth_tone(
        0.85,
        lambda t: 220.0 * math.exp(-t * 9.5) + 42.0,
        lambda p: 0.7 * osc_sine(p) + 0.3 * osc_tri(p * 0.5),
        lambda t: math.exp(-t * 4.5) * min(1.0, t / 0.006),
    )
    blast_noise = synth_noise(0.7, lambda t: math.exp(-t * 6.5), lp_alpha=0.62, seed=505)
    mix_into(buf, 0.54, boom, 0.95)
    mix_into(buf, 0.54, blast_noise, 0.58)
    # Heroic power chord hit
    for m in (48, 55, 60, 64, 67, 72):
        f = note_freq(m)
        chord = synth_tone(
            0.85,
            lambda t, freq=f: freq * (1.0 + 0.003 * math.sin(2.0 * math.pi * 5.0 * t)),
            lambda p: 0.5 * osc_saw(p) + 0.5 * osc_sine(p),
            lambda t: adsr(t, 0.85, 0.015, 0.16, 0.55, 0.35),
        )
        mix_into(buf, 0.56, chord, 0.2)
    return add_delay(buf, 0.13, 0.35, 0.28)


def make_dynamax_roar() -> List[float]:
    dur = 1.9
    buf = [0.0] * int(dur * SAMPLE_RATE)
    # Deep rumbling bass swell
    rumble = synth_tone(
        1.75,
        lambda t: 54.0 + 18.0 * math.sin(math.pi * min(1.0, t / 1.5)) + 6.0 * math.sin(2.0 * math.pi * 7.5 * t),
        lambda p: 0.65 * osc_sine(p) + 0.35 * osc_saw(p * 0.5),
        lambda t: adsr(t, 1.75, 0.28, 0.25, 0.72, 0.55),
    )
    sub_noise = synth_noise(1.7, lambda t: adsr(t, 1.7, 0.2, 0.3, 0.6, 0.5), lp_alpha=0.09, seed=606)
    mix_into(buf, 0.0, rumble, 0.85)
    mix_into(buf, 0.0, sub_noise, 0.65)
    # Towering stadium brass chord (minor-epic fifths: C2-G2-C3-Eb3-G3)
    for m in (36, 43, 48, 51, 55, 60):
        f = note_freq(m)
        horn = synth_tone(
            1.4,
            lambda t, freq=f: freq * (1.0 - 0.02 * math.exp(-t * 6.0)),
            lambda p: 0.45 * osc_saw(p) + 0.35 * osc_tri(p) + 0.2 * osc_sine(p * 2.0),
            lambda t: adsr(t, 1.4, 0.14, 0.2, 0.68, 0.52),
        )
        mix_into(buf, 0.22, horn, 0.16)
    # Red storm crackle accent
    storm = synth_noise(0.5, lambda t: math.exp(-t * 6.0), lp_alpha=0.5, seed=607)
    mix_into(buf, 0.38, storm, 0.32)
    return add_delay(buf, 0.16, 0.38, 0.3)


# === Capture Mechanics ===

def make_orb_throw() -> List[float]:
    dur = 0.36
    buf = [0.0] * int(dur * SAMPLE_RATE)
    whoosh = synth_noise(0.28, lambda t: math.sin(math.pi * min(1.0, t / 0.28)) ** 1.3, lp_alpha=0.45, seed=701)
    arc = synth_tone(
        0.26,
        lambda t: 320.0 + 420.0 * math.sin(math.pi * min(1.0, t / 0.26)),
        lambda p: 0.7 * osc_sine(p) + 0.3 * osc_tri(p),
        lambda t: adsr(t, 0.26, 0.03, 0.06, 0.5, 0.1),
    )
    mix_into(buf, 0.0, whoosh, 0.55)
    mix_into(buf, 0.02, arc, 0.35)
    return buf


def make_orb_shake() -> List[float]:
    dur = 0.22
    buf = [0.0] * int(dur * SAMPLE_RATE)
    click1 = synth_tone(
        0.09,
        lambda t: 480.0 - 240.0 * (t / 0.09),
        lambda p: 0.6 * osc_tri(p) + 0.4 * osc_sine(p),
        lambda t: math.exp(-t * 36.0),
    )
    click2 = synth_tone(
        0.07,
        lambda t: 340.0 - 150.0 * (t / 0.07),
        osc_sine,
        lambda t: math.exp(-t * 42.0),
    )
    mix_into(buf, 0.0, click1, 0.68)
    mix_into(buf, 0.08, click2, 0.48)
    return buf


def make_capture_success() -> List[float]:
    dur = 1.25
    buf = [0.0] * int(dur * SAMPLE_RATE)
    # Lock-in chime
    lock = synth_tone(0.18, lambda t: 880.0, osc_sine, lambda t: math.exp(-t * 16.0))
    mix_into(buf, 0.0, lock, 0.45)
    # Catch victory arpeggio (C-E-G-B-C)
    melody = [(0.16, 60, 0.14), (0.28, 64, 0.14), (0.40, 67, 0.14), (0.52, 72, 0.55)]
    for start, m, d in melody:
        f = note_freq(m)
        t_samp = synth_tone(
            d,
            lambda t, freq=f: freq,
            lambda p: 0.65 * osc_tri(p) + 0.35 * osc_sine(p * 2.0),
            lambda t, dur_=d: adsr(t, dur_, 0.01, 0.05, 0.72, 0.14),
        )
        mix_into(buf, start, t_samp, 0.48)
    for m in (60, 64, 67, 72):
        f = note_freq(m)
        bell = synth_tone(0.6, lambda t, freq=f: freq * 2.0, osc_sine, lambda t: math.exp(-t * 5.2))
        mix_into(buf, 0.52, bell, 0.16)
    return add_delay(buf, 0.1, 0.3, 0.22)


def make_capture_fail() -> List[float]:
    dur = 0.52
    buf = [0.0] * int(dur * SAMPLE_RATE)
    pop = synth_noise(0.12, lambda t: math.exp(-t * 32.0), lp_alpha=0.58, seed=808)
    drop = synth_tone(
        0.38,
        lambda t: 420.0 * math.exp(-t * 4.8) + 120.0,
        lambda p: 0.6 * osc_tri(p) + 0.4 * osc_square(p, 0.35),
        lambda t: adsr(t, 0.38, 0.01, 0.08, 0.45, 0.16),
    )
    mix_into(buf, 0.0, pop, 0.65)
    mix_into(buf, 0.04, drop, 0.5)
    return buf


# === Progression & UI ===

def make_level_up() -> List[float]:
    dur = 1.05
    buf = [0.0] * int(dur * SAMPLE_RATE)
    seq = [
        (0.00, 65, 0.10),
        (0.09, 69, 0.10),
        (0.18, 72, 0.10),
        (0.27, 77, 0.58),
    ]
    for start, m, d in seq:
        f = note_freq(m)
        tone = synth_tone(
            d,
            lambda t, freq=f: freq,
            lambda p: 0.55 * osc_tri(p) + 0.3 * osc_sine(p * 2.0) + 0.15 * osc_square(p, 0.25),
            lambda t, dur_=d: adsr(t, dur_, 0.008, 0.05, 0.72, 0.18),
        )
        mix_into(buf, start, tone, 0.45)
    for m in (65, 69, 72, 77):
        f = note_freq(m)
        h = synth_tone(0.62, lambda t, freq=f: freq, osc_sine, lambda t: adsr(t, 0.62, 0.02, 0.1, 0.5, 0.25))
        mix_into(buf, 0.27, h, 0.18)
    return add_delay(buf, 0.09, 0.26, 0.2)


def make_heal_chime() -> List[float]:
    dur = 0.95
    buf = [0.0] * int(dur * SAMPLE_RATE)
    notes = [(0.00, 72), (0.14, 72), (0.28, 72), (0.42, 76), (0.56, 79)]
    for start, m in notes:
        f = note_freq(m)
        chime = synth_tone(
            0.38,
            lambda t, freq=f: freq,
            lambda p: 0.75 * osc_sine(p) + 0.25 * osc_sine(p * 2.0),
            lambda t: math.exp(-t * 6.5) * min(1.0, t / 0.008),
        )
        mix_into(buf, start, chime, 0.44)
    return add_delay(buf, 0.11, 0.28, 0.24)


def make_ui_select() -> List[float]:
    dur = 0.09
    buf = [0.0] * int(dur * SAMPLE_RATE)
    blip = synth_tone(
        0.075,
        lambda t: 740.0 + 180.0 * (t / 0.075),
        lambda p: 0.7 * osc_sine(p) + 0.3 * osc_tri(p),
        lambda t: adsr(t, 0.075, 0.005, 0.02, 0.4, 0.04),
    )
    mix_into(buf, 0.0, blip, 0.6)
    return buf


def make_ui_confirm() -> List[float]:
    dur = 0.20
    buf = [0.0] * int(dur * SAMPLE_RATE)
    n1 = synth_tone(0.09, lambda t: note_freq(76), lambda p: 0.65 * osc_sine(p) + 0.35 * osc_tri(p), lambda t: math.exp(-t * 22.0))
    n2 = synth_tone(0.14, lambda t: note_freq(83), lambda p: 0.65 * osc_sine(p) + 0.35 * osc_tri(p), lambda t: math.exp(-t * 16.0))
    mix_into(buf, 0.0, n1, 0.52)
    mix_into(buf, 0.055, n2, 0.62)
    return buf


def make_badge_fanfare() -> List[float]:
    dur = 2.1
    buf = [0.0] * int(dur * SAMPLE_RATE)
    # Triumphant stadium brass fanfare (G major)
    lead = [
        (0.00, 67, 0.14),
        (0.14, 71, 0.14),
        (0.28, 74, 0.14),
        (0.42, 79, 0.36),
        (0.80, 74, 0.16),
        (0.96, 79, 0.95),
    ]
    for start, m, d in lead:
        f = note_freq(m)
        t_samp = synth_tone(
            d,
            lambda t, freq=f: freq * (1.0 + 0.003 * math.sin(2.0 * math.pi * 5.2 * t)),
            lambda p: 0.5 * osc_saw(p) + 0.3 * osc_tri(p) + 0.2 * osc_sine(p * 2.0),
            lambda t, dur_=d: adsr(t, dur_, 0.015, 0.08, 0.72, 0.22),
        )
        mix_into(buf, start, t_samp, 0.42)
    # Sustained championship chord underneath final note
    for m in (43, 50, 55, 59, 62, 67):
        f = note_freq(m)
        pad = synth_tone(
            1.1,
            lambda t, freq=f: freq,
            lambda p: 0.55 * osc_tri(p) + 0.45 * osc_sine(p),
            lambda t: adsr(t, 1.1, 0.06, 0.16, 0.68, 0.4),
        )
        mix_into(buf, 0.94, pad, 0.16)
    return add_delay(buf, 0.14, 0.34, 0.28)


SOUNDS = {
    "hit_normal.wav": make_hit_normal,
    "hit_super.wav": make_hit_super,
    "hit_resist.wav": make_hit_resist,
    "mega_evolve.wav": make_mega_evolve,
    "z_move.wav": make_z_move,
    "dynamax_roar.wav": make_dynamax_roar,
    "orb_throw.wav": make_orb_throw,
    "orb_shake.wav": make_orb_shake,
    "capture_success.wav": make_capture_success,
    "capture_fail.wav": make_capture_fail,
    "level_up.wav": make_level_up,
    "heal_chime.wav": make_heal_chime,
    "ui_select.wav": make_ui_select,
    "ui_confirm.wav": make_ui_confirm,
    "badge_fanfare.wav": make_badge_fanfare,
}


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in SOUNDS.items():
        path = write_wav(name, fn())
        size = os.path.getsize(path)
        print(f"wrote {name} ({size} bytes)")
    print(f"Done: {len(SOUNDS)} audio files in {OUT_DIR}")


if __name__ == "__main__":
    main()
