#!/usr/bin/env python3
"""Procedural looping BGM synthesizer for Creatrez.

Pure Python stdlib (wave, math, struct, random) generating compact
22050 Hz 16-bit mono seamless looping WAV tracks in assets/audio/.
"""

from __future__ import annotations

import math
import os
import struct
import wave
from typing import List, Tuple

SAMPLE_RATE = 22050
REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "audio")


def note_freq(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def clamp(x: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def osc_sine(p: float) -> float:
    return math.sin(2.0 * math.pi * p)


def osc_tri(p: float) -> float:
    p = p % 1.0
    return 4.0 * abs(p - 0.5) - 1.0


def osc_saw(p: float) -> float:
    return 2.0 * (p % 1.0) - 1.0


def osc_sq(p: float, duty: float = 0.5) -> float:
    return 1.0 if (p % 1.0) < duty else -1.0


def env_plucky(t: float, dur: float, att: float = 0.01, rel: float = 0.08) -> float:
    if t < 0.0 or t >= dur:
        return 0.0
    if t < att:
        return t / max(att, 1e-5)
    rem = dur - t
    if rem < rel:
        return max(0.0, rem / max(rel, 1e-5))
    return 1.0


def mix_loop(buf: List[float], start_sec: float, dur_sec: float, freq: float,
             kind: str = "tri", gain: float = 0.15, att: float = 0.015, rel: float = 0.10) -> None:
    n_total = len(buf)
    i0 = int(start_sec * SAMPLE_RATE)
    n = int(dur_sec * SAMPLE_RATE)
    phase = 0.0
    dt = 1.0 / SAMPLE_RATE
    for k in range(n):
        t = k * dt
        phase += freq * dt
        if kind == "sine":
            s = osc_sine(phase)
        elif kind == "tri":
            s = 0.72 * osc_tri(phase) + 0.28 * osc_sine(phase * 2.0)
        elif kind == "pad":
            s = 0.55 * osc_sine(phase) + 0.30 * osc_tri(phase * 1.002) + 0.15 * osc_sine(phase * 0.5)
        elif kind == "lead":
            s = 0.45 * osc_sq(phase, 0.35) + 0.35 * osc_tri(phase) + 0.20 * osc_sine(phase * 2.0)
        elif kind == "bass":
            s = 0.65 * osc_saw(phase) + 0.35 * osc_sine(phase)
        else:
            s = osc_tri(phase)
        env = env_plucky(t, dur_sec, att, rel)
        buf[(i0 + k) % n_total] += s * env * gain


def add_drum_kick(buf: List[float], start_sec: float, gain: float = 0.32) -> None:
    n_total = len(buf)
    i0 = int(start_sec * SAMPLE_RATE)
    n = int(0.16 * SAMPLE_RATE)
    phase = 0.0
    dt = 1.0 / SAMPLE_RATE
    for k in range(n):
        t = k * dt
        f = 135.0 * math.exp(-t * 24.0) + 42.0
        phase += f * dt
        env = math.exp(-t * 18.0) * min(1.0, t / 0.004)
        buf[(i0 + k) % n_total] += osc_sine(phase) * env * gain


def add_drum_hat(buf: List[float], start_sec: float, gain: float = 0.08, seed: int = 1) -> None:
    n_total = len(buf)
    i0 = int(start_sec * SAMPLE_RATE)
    n = int(0.05 * SAMPLE_RATE)
    x = (seed * 1103515245 + 12345) & 0x7FFFFFFF
    for k in range(n):
        t = k / SAMPLE_RATE
        x = (x * 1103515245 + 12345) & 0x7FFFFFFF
        noise = (x / 0x3FFFFFFF) - 1.0
        env = math.exp(-t * 68.0)
        buf[(i0 + k) % n_total] += noise * env * gain


def write_wav(filename: str, buf: List[float]) -> str:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    m = max((abs(v) for v in buf), default=1e-6)
    scale = 0.80 / max(m, 1e-6)
    frames = bytearray()
    for v in buf:
        s = math.tanh(v * scale * 1.1) * 0.85
        frames.extend(struct.pack("<h", int(clamp(s, -1.0, 1.0) * 32767.0)))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(frames))
    return path


def build_track(bpm: float, bars: int, chords: List[Tuple[int, ...]],
                melody: List[Tuple[float, int, float]],
                bass_mode: str = "pulse", drums: bool = True,
                lead_kind: str = "lead", pad_gain: float = 0.09,
                bass_gain: float = 0.14, lead_gain: float = 0.12) -> List[float]:
    beat = 60.0 / bpm
    bar_len = beat * 4.0
    total_sec = bars * bar_len
    buf = [0.0] * int(total_sec * SAMPLE_RATE)

    for b in range(bars):
        ch = chords[b % len(chords)]
        t0 = b * bar_len
        for m in ch:
            mix_loop(buf, t0, bar_len, note_freq(m), "pad", pad_gain, att=0.06, rel=0.18)
        root = ch[0] - 12
        fifth = root + 7
        if bass_mode == "pulse":
            for i in range(8):
                n = root if i % 2 == 0 else (fifth if i == 6 else root)
                mix_loop(buf, t0 + i * beat * 0.5, beat * 0.45, note_freq(n), "bass", bass_gain, att=0.01, rel=0.05)
        elif bass_mode == "arp":
            arp_seq = [ch[0], ch[1], ch[2], ch[1]] * 2
            for i, m in enumerate(arp_seq):
                mix_loop(buf, t0 + i * beat * 0.5, beat * 0.46, note_freq(m - 12), "tri", bass_gain, att=0.015, rel=0.06)
        elif bass_mode == "walk":
            for i in range(4):
                mix_loop(buf, t0 + i * beat, beat * 0.85, note_freq(root + (0 if i < 3 else 5)), "tri", bass_gain, att=0.02, rel=0.08)

        if drums:
            for i in range(4):
                if i % 2 == 0:
                    add_drum_kick(buf, t0 + i * beat, 0.28)
                add_drum_hat(buf, t0 + i * beat + beat * 0.5, 0.06, seed=b * 10 + i)
            if bass_mode == "pulse":
                add_drum_kick(buf, t0 + beat * 2.5, 0.16)

    for start_beat, midi_n, dur_beat in melody:
        mix_loop(buf, start_beat * beat, dur_beat * beat, note_freq(midi_n),
                 lead_kind, lead_gain, att=0.015, rel=0.08)

    return buf


def make_bgm_title() -> List[float]:
    chords = [(60, 64, 67, 71), (57, 60, 64, 67), (53, 57, 60, 64), (55, 59, 62, 67)]
    mel = [
        (0, 72, 1.5), (1.5, 76, 0.5), (2, 79, 1.5), (3.5, 76, 0.5),
        (4, 74, 1.0), (5, 72, 1.0), (6, 69, 2.0),
        (8, 72, 1.5), (9.5, 74, 0.5), (10, 77, 1.5), (11.5, 76, 0.5),
        (12, 79, 1.0), (13, 74, 1.0), (14, 71, 2.0),
    ]
    return build_track(106.0, 4, chords, mel * 1, bass_mode="arp", drums=True, lead_kind="tri", pad_gain=0.10, bass_gain=0.10, lead_gain=0.14)


def make_bgm_oakhaven() -> List[float]:
    chords = [(65, 69, 72), (62, 65, 69), (67, 70, 74), (60, 64, 67)]
    mel = [
        (0, 77, 1.0), (1, 76, 0.5), (1.5, 74, 0.5), (2, 72, 1.5), (3.5, 74, 0.5),
        (4, 77, 1.0), (5, 79, 1.0), (6, 74, 2.0),
        (8, 70, 1.0), (9, 72, 1.0), (10, 74, 1.5), (11.5, 72, 0.5),
        (12, 76, 1.0), (13, 72, 1.0), (14, 69, 2.0),
    ]
    return build_track(92.0, 4, chords, mel, bass_mode="walk", drums=False, lead_kind="sine", pad_gain=0.09, bass_gain=0.10, lead_gain=0.16)


def make_bgm_wild_area() -> List[float]:
    chords = [(62, 66, 69), (59, 62, 66), (55, 59, 62), (57, 61, 64)]
    mel = [
        (0, 74, 0.75), (1, 76, 0.75), (2, 78, 1.0), (3, 74, 1.0),
        (4, 71, 1.0), (5, 74, 1.0), (6, 76, 1.5), (7.5, 74, 0.5),
        (8, 79, 1.0), (9, 78, 0.5), (9.5, 74, 0.5), (10, 71, 1.5), (11.5, 73, 0.5),
        (12, 76, 1.0), (13, 73, 1.0), (14, 69, 2.0),
    ]
    return build_track(116.0, 4, chords, mel, bass_mode="arp", drums=True, lead_kind="tri", pad_gain=0.08, bass_gain=0.12, lead_gain=0.13)


def make_bgm_stadium() -> List[float]:
    chords = [(55, 59, 62), (55, 60, 64), (55, 59, 62), (57, 62, 66)]
    mel = [
        (0, 67, 0.5), (0.5, 71, 0.5), (1, 74, 1.0), (2, 79, 1.5), (3.5, 76, 0.5),
        (4, 76, 1.0), (5, 72, 1.0), (6, 79, 2.0),
        (8, 74, 0.5), (8.5, 71, 0.5), (9, 67, 1.0), (10, 74, 1.5), (11.5, 76, 0.5),
        (12, 78, 1.0), (13, 74, 1.0), (14, 79, 2.0),
    ]
    return build_track(128.0, 4, chords, mel, bass_mode="pulse", drums=True, lead_kind="lead", pad_gain=0.09, bass_gain=0.14, lead_gain=0.11)


def make_bgm_battle_wild() -> List[float]:
    chords = [(57, 60, 64), (53, 57, 60), (55, 59, 62), (52, 55, 59)]
    mel = [
        (0, 69, 0.5), (0.5, 72, 0.5), (1, 76, 0.5), (1.5, 74, 0.5), (2, 72, 1.0), (3, 69, 1.0),
        (4, 65, 0.5), (4.5, 69, 0.5), (5, 72, 0.5), (5.5, 76, 0.5), (6, 74, 1.5), (7.5, 72, 0.5),
        (8, 71, 0.5), (8.5, 74, 0.5), (9, 79, 1.0), (10, 76, 1.0), (11, 74, 1.0),
        (12, 76, 0.5), (12.5, 74, 0.5), (13, 71, 1.0), (14, 69, 2.0),
    ]
    return build_track(142.0, 4, chords, mel, bass_mode="pulse", drums=True, lead_kind="lead", pad_gain=0.07, bass_gain=0.15, lead_gain=0.12)


def make_bgm_battle_gym() -> List[float]:
    chords = [(52, 55, 59), (48, 52, 55), (50, 54, 57), (51, 54, 59)]
    mel = [
        (0, 76, 0.5), (0.5, 71, 0.5), (1, 76, 0.5), (1.5, 79, 0.5), (2, 78, 1.0), (3, 76, 1.0),
        (4, 72, 0.5), (4.5, 76, 0.5), (5, 79, 1.0), (6, 76, 1.0), (7, 74, 1.0),
        (8, 74, 0.5), (8.5, 69, 0.5), (9, 74, 0.5), (9.5, 78, 0.5), (10, 76, 1.0), (11, 74, 1.0),
        (12, 75, 0.5), (12.5, 78, 0.5), (13, 83, 1.5), (14.5, 79, 1.5),
    ]
    return build_track(148.0, 4, chords, mel, bass_mode="pulse", drums=True, lead_kind="lead", pad_gain=0.08, bass_gain=0.16, lead_gain=0.13)


def make_bgm_battle_finale() -> List[float]:
    chords = [(50, 53, 57), (46, 50, 53), (48, 52, 55), (45, 49, 52)]
    mel = [
        (0, 74, 0.5), (0.5, 77, 0.5), (1, 81, 0.5), (1.5, 86, 0.5), (2, 85, 1.0), (3, 81, 1.0),
        (4, 77, 0.5), (4.5, 82, 0.5), (5, 86, 1.0), (6, 82, 1.0), (7, 81, 1.0),
        (8, 79, 0.5), (8.5, 84, 0.5), (9, 88, 1.0), (10, 84, 1.0), (11, 81, 1.0),
        (12, 81, 0.5), (12.5, 85, 0.5), (13, 88, 1.0), (14, 86, 2.0),
    ]
    return build_track(154.0, 4, chords, mel, bass_mode="pulse", drums=True, lead_kind="lead", pad_gain=0.09, bass_gain=0.17, lead_gain=0.14)


TRACKS = {
    "bgm_title.wav": make_bgm_title,
    "bgm_oakhaven.wav": make_bgm_oakhaven,
    "bgm_wild_area.wav": make_bgm_wild_area,
    "bgm_stadium.wav": make_bgm_stadium,
    "bgm_battle_wild.wav": make_bgm_battle_wild,
    "bgm_battle_gym.wav": make_bgm_battle_gym,
    "bgm_battle_finale.wav": make_bgm_battle_finale,
}


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in TRACKS.items():
        path = write_wav(name, fn())
        print(f"wrote {name} ({os.path.getsize(path)} B)")
    print(f"Done: {len(TRACKS)} BGM tracks in {OUT_DIR}")


if __name__ == "__main__":
    main()
