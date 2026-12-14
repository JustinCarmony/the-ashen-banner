#!/usr/bin/env python3
"""
The Ashen Banner — 32-bit PS1 JRPG Orchestral Audio Synthesizer & Pipeline
Inspired by Miki Higashino's Suikoden II score.

Generates:
  - 40 seamlessly loopable stereo OGG BGM tracks (assets/audio/bgm/*.ogg)
  - 55 crisp stereo OGG RPG SFX (assets/audio/sfx/*.ogg)
  - data/audio/manifest.json

Usage:
  python3 tools/audio_pipeline.py --generate
  python3 tools/audio_pipeline.py --verify
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import math
import os
import re
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Callable

import numpy as np
from scipy import signal

# ---------------------------------------------------------------------------
# Constants & Paths
# ---------------------------------------------------------------------------
ROOT = Path(__file__).resolve().parent.parent
BGM_DIR = ROOT / "assets" / "audio" / "bgm"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MANIFEST_PATH = ROOT / "data" / "audio" / "manifest.json"

SR = 44100
TWO_PI = 2.0 * np.pi

BGM_IDS = [
    "bgm_title",
    "bgm_prologue_lanterns",
    "bgm_overworld",
    "bgm_overworld_war",
    "bgm_castle_t1",
    "bgm_castle_t2",
    "bgm_castle_t3",
    "bgm_castle_t4",
    "bgm_town_peaceful",
    "bgm_port_sunhaven",
    "bgm_senate_city",
    "bgm_highland_frost",
    "bgm_abbey_choir",
    "bgm_tavern_dice",
    "bgm_cooking_showdown",
    "bgm_dungeon_ruins",
    "bgm_dungeon_cavern",
    "bgm_dungeon_marsh",
    "bgm_imperial_palace",
    "bgm_battle_normal",
    "bgm_battle_boss",
    "bgm_battle_raid_vanguard",
    "bgm_duel_oath",
    "bgm_war_drums",
    "bgm_war_desperate",
    "bgm_theme_soren",
    "bgm_theme_liora",
    "bgm_tragedy",
    "bgm_hope_reunion",
    "bgm_final_boss",
    "bgm_victory",
    "bgm_gameover",
    "bgm_true_ending",
    "bgm_epilogue_108",
    "bgm_willow_shrine_memory",
    "bgm_malakor_theme",
    "bgm_elena_war_room",
    "bgm_cinderpeak_forge",
    "bgm_sunhaven_tavern",
    "bgm_superboss_dragon",
]

SFX_IDS = [
    "sfx_cursor",
    "sfx_confirm",
    "sfx_cancel",
    "sfx_error",
    "sfx_menu_open",
    "sfx_page_turn",
    "sfx_save_chime",
    "sfx_coin",
    "sfx_equip",
    "sfx_level_up",
    "sfx_star_recruited",
    "sfx_castle_upgrade",
    "sfx_chest_open",
    "sfx_door_open",
    "sfx_footstep_grass",
    "sfx_footstep_stone",
    "sfx_text_blip",
    "sfx_sword_slash",
    "sfx_heavy_strike",
    "sfx_spear_thrust",
    "sfx_bow_shoot",
    "sfx_arrow_hit",
    "sfx_claw_swipe",
    "sfx_staff_hit",
    "sfx_crit_hit",
    "sfx_miss_whoosh",
    "sfx_block_clang",
    "sfx_enemy_death",
    "sfx_flee",
    "sfx_unite_activate",
    "sfx_potion_drink",
    "sfx_buff_up",
    "sfx_debuff_down",
    "sfx_rune_cast",
    "sfx_magic_fire",
    "sfx_magic_water",
    "sfx_magic_lightning",
    "sfx_magic_earth",
    "sfx_magic_wind",
    "sfx_magic_heal",
    "sfx_magic_light",
    "sfx_magic_dark",
    "sfx_true_rune_ember",
    "sfx_true_rune_crown",
    "sfx_duel_clash",
    "sfx_duel_parry",
    "sfx_duel_wild",
    "sfx_war_horn",
    "sfx_cavalry_charge",
    "sfx_arrow_volley",
    "sfx_unit_march",
    "sfx_anvil_hammer",
    "sfx_dice_roll",
    "sfx_cooking_sizzle",
    "sfx_judge_bell",
]

# ---------------------------------------------------------------------------
# Music Theory Helpers
# ---------------------------------------------------------------------------
_NOTE_MAP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
_NOTE_RE = re.compile(r"^([A-Ga-g])([#b]?)(-?\d)$")


def note_to_midi(name: str | int) -> int:
    if isinstance(name, int):
        return name
    m = _NOTE_RE.match(name.strip())
    if not m:
        raise ValueError(f"Invalid note name: {name!r}")
    base = _NOTE_MAP[m.group(1).upper()]
    acc = 1 if m.group(2) == "#" else (-1 if m.group(2) == "b" else 0)
    octv = int(m.group(3))
    return (octv + 1) * 12 + base + acc


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def note_to_hz(name: str | int) -> float:
    return midi_to_hz(note_to_midi(name))


def chord_notes(root: str, quality: str = "maj") -> list[int]:
    r = note_to_midi(root)
    intervals = {
        "maj": [0, 4, 7],
        "min": [0, 3, 7],
        "dim": [0, 3, 6],
        "aug": [0, 4, 8],
        "sus2": [0, 2, 7],
        "sus4": [0, 5, 7],
        "maj7": [0, 4, 7, 11],
        "min7": [0, 3, 7, 10],
        "dom7": [0, 4, 7, 10],
        "add9": [0, 4, 7, 14],
        "min9": [0, 3, 7, 14],
        "5": [0, 7, 12],
        "dim7": [0, 3, 6, 9],
        "m7b5": [0, 3, 6, 10],
    }
    return [r + i for i in intervals[quality]]


def parse_chord(symbol: str, base_oct: int = 3) -> tuple[int, list[int]]:
    """Parse chord symbol like 'Dm', 'F', 'Bb', 'C#m7', 'Gsus4', 'A7', 'Edim', 'Dm/F'."""
    bass_override = None
    if "/" in symbol:
        symbol, bass_str = symbol.split("/", 1)
        bass_override = note_to_midi(f"{bass_str}{base_oct - 1}")
    m = re.match(r"^([A-G][#b]?)(.*)$", symbol.strip())
    if not m:
        raise ValueError(f"Invalid chord: {symbol!r}")
    root_name, qual_str = m.group(1), m.group(2)
    qmap = {
        "": "maj",
        "m": "min",
        "min": "min",
        "dim": "dim",
        "dim7": "dim7",
        "aug": "aug",
        "sus2": "sus2",
        "sus4": "sus4",
        "maj7": "maj7",
        "m7": "min7",
        "7": "dom7",
        "add9": "add9",
        "m9": "min9",
        "5": "5",
        "m7b5": "m7b5",
    }
    q = qmap.get(qual_str, "maj")
    notes = chord_notes(f"{root_name}{base_oct}", q)
    # Keep chord voicing warmly centered around C3..G4
    voiced = []
    for n in notes:
        while n > 67:
            n -= 12
        while n < 48:
            n += 12
        voiced.append(n)
    voiced.sort()
    bass = bass_override if bass_override is not None else (note_to_midi(f"{root_name}{base_oct - 1}"))
    while bass > 50:
        bass -= 12
    while bass < 34:
        bass += 12
    return bass, voiced


# ---------------------------------------------------------------------------
# DSP Primitives & Filters
# ---------------------------------------------------------------------------
def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    nyq = SR * 0.5
    wn = float(np.clip(cutoff / nyq, 0.001, 0.96))
    sos = signal.butter(order, wn, btype="low", output="sos")
    return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    nyq = SR * 0.5
    wn = float(np.clip(cutoff / nyq, 0.001, 0.96))
    sos = signal.butter(order, wn, btype="high", output="sos")
    return signal.sosfilt(sos, x)


def bandpass(x: np.ndarray, low_hz: float, high_hz: float, order: int = 2) -> np.ndarray:
    nyq = SR * 0.5
    lo = float(np.clip(low_hz / nyq, 0.001, 0.94))
    hi = float(np.clip(high_hz / nyq, lo + 0.002, 0.96))
    sos = signal.butter(order, [lo, hi], btype="band", output="sos")
    return signal.sosfilt(sos, x)


def peaking_eq(x: np.ndarray, freq: float, q: float, gain_db: float) -> np.ndarray:
    if abs(gain_db) < 0.05:
        return x
    A = 10.0 ** (gain_db / 40.0)
    w0 = TWO_PI * min(freq, SR * 0.45) / SR
    alpha = math.sin(w0) / (2.0 * max(q, 0.1))
    cosw0 = math.cos(w0)
    b0 = 1.0 + alpha * A
    b1 = -2.0 * cosw0
    b2 = 1.0 - alpha * A
    a0 = 1.0 + alpha / A
    a1 = -2.0 * cosw0
    a2 = 1.0 - alpha / A
    b = np.array([b0 / a0, b1 / a0, b2 / a0], dtype=np.float64)
    a = np.array([1.0, a1 / a0, a2 / a0], dtype=np.float64)
    return signal.lfilter(b, a, x)


def adsr_env(n: int, attack: float, decay: float, sustain: float, release: float, note_dur: float) -> np.ndarray:
    """Smooth musical ADSR envelope with cosine-curved attack/release to eliminate clicks."""
    t = np.arange(n, dtype=np.float64) / SR
    env = np.zeros(n, dtype=np.float64)
    a_end = max(attack, 0.002)
    d_end = a_end + max(decay, 0.002)
    rel_start = max(note_dur, a_end)
    rel_len = max(release, 0.008)

    # Attack (smooth half-sine curve)
    m_a = t < a_end
    env[m_a] = 0.5 * (1.0 - np.cos(np.pi * t[m_a] / a_end))

    # Decay
    m_d = (t >= a_end) & (t < d_end)
    if np.any(m_d):
        frac = (t[m_d] - a_end) / (d_end - a_end)
        env[m_d] = sustain + (1.0 - sustain) * np.exp(-3.5 * frac)

    # Sustain
    m_s = (t >= d_end) & (t < rel_start)
    env[m_s] = sustain

    # Release
    m_r = t >= rel_start
    if np.any(m_r):
        # Value at rel_start
        if rel_start < a_end:
            v0 = 0.5 * (1.0 - math.cos(math.pi * rel_start / a_end))
        elif rel_start < d_end:
            v0 = sustain + (1.0 - sustain) * math.exp(-3.5 * (rel_start - a_end) / (d_end - a_end))
        else:
            v0 = sustain
        frac = np.clip((t[m_r] - rel_start) / rel_len, 0.0, 1.0)
        env[m_r] = v0 * (0.5 * (1.0 + np.cos(np.pi * frac)))

    return env


def bandlimited_saw(phase: np.ndarray, freq: float, max_harm: int = 12) -> np.ndarray:
    """Warm band-limited additive sawtooth (zero aliasing, rich acoustic overtones)."""
    limit = min(max_harm, int((SR * 0.42) / max(freq, 20.0)))
    limit = max(limit, 1)
    out = np.zeros_like(phase)
    for k in range(1, limit + 1):
        # Gentle high-harmonic rolloff for warm acoustic string/brass character
        weight = (1.0 / k) * (0.94 ** (k - 1))
        out += weight * np.sin(k * phase)
    return out * 0.62


def make_vibrato_phase(t: np.ndarray, freq: float, rate: float = 5.4, depth_cents: float = 12.0, delay: float = 0.18) -> np.ndarray:
    ramp = np.clip((t - delay) / max(delay * 1.4, 0.12), 0.0, 1.0)
    ramp = ramp * ramp * (3.0 - 2.0 * ramp)  # smoothstep
    lfo = ramp * (depth_cents / 1200.0) * np.log(2.0) * np.sin(TWO_PI * rate * t)
    inst_freq = freq * (1.0 + lfo)
    return np.cumsum(TWO_PI * inst_freq / SR)


# ---------------------------------------------------------------------------
# Warm 32-bit JRPG Orchestral Instruments
# ---------------------------------------------------------------------------
def synth_strings_pad(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Lush bowed string ensemble (detuned band-limited saws + delayed vibrato + warm body LP)."""
    rel = 0.48
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros(n, dtype=np.float64)
    detunes = (-9.5, -3.2, 3.8, 10.2)
    for i, c in enumerate(detunes):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = make_vibrato_phase(t, f_i, rate=5.0 + 0.25 * i, depth_cents=10.5, delay=0.22) + rng.uniform(0, TWO_PI)
        out += bandlimited_saw(ph, f_i, max_harm=10)
    out /= len(detunes)
    # Add warm fundamental sine reinforcement
    out += 0.28 * np.sin(TWO_PI * freq * t + rng.uniform(0, TWO_PI))
    cutoff = min(2800.0, max(1100.0, freq * 5.0))
    out = lowpass(out, cutoff, order=2)
    out = peaking_eq(out, 320.0, 1.0, 2.5)
    env = adsr_env(n, attack=min(0.28, dur * 0.45), decay=0.25, sustain=0.82, release=rel, note_dur=dur)
    return out * env * vel * 0.55


def synth_strings_lead(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Expressive solo/section violin lead with rosin attack, vibrato, and singing upper-mid presence."""
    rel = 0.26
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros(n, dtype=np.float64)
    for i, c in enumerate((-5.5, 0.0, 6.0)):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = make_vibrato_phase(t, f_i, rate=5.7 + 0.15 * i, depth_cents=16.0, delay=0.12) + rng.uniform(0, TWO_PI)
        out += bandlimited_saw(ph, f_i, max_harm=13)
    out /= 3.0
    # Subtle bow rosin noise at attack
    rosin = bandpass(rng.standard_normal(n), 1800.0, 4800.0) * np.exp(-t / 0.045) * 0.08
    out = lowpass(out + rosin, min(4200.0, max(1800.0, freq * 6.5)), order=2)
    out = peaking_eq(out, 950.0, 1.3, 2.0)
    env = adsr_env(n, attack=min(0.075, dur * 0.25), decay=0.14, sustain=0.86, release=rel, note_dur=dur)
    return out * env * vel * 0.62


def synth_cello(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Warm wooden cello / double-bass ensemble."""
    rel = 0.34
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros(n, dtype=np.float64)
    for c in (-4.5, 4.5):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = make_vibrato_phase(t, f_i, rate=4.6, depth_cents=8.0, delay=0.2) + rng.uniform(0, TWO_PI)
        out += bandlimited_saw(ph, f_i, max_harm=9)
    out = out * 0.5 + 0.45 * np.sin(TWO_PI * freq * t)
    out = lowpass(out, min(1400.0, max(420.0, freq * 5.2)), order=2)
    out = peaking_eq(out, 180.0, 1.1, 3.0)
    env = adsr_env(n, attack=min(0.09, dur * 0.3), decay=0.18, sustain=0.85, release=rel, note_dur=dur)
    return out * env * vel * 0.72


def synth_solo_cello(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Expressive, devastating solo cello with wooden singing resonance, rosin bow onset, and deep vibrato."""
    rel = 0.38
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    # Gentle expressive bow pitch bloom into the note
    scoop = 1.0 - 0.008 * np.exp(-t / 0.035)
    out = np.zeros(n, dtype=np.float64)
    for i, c in enumerate((-2.8, 2.8)):
        f_i = freq * (2.0 ** (c / 1200.0))
        ramp = np.clip((t - 0.14) / 0.22, 0.0, 1.0)
        ramp = ramp * ramp * (3.0 - 2.0 * ramp)
        vib = 1.0 + ramp * (15.0 / 1200.0) * np.log(2.0) * np.sin(TWO_PI * (5.05 + 0.12 * i) * t)
        ph = np.cumsum(TWO_PI * f_i * scoop * vib / SR) + rng.uniform(0, TWO_PI)
        out += bandlimited_saw(ph, f_i, max_harm=12)
    out = out * 0.52 + 0.32 * np.sin(TWO_PI * freq * t + rng.uniform(0, TWO_PI))
    # Subtle warm bow rosin texture at attack and gentle sustain breath
    rosin = bandpass(rng.standard_normal(n), 1200.0, 3600.0) * (0.09 * np.exp(-t / 0.055) + 0.014)
    out = lowpass(out + rosin, min(2500.0, max(780.0, freq * 6.2)), order=2)
    out = peaking_eq(out, 255.0, 1.15, 3.2)
    out = peaking_eq(out, 780.0, 1.40, 2.5)
    env = adsr_env(n, attack=min(0.11, dur * 0.28), decay=0.18, sustain=0.86, release=rel, note_dur=dur)
    return out * env * vel * 0.70


def synth_strings_tremolo(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Tense orchestral bowed tremolando strings for dramatic suspense, duels, and dark villains."""
    rel = 0.28
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros(n, dtype=np.float64)
    for i, c in enumerate((-6.8, 0.0, 7.2)):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = make_vibrato_phase(t, f_i, rate=6.1 + 0.2 * i, depth_cents=9.0, delay=0.10) + rng.uniform(0, TWO_PI)
        out += bandlimited_saw(ph, f_i, max_harm=11)
    out /= 3.0
    # Rapid organic bowed tremolando amplitude modulation (dual-rate for natural ensemble shimmer)
    p1 = rng.uniform(0, TWO_PI)
    p2 = rng.uniform(0, TWO_PI)
    trem = 0.68 + 0.22 * np.sin(TWO_PI * 11.4 * t + p1) + 0.10 * np.sin(TWO_PI * 16.9 * t + p2)
    rosin = bandpass(rng.standard_normal(n), 1900.0, 5200.0) * (0.032 + 0.025 * np.abs(np.sin(TWO_PI * 11.4 * t + p1)))
    out = lowpass((out * trem) + rosin, min(3800.0, max(1400.0, freq * 5.8)), order=2)
    out = peaking_eq(out, 1150.0, 1.2, 1.8)
    env = adsr_env(n, attack=min(0.09, dur * 0.30), decay=0.14, sustain=0.85, release=rel, note_dur=dur)
    return out * env * vel * 0.50


def synth_flute(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Celtic wooden flute: soft harmonic sine/tri, chiff breath attack, warm singing vibrato."""
    rel = 0.24
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    # Gentle pitch scoop into the note (classic Celtic flute ornamentation)
    scoop = 1.0 - 0.014 * np.exp(-t / 0.022)
    ramp = np.clip((t - 0.14) / 0.18, 0.0, 1.0)
    vib = 1.0 + ramp * (15.0 / 1200.0) * np.log(2.0) * np.sin(TWO_PI * 5.5 * t)
    ph = np.cumsum(TWO_PI * freq * scoop * vib / SR)

    tone = (
        1.00 * np.sin(ph)
        + 0.24 * np.sin(2.0 * ph + 0.2)
        + 0.07 * np.sin(3.0 * ph)
        + 0.025 * np.sin(4.0 * ph)
    )
    # Airy chiff + continuous soft breath floor
    noise = rng.standard_normal(n)
    breath_bp = bandpass(noise, max(600.0, freq * 0.8), min(6500.0, freq * 4.5), order=2)
    breath_env = 0.26 * np.exp(-t / 0.055) + 0.045
    out = tone + breath_bp * breath_env
    out = lowpass(out, min(5200.0, freq * 6.0), order=2)
    env = adsr_env(n, attack=min(0.055, dur * 0.25), decay=0.12, sustain=0.84, release=rel, note_dur=dur)
    return out * env * vel * 0.52


def synth_karplus(
    freq: float,
    dur: float,
    vel: float,
    rng: np.random.Generator,
    decay: float = 0.9965,
    pluck_pos: float = 0.25,
    brightness: float = 0.55,
    body_hz: float = 280.0,
) -> np.ndarray:
    """Fast vectorized Karplus-Strong physical modeling for harp, lute, harpsichord, and pizzicato."""
    total_dur = max(dur + 0.75, 0.5)
    n = int(total_dur * SR)
    period_f = SR / max(freq, 40.0)
    N = max(int(round(period_f)), 4)

    # Initial pluck excitation: smoothed noise shaped by pluck position comb filter
    exc = rng.uniform(-1.0, 1.0, N)
    # Soften initial pluck according to brightness
    if brightness < 0.95:
        alpha = float(np.clip(brightness, 0.12, 0.95))
        for _ in range(2):
            exc = alpha * exc + (1.0 - alpha) * np.roll(exc, 1)
    # Comb filter for pluck position along string
    p_shift = max(1, int(N * pluck_pos))
    exc = exc - 0.55 * np.roll(exc, p_shift)
    exc -= np.mean(exc)
    peak = np.max(np.abs(exc))
    if peak > 1e-6:
        exc /= peak

    # Block-vectorized Karplus-Strong string waveguide (runs in <0.5ms per note!)
    n_blocks = (n + N - 1) // N
    out = np.empty(n_blocks * N, dtype=np.float64)
    buf = exc.copy()
    # Adjust per-period decay so high notes don't vanish too quickly and low notes stay controlled
    eff_decay = decay ** (N / 120.0)
    eff_decay = float(np.clip(eff_decay, 0.90, 0.9975))
    b_lo = 0.5 * eff_decay
    b_hi = 0.5 * eff_decay
    for b in range(n_blocks):
        out[b * N : (b + 1) * N] = buf
        # Low-pass string damping: average adjacent samples
        buf = b_lo * buf + b_hi * np.roll(buf, 1)
    out = out[:n]

    # Subtle wooden soundboard body resonance
    out = peaking_eq(out, body_hz, 1.4, 3.0)
    # Smooth fade-out tail
    t = np.arange(n, dtype=np.float64) / SR
    fade_start = dur + 0.35
    fade = np.where(t > fade_start, np.clip(1.0 - (t - fade_start) / 0.4, 0.0, 1.0), 1.0)
    # Tiny 2ms de-click onset
    onset = np.clip(t / 0.0025, 0.0, 1.0)
    return out * fade * onset * vel * 0.56


def synth_harp(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    return synth_karplus(freq, dur, vel, rng, decay=0.9968, pluck_pos=0.35, brightness=0.45, body_hz=260.0)


def synth_lute(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    return synth_karplus(freq, dur, vel, rng, decay=0.992, pluck_pos=0.22, brightness=0.62, body_hz=340.0) * 0.95


def synth_harpsichord(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    base = synth_karplus(freq, dur, vel, rng, decay=0.991, pluck_pos=0.12, brightness=0.88, body_hz=680.0)
    octv = synth_karplus(freq * 2.0, dur, vel * 0.32, rng, decay=0.985, pluck_pos=0.14, brightness=0.82, body_hz=1200.0)
    m = min(len(base), len(octv))
    return (base[:m] + octv[:m]) * 0.78


def synth_pizzicato(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    sig = synth_karplus(freq, min(dur, 0.25), vel, rng, decay=0.962, pluck_pos=0.42, brightness=0.32, body_hz=220.0)
    return lowpass(sig, min(2200.0, freq * 5.0), order=2) * 1.15


def synth_brass_horn(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Warm orchestral French horn using Chowning FM brass bloom + warm lowpass."""
    rel = 0.30
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    ph = make_vibrato_phase(t, freq, rate=4.8, depth_cents=8.0, delay=0.25) + rng.uniform(0, TWO_PI)
    # FM index blooms smoothly during attack -> warm heroic brass swell
    idx_env = adsr_env(n, attack=min(0.11, dur * 0.35), decay=0.18, sustain=0.65, release=rel, note_dur=dur)
    mod_idx = 0.4 + 2.4 * vel * idx_env
    fm1 = np.sin(ph + mod_idx * np.sin(ph))
    ph2 = make_vibrato_phase(t, freq * 1.0022, rate=4.9, depth_cents=7.5, delay=0.27) + rng.uniform(0, TWO_PI)
    fm2 = np.sin(ph2 + (mod_idx * 0.85) * np.sin(ph2))
    out = 0.55 * fm1 + 0.45 * fm2
    out = lowpass(out, min(2400.0, max(900.0, freq * 4.8)), order=2)
    out = peaking_eq(out, 420.0, 1.1, 2.5)
    env = adsr_env(n, attack=min(0.085, dur * 0.3), decay=0.15, sustain=0.84, release=rel, note_dur=dur)
    return out * env * vel * 0.56


def synth_trumpet(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Heroic bright orchestral trumpet for fanfares, war marches, and boss themes."""
    rel = 0.22
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    ph = make_vibrato_phase(t, freq, rate=5.6, depth_cents=12.0, delay=0.15)
    idx_env = adsr_env(n, attack=0.045, decay=0.12, sustain=0.72, release=rel, note_dur=dur)
    mod_idx = 0.7 + 3.1 * vel * idx_env
    out = np.sin(ph + mod_idx * np.sin(ph))
    out = lowpass(out, min(4200.0, max(1600.0, freq * 6.5)), order=2)
    out = peaking_eq(out, 1100.0, 1.3, 2.5)
    env = adsr_env(n, attack=0.035, decay=0.10, sustain=0.86, release=rel, note_dur=dur)
    return out * env * vel * 0.50


def synth_celesta(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Crystalline celesta / music-box bell with felt mallet attack."""
    rel = 0.95
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    partials = [(1.0, 1.0, 1.4), (2.0, 0.38, 2.5), (3.004, 0.16, 4.0), (5.404, 0.08, 6.5)]
    out = np.zeros(n, dtype=np.float64)
    for ratio, amp, dec in partials:
        if freq * ratio < SR * 0.44:
            out += amp * np.sin(TWO_PI * freq * ratio * t + rng.uniform(0, 0.4)) * np.exp(-t * dec)
    # Soft felt mallet click
    mallet = lowpass(rng.standard_normal(n), 3200.0) * np.exp(-t / 0.005) * 0.12
    onset = np.clip(t / 0.004, 0.0, 1.0)
    tail = np.clip((n - np.arange(n)) / (0.08 * SR), 0.0, 1.0)
    return (out + mallet) * onset * tail * vel * 0.44


def synth_bell(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Deep cathedral bronze bell with authentic inharmonic partials."""
    rel = 1.8
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    partials = [
        (0.5, 0.45, 0.65),
        (1.0, 1.00, 0.95),
        (1.183, 0.55, 1.35),
        (1.506, 0.35, 1.80),
        (2.0, 0.42, 2.20),
        (2.756, 0.22, 3.10),
    ]
    out = np.zeros(n, dtype=np.float64)
    for ratio, amp, dec in partials:
        if freq * ratio < SR * 0.44:
            out += amp * np.sin(TWO_PI * freq * ratio * t) * np.exp(-t * dec)
    onset = np.clip(t / 0.006, 0.0, 1.0)
    tail = np.clip((n - np.arange(n)) / (0.15 * SR), 0.0, 1.0)
    return out * onset * tail * vel * 0.40


def synth_organ(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Cathedral pipe organ (16', 8', 4', 2-2/3', 2' stops with subtle wind-chest warmth)."""
    rel = 0.32
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    stops = [(0.5, 0.42), (1.0, 0.95), (2.0, 0.52), (3.0, 0.24), (4.0, 0.18), (6.0, 0.08)]
    out = np.zeros(n, dtype=np.float64)
    for ratio, amp in stops:
        f_s = freq * ratio
        if f_s < SR * 0.42:
            # Tiny detune per pipe rank
            det = 1.0 + rng.uniform(-0.0012, 0.0012)
            out += amp * np.sin(TWO_PI * f_s * det * t + rng.uniform(0, TWO_PI))
    out = lowpass(out, min(3600.0, max(1200.0, freq * 7.5)), order=2)
    env = adsr_env(n, attack=0.055, decay=0.08, sustain=0.92, release=rel, note_dur=dur)
    return out * env * vel * 0.38


def synth_choir(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """PS1-style cathedral choir pad ('Ooh/Ah' vocal formants via parallel bandpass filters)."""
    rel = 0.55
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    src = np.zeros(n, dtype=np.float64)
    for i, c in enumerate((-11.0, -3.5, 4.0, 11.5)):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = make_vibrato_phase(t, f_i, rate=4.8 + 0.3 * i, depth_cents=14.0, delay=0.22) + rng.uniform(0, TWO_PI)
        src += bandlimited_saw(ph, f_i, max_harm=12)
    src /= 4.0
    # Blend 'Ooh' & 'Ah' vocal formants (F1 ~ 460Hz, F2 ~ 920Hz, F3 ~ 2500Hz)
    f1 = bandpass(src, 320.0, 620.0, order=2) * 1.15
    f2 = bandpass(src, 780.0, 1180.0, order=2) * 0.85
    f3 = bandpass(src, 2200.0, 2900.0, order=2) * 0.32
    out = f1 + f2 + f3 + 0.25 * np.sin(TWO_PI * freq * t)
    env = adsr_env(n, attack=min(0.32, dur * 0.45), decay=0.20, sustain=0.85, release=rel, note_dur=dur)
    return out * env * vel * 0.65


def synth_accordion(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Warm Mediterranean musette accordion — classic Suikoden II town/port/tavern sound!"""
    rel = 0.16
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    out = np.zeros(n, dtype=np.float64)
    # Classic musette double-reed detuning
    for c in (-9.0, 0.0, 9.5):
        f_i = freq * (2.0 ** (c / 1200.0))
        ph = TWO_PI * f_i * t + rng.uniform(0, TWO_PI)
        # Reedy odd+even spectrum
        out += bandlimited_saw(ph, f_i, max_harm=11)
    out /= 3.0
    out = lowpass(out, min(3200.0, max(1200.0, freq * 5.8)), order=2)
    out = peaking_eq(out, 720.0, 1.2, 3.0)
    env = adsr_env(n, attack=0.032, decay=0.08, sustain=0.88, release=rel, note_dur=dur)
    return out * env * vel * 0.48


def synth_oboe(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Expressive pastoral double-reed oboe with singing nasal formant and poised vibrato."""
    rel = 0.22
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    ph = make_vibrato_phase(t, freq, rate=5.3, depth_cents=12.5, delay=0.14)
    # Double-reed harmonic profile: strong 2nd, 3rd, 4th partials around 1100-2600Hz
    harm_weights = (0.58, 1.00, 0.92, 0.70, 0.46, 0.30, 0.18, 0.10, 0.05)
    out = np.zeros(n, dtype=np.float64)
    for k, w in enumerate(harm_weights, start=1):
        if freq * k < SR * 0.42:
            out += w * np.sin(k * ph)
    # Subtle reed onset chiff
    chiff = bandpass(rng.standard_normal(n), 1100.0, 3200.0) * np.exp(-t / 0.025) * 0.07
    out = lowpass(out + chiff, min(4600.0, max(1800.0, freq * 6.5)), order=2)
    out = peaking_eq(out, 1350.0, 1.5, 3.8)
    out = peaking_eq(out, 2650.0, 1.8, 2.2)
    env = adsr_env(n, attack=min(0.050, dur * 0.24), decay=0.14, sustain=0.84, release=rel, note_dur=dur)
    return out * env * vel * 0.44


def synth_mandolin(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Sunlit Mediterranean double-course mandolin with crisp plectrum shimmer."""
    c1 = synth_karplus(freq, dur, vel, rng, decay=0.9925, pluck_pos=0.17, brightness=0.76, body_hz=440.0)
    c2 = synth_karplus(freq * (2.0 ** (5.5 / 1200.0)), dur, vel * 0.84, rng, decay=0.9915, pluck_pos=0.19, brightness=0.72, body_hz=460.0)
    m = min(len(c1), len(c2))
    out = (c1[:m] + c2[:m]) * 0.62
    return peaking_eq(out, 1650.0, 1.3, 2.4)


def synth_low_brass(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    """Menacing contrabass trombone / orchestral tuba ensemble with dark brass growl."""
    rel = 0.34
    n = int((dur + rel) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    ph1 = make_vibrato_phase(t, freq, rate=4.1, depth_cents=6.0, delay=0.28) + rng.uniform(0, TWO_PI)
    ph2 = make_vibrato_phase(t, freq * 1.0030, rate=4.2, depth_cents=6.0, delay=0.30) + rng.uniform(0, TWO_PI)
    idx_env = adsr_env(n, attack=min(0.10, dur * 0.32), decay=0.18, sustain=0.76, release=rel, note_dur=dur)
    mod_idx = 0.9 + 3.2 * vel * idx_env
    fm1 = np.sin(ph1 + mod_idx * np.sin(ph1))
    fm2 = np.sin(ph2 + (mod_idx * 0.90) * np.sin(ph2))
    sub = 0.40 * np.sin(ph1 * 0.5) if freq > 82.0 else 0.35 * np.sin(ph1)
    out = 0.48 * fm1 + 0.42 * fm2 + sub
    out = np.tanh(out * 1.15)
    out = lowpass(out, min(1650.0, max(580.0, freq * 5.2)), order=2)
    out = peaking_eq(out, 230.0, 1.0, 3.2)
    env = adsr_env(n, attack=min(0.08, dur * 0.28), decay=0.16, sustain=0.86, release=rel, note_dur=dur)
    return out * env * vel * 0.64


# ---------------------------------------------------------------------------
# Percussion Synthesizers
# ---------------------------------------------------------------------------
def synth_timpani(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    n = int(max(dur, 0.85) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    pitch = freq * (1.0 + 0.12 * np.exp(-t / 0.035))
    ph = np.cumsum(TWO_PI * pitch / SR)
    body = (
        1.00 * np.sin(ph) * np.exp(-t * 3.0)
        + 0.42 * np.sin(1.504 * ph) * np.exp(-t * 5.2)
        + 0.22 * np.sin(1.985 * ph) * np.exp(-t * 7.5)
    )
    mallet = lowpass(rng.standard_normal(n), 420.0) * np.exp(-t / 0.012) * 0.45
    out = np.tanh((body + mallet) * 1.15)
    onset = np.clip(t / 0.003, 0.0, 1.0)
    return out * onset * vel * 0.78


def synth_taiko(freq: float, dur: float, vel: float, rng: np.random.Generator) -> np.ndarray:
    n = int(max(dur, 0.65) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = max(freq, 55.0)
    pitch = f0 * (1.0 + 0.75 * np.exp(-t / 0.025))
    ph = np.cumsum(TWO_PI * pitch / SR)
    skin = np.sin(ph) * np.exp(-t * 4.5) + 0.35 * np.sin(1.58 * ph) * np.exp(-t * 8.0)
    slap = bandpass(rng.standard_normal(n), 280.0, 1900.0) * np.exp(-t / 0.015) * 0.55
    out = np.tanh((skin + slap) * 1.4)
    onset = np.clip(t / 0.002, 0.0, 1.0)
    return out * onset * vel * 0.82


def synth_snare(vel: float, rng: np.random.Generator, tight: bool = False) -> np.ndarray:
    n = int((0.22 if tight else 0.32) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    shell = np.sin(TWO_PI * (195.0 * (1.0 + 0.35 * np.exp(-t / 0.012))) * t) * np.exp(-t * 24.0)
    wires = bandpass(rng.standard_normal(n), 1100.0, 7800.0) * np.exp(-t * (22.0 if tight else 14.5))
    out = 0.55 * shell + 0.78 * wires
    onset = np.clip(t / 0.0015, 0.0, 1.0)
    return out * onset * vel * 0.58


def synth_hand_drum(vel: float, rng: np.random.Generator, high: bool = False) -> np.ndarray:
    n = int(0.24 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = 260.0 if high else 135.0
    pitch = f0 * (1.0 + 0.32 * np.exp(-t / 0.014))
    ph = np.cumsum(TWO_PI * pitch / SR)
    body = np.sin(ph) * np.exp(-t * (18.0 if high else 11.0))
    tap = bandpass(rng.standard_normal(n), 600.0, 3400.0) * np.exp(-t / 0.008) * 0.35
    return (body + tap) * np.clip(t / 0.0015, 0.0, 1.0) * vel * 0.62


def synth_tambourine(vel: float, rng: np.random.Generator) -> np.ndarray:
    n = int(0.20 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    jingles = highpass(rng.standard_normal(n), 5200.0) * np.exp(-t * 18.0)
    ring = (
        np.sin(TWO_PI * 6400.0 * t)
        + 0.7 * np.sin(TWO_PI * 7820.0 * t)
        + 0.5 * np.sin(TWO_PI * 9450.0 * t)
    ) * np.exp(-t * 22.0) * 0.25
    return (jingles * 0.7 + ring) * np.clip(t / 0.002, 0.0, 1.0) * vel * 0.36


def synth_cymbal(vel: float, rng: np.random.Generator, crash: bool = True) -> np.ndarray:
    n = int((1.5 if crash else 0.14) * SR)
    t = np.arange(n, dtype=np.float64) / SR
    dec = 2.6 if crash else 28.0
    noise = bandpass(rng.standard_normal(n), 3200.0, 12500.0) * np.exp(-t * dec)
    metal = np.zeros(n, dtype=np.float64)
    for f in (3410.0, 4680.0, 5890.0, 7120.0):
        metal += np.sin(TWO_PI * f * t + rng.uniform(0, TWO_PI)) * np.exp(-t * (dec * 1.15))
    out = (noise * 0.8 + metal * 0.08) * np.clip(t / 0.003, 0.0, 1.0)
    tail = np.clip((n - np.arange(n)) / (0.06 * SR), 0.0, 1.0)
    return out * tail * vel * (0.42 if crash else 0.28)


def synth_woodblock(vel: float, rng: np.random.Generator, high: bool = True) -> np.ndarray:
    n = int(0.12 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = 1120.0 if high else 780.0
    sig = (np.sin(TWO_PI * f0 * t) + 0.35 * np.sin(TWO_PI * f0 * 2.12 * t)) * np.exp(-t * 36.0)
    return sig * np.clip(t / 0.001, 0.0, 1.0) * vel * 0.45


def synth_anvil_perc(vel: float, rng: np.random.Generator, pitch_scale: float = 1.0) -> np.ndarray:
    """Rhythmic dwarven blacksmith anvil clang for forge themes."""
    n = int(0.46 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    partials = [
        (1140.0 * pitch_scale, 1.00, 6.2),
        (1715.0 * pitch_scale, 0.68, 8.0),
        (2620.0 * pitch_scale, 0.48, 10.5),
        (3780.0 * pitch_scale, 0.30, 14.0),
    ]
    ring = np.zeros(n, dtype=np.float64)
    for f, a, dec in partials:
        if f < SR * 0.44:
            ring += a * np.sin(TWO_PI * f * t + rng.uniform(0, 0.4)) * np.exp(-t * dec)
    strike = bandpass(rng.standard_normal(n), 1500.0, 8200.0) * np.exp(-t * 68.0) * 0.65
    thud = np.sin(TWO_PI * 165.0 * t) * np.exp(-t * 28.0) * 0.40
    out = np.tanh((ring * 0.85 + strike + thud) * 1.15)
    onset = np.clip(t / 0.0015, 0.0, 1.0)
    tail = np.clip((n - np.arange(n)) / (0.04 * SR), 0.0, 1.0)
    return out * onset * tail * vel * 0.56


INSTRUMENTS: dict[str, Callable[..., np.ndarray]] = {
    "strings_pad": synth_strings_pad,
    "strings_lead": synth_strings_lead,
    "strings_tremolo": synth_strings_tremolo,
    "cello": synth_cello,
    "solo_cello": synth_solo_cello,
    "flute": synth_flute,
    "oboe": synth_oboe,
    "harp": synth_harp,
    "lute": synth_lute,
    "mandolin": synth_mandolin,
    "harpsichord": synth_harpsichord,
    "pizzicato": synth_pizzicato,
    "brass_horn": synth_brass_horn,
    "low_brass": synth_low_brass,
    "trumpet": synth_trumpet,
    "celesta": synth_celesta,
    "bell": synth_bell,
    "organ": synth_organ,
    "choir": synth_choir,
    "accordion": synth_accordion,
}


# ---------------------------------------------------------------------------
# Schroeder / Comb-Allpass Stereo Hall Reverb (Block-Vectorized NumPy)
# ---------------------------------------------------------------------------
def _comb_filter(x: np.ndarray, delay: int, feedback: float, damp: float = 0.25) -> np.ndarray:
    """Damped feedback comb filter using exact delay-block vectorization (1000x faster than high-order lfilter)."""
    n = len(x)
    y = np.zeros(n, dtype=np.float64)
    if n <= delay:
        return y
    c0 = feedback * (1.0 - damp)
    c1 = feedback * damp
    pos = delay
    while pos < n:
        end = min(pos + delay, n)
        ln = end - pos
        src_start = pos - delay
        prev0 = y[src_start : src_start + ln]
        if src_start > 0:
            prev1 = y[src_start - 1 : src_start - 1 + ln]
        else:
            prev1 = np.empty(ln, dtype=np.float64)
            prev1[0] = 0.0
            if ln > 1:
                prev1[1:] = prev0[:-1]
        y[pos:end] = x[src_start : src_start + ln] + c0 * prev0 + c1 * prev1
        pos = end
    return y


def _allpass_filter(x: np.ndarray, delay: int, gain: float = 0.5) -> np.ndarray:
    """Schroeder allpass diffuser using exact delay-block vectorization."""
    n = len(x)
    y = np.empty(n, dtype=np.float64)
    first = min(delay, n)
    y[:first] = -gain * x[:first]
    pos = delay
    while pos < n:
        end = min(pos + delay, n)
        ln = end - pos
        src_start = pos - delay
        y[pos:end] = -gain * x[pos:end] + x[src_start : src_start + ln] + gain * y[src_start : src_start + ln]
        pos = end
    return y


def hall_reverb(stereo: np.ndarray, wet: float = 0.28, decay: float = 0.78, damp: float = 0.30) -> np.ndarray:
    """Warm stereo concert-hall Schroeder reverb with L/R decorrelated prime delays."""
    if wet <= 0.001:
        return stereo
    # Pre-filter reverb input to keep low end tight and highs silky
    in_l = lowpass(highpass(stereo[:, 0], 140.0, order=1), 6200.0, order=1)
    in_r = lowpass(highpass(stereo[:, 1], 140.0, order=1), 6200.0, order=1)
    # Cross-feed slight mono blend for cohesive acoustic space
    feed_l = 0.78 * in_l + 0.22 * in_r
    feed_r = 0.78 * in_r + 0.22 * in_l

    combs_l = (1559, 1619, 1493, 1423)
    combs_r = (1583, 1637, 1511, 1447)
    wet_l = np.zeros_like(feed_l)
    wet_r = np.zeros_like(feed_r)
    for d in combs_l:
        wet_l += _comb_filter(feed_l, d, decay, damp)
    for d in combs_r:
        wet_r += _comb_filter(feed_r, d, decay, damp)
    wet_l *= 0.25
    wet_r *= 0.25

    for d in (227, 557):
        wet_l = _allpass_filter(wet_l, d, 0.5)
    for d in (241, 577):
        wet_r = _allpass_filter(wet_r, d, 0.5)

    out = stereo.copy()
    out[:, 0] = (1.0 - wet * 0.35) * stereo[:, 0] + wet * wet_l
    out[:, 1] = (1.0 - wet * 0.35) * stereo[:, 1] + wet * wet_r
    return out


def circular_hall_convolution(
    stereo: np.ndarray,
    hall_size: str = "concert",
    wet: float = 0.16,
    seed: int = 108,
) -> np.ndarray:
    """Wrap-around circular stereo concert-hall / cathedral impulse convolution.

    Exact modulo-N FFT circular convolution guarantees mathematically periodic tails
    with zero seam discontinuity on seamlessly looping BGM tracks.
    """
    if wet <= 0.001 or len(stereo) < 4096:
        return stereo
    n = len(stereo)
    cfg = {
        "chamber": (0.95, 4.6, 8.2, 0.011, 220.0, 5800.0),
        "concert": (1.65, 3.0, 5.8, 0.016, 170.0, 6400.0),
        "cathedral": (2.35, 2.1, 4.4, 0.022, 145.0, 6800.0),
    }
    ir_sec, dec_warm, dec_air, predelay_sec, hp_hz, lp_hz = cfg.get(hall_size, cfg["concert"])
    ir_len = min(int(ir_sec * SR), n // 2)
    if ir_len < 1024:
        return stereo

    rng = np.random.default_rng(seed ^ 0x5A17C0DE)
    t = np.arange(ir_len, dtype=np.float64) / SR
    ir_l = np.zeros(ir_len, dtype=np.float64)
    ir_r = np.zeros(ir_len, dtype=np.float64)

    # 1. Lateral concert-hall early reflections (prime-offset L/R timings for rich stereo image)
    er_taps_l = [(0.011, 0.55), (0.017, -0.44), (0.024, 0.38), (0.033, -0.32), (0.043, 0.26), (0.056, -0.20)]
    er_taps_r = [(0.013, 0.52), (0.020, -0.42), (0.029, 0.36), (0.038, -0.30), (0.049, 0.24), (0.062, -0.19)]
    for ms, amp in er_taps_l:
        idx = int(ms * SR)
        if idx < ir_len:
            ir_l[idx] += amp
    for ms, amp in er_taps_r:
        idx = int(ms * SR)
        if idx < ir_len:
            ir_r[idx] += amp

    # 2. Dual-band air-damped diffuse stereo late tail with smooth predelay bloom
    n_l = rng.standard_normal(ir_len)
    n_r = rng.standard_normal(ir_len)
    warm_l = lowpass(highpass(n_l, hp_hz, order=2), 2100.0, order=2)
    warm_r = lowpass(highpass(n_r, hp_hz, order=2), 2100.0, order=2)
    air_l = bandpass(n_l, 2100.0, lp_hz, order=2)
    air_r = bandpass(n_r, 2100.0, lp_hz, order=2)

    bloom = np.clip((t - predelay_sec) / 0.045, 0.0, 1.0)
    bloom = bloom * bloom * (3.0 - 2.0 * bloom)
    fade_end = np.clip((ir_len - np.arange(ir_len)) / (0.12 * SR), 0.0, 1.0)
    tail_l = (0.78 * warm_l * np.exp(-t * dec_warm) + 0.34 * air_l * np.exp(-t * dec_air)) * bloom * fade_end
    tail_r = (0.78 * warm_r * np.exp(-t * dec_warm) + 0.34 * air_r * np.exp(-t * dec_air)) * bloom * fade_end

    ir_l = lowpass(ir_l, lp_hz, order=1) * 0.24 + tail_l
    ir_r = lowpass(ir_r, lp_hz, order=1) * 0.24 + tail_r

    # Normalize IR energy so wet level is consistent across hall presets
    norm_l = math.sqrt(float(np.sum(ir_l * ir_l)) + 1e-12)
    norm_r = math.sqrt(float(np.sum(ir_r * ir_r)) + 1e-12)
    ir_l /= norm_l
    ir_r /= norm_r

    # Circular FFT convolution (modulo-N periodic wrap -> 0.0000 seam discontinuity)
    feed_l = 0.82 * stereo[:, 0] + 0.18 * stereo[:, 1]
    feed_r = 0.82 * stereo[:, 1] + 0.18 * stereo[:, 0]
    wet_l = np.fft.irfft(np.fft.rfft(feed_l, n=n) * np.fft.rfft(ir_l, n=n), n=n)
    wet_r = np.fft.irfft(np.fft.rfft(feed_r, n=n) * np.fft.rfft(ir_r, n=n), n=n)

    out = stereo.copy()
    out[:, 0] = (1.0 - wet * 0.22) * stereo[:, 0] + wet * wet_l
    out[:, 1] = (1.0 - wet * 0.22) * stereo[:, 1] + wet * wet_r
    return out


# ---------------------------------------------------------------------------
# Stereo Mix, Seamless Loop Tail-Wrap, Warm Mastering & OGG Encoding
# ---------------------------------------------------------------------------
def add_mono_to_stereo(buf: np.ndarray, mono: np.ndarray, start_idx: int, pan: float = 0.0, gain: float = 1.0) -> None:
    """Constant-power stereo panning placement into a stereo mix buffer."""
    if start_idx >= len(buf) or len(mono) == 0:
        return
    end_idx = min(len(buf), start_idx + len(mono))
    seg = mono[: end_idx - start_idx]
    angle = (np.clip(pan, -1.0, 1.0) + 1.0) * (math.pi * 0.25)
    gl = math.cos(angle) * gain
    gr = math.sin(angle) * gain
    buf[start_idx:end_idx, 0] += seg * gl
    buf[start_idx:end_idx, 1] += seg * gr


def master_audio(
    stereo: np.ndarray,
    target_rms_db: float = -15.5,
    peak_ceiling: float = 0.80,
    seamless_loop: bool = False,
) -> np.ndarray:
    """Warm mastering chain: DC highpass, ultrasonic rolloff, RMS target, soft-knee peak ceiling."""
    out = stereo.astype(np.float64, copy=True)
    # Remove sub-24Hz DC/rumble and tame supersonic energy (>15.5 kHz) to prevent Vorbis overshoot.
    # For seamless loops, circular-pad the filter prefix so IIR state matches across the wrap seam,
    # and apply warm orchestral mastering EQ + frequency-selective Mid/Side stereo bloom.
    if seamless_loop and len(out) > 2048:
        pad = min(int(0.22 * SR), len(out) // 4)
        padded = np.vstack([out[-pad:], out])
        for ch in (0, 1):
            sig = lowpass(highpass(padded[:, ch], 24.0, order=2), 15500.0, order=2)
            # Warm orchestral low-mid body, velvet upper-mid smoothing, silky concert-hall air
            sig = peaking_eq(sig, 185.0, 0.85, 1.4)
            sig = peaking_eq(sig, 2850.0, 1.40, -0.8)
            sig = peaking_eq(sig, 9200.0, 0.75, 1.3)
            padded[:, ch] = sig
        # Mid/Side stereo richness: tighten sub-160Hz bass center, bloom upper-harmonic stereo stage
        mid = 0.5 * (padded[:, 0] + padded[:, 1])
        side = 0.5 * (padded[:, 0] - padded[:, 1])
        side_hi = highpass(side, 160.0, order=2)
        side_shaped = side * 0.86 + side_hi * 0.28
        padded[:, 0] = mid + side_shaped
        padded[:, 1] = mid - side_shaped
        out = padded[pad:]
    else:
        out[:, 0] = lowpass(highpass(out[:, 0], 24.0, order=2), 15500.0, order=2)
        out[:, 1] = lowpass(highpass(out[:, 1], 24.0, order=2), 15500.0, order=2)

    # Measure current RMS
    rms = float(np.sqrt(np.mean(out * out) + 1e-12))
    target_rms = 10.0 ** (target_rms_db / 20.0)
    if rms > 1e-7:
        gain = min(target_rms / rms, 12.0)
        out *= gain

    # Gentle analog tape saturation + soft-knee ceiling limiter
    peak = float(np.max(np.abs(out)))
    if peak > peak_ceiling * 0.78:
        thresh = peak_ceiling * 0.68
        mag = np.abs(out)
        over = np.maximum(mag - thresh, 0.0)
        headroom = peak_ceiling - thresh
        shaped = np.where(mag > thresh, thresh + headroom * np.tanh(over / max(headroom, 1e-6)), mag)
        out = np.sign(out) * shaped

    # Final safety ceiling before Vorbis encode
    peak2 = float(np.max(np.abs(out)))
    if peak2 > peak_ceiling:
        out *= peak_ceiling / peak2

    # Post-master seam micro-stitch for seamless loops (zero boundary click)
    if seamless_loop and len(out) > 1024:
        xf = min(int(0.005 * SR), len(out) // 32)
        if xf > 4:
            edge_diff = out[-1] - out[0]
            w = np.linspace(0.5, 0.0, xf)[:, None]
            out[:xf] += edge_diff * w
            out[-xf:] -= edge_diff * w[::-1]
    return out


def wrap_seamless_loop(stereo_with_tail: np.ndarray, loop_samples: int) -> np.ndarray:
    """Wrap reverb and note release tail seamlessly onto the beginning of the loop."""
    loop = stereo_with_tail[:loop_samples].copy()
    tail = stereo_with_tail[loop_samples:]
    if len(tail) > 0:
        n_wrap = min(len(tail), loop_samples)
        # Apply smooth fade at the very end of the tail so it never truncates abruptly
        fade_n = min(int(0.15 * SR), n_wrap)
        tail_seg = tail[:n_wrap].copy()
        if fade_n > 0:
            ramp = np.linspace(1.0, 0.0, fade_n)[:, None]
            tail_seg[-fade_n:] *= ramp
        loop[:n_wrap] += tail_seg

    # Micro 6ms boundary smoothing right across wrap edge to guarantee zero sample discontinuity
    xf = min(int(0.006 * SR), loop_samples // 16)
    if xf > 4:
        edge_diff = loop[-1] - loop[0]
        w = np.linspace(0.5, 0.0, xf)[:, None]
        loop[:xf] += edge_diff * w
        loop[-xf:] -= edge_diff * w[::-1]
    return loop


def write_ogg(stereo: np.ndarray, out_path: Path, quality: int = 5) -> None:
    """Encode stereo float64 [-1, 1] array directly to OGG Vorbis via ffmpeg stdin."""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(stereo, -0.999, 0.999)
    pcm16 = (pcm * 32767.0).astype("<i2")
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-f",
        "s16le",
        "-ar",
        str(SR),
        "-ac",
        "2",
        "-i",
        "pipe:0",
        "-c:a",
        "libvorbis",
        "-q:a",
        str(quality),
        str(out_path),
    ]
    proc = subprocess.run(cmd, input=pcm16.tobytes(), capture_output=True)
    if proc.returncode != 0:
        raise RuntimeError(f"ffmpeg failed for {out_path}: {proc.stderr.decode(errors='replace')}")


def analyze_ogg(path: Path) -> dict[str, Any]:
    """Verify OGG with ffprobe and decode PCM via ffmpeg to measure true RMS and peak."""
    probe_cmd = [
        "ffprobe",
        "-v",
        "error",
        "-select_streams",
        "a:0",
        "-show_entries",
        "stream=codec_name,sample_rate,channels,duration",
        "-show_entries",
        "format=duration,size",
        "-of",
        "json",
        str(path),
    ]
    p = subprocess.run(probe_cmd, capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(f"ffprobe failed on {path}: {p.stderr.strip()}")
    info = json.loads(p.stdout)
    streams = info.get("streams", [])
    if not streams:
        raise RuntimeError(f"No audio streams found in {path}")
    st = streams[0]
    dur = float(st.get("duration") or info.get("format", {}).get("duration") or 0.0)
    sr = int(st.get("sample_rate") or 0)
    ch = int(st.get("channels") or 0)
    codec = st.get("codec_name", "")

    dec_cmd = [
        "ffmpeg",
        "-v",
        "error",
        "-i",
        str(path),
        "-f",
        "f32le",
        "-ac",
        str(max(ch, 1)),
        "-ar",
        str(max(sr, SR)),
        "pipe:1",
    ]
    d = subprocess.run(dec_cmd, capture_output=True)
    if d.returncode != 0:
        raise RuntimeError(f"ffmpeg decode failed on {path}: {d.stderr.decode(errors='replace')}")
    samples = np.frombuffer(d.stdout, dtype="<f4")
    if samples.size == 0:
        raise RuntimeError(f"Decoded 0 samples from {path}")
    if not np.all(np.isfinite(samples)):
        raise RuntimeError(f"Non-finite samples in {path}")
    rms = float(np.sqrt(np.mean(samples.astype(np.float64) ** 2) + 1e-18))
    rms_dbfs = 20.0 * math.log10(max(rms, 1e-12))
    peak = float(np.max(np.abs(samples)))
    loop_seam_diff = 0.0
    if ch == 2 and samples.size >= 4:
        st_arr = samples[: (samples.size // 2) * 2].reshape(-1, 2)
        loop_seam_diff = float(np.max(np.abs(st_arr[-1] - st_arr[0])))
    return {
        "codec": codec,
        "sample_rate": sr,
        "channels": ch,
        "duration": round(dur, 3),
        "rms_dbfs": round(rms_dbfs, 2),
        "peak": round(peak, 4),
        "loop_seam_diff": round(loop_seam_diff, 4),
        "bytes": path.stat().st_size,
    }


# ---------------------------------------------------------------------------
# Musical Sequencer & Arrangement Engine
# ---------------------------------------------------------------------------
class TrackRenderer:
    """High-level orchestral sequencer for expressive, human-feeling JRPG arrangements."""

    def __init__(
        self,
        bpm: float,
        beats_per_bar: int,
        num_bars: int,
        seed: int,
        reverb_wet: float = 0.30,
        reverb_decay: float = 0.80,
        tail_sec: float = 3.2,
        hall_size: str = "concert",
        hall_mix: float = 0.14,
    ):
        self.bpm = bpm
        self.bpb = beats_per_bar
        self.num_bars = num_bars
        self.beat_sec = 60.0 / bpm
        self.loop_dur = num_bars * beats_per_bar * self.beat_sec
        self.loop_samples = int(round(self.loop_dur * SR))
        self.tail_samples = int(round(tail_sec * SR))
        self.buf = np.zeros((self.loop_samples + self.tail_samples, 2), dtype=np.float64)
        self.seed = seed
        self.rng = np.random.default_rng(seed)
        self.reverb_wet = reverb_wet
        self.reverb_decay = reverb_decay
        self.hall_size = hall_size
        self.hall_mix = hall_mix

    def beat_to_sample(self, beat: float, humanize_ms: float = 4.0) -> int:
        jitter = self.rng.uniform(-humanize_ms, humanize_ms) * 0.001 if humanize_ms > 0 else 0.0
        t = max(0.0, beat * self.beat_sec + jitter)
        return int(round(t * SR))

    def play_note(
        self,
        inst: str,
        pitch: str | int,
        start_beat: float,
        dur_beats: float,
        vel: float = 0.75,
        pan: float = 0.0,
        gain: float = 1.0,
        humanize_ms: float = 4.0,
    ) -> None:
        if pitch is None:
            return
        hz = note_to_hz(pitch)
        dur_sec = max(0.04, dur_beats * self.beat_sec)
        vel_h = float(np.clip(vel * self.rng.uniform(0.95, 1.04), 0.05, 1.0))
        sig = INSTRUMENTS[inst](hz, dur_sec, vel_h, self.rng)
        idx = self.beat_to_sample(start_beat, humanize_ms)
        add_mono_to_stereo(self.buf, sig, idx, pan=pan, gain=gain)

    def play_melody(
        self,
        inst: str,
        notes: list[tuple[str | int | None, float]],
        start_beat: float = 0.0,
        vel: float = 0.80,
        pan: float = 0.0,
        gain: float = 1.0,
        legato: float = 0.96,
        octave_shift: int = 0,
    ) -> float:
        """Render a sequence of (note_or_None, duration_in_beats) with phrasing dynamics."""
        cur = start_beat
        for i, item in enumerate(notes):
            if len(item) == 2:
                p, d = item
                v_mul = 1.0
            else:
                p, d, v_mul = item  # type: ignore[misc]
            if p is not None:
                midi = note_to_midi(p) + octave_shift * 12
                # Gentle phrase-arc accent on downbeats
                bar_pos = cur % self.bpb
                accent = 1.07 if bar_pos < 0.05 else (1.02 if abs(bar_pos - self.bpb * 0.5) < 0.05 else 0.96)
                self.play_note(inst, midi, cur, d * legato, vel=vel * v_mul * accent, pan=pan, gain=gain)
            cur += d
        return cur

    def play_chords_pad(
        self,
        inst: str,
        progression: list[tuple[str, float]],
        vel: float = 0.52,
        pan: float = 0.0,
        gain: float = 0.85,
        base_oct: int = 3,
        spread: float = 0.35,
        start_beat: float = 0.0,
    ) -> None:
        cur = start_beat
        for sym, d in progression:
            _, voiced = parse_chord(sym, base_oct=base_oct)
            n_v = len(voiced)
            for k, midi in enumerate(voiced):
                p_k = pan + (k / max(n_v - 1, 1) - 0.5) * spread if n_v > 1 else pan
                self.play_note(inst, midi, cur, d * 0.98, vel=vel, pan=p_k, gain=gain / math.sqrt(n_v), humanize_ms=6.0)
            cur += d

    def play_arpeggio(
        self,
        inst: str,
        progression: list[tuple[str, float]],
        step_beats: float = 0.5,
        pattern: str = "updown",
        vel: float = 0.60,
        pan: float = 0.25,
        gain: float = 0.78,
        base_oct: int = 3,
        add_octave: bool = True,
        start_beat: float = 0.0,
    ) -> None:
        cur = start_beat
        for sym, d in progression:
            _, voiced = parse_chord(sym, base_oct=base_oct)
            pool = list(voiced) + ([voiced[0] + 12] if add_octave else [])
            if pattern == "updown" and len(pool) >= 3:
                seq = pool + pool[-2:0:-1]
            elif pattern == "down":
                seq = pool[::-1]
            elif pattern == "alberti" and len(pool) >= 3:
                seq = [pool[0], pool[2], pool[1], pool[2]]
            elif pattern == "waltz" and len(pool) >= 3:
                seq = [pool[0], pool[1], pool[2], pool[1], pool[2], pool[3] if len(pool) > 3 else pool[2]]
            else:
                seq = pool
            n_steps = max(1, int(round(d / step_beats)))
            for s in range(n_steps):
                midi = seq[s % len(seq)]
                accent = 1.12 if s % max(2, int(round(1.0 / step_beats))) == 0 else 0.92
                self.play_note(
                    inst,
                    midi,
                    cur + s * step_beats,
                    step_beats * 1.65,
                    vel=vel * accent,
                    pan=pan + self.rng.uniform(-0.08, 0.08),
                    gain=gain,
                    humanize_ms=5.0,
                )
            cur += d

    def play_strum_waltz(
        self,
        inst: str,
        progression: list[tuple[str, float]],
        vel: float = 0.60,
        pan: float = -0.25,
        gain: float = 0.75,
        base_oct: int = 3,
    ) -> None:
        """Warm 3/4 or 6/8 boom-chick-chick acoustic lute/harp accompaniment."""
        cur = 0.0
        for sym, d in progression:
            bass, voiced = parse_chord(sym, base_oct=base_oct)
            beats = int(round(d))
            for b in range(beats):
                bt = cur + b
                in_bar = b % self.bpb
                if in_bar == 0:
                    self.play_note(inst, bass + 12, bt, 1.2, vel=vel * 1.1, pan=pan, gain=gain)
                elif in_bar in (1, 2) or (self.bpb == 6 and in_bar in (1, 2, 4, 5)):
                    for k, m in enumerate(voiced[:3]):
                        self.play_note(inst, m, bt + k * 0.025, 0.8, vel=vel * 0.82, pan=pan + 0.05 * k, gain=gain * 0.65)
                elif self.bpb == 6 and in_bar == 3:
                    self.play_note(inst, voiced[0], bt, 1.0, vel=vel * 0.95, pan=pan, gain=gain)
            cur += d

    def play_bass(
        self,
        inst: str,
        progression: list[tuple[str, float]],
        style: str = "sustained",
        vel: float = 0.72,
        pan: float = 0.0,
        gain: float = 0.85,
        start_beat: float = 0.0,
    ) -> None:
        cur = start_beat
        for sym, d in progression:
            bass, voiced = parse_chord(sym, base_oct=3)
            fifth = bass + 7
            if style == "sustained":
                self.play_note(inst, bass, cur, d * 0.96, vel=vel, pan=pan, gain=gain)
            elif style == "half":
                step = min(2.0, d)
                n_s = max(1, int(round(d / step)))
                for s in range(n_s):
                    p = bass if s % 2 == 0 else fifth
                    self.play_note(inst, p, cur + s * step, step * 0.92, vel=vel * (1.0 if s % 2 == 0 else 0.88), pan=pan, gain=gain)
            elif style == "driving":
                n_s = max(1, int(round(d / 0.5)))
                for s in range(n_s):
                    p = bass if (s % 4 != 3) else fifth
                    acc = 1.08 if s % 2 == 0 else 0.84
                    self.play_note(inst, p, cur + s * 0.5, 0.44, vel=vel * acc, pan=pan, gain=gain)
            elif style == "march":
                n_s = max(1, int(round(d)))
                for s in range(n_s):
                    p = bass if s % 2 == 0 else fifth
                    self.play_note(inst, p, cur + s, 0.78, vel=vel * (1.08 if s % 2 == 0 else 0.9), pan=pan, gain=gain)
            elif style == "waltz":
                n_s = max(1, int(round(d / self.bpb)))
                for s in range(n_s):
                    bt = cur + s * self.bpb
                    self.play_note(inst, bass, bt, self.bpb * 0.88, vel=vel, pan=pan, gain=gain)
            elif style == "jig":
                n_s = max(1, int(round(d / 3.0)))
                for s in range(n_s):
                    p = bass if s % 2 == 0 else fifth
                    self.play_note(inst, p, cur + s * 3.0, 2.4, vel=vel, pan=pan, gain=gain)
            elif style == "ostinato":
                n_s = max(1, int(round(d / 0.5)))
                for s in range(n_s):
                    p = bass if s % 4 == 0 else (bass + 12 if s % 4 == 2 else fifth)
                    self.play_note(inst, p, cur + s * 0.5, 0.42, vel=vel * (1.05 if s % 2 == 0 else 0.82), pan=pan, gain=gain)
            cur += d

    def play_percussion(self, style: str, progression: list[tuple[str, float]], gain: float = 0.85) -> None:
        """Render idiomatic orchestral / folk / war percussion grooves across all bars."""
        total_beats = self.num_bars * self.bpb
        # Map each beat to chord bass root for pitched timpani
        beat_roots: list[int] = []
        for sym, d in progression:
            bass, _ = parse_chord(sym, base_oct=3)
            for _ in range(max(1, int(round(d)))):
                beat_roots.append(bass)
        while len(beat_roots) < total_beats:
            beat_roots.append(beat_roots[-1] if beat_roots else 40)

        for bar in range(self.num_bars):
            b0 = bar * self.bpb
            root_hz = midi_to_hz(beat_roots[min(b0, len(beat_roots) - 1)])
            is_section_hit = (bar == 0) or (bar == self.num_bars // 2)

            if style == "march":
                # Military snare + timpani
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.6, 0.82, self.rng), self.beat_to_sample(b0, 2.0), -0.1, gain)
                if self.bpb >= 4:
                    add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.5, 0.65, self.rng), self.beat_to_sample(b0 + 2, 2.0), -0.1, gain)
                for sub, v in [(0.0, 0.72), (0.75, 0.42), (1.0, 0.65), (2.0, 0.75), (2.5, 0.45), (3.0, 0.68), (3.5, 0.50)]:
                    if sub < self.bpb:
                        add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 2.5), 0.15, gain * 0.75)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.65, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.25, gain * 0.65)

            elif style == "battle":
                # Urgent Suikoden JRPG battle groove: taiko + snappy snare + crash accents
                for sub, v in [(0.0, 0.88), (1.5, 0.62), (2.0, 0.74), (3.5, 0.68)]:
                    add_mono_to_stereo(self.buf, synth_taiko(root_hz * 1.15, 0.45, v, self.rng), self.beat_to_sample(b0 + sub, 2.0), -0.08, gain * 0.85)
                for sub, v in [(1.0, 0.85), (2.5, 0.48), (3.0, 0.88), (3.75, 0.52)]:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 2.0), 0.14, gain * 0.82)
                for sub in (0.5, 1.5, 2.5, 3.5):
                    add_mono_to_stereo(self.buf, synth_cymbal(0.42, self.rng, crash=False), self.beat_to_sample(b0 + sub, 2.0), 0.28, gain * 0.55)
                if is_section_hit or bar == self.num_bars - 1:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.75, self.rng, crash=True), self.beat_to_sample(b0, 1.0), -0.22, gain * 0.62)

            elif style == "boss":
                # Relentless boss timpani + taiko + double-snare fills + dramatic crashes
                for sub, v in [(0.0, 0.94), (0.5, 0.55), (1.5, 0.75), (2.0, 0.88), (3.0, 0.78), (3.5, 0.72)]:
                    add_mono_to_stereo(self.buf, synth_taiko(root_hz, 0.5, v, self.rng), self.beat_to_sample(b0 + sub, 1.8), -0.12, gain * 0.90)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.7, 0.85, self.rng), self.beat_to_sample(b0, 1.8), 0.16, gain * 0.82)
                for sub, v in [(1.0, 0.90), (2.5, 0.58), (3.0, 0.92), (3.5, 0.60), (3.75, 0.65)]:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 1.8), 0.10, gain * 0.85)
                if is_section_hit or bar % 4 == 0:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.80, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.25, gain * 0.68)

            elif style == "war_drums":
                # Heavy tactical war drums
                for sub, v in [(0.0, 0.96), (0.5, 0.50), (1.0, 0.76), (2.0, 0.92), (2.75, 0.55), (3.0, 0.80)]:
                    add_mono_to_stereo(self.buf, synth_taiko(62.0, 0.55, v, self.rng), self.beat_to_sample(b0 + sub, 2.0), -0.15 if sub % 2 == 0 else 0.15, gain * 0.92)
                for sub, v in [(0.0, 0.55), (1.0, 0.72), (2.0, 0.58), (3.0, 0.78), (3.5, 0.52), (3.75, 0.58)]:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=False), self.beat_to_sample(b0 + sub, 2.0), 0.18, gain * 0.76)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.82, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.0, gain * 0.65)

            elif style == "folk_4":
                # Light cheerful town/castle percussion: hand drum + tambourine
                add_mono_to_stereo(self.buf, synth_hand_drum(0.70, self.rng, high=False), self.beat_to_sample(b0, 3.0), -0.12, gain * 0.72)
                add_mono_to_stereo(self.buf, synth_hand_drum(0.55, self.rng, high=True), self.beat_to_sample(b0 + 2.0, 3.0), 0.12, gain * 0.65)
                for sub, v in [(1.0, 0.65), (2.5, 0.40), (3.0, 0.68)]:
                    add_mono_to_stereo(self.buf, synth_tambourine(v, self.rng), self.beat_to_sample(b0 + sub, 3.5), 0.24, gain * 0.65)

            elif style == "folk_68":
                # Lively 6/8 jig / Mediterranean port groove
                add_mono_to_stereo(self.buf, synth_hand_drum(0.78, self.rng, high=False), self.beat_to_sample(b0, 3.0), -0.12, gain * 0.78)
                add_mono_to_stereo(self.buf, synth_hand_drum(0.62, self.rng, high=True), self.beat_to_sample(b0 + 3.0, 3.0), 0.10, gain * 0.70)
                for sub, v in [(0.0, 0.55), (2.0, 0.45), (3.0, 0.72), (5.0, 0.48)]:
                    add_mono_to_stereo(self.buf, synth_tambourine(v, self.rng), self.beat_to_sample(b0 + sub, 3.0), 0.25, gain * 0.68)
                if bar % 2 == 1:
                    add_mono_to_stereo(self.buf, synth_woodblock(0.50, self.rng, high=True), self.beat_to_sample(b0 + 4.0, 2.5), -0.22, gain * 0.55)

            elif style == "cooking":
                # Energetic Iron Chef woodblock + snare + tambourine!
                add_mono_to_stereo(self.buf, synth_hand_drum(0.82, self.rng, high=False), self.beat_to_sample(b0, 2.0), -0.1, gain * 0.80)
                add_mono_to_stereo(self.buf, synth_hand_drum(0.72, self.rng, high=False), self.beat_to_sample(b0 + 2.0, 2.0), -0.1, gain * 0.74)
                for sub, v in [(1.0, 0.78), (3.0, 0.82), (3.5, 0.55)]:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 2.0), 0.15, gain * 0.72)
                for sub in (0.5, 1.5, 2.5, 3.5):
                    add_mono_to_stereo(self.buf, synth_tambourine(0.55, self.rng), self.beat_to_sample(b0 + sub, 2.5), 0.26, gain * 0.65)
                add_mono_to_stereo(self.buf, synth_woodblock(0.68, self.rng, high=(bar % 2 == 0)), self.beat_to_sample(b0 + 1.5, 2.0), -0.25, gain * 0.65)
                add_mono_to_stereo(self.buf, synth_woodblock(0.60, self.rng, high=(bar % 2 == 1)), self.beat_to_sample(b0 + 3.5, 2.0), -0.25, gain * 0.60)

            elif style == "waltz_soft":
                add_mono_to_stereo(self.buf, synth_hand_drum(0.50, self.rng, high=False), self.beat_to_sample(b0, 4.0), -0.1, gain * 0.55)
                add_mono_to_stereo(self.buf, synth_tambourine(0.40, self.rng), self.beat_to_sample(b0 + 1.0, 4.0), 0.22, gain * 0.45)
                add_mono_to_stereo(self.buf, synth_tambourine(0.32, self.rng), self.beat_to_sample(b0 + 2.0, 4.0), 0.22, gain * 0.40)

            elif style == "timpani_dramatic":
                if bar % 2 == 0 or bar == self.num_bars - 1:
                    add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.9, 0.80, self.rng), self.beat_to_sample(b0, 3.0), -0.12, gain * 0.80)
                if bar % 2 == 1 and self.bpb >= 4:
                    add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.7, 0.58, self.rng), self.beat_to_sample(b0 + 2.0, 3.0), 0.12, gain * 0.65)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.68, self.rng, crash=True), self.beat_to_sample(b0, 1.5), 0.18, gain * 0.52)

            elif style == "dungeon_pulse":
                if bar % 2 == 0:
                    add_mono_to_stereo(self.buf, synth_taiko(root_hz, 0.7, 0.58, self.rng), self.beat_to_sample(b0, 4.0), 0.0, gain * 0.65)
                if self.bpb >= 4 and bar % 2 == 1:
                    add_mono_to_stereo(self.buf, synth_hand_drum(0.45, self.rng, high=False), self.beat_to_sample(b0 + 2.5, 4.0), -0.2, gain * 0.52)

            elif style == "duel":
                # Tense dramatic duel taiko & timpani
                add_mono_to_stereo(self.buf, synth_taiko(66.0, 0.55, 0.85, self.rng), self.beat_to_sample(b0, 2.0), -0.15, gain * 0.82)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.65, 0.72, self.rng), self.beat_to_sample(b0 + 2.0, 2.0), 0.15, gain * 0.75)
                add_mono_to_stereo(self.buf, synth_taiko(88.0, 0.35, 0.55, self.rng), self.beat_to_sample(b0 + 3.5, 2.0), -0.1, gain * 0.65)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.70, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.2, gain * 0.58)

            elif style == "council_snare":
                # Thoughtful military-strategist snare pulse & restrained timpani for War Room briefings
                if bar % 2 == 0 or is_section_hit:
                    add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.7, 0.62, self.rng), self.beat_to_sample(b0, 2.5), -0.14, gain * 0.68)
                for sub, v in [(0.0, 0.52), (0.75, 0.28), (1.0, 0.44), (2.0, 0.56), (2.5, 0.26), (3.0, 0.48), (3.5, 0.32), (3.75, 0.38)]:
                    if sub < self.bpb:
                        add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 2.0), 0.18, gain * 0.64)

            elif style == "forge":
                # Rhythmic dwarven blacksmith anvil clangs + bellows taiko + hand drum
                add_mono_to_stereo(self.buf, synth_taiko(root_hz * 1.1, 0.50, 0.84, self.rng), self.beat_to_sample(b0, 2.0), -0.18, gain * 0.86)
                add_mono_to_stereo(self.buf, synth_taiko(root_hz * 1.1, 0.45, 0.72, self.rng), self.beat_to_sample(b0 + 2.0, 2.0), -0.14, gain * 0.78)
                add_mono_to_stereo(self.buf, synth_anvil_perc(0.84, self.rng, pitch_scale=1.0), self.beat_to_sample(b0 + 1.0, 1.5), 0.24, gain * 0.82)
                add_mono_to_stereo(self.buf, synth_anvil_perc(0.90, self.rng, pitch_scale=1.08), self.beat_to_sample(b0 + 3.0, 1.5), 0.28, gain * 0.86)
                if bar % 2 == 1:
                    add_mono_to_stereo(self.buf, synth_anvil_perc(0.62, self.rng, pitch_scale=0.94), self.beat_to_sample(b0 + 3.5, 1.5), 0.22, gain * 0.72)
                for sub, v in [(0.5, 0.44), (1.5, 0.38), (2.5, 0.46), (3.5, 0.40)]:
                    add_mono_to_stereo(self.buf, synth_hand_drum(v, self.rng, high=True), self.beat_to_sample(b0 + sub, 2.5), -0.24, gain * 0.56)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.65, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.15, gain * 0.55)

            elif style == "dragon_boss":
                # Soaring 164 BPM superboss percussion: double taiko, pitched timpani, rapid snare fills & crashes
                for sub, v in [(0.0, 0.96), (0.5, 0.60), (1.0, 0.68), (1.5, 0.78), (2.0, 0.92), (2.5, 0.58), (3.0, 0.82), (3.5, 0.76)]:
                    add_mono_to_stereo(self.buf, synth_taiko(root_hz, 0.45, v, self.rng), self.beat_to_sample(b0 + sub, 1.5), -0.14 if sub % 1.0 == 0 else 0.14, gain * 0.88)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.75, 0.90, self.rng), self.beat_to_sample(b0, 1.5), -0.18, gain * 0.86)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz * 1.498, 0.60, 0.74, self.rng), self.beat_to_sample(b0 + 2.0, 1.5), 0.18, gain * 0.76)
                for sub, v in [(1.0, 0.92), (2.5, 0.62), (3.0, 0.94), (3.5, 0.66), (3.75, 0.72)]:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 1.5), 0.10, gain * 0.84)
                for sub in (0.5, 1.5, 2.5, 3.5):
                    add_mono_to_stereo(self.buf, synth_cymbal(0.46, self.rng, crash=False), self.beat_to_sample(b0 + sub, 1.5), 0.28, gain * 0.52)
                if bar % 4 == 0 or bar == self.num_bars - 1:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.86, self.rng, crash=True), self.beat_to_sample(b0, 1.0), -0.24 if bar % 8 == 0 else 0.24, gain * 0.72)

            elif style == "duel_cadence":
                # Crisp 1v1 duel cadence: taut military snare rudiments + dramatic taiko/timpani strikes
                add_mono_to_stereo(self.buf, synth_taiko(64.0, 0.55, 0.86, self.rng), self.beat_to_sample(b0, 1.8), -0.16, gain * 0.80)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.65, 0.76, self.rng), self.beat_to_sample(b0 + 2.0, 1.8), 0.16, gain * 0.74)
                if bar % 2 == 1:
                    add_mono_to_stereo(self.buf, synth_taiko(86.0, 0.35, 0.56, self.rng), self.beat_to_sample(b0 + 3.5, 1.8), -0.12, gain * 0.62)
                # Crisp snare cadence with grace flam into beat 1 & beat 3, plus tight offbeat tension
                snare_hits = [(0.0, 0.62), (0.75, 0.34), (1.0, 0.72), (1.75, 0.28), (2.0, 0.66), (2.5, 0.38), (3.0, 0.76), (3.5, 0.44), (3.75, 0.52)]
                for sub, v in snare_hits:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 1.6), 0.18, gain * 0.74)
                if is_section_hit:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.72, self.rng, crash=True), self.beat_to_sample(b0, 1.0), 0.22, gain * 0.56)

            elif style == "war_drums_tactical":
                # Tactical marching snare/timpani cadence + antiphonal battlefield war taikos
                for sub, v, p in [(0.0, 0.94, -0.20), (0.5, 0.48, 0.18), (1.0, 0.76, 0.20), (2.0, 0.90, -0.18), (2.75, 0.54, 0.16), (3.0, 0.82, 0.20)]:
                    add_mono_to_stereo(self.buf, synth_taiko(62.0, 0.52, v, self.rng), self.beat_to_sample(b0 + sub, 1.8), p, gain * 0.88)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz, 0.70, 0.86, self.rng), self.beat_to_sample(b0, 1.8), -0.14, gain * 0.84)
                add_mono_to_stereo(self.buf, synth_timpani(root_hz * 1.498, 0.58, 0.70, self.rng), self.beat_to_sample(b0 + 2.0, 1.8), 0.14, gain * 0.76)
                # Crisp military marching snare cadence (double-stroke rudiments on 4th beat!)
                marching_snare = [
                    (0.0, 0.64), (0.75, 0.38), (1.0, 0.78), (1.5, 0.36),
                    (2.0, 0.68), (2.5, 0.42), (3.0, 0.82), (3.5, 0.50), (3.75, 0.60),
                ]
                for sub, v in marching_snare:
                    add_mono_to_stereo(self.buf, synth_snare(v, self.rng, tight=True), self.beat_to_sample(b0 + sub, 1.6), 0.16, gain * 0.76)
                if is_section_hit or bar % 4 == 0:
                    add_mono_to_stereo(self.buf, synth_cymbal(0.78, self.rng, crash=True), self.beat_to_sample(b0, 1.0), -0.22 if bar % 8 == 0 else 0.22, gain * 0.62)

    def play_timpani_roll(
        self,
        pitch: str | int,
        start_beat: float,
        dur_beats: float,
        vel_start: float = 0.24,
        vel_end: float = 0.88,
        pan: float = 0.0,
        gain: float = 0.78,
        step_beats: float = 0.25,
    ) -> None:
        """Render an orchestral crescendo/decrescendo timpani roll with alternating mallet panning."""
        hz = note_to_hz(pitch)
        n_hits = max(2, int(round(dur_beats / step_beats)))
        for k in range(n_hits):
            frac = k / max(n_hits - 1, 1)
            vel = vel_start + (vel_end - vel_start) * (frac ** 1.35)
            p_k = float(np.clip(pan + (-0.07 if k % 2 == 0 else 0.07), -0.95, 0.95))
            sig = synth_timpani(hz, 0.46, vel, self.rng)
            idx = self.beat_to_sample(start_beat + k * step_beats, humanize_ms=2.2)
            add_mono_to_stereo(self.buf, sig, idx, pan=p_k, gain=gain)

    def play_snare_roll(
        self,
        start_beat: float,
        dur_beats: float,
        vel_start: float = 0.20,
        vel_end: float = 0.82,
        pan: float = 0.16,
        gain: float = 0.72,
        step_beats: float = 0.25,
        tight: bool = True,
    ) -> None:
        """Render a crisp crescendo military/orchestral snare roll pickup."""
        n_hits = max(2, int(round(dur_beats / step_beats)))
        for k in range(n_hits):
            frac = k / max(n_hits - 1, 1)
            vel = vel_start + (vel_end - vel_start) * (frac ** 1.25)
            p_k = float(np.clip(pan + (-0.04 if k % 2 == 0 else 0.04), -0.95, 0.95))
            sig = synth_snare(vel, self.rng, tight=tight)
            idx = self.beat_to_sample(start_beat + k * step_beats, humanize_ms=1.8)
            add_mono_to_stereo(self.buf, sig, idx, pan=p_k, gain=gain)

    def add_river_shimmer(self, level: float = 0.045) -> None:
        """Gentle, loop-periodic stereo brook/river shimmer texture for serene shrine themes."""
        n = self.loop_samples
        t = np.arange(n, dtype=np.float64) / SR
        # Periodic slow ripples (exact integer cycles over loop_dur for seamless looping!)
        f_loop = 1.0 / self.loop_dur
        mod_l = 0.65 + 0.22 * np.sin(TWO_PI * 3.0 * f_loop * t) + 0.13 * np.sin(TWO_PI * 7.0 * f_loop * t + 0.7)
        mod_r = 0.65 + 0.22 * np.sin(TWO_PI * 4.0 * f_loop * t + 1.4) + 0.13 * np.sin(TWO_PI * 6.0 * f_loop * t + 2.1)
        # Circularly filtered soft stereo pink-ish water murmur
        pad = int(0.25 * SR)
        raw_l = self.rng.standard_normal(n)
        raw_r = self.rng.standard_normal(n)
        w_l = bandpass(np.concatenate([raw_l[-pad:], raw_l]), 650.0, 3400.0, order=2)[pad:]
        w_r = bandpass(np.concatenate([raw_r[-pad:], raw_r]), 720.0, 3600.0, order=2)[pad:]
        # Gentle glistening high-brook sparkle band
        s_l = bandpass(np.concatenate([raw_l[-pad:], raw_l]), 2800.0, 6200.0, order=2)[pad:] * 0.35
        s_r = bandpass(np.concatenate([raw_r[-pad:], raw_r]), 3000.0, 6400.0, order=2)[pad:] * 0.35
        brook_l = (w_l + s_l) * mod_l
        brook_r = (w_r + s_r) * mod_r
        # Normalize brook RMS gently to `level`
        rms = float(np.sqrt(0.5 * (np.mean(brook_l**2) + np.mean(brook_r**2)) + 1e-12))
        if rms > 1e-8:
            scale = level / rms
            self.buf[:n, 0] += brook_l * scale
            self.buf[:n, 1] += brook_r * scale

    def finalize(self, target_rms_db: float = -15.5) -> np.ndarray:
        wet_buf = hall_reverb(self.buf, wet=self.reverb_wet, decay=self.reverb_decay, damp=0.32)
        loop = wrap_seamless_loop(wet_buf, self.loop_samples)
        loop = circular_hall_convolution(loop, hall_size=self.hall_size, wet=self.hall_mix, seed=self.seed)
        return master_audio(loop, target_rms_db=target_rms_db, peak_ceiling=0.84, seamless_loop=True)


# ---------------------------------------------------------------------------
# All 40 BGM Track Compositions
# ---------------------------------------------------------------------------
def _seed_for(name: str) -> int:
    h = 2166136261
    for ch in name.encode("utf-8"):
        h = ((h ^ ch) * 16777619) & 0xFFFFFFFF
    return h


def compose_bgm(track_id: str) -> tuple[np.ndarray, dict[str, Any]]:
    seed = _seed_for(track_id)

    # 1. TITLE: "The Ashen Banner" (Dm -> F, 84 BPM, 4/4, 12 bars = 34.29s)
    if track_id == "bgm_title":
        tr = TrackRenderer(84, 4, 12, seed, reverb_wet=0.34, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.22)
        prog = [
            ("Dm", 4), ("Bb", 4), ("C", 4), ("Dm", 4),
            ("F", 4), ("C", 4), ("Bb", 4), ("A7", 4),
            ("Dm", 4), ("Bb", 4), ("Gm", 4), ("A", 4),
        ]
        # Iconic Ashen Banner Leitmotif (A: wistful flute + oboe dialogue -> B: soaring strings + horn counterpoint)
        mel_a = [
            ("D5", 1.5), ("F5", 0.5), ("A5", 1.0), ("G5", 1.0),
            ("F5", 1.5), ("E5", 0.5), ("D5", 2.0),
            ("E5", 1.0), ("G5", 1.0), ("F5", 1.0), ("E5", 1.0),
            ("D5", 3.0), (None, 1.0),
        ]
        counter_oboe_a = [
            (None, 2.0), ("F4", 1.0), ("E4", 1.0),
            ("D4", 2.0), ("F4", 1.0), ("Bb4", 1.0),
            ("G4", 1.5), ("E4", 0.5), ("A4", 1.0), ("G4", 1.0),
            ("F4", 2.0), ("A4", 1.5), (None, 0.5),
        ]
        mel_b = [
            ("A5", 1.5), ("G5", 0.5), ("F5", 1.0), ("A5", 1.0),
            ("G5", 1.5), ("E5", 0.5), ("C5", 2.0),
            ("D5", 1.0), ("F5", 1.0), ("Bb5", 1.0), ("A5", 1.0),
            ("A5", 2.0), ("G5", 1.0), ("E5", 1.0),
            ("D5", 1.5), ("F5", 0.5), ("A5", 1.5), ("C6", 0.5),
            ("Bb5", 1.0), ("A5", 1.0), ("G5", 1.0), ("F5", 1.0),
            ("G5", 1.5), ("F5", 0.5), ("E5", 1.0), ("D5", 1.0),
            ("E5", 3.0), (None, 1.0),
        ]
        counter_horn_b = [
            ("C4", 2.0), ("F4", 1.0), ("C4", 1.0),
            ("E4", 2.0), ("G4", 1.5), ("E4", 0.5),
            ("F4", 2.0), ("D4", 1.0), ("F4", 1.0),
            ("E4", 2.0), ("C#4", 2.0),
            ("A3", 1.5), ("D4", 0.5), ("F4", 1.5), ("A4", 0.5),
            ("F4", 2.0), ("D4", 2.0),
            ("Bb3", 1.5), ("D4", 0.5), ("G4", 1.0), ("F4", 1.0),
            ("E4", 2.0), ("A4", 1.5), (None, 0.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.58, pan=0.30, gain=0.72)
        tr.play_chords_pad("strings_pad", prog, vel=0.52, pan=-0.12, gain=0.80)
        tr.play_bass("cello", prog, style="sustained", vel=0.76, pan=0.0, gain=0.84)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.84, pan=-0.20, gain=0.92)
        tr.play_melody("oboe", counter_oboe_a, start_beat=0.0, vel=0.62, pan=0.22, gain=0.58)
        tr.play_melody("strings_lead", mel_b, start_beat=16.0, vel=0.84, pan=-0.18, gain=0.88)
        tr.play_melody("brass_horn", counter_horn_b, start_beat=16.0, vel=0.76, pan=0.24, gain=0.76)
        tr.play_melody("brass_horn", mel_b, start_beat=16.0, vel=0.54, pan=0.14, gain=0.44, octave_shift=-1)
        tr.play_arpeggio("pizzicato", prog[8:], step_beats=0.5, pattern="alberti", vel=0.50, pan=-0.28, gain=0.46, start_beat=32.0)
        # Shimmering celesta + harp climax crest accents
        for bt, n_c in [(0.0, "A5"), (8.0, "G5"), (16.0, "C6"), (32.0, "A5"), (44.0, "A5")]:
            tr.play_note("celesta", n_c, bt, 1.8, vel=0.44, pan=-0.34, gain=0.42)
        tr.play_chords_pad("choir", prog[4:], vel=0.46, pan=0.0, gain=0.60, base_oct=4, spread=0.55, start_beat=16.0)
        tr.play_percussion("timpani_dramatic", prog, gain=0.70)
        return tr.finalize(-15.0), {"title": "The Ashen Banner", "category": "title", "key": "D minor", "bpm": 84, "meter": "4/4"}

    # 2. PROLOGUE LANTERNS: "Night of Red Lanterns" (Am, 76 BPM, 3/4, 16 bars = 37.89s)
    if track_id == "bgm_prologue_lanterns":
        tr = TrackRenderer(76, 3, 16, seed, reverb_wet=0.40, reverb_decay=0.84, hall_size="concert", hall_mix=0.22)
        prog = [
            ("Am", 3), ("Em", 3), ("F", 3), ("C", 3),
            ("Dm", 3), ("Am", 3), ("Bdim", 3), ("E7", 3),
            ("F", 3), ("G", 3), ("Em", 3), ("Am", 3),
            ("Dm", 3), ("F", 3), ("E", 3), ("E7", 3),
        ]
        mel = [
            ("E5", 2.0, 1.02), ("C5", 1.0, 0.94), ("B4", 2.0, 0.98), ("G4", 1.0, 0.90),
            ("A4", 1.5, 0.96), ("C5", 0.5, 0.94), ("F5", 1.0, 1.06), ("E5", 3.0, 1.04),
            ("D5", 2.0, 1.00), ("F5", 1.0, 1.06), ("E5", 2.0, 1.02), ("C5", 1.0, 0.94),
            ("B4", 1.5, 0.96), ("D5", 0.5, 0.98), ("C5", 1.0, 1.00), ("B4", 2.5, 0.94), (None, 0.5),
            # B section: bittersweet lantern drift over the river
            ("A5", 1.5, 1.08), ("G5", 0.5, 1.00), ("F5", 1.0, 1.02), ("G5", 2.0, 1.06), ("D5", 1.0, 0.96),
            ("G5", 1.5, 1.06), ("F5", 0.5, 0.98), ("E5", 1.0, 1.00), ("E5", 2.0, 1.04), ("C5", 1.0, 0.94),
            ("D5", 1.5, 1.02), ("E5", 0.5, 0.98), ("F5", 1.0, 1.06), ("A5", 2.0, 1.12), ("F5", 1.0, 1.00),
            ("E5", 2.0, 1.04), ("D5", 1.0, 0.96), ("B4", 2.5, 0.92), (None, 0.5),
        ]
        # Warm solo cello singing lantern-eve counter-melody (foreshadowing Ashen Banner leaps in B)
        solo_cello_lanterns = [
            ("A3", 2.0, 0.98), ("C4", 1.0, 1.02), ("G3", 2.0, 0.96), ("B3", 1.0, 0.98),
            ("F3", 2.0, 0.98), ("A3", 1.0, 1.02), ("G3", 2.0, 1.00), ("E3", 1.0, 0.92),
            ("F3", 2.0, 1.00), ("D3", 1.0, 0.94), ("E3", 2.0, 1.00), ("A3", 1.0, 1.04),
            ("F3", 1.5, 1.02), ("D3", 0.5, 0.94), ("B2", 1.0, 0.94), ("E3", 2.5, 0.98), (None, 0.5),
            # B section lyrical tenor surge
            ("F3", 1.5, 1.04), ("A3", 0.5, 1.00), ("C4", 1.0, 1.08), ("B3", 2.0, 1.04), ("G3", 1.0, 0.96),
            ("B3", 1.5, 1.04), ("G3", 0.5, 0.96), ("E3", 1.0, 0.98), ("A3", 2.0, 1.06), ("E3", 1.0, 0.96),
            ("F3", 1.5, 1.04), ("A3", 0.5, 1.02), ("D4", 1.0, 1.10), ("C4", 2.0, 1.06), ("A3", 1.0, 0.98),
            ("G#3", 2.0, 1.06), ("E3", 1.0, 0.98), ("G#3", 2.5, 0.96), (None, 0.5),
        ]
        # Wistful pastoral oboe echoing phrases in Section B
        oboe_lantern_echo_b = [
            (None, 1.5), ("C5", 0.5, 0.92), ("A4", 1.0, 0.98), ("B4", 2.0, 1.00), ("G4", 1.0, 0.92),
            (None, 1.5), ("B4", 0.5, 0.94), ("G4", 1.0, 0.96), ("A4", 2.0, 1.02), ("E4", 1.0, 0.92),
            ("F4", 1.5, 1.00), ("A4", 0.5, 0.98), ("D5", 1.0, 1.06), ("C5", 2.0, 1.04), ("A4", 1.0, 0.96),
            ("B4", 2.0, 1.02), ("G#4", 1.0, 0.96), ("E4", 2.0, 0.90), (None, 1.0),
        ]
        tr.add_river_shimmer(level=0.018)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="waltz", vel=0.52, pan=0.28, gain=0.68)
        tr.play_arpeggio("celesta", prog, step_beats=1.5, pattern="updown", vel=0.38, pan=-0.32, gain=0.46, base_oct=4)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=0.0, gain=0.70)
        tr.play_bass("cello", prog, style="waltz", vel=0.62, pan=0.06, gain=0.72)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.88)
        tr.play_melody("solo_cello", solo_cello_lanterns, start_beat=0.0, vel=0.74, pan=0.14, gain=0.72)
        tr.play_melody("oboe", oboe_lantern_echo_b, start_beat=24.0, vel=0.60, pan=0.24, gain=0.56)
        tr.play_melody("strings_lead", mel[18:], start_beat=24.0, vel=0.58, pan=-0.24, gain=0.46)
        # Distant riverside lantern bells on phrase crests
        for bt, b_n in [(0.0, "E4"), (24.0, "F4"), (42.0, "E4")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.42, pan=-0.30, gain=0.40)
        return tr.finalize(-16.0), {"title": "Night of Red Lanterns", "category": "story", "key": "A minor", "bpm": 76, "meter": "3/4"}

    # 3. OVERWORLD: "Across Orenthia" (G major, 112 BPM, 4/4, 16 bars = 34.29s)
    if track_id == "bgm_overworld":
        tr = TrackRenderer(112, 4, 16, seed, reverb_wet=0.26, reverb_decay=0.78, hall_size="concert", hall_mix=0.18)
        prog = [
            ("G", 4), ("D", 4), ("Em", 4), ("Bm", 4),
            ("C", 4), ("G", 4), ("Am", 4), ("D", 4),
            ("Em", 4), ("C", 4), ("D", 4), ("G", 4),
            ("C", 4), ("G", 4), ("Am", 4), ("D7", 4),
        ]
        mel_a = [
            ("D5", 1.0), ("G5", 1.5), ("A5", 0.5), ("B5", 1.0),
            ("A5", 1.5), ("F#5", 0.5), ("D5", 2.0),
            ("E5", 1.0), ("G5", 1.0), ("B5", 1.0), ("A5", 1.0),
            ("F#5", 2.5), (None, 0.5), ("D5", 1.0),
            ("E5", 1.5), ("G5", 0.5), ("C6", 1.0), ("B5", 1.0),
            ("B5", 1.0), ("A5", 0.5), ("G5", 0.5), ("D5", 2.0),
            ("E5", 1.0), ("F#5", 1.0), ("G5", 1.0), ("A5", 1.0),
            ("A5", 3.0), (None, 1.0),
        ]
        counter_oboe_a = [
            (None, 2.0), ("B4", 1.0), ("D5", 1.0),
            ("F#5", 2.0), ("A4", 2.0),
            ("G4", 1.5), ("B4", 0.5), ("G4", 1.0), ("E4", 1.0),
            ("D4", 2.0), ("F#4", 2.0),
            ("G4", 2.0), ("E5", 1.0), ("D5", 1.0),
            ("D5", 1.5), ("B4", 0.5), ("B4", 2.0),
            ("C5", 1.5), ("A4", 0.5), ("B4", 1.0), ("C5", 1.0),
            ("D5", 2.5), (None, 1.5),
        ]
        mel_b = [
            ("B5", 1.5), ("A5", 0.5), ("G5", 1.0), ("B5", 1.0),
            ("C6", 1.5), ("B5", 0.5), ("A5", 1.0), ("G5", 1.0),
            ("A5", 1.5), ("B5", 0.5), ("A5", 1.0), ("F#5", 1.0),
            ("G5", 2.5), (None, 0.5), ("B5", 1.0),
            ("C6", 1.5), ("B5", 0.5), ("A5", 1.0), ("G5", 1.0),
            ("B5", 1.5), ("A5", 0.5), ("G5", 1.0), ("D5", 1.0),
            ("E5", 1.0), ("G5", 1.0), ("A5", 1.0), ("B5", 1.0),
            ("A5", 3.0), (None, 1.0),
        ]
        descant_flute_b = [
            (None, 2.0), ("E6", 1.0), ("D6", 1.0),
            ("E6", 2.0), ("C6", 1.5), ("B5", 0.5),
            ("D6", 1.5), ("E6", 0.5), ("D6", 1.0), ("A5", 1.0),
            ("B5", 2.5), (None, 1.5),
            ("E6", 1.5), ("D6", 0.5), ("C6", 1.0), ("E6", 1.0),
            ("D6", 1.5), ("B5", 0.5), ("G5", 2.0),
            ("A5", 1.0), ("B5", 1.0), ("C6", 1.0), ("D6", 1.0),
            ("F#6", 2.5), (None, 1.5),
        ]
        horn_calls = [
            (None, 12.0), ("D4", 1.0), ("F#4", 1.0), ("A4", 1.5), (None, 0.5),
            (None, 12.0), ("D4", 1.0), ("E4", 0.5), ("F#4", 0.5), ("A4", 1.5), (None, 0.5),
            (None, 12.0), ("G4", 1.0), ("B4", 1.0), ("D5", 1.5), (None, 0.5),
            (None, 12.0), ("A4", 1.0), ("G4", 0.5), ("F#4", 0.5), ("D4", 1.5), (None, 0.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.52, pan=0.32, gain=0.62)
        tr.play_arpeggio("mandolin", prog, step_beats=0.5, pattern="alberti", vel=0.40, pan=-0.34, gain=0.42, base_oct=4, add_octave=False)
        tr.play_chords_pad("strings_pad", prog, vel=0.48, pan=-0.12, gain=0.70)
        tr.play_bass("cello", prog, style="march", vel=0.72, pan=0.0, gain=0.80)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.82, pan=-0.20, gain=0.88)
        tr.play_melody("oboe", counter_oboe_a, start_beat=0.0, vel=0.58, pan=0.22, gain=0.52)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.84, pan=-0.14, gain=0.84)
        tr.play_melody("flute", descant_flute_b, start_beat=32.0, vel=0.66, pan=-0.28, gain=0.58)
        tr.play_melody("brass_horn", mel_b, start_beat=32.0, vel=0.64, pan=0.22, gain=0.58, octave_shift=-1)
        tr.play_melody("brass_horn", horn_calls, start_beat=0.0, vel=0.68, pan=0.28, gain=0.56)
        tr.play_percussion("march", prog, gain=0.58)
        return tr.finalize(-14.5), {"title": "Across Orenthia", "category": "overworld", "key": "G major", "bpm": 112, "meter": "4/4"}

    # 4. OVERWORLD WAR: "March of the Divided Realm" (Em, 118 BPM, 4/4, 16 bars = 32.54s)
    if track_id == "bgm_overworld_war":
        tr = TrackRenderer(118, 4, 16, seed, reverb_wet=0.28, reverb_decay=0.78, hall_size="concert", hall_mix=0.18)
        prog = [
            ("Em", 4), ("C", 4), ("D", 4), ("Em", 4),
            ("G", 4), ("D", 4), ("C", 4), ("B7", 4),
            ("Am", 4), ("Em", 4), ("F", 4), ("B7", 4),
            ("Em", 4), ("C", 4), ("D", 4), ("B", 4),
        ]
        mel_a = [
            ("E5", 1.5, 1.05), ("G5", 0.5, 0.94), ("B5", 1.0, 1.08), ("A5", 1.0, 1.00),
            ("G5", 1.5, 1.04), ("E5", 0.5, 0.92), ("C5", 2.0, 0.96),
            ("D5", 1.0, 0.98), ("F#5", 1.0, 1.02), ("A5", 1.0, 1.08), ("G5", 1.0, 1.00),
            ("E5", 3.0, 1.04), (None, 1.0),
            ("G5", 1.5, 1.06), ("B5", 0.5, 0.96), ("D6", 1.0, 1.12), ("B5", 1.0, 1.02),
            ("A5", 1.5, 1.05), ("F#5", 0.5, 0.94), ("D5", 2.0, 0.96),
            ("E5", 1.0, 1.00), ("G5", 1.0, 1.04), ("F#5", 1.0, 1.06), ("E5", 1.0, 0.98),
            ("F#5", 3.0, 1.08), (None, 1.0),
        ]
        # Shadowed minor/modal quotation of the Orenthia Overworld motif (bgm_overworld)
        orenthia_minor_quote_a = [
            ("B4", 1.0, 0.92), ("E5", 1.5, 1.06), ("F#5", 0.5, 0.98), ("G5", 1.0, 1.08),
            ("G5", 1.5, 1.02), ("E5", 0.5, 0.94), ("C5", 2.0, 0.92),
            ("D5", 1.0, 0.96), ("F#5", 1.0, 1.02), ("A5", 1.0, 1.06), ("G5", 1.0, 0.98),
            ("F#5", 1.5, 1.00), ("E5", 1.5, 0.92), (None, 1.0),
            # Brief sunlit memory of G-major Orenthia before crashing into B7 wartime tension
            ("D5", 1.0, 0.96), ("G5", 1.5, 1.08), ("A5", 0.5, 1.00), ("B5", 1.0, 1.10),
            ("A5", 1.5, 1.04), ("F#5", 0.5, 0.94), ("D5", 2.0, 0.96),
            ("E5", 1.0, 1.00), ("G5", 1.0, 1.06), ("C6", 1.0, 1.10), ("A5", 1.0, 1.02),
            ("F#5", 1.5, 1.06), ("D#5", 1.5, 1.02), (None, 1.0),
        ]
        mel_b = [
            ("A5", 1.5, 1.08), ("G5", 0.5, 0.96), ("E5", 1.0, 1.02), ("A5", 1.0, 1.08),
            ("G5", 1.5, 1.04), ("F#5", 0.5, 0.94), ("E5", 2.0, 0.98),
            ("F5", 1.0, 1.08), ("A5", 1.0, 1.10), ("G5", 1.0, 1.04), ("F5", 1.0, 1.00),
            ("F#5", 2.0, 1.10), ("B5", 1.0, 1.12), ("A5", 1.0, 1.02),
            ("G5", 1.5, 1.06), ("F#5", 0.5, 0.96), ("E5", 1.0, 1.00), ("G5", 1.0, 1.04),
            ("A5", 1.5, 1.08), ("G5", 0.5, 0.96), ("E5", 2.0, 0.98),
            ("F#5", 1.0, 1.02), ("A5", 1.0, 1.06), ("G5", 1.0, 1.02), ("F#5", 1.0, 1.00),
            ("B4", 3.0, 1.06), (None, 1.0),
        ]
        # Urgent wartime French horn counter-melody quoting Orenthia's leap with Phrygian F-natural tension
        horn_war_counter_b = [
            ("E4", 1.0, 0.96), ("A4", 1.5, 1.08), ("B4", 0.5, 1.00), ("C5", 1.0, 1.10),
            ("B4", 1.5, 1.04), ("G4", 0.5, 0.94), ("E4", 2.0, 0.96),
            ("F4", 1.0, 1.06), ("A4", 1.0, 1.10), ("C5", 1.0, 1.12), ("A4", 1.0, 1.02),
            ("F#4", 2.0, 1.08), ("D#4", 1.5, 1.02), (None, 0.5),
            ("B4", 1.5, 1.08), ("G4", 0.5, 0.96), ("E4", 1.0, 1.00), ("B4", 1.0, 1.06),
            ("C5", 1.5, 1.08), ("G4", 0.5, 0.94), ("E4", 2.0, 0.96),
            ("A4", 1.0, 1.04), ("F#4", 1.0, 1.00), ("D4", 1.0, 0.96), ("A4", 1.0, 1.04),
            ("F#4", 2.5, 1.08), (None, 1.5),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=-0.12, gain=0.66)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.40, pan=0.14, gain=0.48, base_oct=4, spread=0.52)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=0.5, pattern="alberti", vel=0.48, pan=-0.30, gain=0.44)
        tr.play_bass("cello", prog, style="driving", vel=0.78, pan=0.0, gain=0.80)
        tr.play_bass("low_brass", prog, style="march", vel=0.62, pan=-0.18, gain=0.54)
        tr.play_melody("brass_horn", mel_a, start_beat=0.0, vel=0.78, pan=0.22, gain=0.76, octave_shift=-1)
        tr.play_melody("strings_lead", mel_a, start_beat=0.0, vel=0.74, pan=-0.18, gain=0.70)
        tr.play_melody("oboe", orenthia_minor_quote_a, start_beat=0.0, vel=0.68, pan=-0.26, gain=0.64)
        tr.play_melody("flute", orenthia_minor_quote_a[14:], start_beat=16.0, vel=0.60, pan=0.28, gain=0.50)
        tr.play_melody("trumpet", mel_b, start_beat=32.0, vel=0.78, pan=0.18, gain=0.74)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.80, pan=-0.18, gain=0.76)
        tr.play_melody("brass_horn", horn_war_counter_b, start_beat=32.0, vel=0.76, pan=0.26, gain=0.72)
        tr.play_timpani_roll("B2", 30.0, 2.0, vel_start=0.30, vel_end=0.86, pan=-0.10, gain=0.72)
        tr.play_timpani_roll("B2", 62.0, 2.0, vel_start=0.30, vel_end=0.88, pan=0.10, gain=0.74)
        tr.play_percussion("march", prog, gain=0.78)
        return tr.finalize(-14.0), {"title": "March of the Divided Realm", "category": "overworld", "key": "E minor", "bpm": 118, "meter": "4/4"}

    # 5-8. CASTLE TIERS 1..4 (Progressive orchestral evolution of Fortress Alabaster!)
    if track_id == "bgm_castle_t1":
        tr = TrackRenderer(92, 3, 16, seed, reverb_wet=0.36, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.22)
        prog = [
            ("C", 3), ("G", 3), ("Am", 3), ("Em", 3),
            ("F", 3), ("C", 3), ("Dm", 3), ("G", 3),
            ("Am", 3), ("F", 3), ("C", 3), ("G", 3),
            ("F", 3), ("Em", 3), ("Dm", 3), ("G", 3),
        ]
        mel = [
            ("G4", 1.0, 0.92), ("C5", 1.5, 1.02), ("D5", 0.5, 0.96), ("E5", 2.0, 1.06), ("D5", 1.0, 0.96),
            ("C5", 1.5, 1.00), ("A4", 0.5, 0.92), ("E5", 1.0, 1.04), ("B4", 2.5, 0.94), (None, 0.5),
            ("A4", 1.0, 0.96), ("C5", 1.0, 1.00), ("F5", 1.0, 1.08), ("E5", 2.0, 1.04), ("C5", 1.0, 0.94),
            ("D5", 1.5, 1.00), ("E5", 0.5, 0.96), ("D5", 1.0, 0.98), ("B4", 2.5, 0.92), (None, 0.5),
            # B section: quiet promise in sunlit alabaster stone
            ("C5", 2.0, 1.02), ("E5", 1.0, 1.06), ("F5", 1.5, 1.08), ("E5", 0.5, 0.98), ("C5", 1.0, 0.96),
            ("G5", 2.0, 1.10), ("E5", 1.0, 1.00), ("D5", 2.5, 0.96), (None, 0.5),
            ("C5", 1.5, 1.00), ("D5", 0.5, 0.96), ("F5", 1.0, 1.06), ("E5", 2.0, 1.04), ("G4", 1.0, 0.92),
            ("A4", 1.5, 0.98), ("C5", 0.5, 0.96), ("D5", 1.0, 1.02), ("D5", 2.5, 0.94), (None, 0.5),
        ]
        # Intimate solo cello entering in Section B (first loyal allies gathering in the quiet ruins)
        solo_cello_t1_b = [
            ("A3", 2.0, 0.98), ("E3", 1.0, 0.92), ("F3", 2.0, 1.02), ("A3", 1.0, 0.98),
            ("G3", 2.0, 1.04), ("C4", 1.0, 1.02), ("B3", 2.0, 0.98), ("G3", 1.0, 0.92),
            ("A3", 2.0, 1.02), ("F3", 1.0, 0.94), ("G3", 2.0, 1.00), ("E3", 1.0, 0.92),
            ("F3", 2.0, 1.00), ("A3", 1.0, 0.98), ("G3", 2.5, 0.94), (None, 0.5),
        ]
        # Sparse echoing alabaster courtyard harp droplets
        harp_ruin_drops = [
            (0.0, "G4"), (1.5, "E5"), (6.0, "A4"), (7.5, "C5"),
            (12.0, "A4"), (13.5, "C5"), (18.0, "F4"), (21.0, "B4"),
            (24.0, "E5"), (27.0, "A4"), (30.0, "G4"), (33.0, "B4"),
            (36.0, "A4"), (39.0, "G4"), (42.0, "F4"), (45.0, "D5"),
        ]
        tr.play_strum_waltz("lute", prog, vel=0.60, pan=0.24, gain=0.74)
        tr.play_bass("pizzicato", prog, style="waltz", vel=0.64, pan=-0.10, gain=0.72)
        tr.play_chords_pad("strings_pad", prog[8:], vel=0.34, pan=0.0, gain=0.48, start_beat=24.0)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.80, pan=-0.16, gain=0.90)
        tr.play_melody("solo_cello", solo_cello_t1_b, start_beat=24.0, vel=0.70, pan=0.14, gain=0.66)
        for bt, h_n in harp_ruin_drops:
            tr.play_note("harp", h_n, bt, 2.2, vel=0.46, pan=-0.28 if int(bt) % 6 == 0 else 0.30, gain=0.54)
        for bt, c_n in [(24.0, "E5"), (30.0, "G5"), (36.0, "F5"), (45.0, "D5")]:
            tr.play_note("celesta", c_n, bt, 1.8, vel=0.36, pan=-0.34, gain=0.40)
        for bt, b_n in [(0.0, "C4"), (24.0, "A3")]:
            tr.play_note("bell", b_n, bt, 2.4, vel=0.38, pan=0.30, gain=0.38)
        return tr.finalize(-16.0), {"title": "Alabaster Ruins (Tier 1)", "category": "castle", "key": "C major", "bpm": 92, "meter": "3/4"}

    if track_id == "bgm_castle_t2":
        tr = TrackRenderer(100, 3, 16, seed, reverb_wet=0.30, reverb_decay=0.78, hall_size="concert", hall_mix=0.18)
        prog = [
            ("C", 3), ("G", 3), ("Am", 3), ("Em", 3),
            ("F", 3), ("C", 3), ("Dm", 3), ("G", 3),
            ("Am", 3), ("F", 3), ("C", 3), ("G", 3),
            ("F", 3), ("G", 3), ("C", 3), ("G", 3),
        ]
        mel = [
            ("G4", 1.0, 0.94), ("C5", 1.5, 1.04), ("D5", 0.5, 0.98), ("E5", 1.5, 1.06), ("G5", 0.5, 1.08), ("D5", 1.0, 0.98),
            ("C5", 1.5, 1.02), ("A4", 0.5, 0.94), ("E5", 1.0, 1.06), ("B4", 2.0, 0.98), ("G4", 1.0, 0.92),
            ("A4", 1.0, 0.98), ("C5", 1.0, 1.02), ("F5", 1.0, 1.08), ("E5", 1.5, 1.04), ("D5", 0.5, 0.96), ("C5", 1.0, 0.98),
            ("D5", 1.5, 1.02), ("F5", 0.5, 1.04), ("E5", 1.0, 1.02), ("D5", 2.5, 0.96), (None, 0.5),
            # B section: rising stonework, hearth fires lit
            ("E5", 1.5, 1.06), ("C5", 0.5, 0.96), ("A5", 1.0, 1.12), ("F5", 1.5, 1.06), ("E5", 0.5, 0.98), ("C5", 1.0, 0.96),
            ("G5", 1.5, 1.10), ("F5", 0.5, 1.00), ("E5", 1.0, 1.02), ("D5", 2.0, 1.00), ("B4", 1.0, 0.94),
            ("C5", 1.0, 1.00), ("F5", 1.0, 1.06), ("A5", 1.0, 1.12), ("G5", 1.5, 1.08), ("F5", 0.5, 1.00), ("D5", 1.0, 0.96),
            ("E5", 2.0, 1.06), ("C5", 1.0, 0.98), ("D5", 2.5, 0.96), (None, 0.5),
        ]
        # Cheerful pastoral oboe counter-melody bringing Tier 2's courtyard alive
        counter_oboe_t2 = [
            (None, 1.5), ("E4", 0.5, 0.92), ("G4", 1.0, 1.00), ("B4", 2.0, 1.04), ("G4", 1.0, 0.94),
            ("E4", 1.5, 0.98), ("C5", 0.5, 1.02), ("A4", 1.0, 1.00), ("G4", 2.0, 0.96), (None, 1.0),
            ("C5", 2.0, 1.04), ("A4", 1.0, 0.98), ("G4", 1.5, 1.00), ("F4", 0.5, 0.94), ("E4", 1.0, 0.94),
            ("F4", 1.5, 1.00), ("A4", 0.5, 1.02), ("G4", 1.0, 1.00), ("B4", 2.0, 0.98), (None, 1.0),
            # B weaving duet in warm 3rds & 6ths
            ("C5", 2.0, 1.04), ("E5", 1.0, 1.06), ("C5", 1.5, 1.02), ("A4", 0.5, 0.96), ("A4", 1.0, 0.96),
            ("E5", 1.5, 1.08), ("D5", 0.5, 1.00), ("C5", 1.0, 1.00), ("B4", 2.0, 0.98), ("G4", 1.0, 0.94),
            ("A4", 1.0, 1.00), ("C5", 1.0, 1.04), ("F5", 1.0, 1.10), ("D5", 1.5, 1.06), ("B4", 0.5, 0.96), ("G4", 1.0, 0.94),
            ("C5", 2.0, 1.04), ("G4", 1.0, 0.96), ("B4", 2.0, 0.98), (None, 1.0),
        ]
        # Warm solo cello tenor counter-line in Section B
        solo_cello_t2_b = [
            ("A3", 2.0, 1.02), ("C4", 1.0, 1.04), ("A3", 2.0, 1.00), ("F3", 1.0, 0.94),
            ("E3", 2.0, 1.00), ("G3", 1.0, 1.02), ("G3", 2.0, 1.00), ("D3", 1.0, 0.94),
            ("F3", 2.0, 1.02), ("A3", 1.0, 1.04), ("B3", 2.0, 1.04), ("G3", 1.0, 0.96),
            ("G3", 2.0, 1.02), ("E3", 1.0, 0.96), ("G3", 2.0, 0.98), (None, 1.0),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="waltz", vel=0.54, pan=0.28, gain=0.64)
        tr.play_strum_waltz("lute", prog, vel=0.54, pan=-0.28, gain=0.60)
        tr.play_arpeggio("mandolin", prog[8:], step_beats=1.0, pattern="updown", vel=0.42, pan=0.32, gain=0.44, base_oct=4, add_octave=False, start_beat=24.0)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=0.0, gain=0.64)
        tr.play_bass("cello", prog, style="waltz", vel=0.68, pan=-0.05, gain=0.74)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.86)
        tr.play_melody("oboe", counter_oboe_t2, start_beat=0.0, vel=0.62, pan=0.22, gain=0.58)
        tr.play_melody("solo_cello", solo_cello_t2_b, start_beat=24.0, vel=0.68, pan=0.12, gain=0.58)
        tr.play_melody("strings_lead", mel[22:], start_beat=24.0, vel=0.56, pan=-0.24, gain=0.44)
        for bt, b_n in [(0.0, "C4"), (24.0, "G4")]:
            tr.play_note("bell", b_n, bt, 2.0, vel=0.40, pan=-0.30, gain=0.38)
        tr.play_percussion("waltz_soft", prog, gain=0.60)
        return tr.finalize(-15.2), {"title": "Rising Keep (Tier 2)", "category": "castle", "key": "C major", "bpm": 100, "meter": "3/4"}

    if track_id == "bgm_castle_t3":
        tr = TrackRenderer(106, 4, 16, seed, reverb_wet=0.28, reverb_decay=0.76, hall_size="concert", hall_mix=0.18)
        prog = [
            ("D", 4), ("A", 4), ("Bm", 4), ("F#m", 4),
            ("G", 4), ("D", 4), ("Em", 4), ("A", 4),
            ("Bm", 4), ("G", 4), ("D", 4), ("A", 4),
            ("G", 4), ("F#m", 4), ("Em", 4), ("A7", 4),
        ]
        mel_a = [
            ("A4", 1.0, 0.96), ("D5", 1.5, 1.06), ("E5", 0.5, 1.00), ("F#5", 1.0, 1.08),
            ("E5", 1.5, 1.04), ("C#5", 0.5, 0.96), ("A4", 2.0, 0.96),
            ("B4", 1.0, 1.00), ("D5", 1.0, 1.04), ("F#5", 1.0, 1.10), ("E5", 1.0, 1.02),
            ("C#5", 2.5, 1.02), (None, 0.5), ("A4", 1.0, 0.96),
            ("B4", 1.0, 1.00), ("D5", 1.0, 1.04), ("G5", 1.0, 1.10), ("F#5", 1.0, 1.04),
            ("F#5", 1.0, 1.04), ("E5", 0.5, 0.98), ("D5", 0.5, 0.96), ("A4", 2.0, 0.98),
            ("B4", 1.0, 1.00), ("C#5", 1.0, 1.02), ("D5", 1.0, 1.06), ("E5", 1.0, 1.08),
            ("E5", 3.0, 1.06), (None, 1.0),
        ]
        # Bustling citadel oboe counter-melody (merchants, guildhalls, lively energy)
        counter_oboe_t3_a = [
            (None, 2.0), ("F#4", 1.0, 0.98), ("A4", 1.0, 1.04),
            ("A4", 1.5, 1.02), ("E4", 0.5, 0.94), ("C#5", 2.0, 1.04),
            ("D5", 1.5, 1.06), ("B4", 0.5, 0.98), ("F#4", 1.0, 0.96), ("B4", 1.0, 1.02),
            ("A4", 2.0, 1.02), ("F#4", 2.0, 0.96),
            ("G4", 1.5, 1.02), ("B4", 0.5, 1.00), ("D5", 1.0, 1.08), ("B4", 1.0, 1.00),
            ("A4", 1.5, 1.04), ("F#4", 0.5, 0.96), ("D4", 2.0, 0.96),
            ("G4", 1.0, 1.00), ("A4", 1.0, 1.04), ("B4", 1.0, 1.06), ("G4", 1.0, 0.98),
            ("A4", 2.5, 1.04), (None, 1.5),
        ]
        mel_b = [
            ("F#5", 1.5, 1.08), ("D5", 0.5, 0.98), ("B5", 1.0, 1.12), ("A5", 1.0, 1.04),
            ("G5", 1.5, 1.06), ("F#5", 0.5, 0.98), ("D5", 2.0, 1.00),
            ("A5", 1.5, 1.08), ("G5", 0.5, 1.00), ("F#5", 1.0, 1.04), ("D5", 1.0, 0.98),
            ("E5", 2.5, 1.04), (None, 0.5), ("F#5", 1.0, 1.02),
            ("G5", 1.0, 1.04), ("B5", 1.0, 1.10), ("A5", 1.0, 1.08), ("G5", 1.0, 1.02),
            ("F#5", 1.5, 1.06), ("E5", 0.5, 0.98), ("D5", 2.0, 1.00),
            ("E5", 1.0, 1.02), ("F#5", 1.0, 1.06), ("G5", 1.0, 1.08), ("F#5", 1.0, 1.04),
            ("E5", 3.0, 1.06), (None, 1.0),
        ]
        # Noble French horn entering in Tier 3 Section B (stepping toward Tier 4's full majesty!)
        horn_citadel_b = [
            ("B3", 2.0, 1.04), ("D4", 1.0, 1.06), ("F#4", 1.0, 1.10),
            ("D4", 2.0, 1.04), ("G4", 2.0, 1.08),
            ("F#4", 2.0, 1.06), ("A4", 2.0, 1.08),
            ("E4", 2.0, 1.04), ("A4", 1.5, 1.06), (None, 0.5),
            ("D4", 1.5, 1.04), ("G4", 0.5, 1.02), ("B4", 2.0, 1.10),
            ("A4", 2.0, 1.06), ("F#4", 2.0, 1.02),
            ("G4", 2.0, 1.04), ("B4", 1.0, 1.08), ("G4", 1.0, 1.02),
            ("A4", 2.5, 1.08), (None, 1.5),
        ]
        # Sparkling flute descant soaring over Section B market bustle
        flute_citadel_descant_b = [
            (None, 2.0), ("D6", 1.0, 1.06), ("C#6", 1.0, 1.02),
            ("B5", 1.5, 1.06), ("A5", 0.5, 0.98), ("G5", 2.0, 1.00),
            ("D6", 1.5, 1.10), ("B5", 0.5, 1.00), ("A5", 2.0, 1.02),
            ("C#6", 2.5, 1.06), (None, 1.5),
            ("B5", 1.0, 1.04), ("D6", 1.0, 1.10), ("C#6", 1.0, 1.06), ("B5", 1.0, 1.02),
            ("A5", 1.5, 1.06), ("F#5", 0.5, 0.98), ("A5", 2.0, 1.02),
            ("G5", 1.0, 1.00), ("A5", 1.0, 1.04), ("B5", 1.0, 1.08), ("D6", 1.0, 1.10),
            ("C#6", 2.5, 1.06), (None, 1.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.52, pan=0.30, gain=0.58)
        tr.play_arpeggio("mandolin", prog, step_beats=0.5, pattern="alberti", vel=0.44, pan=-0.32, gain=0.46, base_oct=4, add_octave=False)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=-0.12, gain=0.64)
        tr.play_bass("pizzicato", prog, style="march", vel=0.70, pan=0.0, gain=0.74)
        tr.play_bass("cello", prog[8:], style="half", vel=0.64, pan=-0.06, gain=0.62, start_beat=32.0)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.84)
        tr.play_melody("oboe", counter_oboe_t3_a, start_beat=0.0, vel=0.64, pan=0.22, gain=0.58)
        tr.play_melody("accordion", mel_b, start_beat=32.0, vel=0.72, pan=0.18, gain=0.70)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.76, pan=-0.16, gain=0.72)
        tr.play_melody("brass_horn", horn_citadel_b, start_beat=32.0, vel=0.72, pan=0.26, gain=0.66)
        tr.play_melody("flute", flute_citadel_descant_b, start_beat=32.0, vel=0.62, pan=-0.28, gain=0.52)
        for bt, b_n in [(0.0, "D5"), (32.0, "B4")]:
            tr.play_note("bell", b_n, bt, 2.0, vel=0.42, pan=-0.28, gain=0.40)
        tr.play_snare_roll(30.5, 1.5, vel_start=0.20, vel_end=0.68, pan=0.18, gain=0.54, step_beats=0.25)
        tr.play_percussion("folk_4", prog, gain=0.70)
        return tr.finalize(-14.6), {"title": "Bustling Citadel (Tier 3)", "category": "castle", "key": "D major", "bpm": 106, "meter": "4/4"}

    if track_id == "bgm_castle_t4":
        tr = TrackRenderer(108, 4, 16, seed, reverb_wet=0.30, reverb_decay=0.80, hall_size="concert", hall_mix=0.20)
        prog = [
            ("D", 4), ("A", 4), ("Bm", 4), ("F#m", 4),
            ("G", 4), ("D", 4), ("Em", 4), ("A", 4),
            ("G", 4), ("A", 4), ("F#m", 4), ("Bm", 4),
            ("G", 4), ("D", 4), ("Em", 4), ("A7", 4),
        ]
        mel_a = [
            ("A4", 0.5, 0.94), ("D5", 0.5, 1.00), ("F#5", 1.5, 1.08), ("G5", 0.5, 1.00), ("A5", 1.0, 1.10),
            ("A5", 1.5, 1.06), ("E5", 0.5, 0.96), ("C#5", 2.0, 0.98),
            ("D5", 1.0, 1.00), ("F#5", 1.0, 1.04), ("B5", 1.0, 1.10), ("A5", 1.0, 1.02),
            ("A5", 2.0, 1.06), ("F#5", 1.0, 1.00), ("D5", 1.0, 0.96),
            ("G5", 1.5, 1.06), ("A5", 0.5, 1.00), ("B5", 1.0, 1.10), ("A5", 1.0, 1.02),
            ("A5", 1.0, 1.04), ("F#5", 0.5, 0.96), ("D5", 0.5, 0.94), ("F#5", 2.0, 1.02),
            ("E5", 1.0, 0.98), ("G5", 1.0, 1.04), ("F#5", 1.0, 1.02), ("D5", 1.0, 0.96),
            ("E5", 3.0, 1.04), (None, 1.0),
        ]
        # Warm pastoral oboe bustling courtyard counterpoint (contrary motion against flute)
        counter_oboe_a = [
            (None, 1.5), ("F#4", 0.5, 0.94), ("A4", 1.0, 1.02), ("F#4", 1.0, 0.96),
            ("E4", 1.5, 0.98), ("A4", 0.5, 0.94), ("C#5", 1.0, 1.06), ("A4", 1.0, 0.98),
            ("F#4", 1.0, 1.00), ("B4", 1.0, 1.06), ("D5", 1.0, 1.08), ("B4", 1.0, 0.98),
            ("C#5", 1.5, 1.04), ("A4", 0.5, 0.94), ("F#4", 2.0, 0.96),
            ("B4", 1.0, 1.02), ("D5", 1.0, 1.06), ("G4", 1.0, 0.96), ("B4", 1.0, 1.00),
            ("A4", 1.5, 1.04), ("F#4", 0.5, 0.94), ("D4", 2.0, 0.96),
            ("G4", 1.0, 0.98), ("B4", 1.0, 1.04), ("A4", 1.0, 1.02), ("G4", 1.0, 0.96),
            ("A4", 2.0, 1.04), ("C#5", 1.0, 1.02), (None, 1.0),
        ]
        # Celebratory French horn independent counter-lines (Section A)
        horn_celebrate_a = [
            ("D4", 2.0, 1.04), ("F#4", 1.0, 1.02), ("A4", 1.0, 1.08),
            ("E4", 2.0, 1.00), ("A4", 2.0, 1.04),
            ("F#4", 2.0, 1.04), ("D4", 1.0, 0.96), ("F#4", 1.0, 1.02),
            ("C#4", 2.0, 0.98), ("F#4", 2.0, 1.04),
            ("G4", 2.0, 1.06), ("D4", 1.0, 0.96), ("B3", 1.0, 0.94),
            ("D4", 2.0, 1.02), ("A4", 2.0, 1.06),
            ("G4", 2.0, 1.02), ("E4", 2.0, 0.98),
            ("E4", 1.0, 1.00), ("F#4", 0.5, 1.02), ("G4", 0.5, 1.04), ("A4", 1.5, 1.10), (None, 0.5),
        ]
        mel_b = [
            ("B5", 1.5, 1.08), ("A5", 0.5, 0.98), ("G5", 1.0, 1.02), ("B5", 1.0, 1.08),
            ("A5", 1.5, 1.06), ("G5", 0.5, 0.96), ("E5", 2.0, 0.98),
            ("A5", 1.5, 1.06), ("B5", 0.5, 1.02), ("C#6", 1.0, 1.12), ("A5", 1.0, 1.04),
            ("B5", 2.5, 1.08), (None, 0.5), ("A5", 1.0, 1.02),
            ("G5", 1.0, 1.04), ("B5", 1.0, 1.08), ("D6", 1.0, 1.14), ("B5", 1.0, 1.04),
            ("A5", 1.5, 1.06), ("F#5", 0.5, 0.96), ("D5", 2.0, 0.98),
            ("E5", 1.0, 1.00), ("F#5", 1.0, 1.04), ("G5", 1.0, 1.08), ("B5", 1.0, 1.10),
            ("A5", 3.0, 1.08), (None, 1.0),
        ]
        # Radiant celebratory flute descant soaring over Section B
        flute_descant_b = [
            (None, 1.5), ("D6", 0.5, 1.02), ("B5", 1.0, 1.06), ("G5", 1.0, 0.98),
            ("C#6", 1.5, 1.08), ("E6", 0.5, 1.04), ("A5", 2.0, 1.00),
            ("C#6", 1.0, 1.04), ("F#6", 1.0, 1.10), ("E6", 1.0, 1.04), ("C#6", 1.0, 1.00),
            ("D6", 2.5, 1.08), (None, 0.5), ("B5", 1.0, 0.98),
            ("B5", 1.0, 1.02), ("D6", 1.0, 1.08), ("G6", 1.0, 1.12), ("D6", 1.0, 1.04),
            ("F#6", 1.5, 1.10), ("D6", 0.5, 1.00), ("A5", 2.0, 0.98),
            ("G5", 1.0, 0.98), ("A5", 1.0, 1.02), ("B5", 1.0, 1.06), ("D6", 1.0, 1.10),
            ("C#6", 2.5, 1.08), (None, 1.5),
        ]
        # Triumphant Fortress Alabaster French horn counter-fanfare (Section B)
        horn_celebrate_b = [
            ("D4", 2.0, 1.04), ("G4", 1.0, 1.06), ("B4", 1.0, 1.10),
            ("A4", 2.0, 1.06), ("E4", 2.0, 1.00),
            ("F#4", 2.0, 1.04), ("A4", 1.0, 1.06), ("C#5", 1.0, 1.10),
            ("B4", 2.0, 1.08), ("F#4", 2.0, 1.00),
            ("D4", 1.5, 1.04), ("G4", 0.5, 1.02), ("B4", 1.0, 1.08), ("G4", 1.0, 1.02),
            ("F#4", 2.0, 1.06), ("A4", 2.0, 1.08),
            ("G4", 2.0, 1.04), ("B4", 1.0, 1.08), ("G4", 1.0, 1.02),
            ("A4", 1.5, 1.08), ("G4", 0.5, 1.00), ("E4", 1.5, 0.98), (None, 0.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.56, pan=0.32, gain=0.62)
        tr.play_arpeggio("mandolin", prog[:8], step_beats=0.5, pattern="alberti", vel=0.40, pan=-0.32, gain=0.38, base_oct=4, add_octave=False)
        tr.play_arpeggio("celesta", prog[8:], step_beats=1.0, pattern="updown", vel=0.40, pan=-0.34, gain=0.44, base_oct=4, start_beat=32.0)
        tr.play_chords_pad("strings_pad", prog, vel=0.48, pan=-0.10, gain=0.70)
        tr.play_chords_pad("choir", prog[8:], vel=0.42, pan=0.0, gain=0.48, base_oct=4, spread=0.55, start_beat=32.0)
        tr.play_bass("cello", prog, style="march", vel=0.76, pan=0.0, gain=0.80)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.82)
        tr.play_melody("oboe", counter_oboe_a, start_beat=0.0, vel=0.64, pan=0.22, gain=0.58)
        tr.play_melody("brass_horn", horn_celebrate_a, start_beat=0.0, vel=0.72, pan=0.26, gain=0.66)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.84, pan=-0.14, gain=0.80)
        tr.play_melody("trumpet", mel_b, start_beat=32.0, vel=0.68, pan=0.18, gain=0.58)
        tr.play_melody("flute", flute_descant_b, start_beat=32.0, vel=0.64, pan=-0.28, gain=0.54)
        tr.play_melody("brass_horn", horn_celebrate_b, start_beat=32.0, vel=0.76, pan=0.24, gain=0.70)
        # Celebratory castle courtyard bells & festival tambourine sparkle in Section B
        for bt, b_note in [(0.0, "D5"), (32.0, "G4"), (48.0, "D5")]:
            tr.play_note("bell", b_note, bt, 2.0, vel=0.46, pan=-0.28, gain=0.42)
        for bar in range(8, 16):
            for sub in (1.0, 3.0):
                add_mono_to_stereo(tr.buf, synth_tambourine(0.52, tr.rng), tr.beat_to_sample(bar * 4.0 + sub, 2.5), 0.30, 0.44)
        tr.play_percussion("march", prog, gain=0.60)
        return tr.finalize(-14.2), {"title": "Fortress of 108 Stars (Tier 4)", "category": "castle", "key": "D major", "bpm": 108, "meter": "4/4"}

    # 9. TOWN PEACEFUL: "Sunlit Hearth" (F major, 104 BPM, 4/4, 16 bars = 36.92s)
    if track_id == "bgm_town_peaceful":
        tr = TrackRenderer(104, 4, 16, seed, reverb_wet=0.26, reverb_decay=0.74, hall_size="chamber", hall_mix=0.16)
        prog = [
            ("F", 4), ("C", 4), ("Dm", 4), ("Am", 4),
            ("Bb", 4), ("F", 4), ("Gm", 4), ("C", 4),
            ("Dm", 4), ("Bb", 4), ("C", 4), ("F", 4),
            ("Gm", 4), ("Dm", 4), ("Bb", 4), ("C7", 4),
        ]
        mel_a = [
            ("C5", 1.0, 0.96), ("F5", 1.5, 1.06), ("G5", 0.5, 1.00), ("A5", 1.0, 1.08),
            ("G5", 1.0, 1.02), ("E5", 1.0, 0.98), ("C5", 2.0, 0.96),
            ("D5", 1.5, 1.00), ("F5", 0.5, 0.98), ("A5", 1.0, 1.08), ("G5", 1.0, 1.00),
            ("E5", 3.0, 1.00), (None, 1.0),
            ("D5", 1.0, 0.98), ("F5", 1.0, 1.04), ("Bb5", 1.0, 1.10), ("A5", 1.0, 1.04),
            ("A5", 1.0, 1.04), ("G5", 0.5, 0.98), ("F5", 0.5, 0.96), ("C5", 2.0, 0.96),
            ("D5", 1.0, 0.98), ("G5", 1.0, 1.04), ("F5", 1.0, 1.02), ("D5", 1.0, 0.96),
            ("E5", 3.0, 1.02), (None, 1.0),
        ]
        mel_b = [
            ("A5", 1.5, 1.08), ("G5", 0.5, 1.00), ("F5", 1.0, 1.02), ("D5", 1.0, 0.96),
            ("Bb5", 1.5, 1.10), ("A5", 0.5, 1.02), ("F5", 2.0, 1.00),
            ("G5", 1.0, 1.02), ("A5", 1.0, 1.06), ("G5", 1.0, 1.04), ("E5", 1.0, 0.98),
            ("F5", 2.5, 1.06), (None, 0.5), ("C5", 1.0, 0.96),
            ("D5", 1.5, 1.02), ("G5", 0.5, 1.00), ("Bb5", 1.0, 1.10), ("A5", 1.0, 1.04),
            ("F5", 1.5, 1.04), ("E5", 0.5, 0.96), ("D5", 2.0, 0.98),
            ("F5", 1.0, 1.02), ("G5", 1.0, 1.06), ("A5", 1.0, 1.10), ("F5", 1.0, 1.02),
            ("G5", 3.0, 1.04), (None, 1.0),
        ]
        # Warm rustic pastoral oboe conversational counter-melody
        counter_oboe_town = [
            (None, 2.0), ("A4", 1.0, 0.98), ("C5", 1.0, 1.02),
            ("C5", 1.5, 1.02), ("G4", 0.5, 0.94), ("E4", 2.0, 0.94),
            ("F4", 1.5, 0.98), ("A4", 0.5, 1.00), ("F4", 1.0, 0.98), ("D4", 1.0, 0.94),
            ("C4", 2.0, 0.96), ("E4", 1.5, 0.98), (None, 0.5),
            ("F4", 1.0, 0.98), ("Bb4", 1.0, 1.04), ("D5", 1.0, 1.08), ("C5", 1.0, 1.02),
            ("C5", 1.5, 1.02), ("A4", 0.5, 0.96), ("F4", 2.0, 0.96),
            ("G4", 1.5, 1.00), ("Bb4", 0.5, 1.00), ("A4", 1.0, 1.02), ("G4", 1.0, 0.96),
            ("G4", 2.0, 1.00), ("C5", 1.5, 1.02), (None, 0.5),
            # B village hearth duet
            ("F4", 2.0, 1.02), ("A4", 1.0, 1.04), ("F4", 1.0, 0.98),
            ("D4", 1.5, 0.98), ("F4", 0.5, 1.00), ("Bb4", 2.0, 1.06),
            ("C5", 1.5, 1.04), ("Bb4", 0.5, 0.98), ("G4", 2.0, 0.98),
            ("A4", 2.5, 1.04), (None, 1.5),
            ("G4", 1.5, 1.00), ("Bb4", 0.5, 1.02), ("D5", 1.0, 1.08), ("C5", 1.0, 1.02),
            ("A4", 1.5, 1.04), ("G4", 0.5, 0.96), ("F4", 2.0, 0.98),
            ("D4", 1.0, 0.98), ("F4", 1.0, 1.02), ("Bb4", 1.0, 1.06), ("D5", 1.0, 1.08),
            ("C5", 2.5, 1.04), (None, 1.5),
        ]
        # Warm hearth solo cello tenor counter-line in Section B
        solo_cello_town_b = [
            ("D3", 2.0, 1.00), ("A3", 2.0, 1.04),
            ("F3", 2.0, 1.02), ("Bb3", 2.0, 1.06),
            ("G3", 2.0, 1.02), ("C4", 2.0, 1.04),
            ("A3", 2.5, 1.04), (None, 1.5),
            ("G3", 2.0, 1.02), ("Bb3", 2.0, 1.06),
            ("A3", 2.0, 1.04), ("F3", 2.0, 0.98),
            ("Bb3", 2.0, 1.04), ("F3", 2.0, 1.00),
            ("G3", 2.0, 1.02), ("E3", 1.5, 0.96), (None, 0.5),
        ]
        tr.play_arpeggio("lute", prog, step_beats=0.5, pattern="alberti", vel=0.54, pan=0.26, gain=0.66)
        tr.play_arpeggio("mandolin", prog, step_beats=0.5, pattern="updown", vel=0.40, pan=-0.32, gain=0.42, base_oct=4, add_octave=False)
        tr.play_arpeggio("harp", prog[8:], step_beats=1.0, pattern="updown", vel=0.48, pan=0.32, gain=0.52, start_beat=32.0)
        tr.play_bass("pizzicato", prog, style="half", vel=0.68, pan=-0.12, gain=0.74)
        tr.play_chords_pad("strings_pad", prog, vel=0.38, pan=0.0, gain=0.56)
        tr.play_melody("flute", mel_a + mel_b, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.86)
        tr.play_melody("oboe", counter_oboe_town, start_beat=0.0, vel=0.62, pan=0.22, gain=0.58)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.64, pan=-0.24, gain=0.52)
        tr.play_melody("solo_cello", solo_cello_town_b, start_beat=32.0, vel=0.70, pan=0.14, gain=0.62)
        for bt, c_n in [(0.0, "A5"), (16.0, "F5"), (32.0, "A5"), (48.0, "Bb5")]:
            tr.play_note("celesta", c_n, bt, 1.6, vel=0.36, pan=-0.34, gain=0.38)
        tr.play_percussion("folk_4", prog, gain=0.60)
        return tr.finalize(-15.0), {"title": "Sunlit Hearth", "category": "town", "key": "F major", "bpm": 104, "meter": "4/4"}

    # 10. PORT SUNHAVEN: "Breeze of Sunhaven Port" (Bb major, 116 BPM, 6/8, 12 bars = 37.24s)
    if track_id == "bgm_port_sunhaven":
        tr = TrackRenderer(116, 6, 12, seed, reverb_wet=0.25, reverb_decay=0.72, hall_size="chamber", hall_mix=0.15)
        prog = [
            ("Bb", 6), ("F", 6), ("Gm", 6), ("Eb", 6),
            ("Bb", 6), ("F", 6), ("Cm", 6), ("F7", 6),
            ("Eb", 6), ("Bb", 6), ("Cm", 6), ("F", 6),
        ]
        mel = [
            ("F5", 2.0, 1.04), ("D5", 1.0, 0.96), ("Bb5", 2.0, 1.10), ("G5", 1.0, 1.00),
            ("A5", 2.0, 1.06), ("F5", 1.0, 0.98), ("C5", 3.0, 0.96),
            ("D5", 2.0, 1.00), ("G5", 1.0, 1.02), ("Bb5", 2.0, 1.10), ("A5", 1.0, 1.02),
            ("G5", 3.0, 1.04), ("Eb5", 2.0, 0.96), (None, 1.0),
            ("F5", 1.0, 1.00), ("D5", 1.0, 0.96), ("F5", 1.0, 1.02), ("Bb5", 2.0, 1.10), ("D6", 1.0, 1.12),
            ("C6", 2.0, 1.08), ("A5", 1.0, 1.00), ("F5", 3.0, 0.98),
            ("G5", 2.0, 1.04), ("Eb5", 1.0, 0.96), ("G5", 2.0, 1.06), ("F5", 1.0, 0.98),
            ("A5", 4.5, 1.06), (None, 1.5),
            # B section: sunlit harbor sails billowing
            ("G5", 2.0, 1.06), ("Bb5", 1.0, 1.04), ("Eb6", 2.0, 1.14), ("D6", 1.0, 1.06),
            ("D6", 2.0, 1.10), ("C6", 1.0, 1.02), ("Bb5", 3.0, 1.04),
            ("G5", 1.0, 1.00), ("A5", 1.0, 1.04), ("Bb5", 1.0, 1.06), ("C6", 2.0, 1.10), ("G5", 1.0, 1.00),
            ("A5", 4.5, 1.08), (None, 1.5),
        ]
        # Sparkling Mediterranean mandolin counter-melody dancing with the accordion
        mandolin_port_counter = [
            (None, 3.0), ("D5", 1.0, 0.98), ("F5", 1.0, 1.02), ("D5", 1.0, 0.96),
            (None, 3.0), ("C5", 1.0, 0.98), ("A4", 1.0, 0.96), ("F4", 1.0, 0.94),
            (None, 3.0), ("G5", 1.0, 1.02), ("D5", 1.0, 0.98), ("Bb4", 1.0, 0.96),
            ("Bb4", 2.0, 0.98), ("Eb5", 1.0, 1.02), ("G5", 2.0, 1.06), (None, 1.0),
            (None, 3.0), ("F5", 1.0, 1.02), ("Bb5", 1.0, 1.08), ("F5", 1.0, 1.00),
            (None, 3.0), ("A5", 1.0, 1.04), ("F5", 1.0, 1.00), ("C5", 1.0, 0.96),
            ("Eb5", 2.0, 1.02), ("C5", 1.0, 0.96), ("Eb5", 2.0, 1.04), ("D5", 1.0, 0.98),
            ("C5", 2.0, 1.00), ("F5", 1.0, 1.04), ("A5", 1.5, 1.08), (None, 1.5),
            # B bright mandolin harmony
            ("Bb5", 2.0, 1.06), ("G5", 1.0, 1.00), ("Bb5", 2.0, 1.08), ("G5", 1.0, 1.00),
            ("F5", 2.0, 1.04), ("D5", 1.0, 0.98), ("F5", 3.0, 1.02),
            ("Eb5", 1.0, 1.00), ("F5", 1.0, 1.02), ("G5", 1.0, 1.04), ("Eb5", 2.0, 1.04), ("C5", 1.0, 0.98),
            ("F5", 2.0, 1.04), ("C5", 1.0, 0.98), ("F5", 1.5, 1.04), (None, 1.5),
        ]
        # Nautical oboe counter-line + soaring flute sea-breeze descant in Section B
        oboe_port_b = [
            ("Eb5", 2.0, 1.04), ("G5", 1.0, 1.06), ("Bb5", 2.0, 1.10), ("G5", 1.0, 1.00),
            ("F5", 2.0, 1.04), ("D5", 1.0, 0.98), ("F5", 3.0, 1.02),
            ("Eb5", 2.0, 1.02), ("G5", 1.0, 1.06), ("Eb5", 2.0, 1.04), ("C5", 1.0, 0.96),
            ("F5", 3.0, 1.06), ("C5", 1.5, 0.98), (None, 1.5),
        ]
        flute_port_descant_b = [
            ("Bb5", 2.0, 1.04), ("Eb6", 1.0, 1.08), ("G6", 2.0, 1.12), ("F6", 1.0, 1.04),
            ("F6", 2.0, 1.08), ("Eb6", 1.0, 1.02), ("D6", 3.0, 1.04),
            ("C6", 1.0, 1.02), ("D6", 1.0, 1.06), ("Eb6", 1.0, 1.08), ("G6", 2.0, 1.10), ("Eb6", 1.0, 1.02),
            ("F6", 4.5, 1.08), (None, 1.5),
        ]
        tr.add_river_shimmer(level=0.014)
        tr.play_strum_waltz("lute", prog, vel=0.58, pan=0.26, gain=0.68)
        tr.play_arpeggio("harp", prog, step_beats=1.0, pattern="updown", vel=0.44, pan=-0.28, gain=0.52)
        tr.play_chords_pad("strings_pad", prog[8:], vel=0.40, pan=0.0, gain=0.54, start_beat=48.0)
        tr.play_bass("pizzicato", prog, style="jig", vel=0.70, pan=0.0, gain=0.76)
        tr.play_bass("cello", prog[8:], style="jig", vel=0.66, pan=-0.08, gain=0.62, start_beat=48.0)
        tr.play_melody("accordion", mel, start_beat=0.0, vel=0.78, pan=0.14, gain=0.78)
        tr.play_melody("mandolin", mandolin_port_counter, start_beat=0.0, vel=0.68, pan=-0.30, gain=0.62)
        tr.play_melody("flute", mel[:24], start_beat=0.0, vel=0.60, pan=-0.20, gain=0.58)
        tr.play_melody("oboe", oboe_port_b, start_beat=48.0, vel=0.64, pan=0.24, gain=0.58)
        tr.play_melody("flute", flute_port_descant_b, start_beat=48.0, vel=0.66, pan=-0.26, gain=0.56)
        tr.play_percussion("folk_68", prog, gain=0.72)
        return tr.finalize(-14.6), {"title": "Breeze of Sunhaven Port", "category": "town", "key": "Bb major", "bpm": 116, "meter": "6/8"}

    # 11. SENATE CITY: "Halls of the Marble Senate" (Gm, 96 BPM, 4/4, 12 bars = 30.00s)
    if track_id == "bgm_senate_city":
        tr = TrackRenderer(96, 4, 12, seed, reverb_wet=0.34, reverb_decay=0.80, hall_size="cathedral", hall_mix=0.22)
        prog = [
            ("Gm", 4), ("D", 4), ("Eb", 4), ("Bb", 4),
            ("Cm", 4), ("Gm", 4), ("A7", 4), ("D", 4),
            ("Eb", 4), ("F", 4), ("Gm", 4), ("D7", 4),
        ]
        mel_a = [
            ("G5", 1.5, 1.04), ("A5", 0.5, 0.98), ("Bb5", 1.0, 1.08), ("G5", 1.0, 1.00),
            ("F#5", 1.5, 1.04), ("D5", 0.5, 0.96), ("A5", 2.0, 1.06),
            ("G5", 1.0, 1.02), ("Eb5", 1.0, 0.96), ("Bb5", 1.0, 1.10), ("G5", 1.0, 1.00),
            ("F5", 2.5, 1.02), (None, 0.5), ("D5", 1.0, 0.94),
            ("Eb5", 1.5, 1.02), ("G5", 0.5, 0.98), ("C6", 1.0, 1.12), ("A5", 1.0, 1.04),
            ("Bb5", 1.5, 1.06), ("G5", 0.5, 0.98), ("D5", 2.0, 0.98),
            ("E5", 1.0, 1.02), ("G5", 1.0, 1.06), ("A5", 1.0, 1.10), ("G5", 1.0, 1.02),
            ("F#5", 3.0, 1.08), (None, 1.0),
        ]
        # Baroque contrapuntal oboe answering the Senate violins with poised intrigue (32 beats)
        oboe_senate_a = [
            (None, 2.0), ("D5", 1.0, 0.98), ("Bb4", 1.0, 0.94),
            ("A4", 2.0, 1.00), ("F#4", 2.0, 0.96),
            (None, 1.5), ("G4", 0.5, 0.96), ("Bb4", 1.0, 1.02), ("G4", 1.0, 0.96),
            ("D5", 2.0, 1.04), ("Bb4", 1.5, 0.96), (None, 0.5),
            (None, 1.5), ("C5", 0.5, 0.98), ("Eb5", 1.0, 1.06), ("C5", 1.0, 1.00),
            ("D5", 2.0, 1.04), ("Bb4", 2.0, 0.98),
            ("C#5", 1.5, 1.04), ("E5", 0.5, 1.02), ("G5", 1.0, 1.08), ("E5", 1.0, 1.00),
            ("D5", 2.5, 1.06), (None, 1.5),
        ]
        mel_b = [
            ("Bb5", 1.5, 1.08), ("G5", 0.5, 1.00), ("Eb5", 1.0, 1.00), ("Bb5", 1.0, 1.10),
            ("A5", 1.5, 1.08), ("F5", 0.5, 0.98), ("C5", 2.0, 1.00),
            ("D5", 1.0, 1.02), ("G5", 1.0, 1.06), ("Bb5", 1.0, 1.12), ("A5", 1.0, 1.04),
            ("F#5", 3.0, 1.08), (None, 1.0),
        ]
        # Aristocratic solo cello counter-line across all 12 bars (48 beats)
        solo_cello_senate = [
            ("G3", 2.0, 1.02), ("Bb3", 1.0, 1.04), ("G3", 1.0, 0.96),
            ("A3", 2.0, 1.04), ("F#3", 2.0, 0.98),
            ("G3", 2.0, 1.02), ("Eb3", 2.0, 0.96),
            ("F3", 2.0, 1.00), ("D3", 1.5, 0.94), (None, 0.5),
            ("G3", 1.5, 1.02), ("Eb3", 0.5, 0.96), ("C3", 2.0, 0.98),
            ("G3", 2.0, 1.04), ("D3", 2.0, 0.98),
            ("E3", 2.0, 1.02), ("G3", 2.0, 1.04),
            ("F#3", 2.5, 1.06), (None, 1.5),
            # B marble-hall stately descent
            ("G3", 2.0, 1.06), ("Eb3", 2.0, 1.00),
            ("F3", 2.0, 1.04), ("A3", 2.0, 1.06),
            ("Bb3", 1.5, 1.08), ("A3", 0.5, 1.00), ("G3", 1.0, 1.02), ("D3", 1.0, 0.96),
            ("A3", 2.5, 1.08), (None, 1.5),
        ]
        # Noble independent Senate French horn fanfare counter-voice in Section B (16 beats)
        horn_senate_b = [
            ("Eb4", 2.0, 1.06), ("G4", 1.0, 1.08), ("Bb4", 1.0, 1.12),
            ("F4", 2.0, 1.06), ("A4", 2.0, 1.08),
            ("G4", 2.0, 1.08), ("D4", 1.0, 1.00), ("G4", 1.0, 1.06),
            ("A4", 2.0, 1.10), ("F#4", 1.5, 1.04), (None, 0.5),
        ]
        tr.play_arpeggio("harpsichord", prog, step_beats=0.5, pattern="alberti", vel=0.54, pan=0.28, gain=0.64)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=1.0, pattern="updown", vel=0.46, pan=-0.28, gain=0.44)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=-0.12, gain=0.66)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.34, pan=0.10, gain=0.40, base_oct=4, spread=0.52, start_beat=32.0)
        tr.play_bass("cello", prog, style="march", vel=0.70, pan=0.0, gain=0.76)
        tr.play_melody("strings_lead", mel_a + mel_b, start_beat=0.0, vel=0.80, pan=-0.16, gain=0.82)
        tr.play_melody("oboe", oboe_senate_a, start_beat=0.0, vel=0.64, pan=0.22, gain=0.60)
        tr.play_melody("solo_cello", solo_cello_senate, start_beat=0.0, vel=0.74, pan=-0.22, gain=0.68)
        tr.play_melody("brass_horn", horn_senate_b, start_beat=32.0, vel=0.74, pan=0.24, gain=0.70)
        for bt, b_n in [(0.0, "G3"), (32.0, "Eb4")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.44, pan=-0.30, gain=0.42)
        tr.play_timpani_roll("D2", 30.0, 2.0, vel_start=0.22, vel_end=0.74, pan=-0.10, gain=0.62)
        return tr.finalize(-15.0), {"title": "Halls of the Marble Senate", "category": "town", "key": "G minor", "bpm": 96, "meter": "4/4"}

    # 12. HIGHLAND FROST: "Peaks of Silverfrost" (Bm Dorian, 88 BPM, 3/4, 16 bars = 32.73s)
    if track_id == "bgm_highland_frost":
        tr = TrackRenderer(88, 3, 16, seed, reverb_wet=0.42, reverb_decay=0.86, hall_size="cathedral", hall_mix=0.25)
        prog = [
            ("Bm", 3), ("A", 3), ("G", 3), ("F#m", 3),
            ("Em", 3), ("Bm", 3), ("A", 3), ("F#m", 3),
            ("G", 3), ("A", 3), ("Bm", 3), ("D", 3),
            ("Em", 3), ("G", 3), ("A", 3), ("F#7", 3),
        ]
        mel = [
            ("F#5", 2.0, 1.02), ("D5", 1.0, 0.94), ("E5", 2.0, 1.00), ("C#5", 1.0, 0.92),
            ("D5", 1.5, 0.98), ("B4", 0.5, 0.92), ("G5", 1.0, 1.08), ("F#5", 3.0, 1.04),
            ("E5", 2.0, 1.00), ("G5", 1.0, 1.06), ("F#5", 2.0, 1.04), ("D5", 1.0, 0.94),
            ("E5", 1.5, 1.00), ("D5", 0.5, 0.94), ("C#5", 1.0, 0.96), ("C#5", 2.5, 0.94), (None, 0.5),
            # B section: alpine ridge vista opening wide
            ("B5", 2.0, 1.10), ("G5", 1.0, 1.00), ("A5", 2.0, 1.08), ("E5", 1.0, 0.96),
            ("F#5", 1.5, 1.04), ("A5", 0.5, 1.04), ("B5", 1.0, 1.12), ("A5", 3.0, 1.08),
            ("G5", 2.0, 1.04), ("E5", 1.0, 0.96), ("D5", 1.5, 0.98), ("G5", 0.5, 1.02), ("B5", 1.0, 1.10),
            ("A5", 2.0, 1.06), ("E5", 1.0, 0.96), ("F#5", 2.5, 0.98), (None, 0.5),
        ]
        # Wistful oboe echoing across snow-covered highland valleys (48 beats)
        oboe_frost_echo = [
            (None, 2.0), ("B4", 1.0, 0.92), ("C#5", 2.0, 0.98), ("A4", 1.0, 0.90),
            ("B4", 2.0, 0.98), ("D5", 1.0, 1.02), ("C#5", 2.0, 0.96), (None, 1.0),
            ("G4", 2.0, 0.96), ("B4", 1.0, 1.00), ("D5", 2.0, 1.02), ("B4", 1.0, 0.94),
            ("C#5", 2.0, 1.00), ("A4", 1.0, 0.94), ("A4", 2.0, 0.92), (None, 1.0),
            # B soaring snow-ridge counterpoint
            ("D5", 2.0, 1.04), ("B4", 1.0, 0.96), ("C#5", 2.0, 1.04), ("A4", 1.0, 0.96),
            ("D5", 2.0, 1.06), ("F#5", 1.0, 1.08), ("F#5", 2.0, 1.04), ("D5", 1.0, 0.96),
            ("B4", 2.0, 1.00), ("G4", 1.0, 0.94), ("B4", 2.0, 1.02), ("D5", 1.0, 1.04),
            ("C#5", 2.0, 1.04), ("A#4", 1.0, 0.98), ("A#4", 2.0, 0.96), (None, 1.0),
        ]
        # Warm solo cello & distant alpine horn entering in Section B (24 beats each)
        solo_cello_frost_b = [
            ("G3", 2.0, 1.02), ("D3", 1.0, 0.94), ("A3", 2.0, 1.04), ("E3", 1.0, 0.96),
            ("B3", 2.0, 1.06), ("F#3", 1.0, 0.98), ("A3", 2.0, 1.04), ("F#3", 1.0, 0.96),
            ("G3", 2.0, 1.02), ("E3", 1.0, 0.94), ("G3", 2.0, 1.04), ("D3", 1.0, 0.96),
            ("E3", 2.0, 1.02), ("A3", 1.0, 1.04), ("F#3", 2.5, 0.98), (None, 0.5),
        ]
        horn_alpine_calls_b = [
            ("D4", 3.0, 1.04), ("E4", 3.0, 1.06),
            ("F#4", 2.0, 1.08), ("B4", 1.0, 1.10), ("A4", 3.0, 1.06),
            ("G4", 3.0, 1.04), ("B4", 2.0, 1.08), ("G4", 1.0, 0.98),
            ("E4", 2.0, 1.02), ("A4", 1.0, 1.06), ("F#4", 2.5, 1.00), (None, 0.5),
        ]
        tr.play_arpeggio("celesta", prog, step_beats=0.5, pattern="waltz", vel=0.44, pan=0.30, gain=0.54, base_oct=4)
        tr.play_arpeggio("harp", prog, step_beats=1.0, pattern="updown", vel=0.46, pan=-0.26, gain=0.58)
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=0.0, gain=0.70)
        tr.play_chords_pad("choir", prog[8:], vel=0.38, pan=0.0, gain=0.46, base_oct=4, spread=0.56, start_beat=24.0)
        tr.play_bass("cello", prog, style="waltz", vel=0.64, pan=0.0, gain=0.72)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.84, pan=-0.18, gain=0.88)
        tr.play_melody("oboe", oboe_frost_echo, start_beat=0.0, vel=0.58, pan=0.22, gain=0.54)
        tr.play_melody("solo_cello", solo_cello_frost_b, start_beat=24.0, vel=0.72, pan=-0.14, gain=0.64)
        tr.play_melody("brass_horn", horn_alpine_calls_b, start_beat=24.0, vel=0.64, pan=0.26, gain=0.56)
        for bt, b_n in [(0.0, "B4"), (24.0, "D5"), (36.0, "G4")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.42, pan=-0.30, gain=0.40)
        return tr.finalize(-15.5), {"title": "Peaks of Silverfrost", "category": "field", "key": "B Dorian", "bpm": 88, "meter": "3/4"}

    # 13. ABBEY CHOIR: "Sanctum of the First Seal" (D Dorian, 72 BPM, 4/4, 10 bars = 33.33s)
    if track_id == "bgm_abbey_choir":
        tr = TrackRenderer(72, 4, 10, seed, reverb_wet=0.46, reverb_decay=0.88, hall_size="cathedral", hall_mix=0.28)
        prog = [
            ("Dm", 4), ("C", 4), ("G", 4), ("Dm", 4),
            ("F", 4), ("C", 4), ("Gm", 4), ("A", 4),
            ("Bb", 4), ("A7", 4),
        ]
        mel = [
            ("A4", 2.0, 0.96), ("D5", 1.5, 1.04), ("E5", 0.5, 0.98),
            ("G5", 2.0, 1.08), ("E5", 2.0, 1.00),
            ("F#5", 1.5, 1.06), ("G5", 0.5, 1.02), ("D5", 2.0, 1.00),
            ("D5", 3.0, 0.96), (None, 1.0),
            # B section: sacred First Seal illumination
            ("A5", 2.0, 1.10), ("F5", 1.5, 1.04), ("E5", 0.5, 0.98),
            ("G5", 2.0, 1.06), ("C5", 2.0, 0.96),
            ("D5", 1.5, 1.02), ("F5", 0.5, 1.00), ("G5", 1.5, 1.06), ("F5", 0.5, 0.98),
            ("E5", 3.0, 1.02), (None, 1.0),
            ("F5", 2.0, 1.06), ("D5", 1.0, 0.98), ("F5", 1.0, 1.04),
            ("E5", 3.0, 0.98), (None, 1.0),
        ]
        # Renaissance Dorian cantus-firmus oboe polyphony weaving gently against flute (40 beats)
        oboe_sacred_poly = [
            (None, 2.0), ("F4", 2.0, 0.96),
            ("E4", 2.0, 0.98), ("G4", 2.0, 1.02),
            ("B4", 2.0, 1.04), ("G4", 2.0, 0.98),
            ("A4", 2.5, 1.00), (None, 1.5),
            ("C5", 2.0, 1.04), ("A4", 2.0, 1.00),
            ("G4", 2.0, 1.00), ("E4", 2.0, 0.96),
            ("G4", 2.0, 1.02), ("Bb4", 2.0, 1.06),
            ("A4", 2.5, 1.04), (None, 1.5),
            ("D5", 2.0, 1.06), ("Bb4", 2.0, 1.00),
            ("A4", 3.0, 1.00), (None, 1.0),
        ]
        # Deep devotional solo cello chant voice (40 beats)
        solo_cello_abbey = [
            ("D3", 2.0, 1.00), ("F3", 2.0, 1.02),
            ("E3", 2.0, 1.00), ("C3", 2.0, 0.96),
            ("D3", 2.0, 1.02), ("B2", 2.0, 0.96),
            ("A2", 2.0, 0.96), ("D3", 1.5, 1.00), (None, 0.5),
            ("F3", 2.0, 1.04), ("C3", 2.0, 0.98),
            ("E3", 2.0, 1.02), ("G3", 2.0, 1.04),
            ("G3", 2.0, 1.04), ("D3", 2.0, 0.98),
            ("E3", 2.0, 1.02), ("C#3", 1.5, 0.98), (None, 0.5),
            ("D3", 2.0, 1.04), ("F3", 2.0, 1.06),
            ("E3", 2.5, 1.00), (None, 1.5),
        ]
        # Luminous soprano choir descant hovering over bars 5-10 (24 beats)
        choir_abbey_descant = [
            ("C6", 2.0, 1.02), ("A5", 2.0, 0.98),
            ("G5", 2.0, 1.00), ("E5", 2.0, 0.94),
            ("G5", 2.0, 1.02), ("Bb5", 2.0, 1.06),
            ("A5", 3.0, 1.04), (None, 1.0),
            ("Bb5", 2.0, 1.06), ("F5", 2.0, 0.98),
            ("A5", 3.0, 1.02), (None, 1.0),
        ]
        tr.play_chords_pad("organ", prog, vel=0.54, pan=0.0, gain=0.70)
        tr.play_chords_pad("choir", prog, vel=0.56, pan=0.0, gain=0.76, base_oct=4, spread=0.58)
        tr.play_chords_pad("strings_pad", prog, vel=0.38, pan=-0.10, gain=0.50)
        tr.play_arpeggio("harp", prog, step_beats=1.0, pattern="updown", vel=0.44, pan=0.28, gain=0.50)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.68, pan=-0.20, gain=0.70)
        tr.play_melody("oboe", oboe_sacred_poly, start_beat=0.0, vel=0.58, pan=0.22, gain=0.56)
        tr.play_melody("solo_cello", solo_cello_abbey, start_beat=0.0, vel=0.72, pan=-0.14, gain=0.66)
        tr.play_melody("choir", choir_abbey_descant, start_beat=16.0, vel=0.62, pan=0.14, gain=0.54)
        # Stained-glass celesta highlights & slow tolling cathedral bells on phrase starts
        for bt, c_n in [(0.0, "A5"), (16.0, "C6"), (24.0, "Bb5"), (32.0, "F5")]:
            tr.play_note("celesta", c_n, bt, 2.0, vel=0.36, pan=0.32, gain=0.38)
        for bar, note in [(0, "D4"), (4, "F4"), (8, "A3")]:
            tr.play_note("bell", note, bar * 4.0, 2.2, vel=0.54, pan=-0.30, gain=0.58)
        return tr.finalize(-15.5), {"title": "Sanctum of the First Seal", "category": "sacred", "key": "D Dorian", "bpm": 72, "meter": "4/4"}

    # 14. TAVERN DICE: "Chinchirorin & Ale" (A Dorian, 132 BPM, 6/8, 12 bars = 32.73s)
    if track_id == "bgm_tavern_dice":
        tr = TrackRenderer(132, 6, 12, seed, reverb_wet=0.20, reverb_decay=0.68, hall_size="chamber", hall_mix=0.13)
        prog = [
            ("Am", 6), ("G", 6), ("Am", 6), ("Em", 6),
            ("F", 6), ("C", 6), ("Dm", 6), ("E7", 6),
            ("Am", 6), ("G", 6), ("F", 6), ("E", 6),
        ]
        mel = [
            ("A5", 1.0, 1.04), ("C6", 1.0, 1.06), ("A5", 1.0, 1.00), ("E5", 2.0, 1.02), ("A5", 1.0, 1.00),
            ("G5", 1.0, 1.04), ("B5", 1.0, 1.08), ("G5", 1.0, 1.00), ("D5", 2.0, 1.00), ("G5", 1.0, 0.98),
            ("A5", 1.0, 1.04), ("G5", 1.0, 1.00), ("E5", 1.0, 0.98), ("C5", 2.0, 1.00), ("E5", 1.0, 0.98),
            ("G5", 2.0, 1.06), ("E5", 1.0, 0.98), ("B4", 3.0, 0.96),
            ("A5", 1.0, 1.06), ("F5", 1.0, 1.00), ("A5", 1.0, 1.04), ("C6", 2.0, 1.12), ("A5", 1.0, 1.02),
            ("G5", 1.0, 1.04), ("E5", 1.0, 0.98), ("G5", 1.0, 1.02), ("C6", 2.0, 1.10), ("G5", 1.0, 1.00),
            ("F5", 1.0, 1.02), ("A5", 1.0, 1.08), ("F5", 1.0, 1.00), ("D5", 2.0, 0.98), ("F5", 1.0, 1.00),
            ("E5", 4.0, 1.06), (None, 2.0),
            # B reel: foot-stomping Chinchirorin dice shake!
            ("C6", 1.0, 1.10), ("B5", 1.0, 1.04), ("A5", 1.0, 1.02), ("E5", 1.0, 0.98), ("A5", 1.0, 1.04), ("C6", 1.0, 1.08),
            ("B5", 1.0, 1.10), ("A5", 1.0, 1.04), ("G5", 1.0, 1.02), ("D5", 1.0, 0.98), ("G5", 1.0, 1.04), ("B5", 1.0, 1.08),
            ("A5", 1.0, 1.08), ("G5", 1.0, 1.02), ("F5", 1.0, 1.00), ("C5", 2.0, 1.00), ("A5", 1.0, 1.06),
            ("G#5", 2.0, 1.10), ("E5", 2.0, 1.04), (None, 2.0),
        ]
        # Mischievous teasing oboe counter-jig (72 beats)
        oboe_dice_counter = [
            (None, 3.0), ("C5", 1.0, 0.98), ("E5", 1.0, 1.04), ("C5", 1.0, 0.96),
            (None, 3.0), ("B4", 1.0, 0.98), ("D5", 1.0, 1.04), ("B4", 1.0, 0.96),
            (None, 3.0), ("A4", 1.0, 0.98), ("C5", 1.0, 1.02), ("A4", 1.0, 0.96),
            ("B4", 2.0, 1.02), ("G4", 1.0, 0.96), ("E4", 2.0, 0.94), (None, 1.0),
            ("C5", 2.0, 1.04), ("A4", 1.0, 0.98), ("F4", 2.0, 0.98), ("A4", 1.0, 1.00),
            ("C5", 2.0, 1.04), ("G4", 1.0, 0.98), ("E4", 2.0, 0.96), ("G4", 1.0, 1.00),
            ("A4", 2.0, 1.04), ("F4", 1.0, 0.98), ("A4", 2.0, 1.02), ("D5", 1.0, 1.04),
            ("B4", 2.0, 1.06), ("G#4", 2.0, 1.02), (None, 2.0),
            # B reel cheeky oboe harmony
            ("E5", 1.0, 1.04), ("D5", 1.0, 1.00), ("C5", 1.0, 1.02), ("A4", 1.0, 0.98), ("C5", 1.0, 1.02), ("E5", 1.0, 1.06),
            ("D5", 1.0, 1.04), ("C5", 1.0, 1.00), ("B4", 1.0, 1.00), ("G4", 1.0, 0.96), ("B4", 1.0, 1.02), ("D5", 1.0, 1.06),
            ("C5", 1.0, 1.04), ("B4", 1.0, 1.00), ("A4", 1.0, 1.00), ("F4", 2.0, 0.98), ("C5", 1.0, 1.04),
            ("B4", 2.0, 1.06), ("G#4", 2.0, 1.02), (None, 2.0),
        ]
        # Crisp mandolin double-course tavern chop & B-section fiddle drive
        tr.play_strum_waltz("lute", prog, vel=0.62, pan=0.26, gain=0.70)
        tr.play_arpeggio("mandolin", prog, step_beats=1.0, pattern="updown", vel=0.48, pan=-0.32, gain=0.52, base_oct=4, add_octave=False)
        tr.play_bass("pizzicato", prog, style="jig", vel=0.74, pan=-0.10, gain=0.78)
        tr.play_melody("accordion", mel, start_beat=0.0, vel=0.78, pan=0.14, gain=0.76)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.66, pan=-0.22, gain=0.66)
        tr.play_melody("oboe", oboe_dice_counter, start_beat=0.0, vel=0.62, pan=0.26, gain=0.56)
        tr.play_melody("strings_lead", mel[37:], start_beat=48.0, vel=0.72, pan=-0.16, gain=0.62)
        tr.play_snare_roll(46.5, 1.5, vel_start=0.22, vel_end=0.74, pan=0.16, gain=0.56, step_beats=0.25)
        tr.play_percussion("folk_68", prog, gain=0.80)
        return tr.finalize(-14.2), {"title": "Chinchirorin & Ale", "category": "minigame", "key": "A Dorian", "bpm": 132, "meter": "6/8"}

    # 15. COOKING SHOWDOWN: "Iron Chef of Alabaster!" (C major, 142 BPM, 4/4, 20 bars = 33.80s)
    if track_id == "bgm_cooking_showdown":
        tr = TrackRenderer(142, 4, 20, seed, reverb_wet=0.20, reverb_decay=0.66, hall_size="chamber", hall_mix=0.14)
        prog = [
            ("C", 4), ("G", 4), ("Am", 4), ("G", 4),
            ("F", 4), ("C", 4), ("D7", 4), ("G", 4),
            ("C", 4), ("E7", 4), ("Am", 4), ("F", 4),
            ("C", 4), ("G", 4), ("C", 4), ("G", 4),
            ("F", 4), ("G", 4), ("Am", 4), ("G7", 4),
        ]
        mel_a = [
            ("G5", 0.5, 1.02), ("C6", 0.5, 1.06), ("E6", 1.0, 1.12), ("D6", 0.5, 1.02), ("C6", 0.5, 1.00), ("G5", 1.0, 1.02),
            ("B5", 0.5, 1.04), ("D6", 0.5, 1.08), ("B5", 1.0, 1.06), ("G5", 1.5, 1.00), (None, 0.5),
            ("A5", 0.5, 1.02), ("C6", 0.5, 1.06), ("E6", 1.0, 1.12), ("C6", 1.0, 1.04), ("A5", 1.0, 1.00),
            ("G5", 1.0, 1.02), ("B5", 1.0, 1.06), ("D6", 1.5, 1.10), (None, 0.5),
            ("A5", 0.5, 1.04), ("C6", 0.5, 1.08), ("F6", 1.0, 1.14), ("E6", 0.5, 1.04), ("D6", 0.5, 1.00), ("C6", 1.0, 1.04),
            ("E6", 1.0, 1.08), ("C6", 1.0, 1.04), ("G5", 1.5, 1.00), (None, 0.5),
            ("F#5", 0.5, 1.02), ("A5", 0.5, 1.06), ("D6", 1.0, 1.12), ("C6", 1.0, 1.06), ("A5", 1.0, 1.00),
            ("G5", 1.0, 1.04), ("A5", 0.5, 1.02), ("B5", 0.5, 1.06), ("D6", 1.5, 1.12), (None, 0.5),
        ]
        # Virtuosic playful oboe kitchen-chopping counter-melody (Section A: 32 beats)
        oboe_chef_a = [
            (None, 2.0), ("G4", 0.5, 0.98), ("C5", 0.5, 1.04), ("E5", 1.0, 1.08),
            ("D5", 1.0, 1.04), ("B4", 1.0, 1.00), ("G4", 1.5, 0.96), (None, 0.5),
            (None, 2.0), ("A4", 0.5, 1.00), ("C5", 0.5, 1.04), ("E5", 1.0, 1.08),
            ("D5", 1.0, 1.04), ("G4", 1.0, 1.00), ("B4", 1.5, 1.06), (None, 0.5),
            (None, 2.0), ("A4", 0.5, 1.02), ("C5", 0.5, 1.06), ("F5", 1.0, 1.10),
            ("E5", 1.0, 1.06), ("G4", 1.0, 1.00), ("C5", 1.5, 1.02), (None, 0.5),
            ("A4", 1.0, 1.04), ("F#4", 1.0, 1.00), ("D5", 1.0, 1.08), ("C5", 1.0, 1.02),
            ("B4", 1.0, 1.04), ("D5", 1.0, 1.08), ("G5", 1.5, 1.10), (None, 0.5),
        ]
        mel_b = [
            ("E5", 0.5, 1.02), ("G5", 0.5, 1.04), ("C6", 1.0, 1.10), ("G5", 1.0, 1.02), ("E5", 1.0, 1.00),
            ("G#5", 0.5, 1.06), ("B5", 0.5, 1.08), ("E6", 1.0, 1.14), ("D6", 1.0, 1.06), ("B5", 1.0, 1.02),
            ("C6", 0.5, 1.06), ("B5", 0.5, 1.02), ("A5", 1.0, 1.06), ("E5", 1.0, 1.00), ("A5", 1.0, 1.04),
            ("A5", 0.5, 1.04), ("G5", 0.5, 1.00), ("F5", 1.0, 1.04), ("C5", 1.0, 0.98), ("F5", 1.0, 1.04),
            ("E5", 0.5, 1.04), ("G5", 0.5, 1.06), ("C6", 1.0, 1.10), ("E6", 1.0, 1.14), ("C6", 1.0, 1.06),
            ("D6", 0.5, 1.08), ("B5", 0.5, 1.02), ("G5", 1.0, 1.04), ("B5", 1.0, 1.06), ("D6", 1.0, 1.12),
            ("C6", 1.0, 1.10), ("G5", 0.5, 1.02), ("C6", 0.5, 1.06), ("E6", 1.5, 1.14), (None, 0.5),
            ("D6", 0.5, 1.06), ("C6", 0.5, 1.02), ("B5", 1.0, 1.06), ("G5", 1.5, 1.02), (None, 0.5),
            # Final 4-bar plating climax!
            ("A5", 0.5, 1.08), ("C6", 0.5, 1.10), ("F6", 1.0, 1.14), ("C6", 1.0, 1.06), ("A5", 1.0, 1.02),
            ("B5", 0.5, 1.08), ("D6", 0.5, 1.10), ("G6", 1.0, 1.14), ("D6", 1.0, 1.08), ("B5", 1.0, 1.02),
            ("C6", 1.0, 1.10), ("E6", 1.0, 1.14), ("A5", 1.0, 1.08), ("C6", 1.0, 1.10),
            ("B5", 1.0, 1.10), ("D6", 1.0, 1.14), ("G5", 1.5, 1.08), (None, 0.5),
        ]
        # Theatrical Iron-Chef French horn counter-fanfare in Section B (48 beats)
        horn_chef_b = [
            ("G4", 2.0, 1.06), ("C5", 2.0, 1.10),
            ("G#4", 2.0, 1.08), ("B4", 2.0, 1.12),
            ("A4", 2.0, 1.08), ("E4", 2.0, 1.02),
            ("F4", 2.0, 1.06), ("A4", 2.0, 1.10),
            ("G4", 1.5, 1.06), ("C5", 0.5, 1.04), ("E5", 2.0, 1.12),
            ("D5", 2.0, 1.10), ("B4", 2.0, 1.06),
            ("C5", 2.0, 1.10), ("G4", 2.0, 1.04),
            ("B4", 2.0, 1.08), ("D5", 1.5, 1.10), (None, 0.5),
            ("A4", 2.0, 1.10), ("C5", 2.0, 1.12),
            ("B4", 2.0, 1.10), ("D5", 2.0, 1.14),
            ("E5", 2.0, 1.14), ("C5", 2.0, 1.08),
            ("D5", 2.0, 1.12), ("G4", 1.5, 1.06), (None, 0.5),
        ]
        # High flute jubilant plating-climax descant (bars 17-20: 16 beats)
        flute_chef_climax = [
            ("C6", 1.0, 1.06), ("F6", 1.0, 1.12), ("A6", 1.0, 1.14), ("F6", 1.0, 1.06),
            ("D6", 1.0, 1.08), ("G6", 1.0, 1.14), ("F6", 1.0, 1.08), ("D6", 1.0, 1.04),
            ("E6", 1.0, 1.10), ("G6", 1.0, 1.14), ("E6", 1.0, 1.08), ("C6", 1.0, 1.04),
            ("D6", 1.0, 1.10), ("F6", 1.0, 1.12), ("D6", 1.5, 1.08), (None, 0.5),
        ]
        tr.play_arpeggio("lute", prog, step_beats=0.5, pattern="alberti", vel=0.52, pan=0.28, gain=0.58)
        tr.play_arpeggio("mandolin", prog, step_beats=0.5, pattern="updown", vel=0.44, pan=-0.30, gain=0.46, base_oct=4, add_octave=False)
        tr.play_bass("pizzicato", prog, style="driving", vel=0.76, pan=0.0, gain=0.78)
        tr.play_melody("accordion", mel_a, start_beat=0.0, vel=0.80, pan=0.14, gain=0.78, octave_shift=-1)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.74, pan=-0.20, gain=0.72)
        tr.play_melody("oboe", oboe_chef_a, start_beat=0.0, vel=0.64, pan=0.24, gain=0.56)
        tr.play_melody("trumpet", mel_b, start_beat=32.0, vel=0.78, pan=0.16, gain=0.72, octave_shift=-1)
        tr.play_melody("accordion", mel_b, start_beat=32.0, vel=0.70, pan=-0.16, gain=0.64, octave_shift=-1)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.68, pan=-0.22, gain=0.58)
        tr.play_melody("brass_horn", horn_chef_b, start_beat=32.0, vel=0.74, pan=0.26, gain=0.64)
        tr.play_melody("flute", flute_chef_climax, start_beat=64.0, vel=0.70, pan=-0.26, gain=0.54)
        # Theatrical kitchen judge "DING!" bells & dramatic snare drumrolls
        for bt, b_n in [(32.0, "G5"), (64.0, "C6")]:
            tr.play_note("bell", b_n, bt, 1.4, vel=0.46, pan=0.30, gain=0.42)
        for rb in (30.5, 62.5, 78.5):
            tr.play_snare_roll(rb, 1.5, vel_start=0.24, vel_end=0.80, pan=0.16, gain=0.62, step_beats=0.25)
        tr.play_percussion("cooking", prog, gain=0.84)
        return tr.finalize(-13.8), {"title": "Iron Chef of Alabaster!", "category": "minigame", "key": "C major", "bpm": 142, "meter": "4/4"}

    # 16. DUNGEON RUINS: "Echoes of the Sunken Vault" (Cm, 86 BPM, 4/4, 12 bars = 33.49s)
    if track_id == "bgm_dungeon_ruins":
        tr = TrackRenderer(86, 4, 12, seed, reverb_wet=0.44, reverb_decay=0.86, hall_size="cathedral", hall_mix=0.26)
        prog = [
            ("Cm", 4), ("Ab", 4), ("Fm", 4), ("G", 4),
            ("Cm", 4), ("Eb", 4), ("Ab", 4), ("G7", 4),
            ("Fm", 4), ("Cm", 4), ("Ddim", 4), ("G", 4),
        ]
        mel = [
            ("G5", 2.0, 1.02), ("Eb5", 1.0, 0.96), ("D5", 1.0, 0.94),
            ("C5", 2.5, 1.00), (None, 0.5), ("Eb5", 1.0, 0.96),
            ("F5", 1.5, 1.02), ("Ab5", 0.5, 1.06), ("G5", 1.0, 1.02), ("F5", 1.0, 0.96),
            ("D5", 3.0, 0.98), (None, 1.0),
            ("G5", 1.5, 1.04), ("Bb5", 0.5, 1.08), ("C6", 1.0, 1.12), ("G5", 1.0, 1.02),
            ("Bb5", 2.0, 1.08), ("G5", 2.0, 1.00),
            ("Ab5", 1.5, 1.04), ("G5", 0.5, 0.98), ("Eb5", 1.0, 0.98), ("C5", 1.0, 0.94),
            ("D5", 3.0, 0.98), (None, 1.0),
            # B section: deep flooded chamber echo
            ("Ab5", 2.0, 1.08), ("F5", 1.0, 1.00), ("C5", 1.0, 0.96),
            ("G5", 2.0, 1.06), ("Eb5", 1.5, 0.98), (None, 0.5),
            ("F5", 1.5, 1.04), ("D5", 0.5, 0.98), ("Ab5", 1.0, 1.10), ("F5", 1.0, 1.00),
            ("G5", 3.0, 1.04), (None, 1.0),
        ]
        # Mysterious echoing oboe answering from across the sunken stone arches (48 beats)
        oboe_ruins_echo = [
            (None, 2.0), ("G4", 1.0, 0.92), ("Eb4", 1.0, 0.90),
            (None, 2.0), ("Ab4", 1.0, 0.96), ("G4", 1.0, 0.92),
            ("F4", 2.0, 0.96), ("C5", 1.0, 1.02), ("Ab4", 1.0, 0.94),
            ("G4", 2.5, 0.96), (None, 1.5),
            (None, 2.0), ("Eb5", 1.0, 1.02), ("C5", 1.0, 0.96),
            ("G4", 2.0, 0.98), ("Bb4", 2.0, 1.02),
            ("C5", 2.0, 1.02), ("Ab4", 2.0, 0.96),
            ("B4", 2.5, 1.04), (None, 1.5),
            # B dark harmonic tension
            ("C5", 2.0, 1.04), ("Ab4", 2.0, 0.98),
            ("Eb5", 2.0, 1.06), ("C5", 2.0, 0.98),
            ("D5", 2.0, 1.06), ("B4", 2.0, 1.02),
            ("B4", 2.5, 1.04), (None, 1.5),
        ]
        # Deep resonant solo cello singing the ancient vault's lament (48 beats)
        solo_cello_ruins = [
            ("C3", 2.0, 1.00), ("G3", 2.0, 1.04),
            ("Ab3", 2.0, 1.04), ("Eb3", 2.0, 0.96),
            ("F3", 2.0, 1.02), ("Ab3", 2.0, 1.06),
            ("G3", 2.5, 1.02), (None, 1.5),
            ("Eb3", 2.0, 1.00), ("G3", 2.0, 1.04),
            ("Bb3", 2.0, 1.06), ("G3", 2.0, 1.00),
            ("Ab3", 2.0, 1.04), ("Eb3", 2.0, 0.98),
            ("G3", 2.0, 1.04), ("D3", 1.5, 0.96), (None, 0.5),
            ("F3", 2.0, 1.04), ("C3", 2.0, 0.98),
            ("G3", 2.0, 1.06), ("Eb3", 2.0, 0.98),
            ("F3", 2.0, 1.04), ("D3", 2.0, 1.00),
            ("G3", 2.5, 1.04), (None, 1.5),
        ]
        tr.add_river_shimmer(level=0.022)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="down", vel=0.50, pan=0.28, gain=0.64)
        tr.play_arpeggio("celesta", prog, step_beats=2.0, pattern="updown", vel=0.38, pan=-0.30, gain=0.44, base_oct=4)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=0.0, gain=0.66)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.34, pan=0.0, gain=0.42, base_oct=4, spread=0.56, start_beat=32.0)
        tr.play_bass("cello", prog, style="sustained", vel=0.68, pan=0.06, gain=0.72)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.78, pan=-0.18, gain=0.84)
        tr.play_melody("oboe", oboe_ruins_echo, start_beat=0.0, vel=0.58, pan=0.24, gain=0.54)
        tr.play_melody("solo_cello", solo_cello_ruins, start_beat=0.0, vel=0.76, pan=-0.12, gain=0.70)
        for bt, b_n in [(0.0, "C3"), (16.0, "G3"), (32.0, "F3")]:
            tr.play_note("bell", b_n, bt, 2.4, vel=0.44, pan=0.28, gain=0.44)
        tr.play_timpani_roll("G2", 30.0, 2.0, vel_start=0.18, vel_end=0.66, pan=-0.12, gain=0.56)
        tr.play_percussion("dungeon_pulse", prog, gain=0.66)
        return tr.finalize(-15.8), {"title": "Echoes of the Sunken Vault", "category": "dungeon", "key": "C minor", "bpm": 86, "meter": "4/4"}

    # 17. DUNGEON CAVERN: "Obsidian Depths" (F#m Phrygian, 94 BPM, 4/4, 12 bars = 30.64s)
    if track_id == "bgm_dungeon_cavern":
        tr = TrackRenderer(94, 4, 12, seed, reverb_wet=0.44, reverb_decay=0.86, hall_size="cathedral", hall_mix=0.25)
        prog = [
            ("F#m", 4), ("G", 4), ("F#m", 4), ("Em", 4),
            ("D", 4), ("C#7", 4), ("F#m", 4), ("G", 4),
            ("Bm", 4), ("G", 4), ("F#m", 4), ("C#7", 4),
        ]
        mel = [
            ("F#5", 1.5, 1.04), ("G5", 0.5, 1.08), ("F#5", 1.0, 1.02), ("C#5", 1.0, 0.96),
            ("D5", 2.0, 1.04), ("B4", 2.0, 0.94),
            ("C#5", 1.5, 1.00), ("F#5", 0.5, 1.04), ("A5", 1.0, 1.10), ("G5", 1.0, 1.06),
            ("E5", 3.0, 0.98), (None, 1.0),
            ("F#5", 2.0, 1.06), ("D5", 1.0, 1.00), ("A4", 1.0, 0.94),
            ("C#5", 2.0, 1.04), ("F5", 1.0, 1.08), ("C#5", 1.0, 0.98),
            ("F#5", 1.5, 1.06), ("A5", 0.5, 1.08), ("G5", 1.0, 1.10), ("F#5", 1.0, 1.02),
            ("G5", 3.0, 1.08), (None, 1.0),
            ("B5", 1.5, 1.12), ("A5", 0.5, 1.04), ("F#5", 1.0, 1.02), ("D5", 1.0, 0.98),
            ("G5", 2.0, 1.08), ("D5", 2.0, 0.98),
            ("F#5", 1.5, 1.06), ("G5", 0.5, 1.10), ("F#5", 1.0, 1.02), ("C#5", 1.0, 0.98),
            ("F5", 3.0, 1.08), (None, 1.0),
        ]
        # Brooding Phrygian solo cello counter-line stalking beneath the obsidian arches (48 beats)
        solo_cello_cavern = [
            ("F#3", 2.0, 1.02), ("C#3", 1.0, 0.96), ("A3", 1.0, 1.04),
            ("G3", 2.0, 1.06), ("D3", 2.0, 0.96),
            ("F#3", 2.0, 1.04), ("A3", 2.0, 1.06),
            ("G3", 2.0, 1.02), ("E3", 1.5, 0.94), (None, 0.5),
            ("D3", 2.0, 1.02), ("F#3", 2.0, 1.06),
            ("G#3", 2.0, 1.06), ("F3", 2.0, 1.04),
            ("F#3", 2.0, 1.04), ("C#3", 2.0, 0.98),
            ("D3", 2.0, 1.04), ("B2", 1.5, 0.98), (None, 0.5),
            ("B3", 2.0, 1.08), ("F#3", 2.0, 1.02),
            ("G3", 2.0, 1.06), ("B3", 2.0, 1.08),
            ("A3", 2.0, 1.06), ("F#3", 2.0, 1.00),
            ("G#3", 2.0, 1.08), ("C#3", 1.5, 1.00), (None, 0.5),
        ]
        # Exotic Phrygian oboe echo calls (bars 5-12: 32 beats)
        oboe_cavern_b = [
            (None, 2.0), ("A4", 1.0, 0.98), ("F#4", 1.0, 0.94),
            ("G#4", 1.5, 1.04), ("F4", 0.5, 1.00), ("C#4", 2.0, 0.96),
            (None, 1.5), ("C#5", 0.5, 1.02), ("B4", 1.0, 1.06), ("A4", 1.0, 1.00),
            ("B4", 2.5, 1.06), (None, 1.5),
            ("D5", 1.5, 1.08), ("C#5", 0.5, 1.02), ("B4", 1.0, 1.02), ("F#4", 1.0, 0.96),
            ("B4", 2.0, 1.06), ("G4", 2.0, 0.98),
            ("A4", 1.5, 1.04), ("B4", 0.5, 1.08), ("A4", 1.0, 1.02), ("F#4", 1.0, 0.96),
            ("G#4", 2.5, 1.06), (None, 1.5),
        ]
        tr.play_chords_pad("organ", prog, vel=0.44, pan=0.0, gain=0.58)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.34, pan=-0.10, gain=0.44, base_oct=4, spread=0.56)
        tr.play_arpeggio("pizzicato", prog, step_beats=0.5, pattern="updown", vel=0.50, pan=-0.26, gain=0.62)
        tr.play_bass("cello", prog, style="half", vel=0.72, pan=0.0, gain=0.76)
        tr.play_bass("low_brass", prog[4:], style="sustained", vel=0.58, pan=0.18, gain=0.52, start_beat=16.0)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.78, pan=0.16, gain=0.78)
        tr.play_melody("solo_cello", solo_cello_cavern, start_beat=0.0, vel=0.74, pan=-0.18, gain=0.68)
        tr.play_melody("oboe", oboe_cavern_b, start_beat=16.0, vel=0.62, pan=0.26, gain=0.56)
        # Crystalline stalactite celesta glints & resonant bronze cavern bells + subterranean timpani rumbles
        for bt, c_n in [(2.0, "C#6"), (6.0, "G5"), (18.0, "A5"), (34.0, "F#6"), (42.0, "G5")]:
            tr.play_note("celesta", c_n, bt, 1.8, vel=0.38, pan=-0.34, gain=0.40)
        for bar, note in [(0, "F#4"), (4, "D4"), (8, "B4")]:
            tr.play_note("bell", note, bar * 4.0, 1.8, vel=0.46, pan=-0.30, gain=0.50)
        for rb, pn in [(14.0, "E2"), (30.0, "G2"), (46.0, "C#2")]:
            tr.play_timpani_roll(pn, rb, 2.0, vel_start=0.20, vel_end=0.72, pan=0.12, gain=0.58)
        tr.play_percussion("dungeon_pulse", prog, gain=0.76)
        return tr.finalize(-15.5), {"title": "Obsidian Depths", "category": "dungeon", "key": "F# Phrygian", "bpm": 94, "meter": "4/4"}

    # 18. DUNGEON MARSH: "Mists of the Ashfen" (Ebm Dorian, 82 BPM, 6/8, 8 bars = 35.12s)
    if track_id == "bgm_dungeon_marsh":
        tr = TrackRenderer(82, 6, 8, seed, reverb_wet=0.45, reverb_decay=0.86, hall_size="cathedral", hall_mix=0.26)
        prog = [
            ("Ebm", 6), ("Ab", 6), ("Gb", 6), ("Bb7", 6),
            ("Cb", 6), ("Ebm", 6), ("Fm", 6), ("Bb7", 6),
        ]
        # Replace 'Cb' with enharmonic 'B'
        prog = [(("B" if s == "Cb" else s), d) for s, d in prog]
        mel = [
            ("Bb4", 2.0, 0.96), ("Eb5", 1.0, 1.00), ("Gb5", 2.0, 1.08), ("F5", 1.0, 1.00),
            ("Eb5", 2.0, 1.04), ("C5", 1.0, 0.96), ("Ab4", 3.0, 0.94),
            ("Db5", 2.0, 1.00), ("Gb5", 1.0, 1.06), ("F5", 2.0, 1.04), ("Db5", 1.0, 0.96),
            ("D5", 4.5, 1.02), (None, 1.5),
            # B section: drifting fog & will-o'-the-wisp glow
            ("Gb5", 2.0, 1.08), ("Eb5", 1.0, 1.00), ("B4", 2.0, 0.98), ("Eb5", 1.0, 1.02),
            ("Bb5", 2.0, 1.12), ("Gb5", 1.0, 1.04), ("Eb5", 3.0, 1.00),
            ("F5", 2.0, 1.04), ("Ab5", 1.0, 1.08), ("Gb5", 2.0, 1.06), ("Eb5", 1.0, 0.98),
            ("D5", 4.5, 1.02), (None, 1.5),
        ]
        # Mournful sinuous oboe weaving through the twilight marsh fog (48 beats)
        oboe_marsh_mist = [
            (None, 3.0), ("Bb4", 2.0, 0.96), ("Ab4", 1.0, 0.92),
            ("Ab4", 2.0, 0.98), ("Eb4", 1.0, 0.92), ("C5", 2.0, 1.02), (None, 1.0),
            ("Bb4", 2.0, 1.00), ("Db5", 1.0, 1.04), ("Bb4", 2.0, 1.00), ("Gb4", 1.0, 0.94),
            ("F4", 3.0, 0.98), ("Ab4", 1.5, 0.96), (None, 1.5),
            # B haunting contrary motion
            ("Eb5", 2.0, 1.04), ("B4", 1.0, 0.98), ("Gb4", 2.0, 0.96), ("B4", 1.0, 1.00),
            ("Gb5", 2.0, 1.08), ("Eb5", 1.0, 1.00), ("Bb4", 3.0, 0.98),
            ("C5", 2.0, 1.02), ("F5", 1.0, 1.06), ("Eb5", 2.0, 1.04), ("C5", 1.0, 0.96),
            ("F5", 3.0, 1.04), ("D5", 1.5, 0.96), (None, 1.5),
        ]
        # Resonant undulating solo cello swamp tide (48 beats)
        solo_cello_marsh = [
            ("Eb3", 3.0, 1.00), ("Gb3", 2.0, 1.04), ("F3", 1.0, 0.98),
            ("Eb3", 3.0, 1.02), ("C3", 3.0, 0.96),
            ("Db3", 3.0, 1.00), ("Gb3", 3.0, 1.04),
            ("F3", 4.5, 1.02), (None, 1.5),
            ("B2", 3.0, 1.00), ("Eb3", 3.0, 1.04),
            ("Gb3", 3.0, 1.06), ("Bb3", 3.0, 1.08),
            ("Ab3", 3.0, 1.06), ("F3", 3.0, 1.00),
            ("F3", 3.0, 1.02), ("D3", 1.5, 0.96), (None, 1.5),
        ]
        tr.add_river_shimmer(level=0.020)
        tr.play_arpeggio("harp", prog, step_beats=1.0, pattern="down", vel=0.46, pan=0.26, gain=0.58)
        tr.play_arpeggio("celesta", prog, step_beats=1.5, pattern="updown", vel=0.38, pan=-0.30, gain=0.44, base_oct=4)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=0.0, gain=0.66)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.30, pan=0.0, gain=0.38, base_oct=4, spread=0.58)
        tr.play_bass("cello", prog, style="jig", vel=0.68, pan=0.06, gain=0.74)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.80, pan=-0.18, gain=0.84)
        tr.play_melody("oboe", oboe_marsh_mist, start_beat=0.0, vel=0.60, pan=0.24, gain=0.58)
        tr.play_melody("solo_cello", solo_cello_marsh, start_beat=0.0, vel=0.72, pan=-0.12, gain=0.66)
        for bt, b_n in [(0.0, "Eb3"), (24.0, "B3")]:
            tr.play_note("bell", b_n, bt, 2.4, vel=0.42, pan=0.30, gain=0.42)
        tr.play_percussion("dungeon_pulse", prog, gain=0.60)
        return tr.finalize(-15.8), {"title": "Mists of the Ashfen", "category": "dungeon", "key": "Eb Dorian", "bpm": 82, "meter": "6/8"}

    # 19. IMPERIAL PALACE: "Throne of Vaelor" (C#m, 104 BPM, 4/4, 14 bars = 32.31s)
    if track_id == "bgm_imperial_palace":
        tr = TrackRenderer(104, 4, 14, seed, reverb_wet=0.38, reverb_decay=0.84, hall_size="cathedral", hall_mix=0.24)
        prog = [
            ("C#m", 4), ("A", 4), ("F#m", 4), ("G#7", 4),
            ("C#m", 4), ("E", 4), ("A", 4), ("G#", 4),
            ("F#m", 4), ("C#m", 4), ("D#dim", 4), ("G#7", 4),
            ("A", 4), ("G#7", 4),
        ]
        mel = [
            ("C#5", 1.5, 1.06), ("E5", 0.5, 1.00), ("G#5", 1.0, 1.10), ("F#5", 1.0, 1.02),
            ("E5", 1.5, 1.04), ("C#5", 0.5, 0.96), ("A4", 2.0, 0.98),
            ("A4", 1.0, 1.00), ("C#5", 1.0, 1.04), ("F#5", 1.0, 1.10), ("E5", 1.0, 1.02),
            ("D#5", 3.0, 1.08), (None, 1.0),
            ("G#5", 1.5, 1.08), ("A5", 0.5, 1.04), ("G#5", 1.0, 1.06), ("E5", 1.0, 1.00),
            ("B5", 1.5, 1.12), ("G#5", 0.5, 1.02), ("E5", 2.0, 1.00),
            ("A5", 1.0, 1.08), ("G#5", 1.0, 1.04), ("F#5", 1.0, 1.02), ("E5", 1.0, 0.98),
            ("D#5", 3.0, 1.08), (None, 1.0),
            # B section: Imperial obsidian throne hall climax
            ("F#5", 1.5, 1.08), ("A5", 0.5, 1.04), ("C#6", 1.0, 1.14), ("A5", 1.0, 1.06),
            ("G#5", 1.5, 1.08), ("E5", 0.5, 1.00), ("C#5", 2.0, 1.00),
            ("D#5", 1.0, 1.04), ("F#5", 1.0, 1.08), ("A5", 1.0, 1.12), ("F#5", 1.0, 1.04),
            ("G#5", 2.5, 1.10), (None, 0.5), ("G#5", 1.0, 1.04),
            ("A5", 1.5, 1.10), ("F#5", 0.5, 1.02), ("E5", 1.0, 1.04), ("C#5", 1.0, 0.98),
            ("D#5", 3.0, 1.10), (None, 1.0),
        ]
        # Independent imperious French horn counter-melody in stately contrary motion (56 beats)
        horn_imperial_counter = [
            ("G#3", 2.0, 1.04), ("C#4", 1.0, 1.06), ("E4", 1.0, 1.10),
            ("C#4", 2.0, 1.04), ("A3", 2.0, 0.98),
            ("F#3", 2.0, 1.02), ("A3", 1.0, 1.06), ("C#4", 1.0, 1.08),
            ("B#3", 2.0, 1.08), ("G#3", 1.5, 1.02), (None, 0.5),
            ("E4", 2.0, 1.06), ("C#4", 2.0, 1.02),
            ("B3", 2.0, 1.04), ("G#4", 2.0, 1.10),
            ("E4", 2.0, 1.06), ("C#4", 2.0, 1.02),
            ("D#4", 2.0, 1.08), ("G#4", 1.5, 1.10), (None, 0.5),
            # B throne fanfare lock
            ("C#4", 2.0, 1.08), ("F#4", 1.0, 1.10), ("A4", 1.0, 1.12),
            ("E4", 2.0, 1.08), ("G#4", 2.0, 1.10),
            ("F#4", 2.0, 1.08), ("D#4", 2.0, 1.04),
            ("G#4", 2.0, 1.10), ("D#4", 1.5, 1.04), (None, 0.5),
            ("E4", 2.0, 1.08), ("A4", 2.0, 1.12),
            ("G#4", 2.0, 1.10), ("D#4", 1.5, 1.06), (None, 0.5),
        ]
        # Chilling baroque oboe counterpoint in Section A (32 beats)
        oboe_vaelor_a = [
            (None, 2.0), ("E5", 1.0, 1.00), ("D#5", 1.0, 1.04),
            ("C#5", 2.0, 1.00), ("A4", 2.0, 0.94),
            (None, 1.5), ("A4", 0.5, 0.98), ("C#5", 1.0, 1.04), ("A4", 1.0, 0.98),
            ("G#4", 2.5, 1.04), (None, 1.5),
            (None, 2.0), ("C#5", 1.0, 1.02), ("B4", 1.0, 1.00),
            ("G#4", 2.0, 1.00), ("B4", 2.0, 1.04),
            ("C#5", 2.0, 1.04), ("A4", 2.0, 0.98),
            ("G#4", 2.5, 1.06), (None, 1.5),
        ]
        # Gothic soprano choir descant soaring over Section B (24 beats)
        choir_vaelor_b = [
            ("A5", 2.0, 1.06), ("F#5", 2.0, 1.00),
            ("G#5", 2.0, 1.06), ("E5", 2.0, 1.00),
            ("A5", 2.0, 1.08), ("F#5", 2.0, 1.02),
            ("G#5", 3.0, 1.10), (None, 1.0),
            ("C#6", 2.0, 1.12), ("A5", 2.0, 1.04),
            ("G#5", 3.0, 1.08), (None, 1.0),
        ]
        tr.play_arpeggio("harpsichord", prog, step_beats=0.5, pattern="updown", vel=0.54, pan=0.28, gain=0.60)
        tr.play_chords_pad("organ", prog, vel=0.50, pan=0.0, gain=0.62)
        tr.play_chords_pad("choir", prog, vel=0.46, pan=0.0, gain=0.60, base_oct=4, spread=0.54)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.36, pan=-0.12, gain=0.44, base_oct=4, spread=0.56)
        tr.play_bass("cello", prog, style="march", vel=0.76, pan=0.0, gain=0.78)
        tr.play_bass("low_brass", prog, style="half", vel=0.66, pan=-0.20, gain=0.58)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.80)
        tr.play_melody("brass_horn", horn_imperial_counter, start_beat=0.0, vel=0.76, pan=0.24, gain=0.72)
        tr.play_melody("oboe", oboe_vaelor_a, start_beat=0.0, vel=0.62, pan=0.26, gain=0.56)
        tr.play_melody("choir", choir_vaelor_b, start_beat=32.0, vel=0.68, pan=-0.16, gain=0.56)
        for bt, b_n in [(0.0, "C#3"), (16.0, "G#3"), (32.0, "F#3"), (48.0, "A3")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.54, pan=-0.28, gain=0.50)
        tr.play_timpani_roll("G#2", 30.0, 2.0, vel_start=0.28, vel_end=0.88, pan=-0.12, gain=0.74)
        tr.play_timpani_roll("G#2", 54.0, 2.0, vel_start=0.28, vel_end=0.88, pan=0.12, gain=0.74)
        tr.play_percussion("timpani_dramatic", prog, gain=0.78)
        return tr.finalize(-14.2), {"title": "Throne of Vaelor", "category": "dungeon", "key": "C# minor", "bpm": 104, "meter": "4/4"}

    # 20. BATTLE NORMAL: "Blades of Destiny" (Em, 144 BPM, 4/4, 20 bars = 33.33s)
    if track_id == "bgm_battle_normal":
        tr = TrackRenderer(144, 4, 20, seed, reverb_wet=0.22, reverb_decay=0.70, hall_size="chamber", hall_mix=0.14)
        prog = [
            ("Em", 4), ("C", 4), ("D", 4), ("Em", 4),
            ("Em", 4), ("C", 4), ("D", 4), ("B7", 4),
            ("G", 4), ("D", 4), ("Em", 4), ("Bm", 4),
            ("C", 4), ("G", 4), ("Am", 4), ("B7", 4),
            ("C", 4), ("D", 4), ("Em", 4), ("B7", 4),
        ]
        mel_a = [
            ("E5", 0.5), ("G5", 0.5), ("B5", 1.0), ("A5", 0.5), ("G5", 0.5), ("F#5", 1.0),
            ("G5", 1.0), ("E5", 0.5), ("C5", 0.5), ("E5", 2.0),
            ("D5", 0.5), ("F#5", 0.5), ("A5", 1.0), ("G5", 0.5), ("F#5", 0.5), ("D5", 1.0),
            ("E5", 2.5), (None, 0.5), ("B4", 1.0),
            ("E5", 0.5), ("G5", 0.5), ("B5", 1.0), ("C6", 0.5), ("B5", 0.5), ("A5", 1.0),
            ("G5", 1.0), ("E5", 0.5), ("G5", 0.5), ("C6", 2.0),
            ("A5", 0.5), ("B5", 0.5), ("A5", 1.0), ("F#5", 1.0), ("D5", 1.0),
            ("F#5", 3.0), (None, 1.0),
        ]
        mel_b = [
            ("B5", 1.5), ("A5", 0.5), ("G5", 1.0), ("B5", 1.0),
            ("A5", 1.5), ("F#5", 0.5), ("D5", 2.0),
            ("G5", 1.0), ("A5", 0.5), ("B5", 0.5), ("E6", 1.0), ("B5", 1.0),
            ("D6", 1.5), ("B5", 0.5), ("F#5", 2.0),
            ("C6", 1.0), ("B5", 0.5), ("A5", 0.5), ("G5", 1.0), ("E5", 1.0),
            ("B5", 1.5), ("A5", 0.5), ("G5", 2.0),
            ("A5", 1.0), ("C6", 1.0), ("B5", 1.0), ("A5", 1.0),
            ("F#5", 2.5), (None, 0.5), ("B5", 1.0),
            ("C6", 1.0), ("G5", 0.5), ("C6", 0.5), ("E6", 1.0), ("C6", 1.0),
            ("D6", 1.0), ("A5", 0.5), ("D6", 0.5), ("F#6", 1.0), ("D6", 1.0),
            ("E6", 1.5), ("B5", 0.5), ("G5", 1.0), ("E5", 1.0),
            ("F#5", 3.0), (None, 1.0),
        ]
        horn_battle_fills = [
            (None, 12.0), ("B4", 0.5), ("A4", 0.5), ("G4", 1.0), ("E4", 2.0),
            (None, 12.0), ("B4", 1.0), ("A4", 0.5), ("G4", 0.5), ("F#4", 2.0),
            (None, 28.0), ("F#4", 0.5), ("A4", 0.5), ("B4", 1.0), ("D#5", 2.0),
            ("G4", 2.0), ("C5", 2.0),
            ("A4", 2.0), ("D5", 2.0),
            ("B4", 2.0), ("E5", 2.0),
            ("D#5", 2.0), ("B4", 1.5), (None, 0.5),
        ]
        flute_climax_harm = [
            ("G5", 1.0), ("E5", 0.5), ("G5", 0.5), ("C6", 1.0), ("G5", 1.0),
            ("A5", 1.0), ("F#5", 0.5), ("A5", 0.5), ("D6", 1.0), ("A5", 1.0),
            ("B5", 1.5), ("G5", 0.5), ("E5", 1.0), ("B5", 1.0),
            ("B5", 3.0), (None, 1.0),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.48, pan=-0.14, gain=0.68)
        tr.play_arpeggio("harpsichord", prog[:16], step_beats=0.5, pattern="alberti", vel=0.46, pan=0.32, gain=0.42)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=0.5, pattern="updown", vel=0.50, pan=-0.30, gain=0.44)
        tr.play_bass("cello", prog, style="driving", vel=0.80, pan=0.0, gain=0.84)
        tr.play_bass("low_brass", prog[8:], style="half", vel=0.62, pan=-0.20, gain=0.52, start_beat=32.0)
        tr.play_melody("strings_lead", mel_a, start_beat=0.0, vel=0.85, pan=-0.18, gain=0.86)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.72, pan=0.24, gain=0.68)
        tr.play_melody("trumpet", mel_b, start_beat=32.0, vel=0.80, pan=0.16, gain=0.76, octave_shift=-1)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.84, pan=-0.18, gain=0.82)
        tr.play_melody("brass_horn", horn_battle_fills, start_beat=0.0, vel=0.76, pan=0.26, gain=0.64)
        tr.play_melody("flute", flute_climax_harm, start_beat=64.0, vel=0.76, pan=-0.28, gain=0.62)
        tr.play_percussion("battle", prog, gain=0.86)
        return tr.finalize(-13.6), {"title": "Blades of Destiny", "category": "battle", "key": "E minor", "bpm": 144, "meter": "4/4"}

    # 21. BATTLE BOSS: "Steel Against Tyranny" (Dm, 150 BPM, 4/4, 20 bars = 32.00s)
    if track_id == "bgm_battle_boss":
        tr = TrackRenderer(150, 4, 20, seed, reverb_wet=0.26, reverb_decay=0.76, hall_size="cathedral", hall_mix=0.18)
        prog = [
            ("Dm", 4), ("Bb", 4), ("C", 4), ("Dm", 4),
            ("Gm", 4), ("Dm", 4), ("Bb", 4), ("A7", 4),
            ("Fm", 4), ("Db", 4), ("Eb", 4), ("Fm", 4),
            ("Bbm", 4), ("Fm", 4), ("Db", 4), ("C7", 4),
            ("Dm", 4), ("Bb", 4), ("Gm", 4), ("A7", 4),
        ]
        mel_a = [
            ("D5", 0.5), ("F5", 0.5), ("A5", 1.0), ("G5", 0.5), ("F5", 0.5), ("E5", 1.0),
            ("F5", 1.5), ("D5", 0.5), ("Bb4", 2.0),
            ("C5", 0.5), ("E5", 0.5), ("G5", 1.0), ("A5", 1.0), ("G5", 1.0),
            ("F5", 2.5), (None, 0.5), ("A5", 1.0),
            ("Bb5", 1.0), ("A5", 0.5), ("G5", 0.5), ("D5", 1.0), ("G5", 1.0),
            ("A5", 1.5), ("F5", 0.5), ("D5", 2.0),
            ("Bb5", 1.0), ("A5", 1.0), ("G5", 1.0), ("F5", 1.0),
            ("E5", 3.0), (None, 1.0),
        ]
        mel_b = [
            ("F5", 0.5), ("Ab5", 0.5), ("C6", 1.0), ("Bb5", 0.5), ("Ab5", 0.5), ("G5", 1.0),
            ("Ab5", 1.5), ("F5", 0.5), ("Db5", 2.0),
            ("Eb5", 0.5), ("G5", 0.5), ("Bb5", 1.0), ("C6", 1.0), ("Bb5", 1.0),
            ("Ab5", 2.5), (None, 0.5), ("C6", 1.0),
            ("Db6", 1.0), ("C6", 0.5), ("Bb5", 0.5), ("F5", 1.0), ("Bb5", 1.0),
            ("C6", 1.5), ("Ab5", 0.5), ("F5", 2.0),
            ("Db6", 1.0), ("C6", 1.0), ("Bb5", 1.0), ("Ab5", 1.0),
            ("G5", 2.5), (None, 0.5), ("G5", 1.0),
            ("A5", 1.0), ("F5", 0.5), ("A5", 0.5), ("D6", 1.0), ("A5", 1.0),
            ("Bb5", 1.0), ("F5", 0.5), ("Bb5", 0.5), ("D6", 1.0), ("Bb5", 1.0),
            ("G5", 1.0), ("Bb5", 1.0), ("A5", 1.0), ("G5", 1.0),
            ("E5", 3.0), (None, 1.0),
        ]
        # Broad heroic French horn counter-melody quoting The Ashen Banner leitmotif across Dm -> Fm -> Dm!
        horn_leitmotif_counter = [
            ("D4", 2.0), ("F4", 2.0), ("Bb4", 2.0), ("F4", 2.0),
            ("G4", 2.0), ("E4", 2.0), ("D4", 3.0), (None, 1.0),
            ("G4", 2.0), ("Bb4", 2.0), ("A4", 2.0), ("F4", 2.0),
            ("D4", 2.0), ("F4", 2.0), ("E4", 2.0), ("A4", 2.0),
            # Fm modulation broad brass theme
            ("F4", 2.0), ("Ab4", 2.0), ("Db5", 2.0), ("Ab4", 2.0),
            ("Bb4", 2.0), ("G4", 2.0), ("F4", 3.0), (None, 1.0),
            ("Bb4", 2.0), ("Db5", 2.0), ("C5", 2.0), ("Ab4", 2.0),
            ("F4", 2.0), ("Ab4", 2.0), ("G4", 2.0), ("C5", 2.0),
            # Triumphant Dm return
            ("D4", 2.0), ("A4", 2.0), ("Bb4", 2.0), ("F4", 2.0),
            ("G4", 2.0), ("Bb4", 2.0), ("A4", 3.0), (None, 1.0),
        ]
        tr.play_chords_pad("organ", prog, vel=0.50, pan=0.0, gain=0.60)
        tr.play_arpeggio("harpsichord", prog[:16], step_beats=0.5, pattern="updown", vel=0.44, pan=0.30, gain=0.38)
        tr.play_chords_pad("choir", prog[8:], vel=0.52, pan=0.0, gain=0.62, base_oct=4, spread=0.55, start_beat=32.0)
        tr.play_bass("cello", prog, style="ostinato", vel=0.84, pan=0.0, gain=0.86)
        tr.play_bass("low_brass", prog, style="half", vel=0.66, pan=-0.22, gain=0.58)
        tr.play_melody("strings_lead", mel_a + mel_b, start_beat=0.0, vel=0.86, pan=-0.18, gain=0.84)
        tr.play_melody("trumpet", mel_a + mel_b, start_beat=0.0, vel=0.76, pan=0.20, gain=0.70, octave_shift=-1)
        tr.play_melody("brass_horn", horn_leitmotif_counter, start_beat=0.0, vel=0.74, pan=0.28, gain=0.62)
        for bt, bell_n in [(0.0, "D3"), (32.0, "F3"), (64.0, "D3")]:
            tr.play_note("bell", bell_n, bt, 2.2, vel=0.56, pan=-0.28, gain=0.52)
        tr.play_percussion("boss", prog, gain=0.90)
        return tr.finalize(-13.2), {"title": "Steel Against Tyranny", "category": "battle", "key": "D minor", "bpm": 150, "meter": "4/4"}

    # 22. BATTLE RAID VANGUARD: "Vanguard in the Smoke" (Fm, 156 BPM, 4/4, 20 bars = 30.77s)
    if track_id == "bgm_battle_raid_vanguard":
        tr = TrackRenderer(156, 4, 20, seed, reverb_wet=0.24, reverb_decay=0.72, hall_size="chamber", hall_mix=0.14)
        prog = [
            ("Fm", 4), ("Eb", 4), ("Db", 4), ("C7", 4),
            ("Fm", 4), ("Ab", 4), ("Bb", 4), ("C7", 4),
            ("Bbm", 4), ("Fm", 4), ("Db", 4), ("Eb", 4),
            ("Fm", 4), ("Db", 4), ("Bbm", 4), ("C7", 4),
            ("Fm", 4), ("Eb", 4), ("Db", 4), ("C", 4),
        ]
        mel = [
            ("C6", 0.5, 1.06), ("Bb5", 0.5, 0.96), ("Ab5", 0.5, 1.00), ("G5", 0.5, 0.94), ("F5", 1.0, 1.08), ("C5", 1.0, 1.00),
            ("Eb5", 0.5, 0.96), ("G5", 0.5, 1.02), ("Bb5", 1.0, 1.08), ("G5", 1.0, 1.00), ("Eb5", 1.0, 0.96),
            ("F5", 0.5, 1.00), ("Ab5", 0.5, 1.04), ("Db6", 1.0, 1.12), ("C6", 1.0, 1.04), ("Ab5", 1.0, 0.98),
            ("G5", 2.5, 1.06), (None, 0.5), ("C5", 1.0, 1.00),
            ("F5", 0.5, 1.02), ("G5", 0.5, 1.04), ("Ab5", 1.0, 1.08), ("C6", 1.0, 1.10), ("Ab5", 1.0, 1.00),
            ("Eb6", 1.0, 1.12), ("C6", 0.5, 1.02), ("Ab5", 0.5, 0.96), ("C6", 2.0, 1.06),
            ("D6", 1.0, 1.10), ("C6", 1.0, 1.04), ("Bb5", 1.0, 1.00), ("F5", 1.0, 0.96),
            ("G5", 3.0, 1.08), (None, 1.0),
            # B raid surge
            ("Bb5", 1.0, 1.08), ("Db6", 0.5, 1.04), ("C6", 0.5, 1.00), ("Bb5", 1.0, 1.04), ("F5", 1.0, 0.98),
            ("Ab5", 1.0, 1.06), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.00), ("Ab5", 1.0, 1.02), ("F5", 1.0, 0.96),
            ("Db6", 1.5, 1.10), ("C6", 0.5, 1.00), ("Bb5", 1.0, 1.04), ("Ab5", 1.0, 0.98),
            ("Bb5", 1.5, 1.08), ("G5", 0.5, 0.96), ("Eb5", 2.0, 0.98),
            ("F5", 0.5, 1.02), ("Ab5", 0.5, 1.06), ("C6", 1.0, 1.10), ("F6", 1.0, 1.14), ("C6", 1.0, 1.04),
            ("Db6", 1.5, 1.10), ("Bb5", 0.5, 1.00), ("F5", 2.0, 0.98),
            ("Bb5", 1.0, 1.06), ("Ab5", 1.0, 1.02), ("G5", 1.0, 1.04), ("F5", 1.0, 0.98),
            ("G5", 3.0, 1.08), (None, 1.0),
            ("C6", 1.0, 1.10), ("Ab5", 1.0, 1.04), ("F5", 1.0, 1.00), ("C6", 1.0, 1.08),
            ("Bb5", 1.0, 1.08), ("G5", 1.0, 1.02), ("Eb5", 1.0, 0.98), ("Bb5", 1.0, 1.06),
            ("Ab5", 1.0, 1.08), ("F5", 1.0, 1.02), ("Db5", 1.0, 0.98), ("Ab5", 1.0, 1.06),
            ("G5", 3.0, 1.10), (None, 1.0),
        ]
        # Heroic 3-squad night-raid French horn answers (antiphonal tactical drive)
        horn_raid_answers = [
            (None, 2.0), ("C4", 0.5, 1.02), ("F4", 0.5, 1.06), ("Ab4", 1.0, 1.12),
            (None, 2.0), ("Eb4", 0.5, 1.00), ("G4", 0.5, 1.04), ("Bb4", 1.0, 1.10),
            ("F4", 2.0, 1.04), ("Ab4", 1.0, 1.08), ("Db5", 1.0, 1.12),
            ("C5", 1.5, 1.08), ("Bb4", 0.5, 1.00), ("G4", 1.5, 1.04), (None, 0.5),
            (None, 2.0), ("C4", 0.5, 1.02), ("Ab4", 0.5, 1.08), ("C5", 1.0, 1.12),
            ("Ab4", 2.0, 1.06), ("Eb4", 1.0, 1.00), ("Ab4", 1.0, 1.06),
            ("F4", 1.5, 1.04), ("Bb4", 0.5, 1.06), ("D5", 2.0, 1.12),
            ("C5", 2.0, 1.08), ("G4", 1.5, 1.02), (None, 0.5),
            # B raid surge horn counter-charge
            ("F4", 2.0, 1.06), ("Bb4", 1.0, 1.08), ("Db5", 1.0, 1.12),
            ("C5", 2.0, 1.08), ("Ab4", 1.0, 1.02), ("F4", 1.0, 0.98),
            ("Ab4", 1.5, 1.06), ("F4", 0.5, 0.98), ("Db4", 2.0, 1.00),
            ("Eb4", 1.0, 1.00), ("G4", 1.0, 1.04), ("Bb4", 1.5, 1.10), (None, 0.5),
            ("C4", 1.0, 1.02), ("F4", 1.0, 1.06), ("Ab4", 1.0, 1.08), ("C5", 1.0, 1.12),
            ("Ab4", 2.0, 1.06), ("F4", 2.0, 1.02),
            ("F4", 1.5, 1.04), ("Bb4", 0.5, 1.04), ("Ab4", 1.0, 1.02), ("F4", 1.0, 0.98),
            ("G4", 2.0, 1.08), ("C5", 1.5, 1.10), (None, 0.5),
            ("F4", 1.5, 1.08), ("Ab4", 0.5, 1.04), ("C5", 2.0, 1.12),
            ("Eb4", 1.5, 1.06), ("G4", 0.5, 1.02), ("Bb4", 2.0, 1.10),
            ("Db4", 1.5, 1.06), ("F4", 0.5, 1.02), ("Ab4", 2.0, 1.10),
            ("G4", 1.5, 1.08), ("C5", 1.5, 1.10), (None, 1.0),
        ]
        # Soaring high violin & flute urgent raid descant (bars 13-20)
        soaring_raid_descant = [
            ("C6", 1.0, 1.04), ("Ab5", 1.0, 1.00), ("F6", 1.5, 1.12), ("Eb6", 0.5, 1.02),
            ("F6", 1.5, 1.10), ("Db6", 0.5, 1.00), ("Ab5", 2.0, 0.98),
            ("Db6", 1.0, 1.06), ("C6", 1.0, 1.04), ("Bb5", 1.0, 1.02), ("Ab5", 1.0, 0.98),
            ("C6", 2.5, 1.08), (None, 1.5),
            ("F6", 1.5, 1.12), ("Eb6", 0.5, 1.02), ("C6", 1.0, 1.04), ("F6", 1.0, 1.12),
            ("Eb6", 1.5, 1.10), ("Db6", 0.5, 1.00), ("Bb5", 2.0, 1.00),
            ("Db6", 1.0, 1.08), ("C6", 1.0, 1.04), ("Ab5", 1.0, 1.00), ("Db6", 1.0, 1.08),
            ("C6", 3.0, 1.10), (None, 1.0),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.42, pan=-0.10, gain=0.58)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.40, pan=0.14, gain=0.48, base_oct=4, spread=0.54)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=0.5, pattern="updown", vel=0.52, pan=-0.32, gain=0.46)
        tr.play_arpeggio("strings_lead", prog[8:], step_beats=0.5, pattern="updown", vel=0.40, pan=-0.30, gain=0.38, base_oct=3, start_beat=32.0)
        tr.play_bass("cello", prog, style="driving", vel=0.84, pan=0.0, gain=0.84)
        tr.play_bass("low_brass", prog, style="half", vel=0.66, pan=-0.20, gain=0.56)
        tr.play_melody("trumpet", mel, start_beat=0.0, vel=0.80, pan=0.16, gain=0.72, octave_shift=-1)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.82, pan=-0.16, gain=0.76)
        tr.play_melody("brass_horn", horn_raid_answers, start_beat=0.0, vel=0.78, pan=0.28, gain=0.70)
        tr.play_melody("flute", soaring_raid_descant, start_beat=48.0, vel=0.72, pan=-0.28, gain=0.58)
        # Night-raid squad-shift snare rolls & timpani surge pickups
        for rb in (15.0, 47.0, 79.0):
            tr.play_snare_roll(rb, 1.0, vel_start=0.28, vel_end=0.84, pan=0.18, gain=0.68, step_beats=0.25)
        tr.play_timpani_roll("C2", 30.0, 2.0, vel_start=0.32, vel_end=0.90, pan=-0.12, gain=0.76)
        tr.play_timpani_roll("C2", 62.0, 2.0, vel_start=0.32, vel_end=0.90, pan=0.12, gain=0.76)
        tr.play_percussion("boss", prog, gain=0.88)
        return tr.finalize(-13.2), {"title": "Vanguard in the Smoke", "category": "battle", "key": "F minor", "bpm": 156, "meter": "4/4"}

    # 23. DUEL OATH: "Oath of Single Combat" (Am, 128 BPM, 4/4, 16 bars = 30.00s)
    if track_id == "bgm_duel_oath":
        tr = TrackRenderer(128, 4, 16, seed, reverb_wet=0.30, reverb_decay=0.78, hall_size="chamber", hall_mix=0.18)
        prog = [
            ("Am", 4), ("F", 4), ("G", 4), ("Am", 4),
            ("Dm", 4), ("Am", 4), ("F", 4), ("E7", 4),
            ("F", 4), ("G", 4), ("Em", 4), ("Am", 4),
            ("Dm", 4), ("F", 4), ("E", 4), ("E7", 4),
        ]
        mel = [
            ("A5", 1.5, 1.08), ("G5", 0.5, 0.96), ("E5", 1.0, 1.00), ("A5", 1.0, 1.06),
            ("F5", 1.5, 1.04), ("E5", 0.5, 0.94), ("C5", 2.0, 0.96),
            ("D5", 1.0, 0.98), ("G5", 1.0, 1.04), ("B5", 1.0, 1.10), ("G5", 1.0, 1.02),
            ("A5", 3.0, 1.06), (None, 1.0),
            ("D5", 1.5, 1.02), ("F5", 0.5, 0.96), ("A5", 1.0, 1.08), ("G5", 1.0, 1.02),
            ("E5", 1.5, 1.04), ("C5", 0.5, 0.94), ("A4", 2.0, 0.96),
            ("F5", 1.0, 1.02), ("A5", 1.0, 1.08), ("G5", 1.0, 1.04), ("F5", 1.0, 0.98),
            ("E5", 3.0, 1.08), (None, 1.0),
            # B section: emotional crescendo
            ("C6", 1.5, 1.10), ("A5", 0.5, 1.00), ("F5", 1.0, 1.04), ("A5", 1.0, 1.08),
            ("B5", 1.5, 1.08), ("G5", 0.5, 0.98), ("D5", 2.0, 1.00),
            ("B5", 1.0, 1.06), ("A5", 0.5, 1.00), ("G5", 0.5, 0.96), ("E5", 1.0, 1.00), ("G5", 1.0, 1.04),
            ("A5", 2.5, 1.08), (None, 0.5), ("E5", 1.0, 1.00),
            ("F5", 1.0, 1.04), ("A5", 1.0, 1.08), ("D6", 1.0, 1.14), ("A5", 1.0, 1.04),
            ("C6", 1.5, 1.10), ("A5", 0.5, 1.00), ("F5", 2.0, 1.02),
            ("E5", 1.0, 1.04), ("G#5", 1.0, 1.08), ("B5", 1.0, 1.12), ("G#5", 1.0, 1.04),
            ("E5", 3.0, 1.08), (None, 1.0),
        ]
        # Solitary impassioned cello voice (1v1 blade dialogue with horn)
        solo_cello_duel = [
            ("A3", 2.0, 1.06), ("C4", 1.0, 1.02), ("E4", 1.0, 1.08),
            ("A3", 1.5, 1.02), ("C4", 0.5, 0.96), ("F3", 2.0, 0.98),
            ("G3", 1.5, 1.02), ("B3", 0.5, 0.98), ("D4", 1.0, 1.06), ("B3", 1.0, 1.00),
            ("C4", 2.0, 1.04), ("A3", 1.5, 0.96), (None, 0.5),
            ("D3", 1.5, 1.04), ("A3", 0.5, 1.00), ("F3", 1.0, 1.02), ("D3", 1.0, 0.96),
            ("A3", 2.0, 1.06), ("E3", 2.0, 0.98),
            ("F3", 1.5, 1.04), ("A3", 0.5, 1.00), ("C4", 1.0, 1.08), ("A3", 1.0, 1.02),
            ("G#3", 2.0, 1.08), ("E3", 1.5, 1.00), (None, 0.5),
            # B passionate contrary-motion surge
            ("F3", 1.5, 1.06), ("A3", 0.5, 1.02), ("C4", 1.0, 1.08), ("F4", 1.0, 1.12),
            ("G3", 1.5, 1.06), ("B3", 0.5, 1.02), ("D4", 2.0, 1.08),
            ("E3", 1.0, 1.02), ("G3", 1.0, 1.06), ("B3", 1.0, 1.10), ("E4", 1.0, 1.12),
            ("C4", 2.0, 1.08), ("A3", 1.5, 1.00), (None, 0.5),
            ("D4", 1.5, 1.10), ("C4", 0.5, 1.02), ("A3", 1.0, 1.04), ("F3", 1.0, 0.98),
            ("A3", 2.0, 1.06), ("C4", 2.0, 1.08),
            ("B3", 1.5, 1.08), ("G#3", 0.5, 1.02), ("E3", 1.0, 1.00), ("B3", 1.0, 1.06),
            ("G#3", 2.5, 1.08), (None, 1.5),
        ]
        # Noble French horn oath calls answering the solitary cello across stereo space
        horn_oath_calls = [
            (None, 2.0), ("E4", 1.0, 1.04), ("C4", 1.0, 0.98),
            ("C4", 2.0, 1.02), ("A3", 2.0, 0.96),
            (None, 2.0), ("D4", 1.0, 1.04), ("G4", 1.0, 1.08),
            ("E4", 2.5, 1.06), (None, 1.5),
            (None, 2.0), ("A4", 1.0, 1.08), ("F4", 1.0, 1.02),
            ("E4", 1.5, 1.04), ("C4", 0.5, 0.96), ("A3", 2.0, 0.98),
            (None, 2.0), ("C4", 1.0, 1.02), ("F4", 1.0, 1.08),
            ("E4", 2.0, 1.08), ("B3", 1.5, 1.00), (None, 0.5),
            # B heroic horn lock
            ("A4", 2.0, 1.08), ("F4", 2.0, 1.04),
            ("G4", 1.5, 1.08), ("D4", 0.5, 0.98), ("B3", 2.0, 1.00),
            ("G4", 2.0, 1.06), ("B4", 1.0, 1.12), ("E4", 1.0, 1.02),
            ("E4", 2.5, 1.06), (None, 1.5),
            ("F4", 2.0, 1.08), ("A4", 2.0, 1.12),
            ("A4", 1.5, 1.10), ("F4", 0.5, 1.00), ("C4", 2.0, 1.02),
            ("E4", 2.0, 1.08), ("G#4", 2.0, 1.12),
            ("B4", 2.0, 1.12), ("E4", 1.5, 1.04), (None, 0.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.48, pan=0.30, gain=0.52)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=0.5, pattern="alberti", vel=0.52, pan=0.26, gain=0.50)
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=-0.12, gain=0.62)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.42, pan=0.10, gain=0.50, base_oct=4, spread=0.56)
        tr.play_bass("cello", prog, style="march", vel=0.72, pan=0.0, gain=0.74)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.84, pan=-0.16, gain=0.82)
        tr.play_melody("solo_cello", solo_cello_duel, start_beat=0.0, vel=0.82, pan=-0.24, gain=0.78)
        tr.play_melody("brass_horn", horn_oath_calls, start_beat=0.0, vel=0.78, pan=0.26, gain=0.74)
        # Tight military duel snare rolls into phrase pivots
        tr.play_snare_roll(14.5, 1.5, vel_start=0.24, vel_end=0.80, pan=0.18, gain=0.68, step_beats=0.25)
        tr.play_snare_roll(30.0, 2.0, vel_start=0.26, vel_end=0.86, pan=0.18, gain=0.74, step_beats=0.25)
        tr.play_timpani_roll("E2", 30.0, 2.0, vel_start=0.28, vel_end=0.86, pan=-0.14, gain=0.72)
        tr.play_snare_roll(62.5, 1.5, vel_start=0.26, vel_end=0.84, pan=0.18, gain=0.70, step_beats=0.25)
        tr.play_percussion("duel_cadence", prog, gain=0.84)
        return tr.finalize(-13.8), {"title": "Oath of Single Combat", "category": "duel", "key": "A minor", "bpm": 128, "meter": "4/4"}

    # 24. WAR DRUMS: "Banners on the Field" (Gm, 124 BPM, 4/4, 16 bars = 30.97s)
    if track_id == "bgm_war_drums":
        tr = TrackRenderer(124, 4, 16, seed, reverb_wet=0.28, reverb_decay=0.76, hall_size="concert", hall_mix=0.18)
        prog = [
            ("Gm", 4), ("Eb", 4), ("F", 4), ("Gm", 4),
            ("Cm", 4), ("Gm", 4), ("Eb", 4), ("D7", 4),
            ("Bb", 4), ("F", 4), ("Gm", 4), ("Dm", 4),
            ("Eb", 4), ("F", 4), ("Gm", 4), ("D7", 4),
        ]
        mel_a = [
            ("G4", 1.0, 1.02), ("Bb4", 0.5, 0.96), ("D5", 0.5, 1.04), ("G5", 1.5, 1.12), ("F5", 0.5, 1.00),
            ("Eb5", 1.5, 1.06), ("D5", 0.5, 0.96), ("Bb4", 2.0, 1.00),
            ("C5", 1.0, 1.00), ("F5", 1.0, 1.06), ("A5", 1.0, 1.12), ("F5", 1.0, 1.02),
            ("G5", 3.0, 1.08), (None, 1.0),
            ("C5", 1.0, 1.02), ("Eb5", 1.0, 1.06), ("G5", 1.0, 1.10), ("F5", 1.0, 1.02),
            ("D5", 1.5, 1.06), ("Bb4", 0.5, 0.96), ("G4", 2.0, 1.00),
            ("Eb5", 1.0, 1.04), ("G5", 1.0, 1.08), ("F5", 1.0, 1.04), ("Eb5", 1.0, 0.98),
            ("D5", 3.0, 1.08), (None, 1.0),
        ]
        # Antiphonal right-wing trumpet battle-line fanfares answering Section A horns
        trumpet_battle_lines_a = [
            (None, 2.5), ("G5", 0.5, 1.04), ("Bb5", 0.5, 1.08), ("D6", 0.5, 1.12),
            ("Bb5", 2.0, 1.06), (None, 2.0),
            (None, 2.0), ("C5", 0.5, 1.00), ("F5", 0.5, 1.04), ("A5", 1.0, 1.10),
            ("Bb5", 1.5, 1.08), ("A5", 0.5, 1.00), ("G5", 1.5, 1.04), (None, 0.5),
            (None, 2.0), ("G5", 0.5, 1.04), ("Eb5", 0.5, 1.00), ("C5", 1.0, 1.04),
            ("D5", 1.5, 1.06), ("G5", 0.5, 1.04), ("Bb5", 2.0, 1.10),
            (None, 2.0), ("Bb5", 1.0, 1.08), ("G5", 1.0, 1.02),
            ("F#5", 1.5, 1.08), ("A5", 1.5, 1.10), (None, 1.0),
        ]
        mel_b = [
            ("F5", 1.0, 1.04), ("Bb5", 1.5, 1.12), ("A5", 0.5, 1.02), ("F5", 1.0, 1.00),
            ("A5", 1.5, 1.08), ("F5", 0.5, 0.98), ("C5", 2.0, 1.00),
            ("D5", 1.0, 1.02), ("G5", 1.0, 1.08), ("Bb5", 1.0, 1.12), ("G5", 1.0, 1.04),
            ("A5", 2.5, 1.08), (None, 0.5), ("F5", 1.0, 1.00),
            ("G5", 1.5, 1.08), ("Eb5", 0.5, 0.98), ("Bb4", 1.0, 1.00), ("G5", 1.0, 1.08),
            ("A5", 1.5, 1.08), ("F5", 0.5, 0.98), ("C5", 2.0, 1.02),
            ("G5", 1.0, 1.06), ("F5", 1.0, 1.02), ("D5", 1.0, 1.00), ("Bb4", 1.0, 0.98),
            ("D5", 3.0, 1.10), (None, 1.0),
        ]
        # Opposing wing French horn counter-fanfare (Section B)
        horn_counter_b = [
            ("Bb3", 1.5, 1.06), ("D4", 0.5, 1.02), ("F4", 2.0, 1.10),
            ("F4", 1.5, 1.06), ("C4", 0.5, 0.98), ("A3", 2.0, 1.00),
            ("G3", 1.0, 1.02), ("Bb3", 1.0, 1.06), ("D4", 1.0, 1.10), ("G4", 1.0, 1.12),
            ("F4", 2.0, 1.08), ("D4", 1.5, 1.02), (None, 0.5),
            ("Eb4", 1.5, 1.08), ("G4", 0.5, 1.02), ("Bb4", 2.0, 1.12),
            ("F4", 1.5, 1.08), ("A4", 0.5, 1.04), ("C5", 2.0, 1.12),
            ("Bb4", 1.5, 1.10), ("A4", 0.5, 1.02), ("G4", 1.0, 1.04), ("D4", 1.0, 1.00),
            ("F#4", 2.5, 1.10), (None, 1.5),
        ]
        # Piercing martial battlefield fife (flute) harmonizing Section B fanfare
        fife_flute_b = [
            ("D6", 1.0, 1.02), ("F6", 1.5, 1.10), ("Eb6", 0.5, 1.00), ("D6", 1.0, 1.02),
            ("C6", 1.5, 1.06), ("A5", 0.5, 0.98), ("F5", 2.0, 0.98),
            ("Bb5", 1.0, 1.02), ("D6", 1.0, 1.08), ("G6", 1.0, 1.12), ("D6", 1.0, 1.04),
            ("F6", 2.5, 1.08), (None, 0.5), ("D6", 1.0, 1.00),
            ("Eb6", 1.5, 1.08), ("Bb5", 0.5, 0.98), ("G5", 1.0, 1.00), ("Eb6", 1.0, 1.08),
            ("F6", 1.5, 1.10), ("C6", 0.5, 1.00), ("A5", 2.0, 1.00),
            ("D6", 1.0, 1.06), ("C6", 1.0, 1.02), ("Bb5", 1.0, 1.00), ("G5", 1.0, 0.98),
            ("A5", 3.0, 1.08), (None, 1.0),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=-0.12, gain=0.64)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.38, pan=0.0, gain=0.44, base_oct=4, spread=0.52, start_beat=32.0)
        tr.play_arpeggio("pizzicato", prog[:8], step_beats=0.5, pattern="alberti", vel=0.48, pan=-0.28, gain=0.42)
        tr.play_bass("cello", prog, style="march", vel=0.78, pan=0.0, gain=0.80)
        tr.play_bass("low_brass", prog, style="march", vel=0.70, pan=-0.24, gain=0.64)
        tr.play_melody("brass_horn", mel_a, start_beat=0.0, vel=0.84, pan=-0.22, gain=0.82)
        tr.play_melody("trumpet", trumpet_battle_lines_a, start_beat=0.0, vel=0.74, pan=0.28, gain=0.64, octave_shift=-1)
        tr.play_melody("trumpet", mel_b, start_beat=32.0, vel=0.82, pan=0.24, gain=0.76)
        tr.play_melody("brass_horn", horn_counter_b, start_beat=32.0, vel=0.80, pan=-0.26, gain=0.76)
        tr.play_melody("flute", fife_flute_b, start_beat=32.0, vel=0.64, pan=-0.18, gain=0.52)
        # Tactical timpani rolls & marching snare pickups across battle lines
        for rb, p_n in [(14.0, "G2"), (30.0, "D2"), (46.0, "D2"), (62.0, "D2")]:
            tr.play_timpani_roll(p_n, rb, 2.0, vel_start=0.30, vel_end=0.88, pan=-0.12, gain=0.74)
            tr.play_snare_roll(rb + 0.5, 1.5, vel_start=0.26, vel_end=0.84, pan=0.18, gain=0.66, step_beats=0.25)
        tr.play_percussion("war_drums_tactical", prog, gain=0.90)
        return tr.finalize(-13.6), {"title": "Banners on the Field", "category": "war", "key": "G minor", "bpm": 124, "meter": "4/4"}

    # 25. WAR DESPERATE: "Last Stand at the Breach" (Cm, 138 BPM, 4/4, 18 bars = 31.30s)
    if track_id == "bgm_war_desperate":
        tr = TrackRenderer(138, 4, 18, seed, reverb_wet=0.32, reverb_decay=0.80, hall_size="cathedral", hall_mix=0.20)
        prog = [
            ("Cm", 4), ("Ab", 4), ("Bb", 4), ("Cm", 4),
            ("Fm", 4), ("Cm", 4), ("Ab", 4), ("G7", 4),
            ("Eb", 4), ("Bb", 4), ("Cm", 4), ("Gm", 4),
            ("Ab", 4), ("Fm", 4), ("G7", 4), ("Cm", 4),
            ("Ab", 4), ("G7", 4),
        ]
        mel = [
            ("G5", 1.0, 1.04), ("C6", 1.0, 1.12), ("Bb5", 0.5, 1.04), ("Ab5", 0.5, 1.00), ("G5", 1.0, 1.04),
            ("Ab5", 1.5, 1.08), ("Eb5", 0.5, 0.98), ("C5", 2.0, 1.00),
            ("F5", 1.0, 1.02), ("Bb5", 1.0, 1.08), ("D6", 1.0, 1.14), ("Bb5", 1.0, 1.04),
            ("C6", 3.0, 1.10), (None, 1.0),
            ("F5", 1.0, 1.04), ("Ab5", 1.0, 1.08), ("C6", 1.0, 1.12), ("Ab5", 1.0, 1.04),
            ("G5", 1.5, 1.08), ("Eb5", 0.5, 0.98), ("C5", 2.0, 1.00),
            ("Ab5", 1.0, 1.08), ("G5", 1.0, 1.04), ("F5", 1.0, 1.02), ("Eb5", 1.0, 0.98),
            ("D5", 3.0, 1.10), (None, 1.0),
            # B desperate charge
            ("Eb5", 1.0, 1.04), ("G5", 1.0, 1.08), ("Bb5", 1.0, 1.12), ("Eb6", 1.0, 1.14),
            ("D6", 1.5, 1.12), ("Bb5", 0.5, 1.02), ("F5", 2.0, 1.02),
            ("G5", 1.0, 1.04), ("C6", 1.0, 1.10), ("Eb6", 1.0, 1.14), ("C6", 1.0, 1.06),
            ("D6", 2.0, 1.12), ("Bb5", 1.0, 1.06), ("G5", 1.0, 1.00),
            ("C6", 1.5, 1.12), ("Ab5", 0.5, 1.02), ("Eb5", 1.0, 1.00), ("Ab5", 1.0, 1.08),
            ("Ab5", 1.0, 1.08), ("G5", 0.5, 1.02), ("F5", 0.5, 1.00), ("C5", 2.0, 1.02),
            ("D5", 1.0, 1.04), ("G5", 1.0, 1.08), ("B5", 1.0, 1.14), ("G5", 1.0, 1.04),
            ("C6", 2.5, 1.12), (None, 0.5), ("G5", 1.0, 1.04),
            ("Ab5", 1.5, 1.10), ("F5", 0.5, 1.02), ("Eb5", 1.0, 1.02), ("C5", 1.0, 0.98),
            ("D5", 3.0, 1.12), (None, 1.0),
        ]
        # Urgent heroic French horn counter-melody quoting Ashen Banner grit in C minor (72 beats)
        horn_breach_counter = [
            ("C4", 1.5, 1.06), ("Eb4", 0.5, 1.02), ("G4", 1.0, 1.12), ("F4", 1.0, 1.04),
            ("Eb4", 2.0, 1.06), ("Ab4", 2.0, 1.10),
            ("D4", 1.5, 1.04), ("F4", 0.5, 1.02), ("Bb4", 2.0, 1.12),
            ("G4", 2.5, 1.08), (None, 1.5),
            ("C4", 2.0, 1.06), ("F4", 1.0, 1.08), ("Ab4", 1.0, 1.12),
            ("G4", 2.0, 1.08), ("Eb4", 2.0, 1.02),
            ("Eb4", 1.5, 1.04), ("Ab4", 0.5, 1.04), ("C5", 1.0, 1.12), ("Ab4", 1.0, 1.04),
            ("G4", 2.0, 1.10), ("B4", 1.5, 1.12), (None, 0.5),
            # B desperate rally horn lock
            ("G4", 2.0, 1.08), ("Bb4", 2.0, 1.12),
            ("F4", 2.0, 1.06), ("Bb4", 2.0, 1.10),
            ("Eb4", 2.0, 1.06), ("G4", 1.0, 1.08), ("C5", 1.0, 1.14),
            ("Bb4", 2.0, 1.10), ("G4", 2.0, 1.04),
            ("Ab4", 2.0, 1.10), ("Eb4", 2.0, 1.02),
            ("F4", 2.0, 1.06), ("Ab4", 2.0, 1.10),
            ("G4", 2.0, 1.10), ("D4", 1.0, 1.04), ("G4", 1.0, 1.08),
            ("Eb4", 2.0, 1.08), ("G4", 1.5, 1.10), (None, 0.5),
            ("Ab4", 2.0, 1.10), ("Eb4", 2.0, 1.04),
            ("G4", 2.5, 1.12), (None, 1.5),
        ]
        # Soaring soprano choir & high flute desperate descant over Section B (40 beats)
        choir_breach_descant = [
            ("G5", 2.0, 1.06), ("Bb5", 2.0, 1.12),
            ("F5", 2.0, 1.06), ("D6", 2.0, 1.14),
            ("Eb6", 2.0, 1.14), ("C6", 2.0, 1.08),
            ("Bb5", 2.0, 1.08), ("G5", 2.0, 1.02),
            ("Ab5", 2.0, 1.10), ("C6", 2.0, 1.12),
            ("Ab5", 2.0, 1.08), ("F5", 2.0, 1.02),
            ("G5", 2.0, 1.10), ("B5", 2.0, 1.14),
            ("C6", 3.0, 1.14), (None, 1.0),
            ("C6", 2.0, 1.12), ("Ab5", 2.0, 1.06),
            ("G5", 3.0, 1.10), (None, 1.0),
        ]
        tr.play_chords_pad("choir", prog, vel=0.52, pan=0.0, gain=0.66, base_oct=4, spread=0.56)
        tr.play_chords_pad("organ", prog, vel=0.44, pan=0.0, gain=0.54)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.38, pan=-0.10, gain=0.46, base_oct=4, spread=0.54)
        tr.play_bass("cello", prog, style="driving", vel=0.82, pan=0.0, gain=0.84)
        tr.play_bass("low_brass", prog, style="march", vel=0.68, pan=-0.22, gain=0.60)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.84, pan=-0.18, gain=0.80)
        tr.play_melody("trumpet", mel, start_beat=0.0, vel=0.78, pan=0.18, gain=0.72, octave_shift=-1)
        tr.play_melody("brass_horn", horn_breach_counter, start_beat=0.0, vel=0.78, pan=0.26, gain=0.72)
        tr.play_melody("choir", choir_breach_descant, start_beat=32.0, vel=0.70, pan=-0.16, gain=0.58)
        tr.play_melody("flute", choir_breach_descant[16:], start_beat=64.0, vel=0.66, pan=-0.28, gain=0.52)
        for bt, b_n in [(0.0, "C3"), (32.0, "Eb3"), (64.0, "Ab3")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.56, pan=-0.28, gain=0.50)
        for rb, pn in [(30.0, "G2"), (62.0, "G2"), (70.0, "G2")]:
            tr.play_timpani_roll(pn, rb, 2.0, vel_start=0.30, vel_end=0.90, pan=-0.12, gain=0.76)
            tr.play_snare_roll(rb + 0.5, 1.5, vel_start=0.26, vel_end=0.84, pan=0.18, gain=0.66, step_beats=0.25)
        tr.play_percussion("war_drums_tactical", prog, gain=0.90)
        return tr.finalize(-13.2), {"title": "Last Stand at the Breach", "category": "war", "key": "C minor", "bpm": 138, "meter": "4/4"}

    # 26. THEME SOREN: "Soren's Burden" (Am -> C, 88 BPM, 4/4, 12 bars = 32.73s)
    if track_id == "bgm_theme_soren":
        tr = TrackRenderer(88, 4, 12, seed, reverb_wet=0.34, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.24)
        prog = [
            ("Am", 4), ("F", 4), ("C", 4), ("G", 4),
            ("Dm", 4), ("Am", 4), ("F", 4), ("E7", 4),
            ("C", 4), ("G", 4), ("F", 4), ("E7", 4),
        ]
        mel_a = [
            ("E4", 1.5), ("A4", 0.5), ("C5", 1.5), ("B4", 0.5),
            ("A4", 2.0), ("F4", 2.0),
            ("G4", 1.5), ("C5", 0.5), ("E5", 1.0), ("D5", 1.0),
            ("B4", 3.0), (None, 1.0),
            ("D5", 1.5), ("F5", 0.5), ("E5", 1.0), ("D5", 1.0),
            ("C5", 2.0), ("A4", 2.0),
            ("A4", 1.0), ("C5", 1.0), ("B4", 1.0), ("A4", 1.0),
            ("G#4", 3.0), (None, 1.0),
        ]
        counter_oboe_soren = [
            (None, 2.0), ("A4", 1.0), ("G4", 1.0),
            ("F4", 1.5), ("E4", 0.5), ("C4", 2.0),
            (None, 1.5), ("E4", 0.5), ("G4", 1.0), ("A4", 1.0),
            ("G4", 2.5), ("D4", 1.5),
            (None, 1.0), ("A4", 1.0), ("G4", 1.0), ("F4", 1.0),
            ("E4", 1.5), ("D4", 0.5), ("C4", 2.0),
            ("F4", 1.5), ("E4", 0.5), ("D4", 1.0), ("C4", 1.0),
            ("B3", 2.5), (None, 1.5),
        ]
        mel_b = [
            ("E5", 1.5), ("G5", 0.5), ("C5", 1.0), ("E5", 1.0),
            ("D5", 1.5), ("B4", 0.5), ("G4", 2.0),
            ("A4", 1.5), ("C5", 0.5), ("F5", 1.0), ("E5", 1.0),
            ("B4", 3.0), (None, 1.0),
        ]
        strings_echo_b = [
            (None, 1.0), ("C6", 1.0), ("B5", 1.0), ("G5", 1.0),
            ("A5", 1.5), ("G5", 0.5), ("D5", 2.0),
            ("C5", 1.0), ("E5", 1.0), ("A5", 1.0), ("G5", 1.0),
            ("E5", 2.5), (None, 1.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.54, pan=0.30, gain=0.68)
        tr.play_arpeggio("celesta", prog[4:8], step_beats=1.0, pattern="down", vel=0.38, pan=-0.34, gain=0.44, base_oct=4, start_beat=16.0)
        tr.play_chords_pad("strings_pad", prog, vel=0.50, pan=-0.14, gain=0.76)
        tr.play_chords_pad("choir", prog[8:], vel=0.44, pan=0.0, gain=0.56, base_oct=4, spread=0.55, start_beat=32.0)
        tr.play_bass("cello", prog, style="sustained", vel=0.76, pan=0.0, gain=0.82)
        tr.play_melody("brass_horn", mel_a + mel_b, start_beat=0.0, vel=0.82, pan=0.16, gain=0.90)
        tr.play_melody("oboe", counter_oboe_soren, start_beat=0.0, vel=0.60, pan=-0.24, gain=0.56)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.78, pan=-0.18, gain=0.76)
        tr.play_melody("flute", strings_echo_b, start_beat=32.0, vel=0.56, pan=-0.30, gain=0.48)
        tr.play_note("bell", "C4", 32.0, 2.5, vel=0.48, pan=0.28, gain=0.46)
        return tr.finalize(-15.2), {"title": "Soren's Burden", "category": "character", "key": "A minor", "bpm": 88, "meter": "4/4"}

    # 27. THEME LIORA: "Liora's Promise" (Eb major, 86 BPM, 3/4, 16 bars = 33.49s)
    if track_id == "bgm_theme_liora":
        tr = TrackRenderer(86, 3, 16, seed, reverb_wet=0.36, reverb_decay=0.82, hall_size="concert", hall_mix=0.20)
        prog = [
            ("Eb", 3), ("Bb", 3), ("Cm", 3), ("Gm", 3),
            ("Ab", 3), ("Eb", 3), ("Fm", 3), ("Bb", 3),
            ("Cm", 3), ("Ab", 3), ("Eb", 3), ("Bb", 3),
            ("Ab", 3), ("Gm", 3), ("Fm", 3), ("Bb7", 3),
        ]
        mel = [
            ("Bb4", 1.0, 0.94), ("Eb5", 1.5, 1.04), ("F5", 0.5, 0.98), ("G5", 2.0, 1.08), ("F5", 1.0, 1.00),
            ("Eb5", 1.5, 1.02), ("C5", 0.5, 0.94), ("G5", 1.0, 1.06), ("D5", 2.5, 0.96), (None, 0.5),
            ("C5", 1.0, 0.96), ("Eb5", 1.0, 1.02), ("Ab5", 1.0, 1.10), ("G5", 2.0, 1.04), ("Eb5", 1.0, 0.96),
            ("F5", 1.5, 1.04), ("G5", 0.5, 0.98), ("F5", 1.0, 1.00), ("D5", 2.5, 0.94), (None, 0.5),
            # B section: tender orchard memory swell
            ("G5", 2.0, 1.06), ("Eb5", 1.0, 0.98), ("Ab5", 1.5, 1.10), ("G5", 0.5, 1.00), ("Eb5", 1.0, 0.98),
            ("Bb5", 2.0, 1.12), ("G5", 1.0, 1.02), ("F5", 2.5, 1.00), (None, 0.5),
            ("Eb5", 1.0, 1.00), ("Ab5", 1.0, 1.06), ("C6", 1.0, 1.14), ("Bb5", 2.0, 1.08), ("G5", 1.0, 1.00),
            ("F5", 1.5, 1.04), ("G5", 0.5, 1.00), ("Ab5", 1.0, 1.06), ("F5", 2.5, 0.96), (None, 0.5),
        ]
        # Warm pastoral oboe counterpoint (evoking Greenhollow orchards & her red wool ribbon)
        counter_oboe_liora = [
            (None, 1.5), ("G4", 0.5, 0.92), ("Bb4", 1.0, 1.00),
            ("F4", 2.0, 0.98), ("D4", 1.0, 0.92),
            ("G4", 1.5, 1.02), ("Eb4", 0.5, 0.94), ("C4", 1.0, 0.94),
            ("D4", 1.0, 0.96), ("G4", 1.0, 1.02), ("Bb4", 1.0, 1.04),
            ("Eb4", 1.5, 1.00), ("Ab4", 0.5, 0.98), ("C5", 1.0, 1.06),
            ("Bb4", 2.0, 1.02), ("G4", 1.0, 0.96),
            ("Ab4", 1.5, 1.04), ("C5", 0.5, 1.00), ("Ab4", 1.0, 0.98),
            ("F4", 2.0, 0.96), (None, 1.0),
            # B duet in lyrical 3rds/6ths & contrary suspensions
            ("Eb4", 1.0, 0.98), ("G4", 1.0, 1.04), ("C5", 1.0, 1.08),
            ("C5", 1.5, 1.06), ("Bb4", 0.5, 1.00), ("Ab4", 1.0, 0.98),
            ("G4", 2.0, 1.04), ("Bb4", 1.0, 1.06),
            ("D5", 1.5, 1.08), ("C5", 0.5, 1.00), ("Bb4", 1.0, 0.98),
            ("C5", 2.0, 1.08), ("Eb5", 1.0, 1.10),
            ("D5", 1.5, 1.06), ("C5", 0.5, 0.98), ("Bb4", 1.0, 0.98),
            ("Ab4", 1.5, 1.04), ("Bb4", 0.5, 1.00), ("C5", 1.0, 1.04),
            ("D5", 2.0, 1.00), (None, 1.0),
        ]
        # Delicate upper-register pastoral harp counterpoint (ribbon flutter ornaments)
        harp_ribbon_counter = [
            (None, 2.0), ("G5", 1.0, 0.85), (None, 1.5), ("D5", 0.5, 0.80), ("F5", 1.0, 0.86),
            (None, 2.0), ("Eb5", 1.0, 0.84), (None, 1.5), ("Bb4", 0.5, 0.80), ("D5", 1.0, 0.86),
            (None, 2.0), ("C5", 1.0, 0.86), (None, 1.5), ("G5", 0.5, 0.84), ("Bb5", 1.0, 0.88),
            (None, 2.0), ("Ab5", 1.0, 0.86), (None, 1.5), ("F5", 0.5, 0.82), ("D5", 1.0, 0.84),
            (None, 2.0), ("C6", 1.0, 0.88), (None, 1.5), ("Eb5", 0.5, 0.82), ("Ab5", 1.0, 0.88),
            (None, 2.0), ("G5", 1.0, 0.88), (None, 1.5), ("F5", 0.5, 0.82), ("Bb5", 1.0, 0.90),
            (None, 2.0), ("Eb6", 1.0, 0.90), (None, 1.5), ("Bb5", 0.5, 0.84), ("G5", 1.0, 0.86),
            (None, 2.0), ("C6", 1.0, 0.88), (None, 1.5), ("Ab5", 0.5, 0.82), ("F5", 1.0, 0.84),
        ]
        # Warm solo cello singing tenor counter-line in Section B
        solo_cello_b = [
            ("C4", 2.0, 1.02), ("G3", 1.0, 0.96), ("Ab3", 2.0, 1.04), ("C4", 1.0, 1.00),
            ("Bb3", 2.0, 1.04), ("G3", 1.0, 0.96), ("F3", 2.0, 0.98), ("D3", 1.0, 0.94),
            ("Ab3", 2.0, 1.06), ("Eb3", 1.0, 0.96), ("G3", 2.0, 1.04), ("Bb3", 1.0, 1.00),
            ("Ab3", 2.0, 1.04), ("F3", 1.0, 0.96), ("Bb3", 2.0, 1.00), (None, 1.0),
        ]
        tr.add_river_shimmer(level=0.014)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="waltz", vel=0.52, pan=0.28, gain=0.66)
        tr.play_melody("harp", harp_ribbon_counter, start_beat=0.0, vel=0.54, pan=-0.28, gain=0.52)
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=0.0, gain=0.72)
        tr.play_bass("cello", prog, style="waltz", vel=0.64, pan=0.04, gain=0.72)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.84, pan=-0.18, gain=0.88)
        tr.play_melody("oboe", counter_oboe_liora, start_beat=0.0, vel=0.64, pan=0.22, gain=0.60)
        tr.play_melody("solo_cello", solo_cello_b, start_beat=24.0, vel=0.72, pan=0.14, gain=0.62)
        tr.play_melody("strings_lead", mel[20:], start_beat=24.0, vel=0.62, pan=-0.24, gain=0.52)
        # Tender orchard-dew celesta accents on emotional phrase crests
        for bt, n_c in [(0.0, "G5"), (12.0, "Eb6"), (24.0, "C6"), (30.0, "Bb5"), (36.0, "Eb6"), (42.0, "Ab5")]:
            tr.play_note("celesta", n_c, bt, 1.8, vel=0.42, pan=-0.32, gain=0.44)
        return tr.finalize(-15.5), {"title": "Liora's Promise", "category": "character", "key": "Eb major", "bpm": 86, "meter": "3/4"}

    # 28. TRAGEDY: "Ashes of Yesterday" (Fm, 68 BPM, 4/4, 10 bars = 35.29s)
    if track_id == "bgm_tragedy":
        tr = TrackRenderer(68, 4, 10, seed, reverb_wet=0.42, reverb_decay=0.88, hall_size="cathedral", hall_mix=0.24)
        prog = [
            ("Fm", 4), ("Db", 4), ("Eb", 4), ("Cm", 4),
            ("Db", 4), ("Bbm", 4), ("C", 4), ("Fm", 4),
            ("Db", 4), ("C7", 4),
        ]
        # Intimate devastating solo cello lament (Section A)
        mel_a = [
            ("C5", 1.5, 0.96), ("Ab5", 0.5, 1.06), ("G5", 1.0, 1.02), ("F5", 1.0, 0.94),
            ("F5", 2.0, 1.00), ("Db5", 2.0, 0.90),
            ("Eb5", 1.5, 0.98), ("G5", 0.5, 1.06), ("F5", 1.0, 1.00), ("Eb5", 1.0, 0.94),
            ("Eb5", 3.0, 0.92), (None, 1.0),
        ]
        # Soft weeping upper strings entering with sighing downward appoggiaturas (Section A)
        weeping_strings_a = [
            (None, 2.5), ("Ab5", 1.0, 0.78), ("G5", 0.5, 0.68),
            ("F5", 2.5, 0.82), ("Eb5", 1.5, 0.68),
            (None, 2.0), ("G5", 1.0, 0.80), ("F5", 1.0, 0.70),
            ("Eb5", 2.0, 0.76), ("D5", 1.0, 0.64), ("C5", 1.0, 0.58),
        ]
        mel_b = [
            ("F5", 1.5, 1.02), ("Ab5", 0.5, 1.08), ("Bb5", 1.0, 1.12), ("Ab5", 1.0, 1.04),
            ("G5", 1.5, 1.04), ("F5", 0.5, 0.96), ("Db5", 2.0, 0.92),
            ("E5", 1.5, 1.02), ("G5", 0.5, 1.08), ("F5", 1.0, 1.02), ("E5", 1.0, 0.96),
            ("F5", 3.0, 1.00), (None, 1.0),
            ("Ab5", 2.0, 1.06), ("F5", 1.0, 0.96), ("Db5", 1.0, 0.90),
            ("E5", 3.0, 0.92), (None, 1.0),
        ]
        # Devastating contrary-motion solo cello counter-lament under Section B weeping strings
        cello_lament_b = [
            ("Db3", 2.0, 1.04), ("F3", 1.0, 1.06), ("Ab3", 1.0, 1.08),
            ("Bb3", 1.5, 1.10), ("Ab3", 0.5, 1.00), ("F3", 1.0, 0.98), ("Db3", 1.0, 0.92),
            ("C3", 1.5, 1.02), ("E3", 0.5, 1.04), ("G3", 1.0, 1.08), ("Bb3", 1.0, 1.10),
            ("Ab3", 2.0, 1.06), ("F3", 1.5, 0.94), (None, 0.5),
            ("Db3", 1.5, 1.04), ("F3", 0.5, 1.00), ("Ab3", 1.0, 1.06), ("F3", 1.0, 0.96),
            ("G3", 2.0, 1.00), ("E3", 1.5, 0.90), (None, 0.5),
        ]
        # Fragile oboe echo during the final four bars of collapse
        oboe_grief_echo = [
            (None, 2.0), ("G4", 1.0, 0.88), ("Bb4", 1.0, 0.92),
            ("Ab4", 2.0, 0.90), ("F4", 2.0, 0.84),
            ("F4", 1.5, 0.88), ("Eb4", 0.5, 0.82), ("Db4", 2.0, 0.80),
            ("C4", 3.0, 0.78), (None, 1.0),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=0.0, gain=0.74)
        tr.play_chords_pad("choir", prog[4:], vel=0.36, pan=0.0, gain=0.46, base_oct=4, spread=0.50, start_beat=16.0)
        tr.play_bass("cello", prog, style="sustained", vel=0.62, pan=0.06, gain=0.68)
        # Solo cello leads Section A intimately, then weaves heartbreaking counter-lament in Section B
        tr.play_melody("solo_cello", mel_a, start_beat=0.0, vel=0.86, pan=-0.12, gain=0.92, octave_shift=-1)
        tr.play_melody("solo_cello", cello_lament_b, start_beat=16.0, vel=0.84, pan=-0.16, gain=0.88)
        tr.play_melody("strings_lead", weeping_strings_a, start_beat=0.0, vel=0.64, pan=0.20, gain=0.62)
        tr.play_melody("strings_lead", mel_b, start_beat=16.0, vel=0.80, pan=-0.18, gain=0.82)
        tr.play_melody("oboe", oboe_grief_echo, start_beat=24.0, vel=0.58, pan=0.24, gain=0.54)
        # Sparse, resonant harp & celesta teardrops hanging in cathedral stillness
        harp_drops = [
            (0.0, "F3"), (0.5, "C4"), (2.5, "Ab4"),
            (4.0, "Db3"), (4.5, "Ab3"), (6.5, "F4"),
            (8.0, "Eb3"), (8.5, "Bb3"), (10.5, "G4"),
            (12.0, "C3"), (12.5, "G3"), (14.5, "Eb4"),
            (16.0, "Db3"), (16.5, "Ab3"), (18.5, "F4"),
            (20.0, "Bb2"), (20.5, "F3"), (22.5, "Db4"),
            (24.0, "C3"), (24.5, "G3"), (26.5, "E4"),
            (28.0, "F3"), (28.5, "C4"), (30.5, "Ab4"),
            (32.0, "Db3"), (32.5, "Ab3"), (34.5, "F4"),
            (36.0, "C3"), (36.5, "G3"), (38.5, "E4"),
        ]
        for bt, h_n in harp_drops:
            tr.play_note("harp", h_n, bt, 2.2, vel=0.48, pan=0.28, gain=0.58)
        celesta_teardrops = [
            (3.0, "C6"), (3.5, "Ab5"),
            (7.0, "Ab5"), (7.5, "F5"),
            (11.0, "Bb5"), (11.5, "G5"),
            (15.0, "G5"), (15.5, "Eb5"),
            (19.0, "Db6"), (19.5, "Ab5"),
            (27.0, "G5"), (27.5, "E5"),
            (31.0, "C6"), (31.5, "Ab5"),
            (38.0, "G5"), (38.5, "E5"),
        ]
        for bt, c_n in celesta_teardrops:
            tr.play_note("celesta", c_n, bt, 2.0, vel=0.40, pan=-0.30, gain=0.48)
        return tr.finalize(-16.0), {"title": "Ashes of Yesterday", "category": "story", "key": "F minor", "bpm": 68, "meter": "4/4"}

    # 29. HOPE REUNION: "Dawn Over Alabaster" (G major, 90 BPM, 4/4, 12 bars = 32.00s)
    if track_id == "bgm_hope_reunion":
        tr = TrackRenderer(90, 4, 12, seed, reverb_wet=0.36, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.22)
        prog = [
            ("G", 4), ("Em", 4), ("C", 4), ("D", 4),
            ("G", 4), ("Bm", 4), ("C", 4), ("D", 4),
            ("Em", 4), ("C", 4), ("G", 4), ("D7", 4),
        ]
        mel_a = [
            ("B4", 1.0, 0.96), ("D5", 1.0, 1.00), ("G5", 1.5, 1.08), ("A5", 0.5, 1.02),
            ("B5", 2.0, 1.10), ("G5", 2.0, 1.00),
            ("E5", 1.5, 1.02), ("G5", 0.5, 1.00), ("C6", 1.0, 1.12), ("B5", 1.0, 1.04),
            ("A5", 3.0, 1.04), (None, 1.0),
        ]
        # Warm solo cello & tender oboe answering in Section A sunrise (16 beats)
        solo_cello_hope_a = [
            ("G3", 2.0, 1.02), ("B3", 2.0, 1.06),
            ("E3", 2.0, 1.02), ("B3", 2.0, 1.04),
            ("G3", 2.0, 1.04), ("E3", 2.0, 0.98),
            ("F#3", 2.0, 1.04), ("D3", 1.5, 0.96), (None, 0.5),
        ]
        oboe_hope_a = [
            (None, 2.0), ("D5", 1.0, 0.98), ("B4", 1.0, 0.96),
            ("G4", 2.0, 0.98), ("B4", 2.0, 1.02),
            (None, 2.0), ("E5", 1.0, 1.04), ("D5", 1.0, 0.98),
            ("D5", 2.5, 1.02), (None, 1.5),
        ]
        mel_b = [
            ("B5", 1.5, 1.08), ("A5", 0.5, 1.00), ("G5", 1.0, 1.02), ("D5", 1.0, 0.98),
            ("F#5", 1.5, 1.04), ("G5", 0.5, 1.02), ("B5", 2.0, 1.10),
            ("C6", 1.5, 1.12), ("B5", 0.5, 1.04), ("A5", 1.0, 1.04), ("G5", 1.0, 1.00),
            ("A5", 3.0, 1.06), (None, 1.0),
            ("B5", 1.5, 1.10), ("G5", 0.5, 1.00), ("E5", 1.0, 1.00), ("B5", 1.0, 1.10),
            ("C6", 1.5, 1.12), ("B5", 0.5, 1.04), ("A5", 1.0, 1.04), ("G5", 1.0, 1.00),
            ("D6", 2.0, 1.14), ("B5", 1.0, 1.06), ("G5", 1.0, 1.00),
            ("A5", 3.0, 1.06), (None, 1.0),
        ]
        # Independent noble French horn counter-melody in Section B (32 beats)
        horn_hope_b = [
            ("D4", 2.0, 1.04), ("G4", 1.0, 1.08), ("B4", 1.0, 1.10),
            ("F#4", 2.0, 1.06), ("D4", 2.0, 1.00),
            ("E4", 1.5, 1.04), ("G4", 0.5, 1.02), ("C5", 2.0, 1.12),
            ("A4", 2.0, 1.08), ("F#4", 1.5, 1.02), (None, 0.5),
            ("G4", 2.0, 1.08), ("E4", 1.0, 1.02), ("G4", 1.0, 1.06),
            ("E4", 2.0, 1.04), ("C5", 2.0, 1.12),
            ("B4", 2.0, 1.10), ("G4", 2.0, 1.04),
            ("F#4", 2.5, 1.06), (None, 1.5),
        ]
        # Radiant high flute sunrise descant over Section B (32 beats)
        flute_hope_descant_b = [
            (None, 2.0), ("D6", 1.0, 1.06), ("B5", 1.0, 1.02),
            ("D6", 1.5, 1.08), ("B5", 0.5, 1.00), ("F#5", 2.0, 0.98),
            ("E6", 1.5, 1.12), ("D6", 0.5, 1.04), ("C6", 1.0, 1.06), ("B5", 1.0, 1.00),
            ("D6", 2.5, 1.08), (None, 1.5),
            ("E6", 1.5, 1.10), ("B5", 0.5, 1.02), ("G5", 1.0, 1.00), ("E6", 1.0, 1.10),
            ("E6", 1.5, 1.12), ("D6", 0.5, 1.04), ("C6", 2.0, 1.04),
            ("G6", 2.0, 1.14), ("D6", 1.0, 1.06), ("B5", 1.0, 1.00),
            ("D6", 2.5, 1.08), (None, 1.5),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.54, pan=0.28, gain=0.66)
        tr.play_arpeggio("celesta", prog, step_beats=1.0, pattern="updown", vel=0.38, pan=-0.30, gain=0.44, base_oct=4)
        tr.play_chords_pad("strings_pad", prog, vel=0.48, pan=0.0, gain=0.72)
        tr.play_chords_pad("choir", prog[4:], vel=0.44, pan=0.0, gain=0.56, base_oct=4, spread=0.56, start_beat=16.0)
        tr.play_bass("cello", prog, style="sustained", vel=0.70, pan=0.0, gain=0.76)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.84, pan=-0.18, gain=0.88)
        tr.play_melody("solo_cello", solo_cello_hope_a, start_beat=0.0, vel=0.74, pan=0.14, gain=0.68)
        tr.play_melody("oboe", oboe_hope_a, start_beat=0.0, vel=0.60, pan=0.24, gain=0.56)
        tr.play_melody("strings_lead", mel_b, start_beat=16.0, vel=0.84, pan=-0.16, gain=0.84)
        tr.play_melody("brass_horn", horn_hope_b, start_beat=16.0, vel=0.76, pan=0.24, gain=0.72)
        tr.play_melody("flute", flute_hope_descant_b, start_beat=16.0, vel=0.62, pan=-0.28, gain=0.52)
        for bt, b_n in [(0.0, "G4"), (16.0, "D5"), (32.0, "G4")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.44, pan=0.30, gain=0.42)
        tr.play_timpani_roll("D2", 14.0, 2.0, vel_start=0.18, vel_end=0.68, pan=-0.10, gain=0.56)
        return tr.finalize(-14.8), {"title": "Dawn Over Alabaster", "category": "story", "key": "G major", "bpm": 90, "meter": "4/4"}

    # 30. FINAL BOSS: "Eclipse of the Twin Seals" (Dm -> Fm, 154 BPM, 4/4, 24 bars = 37.40s)
    if track_id == "bgm_final_boss":
        tr = TrackRenderer(154, 4, 24, seed, reverb_wet=0.30, reverb_decay=0.80, hall_size="cathedral", hall_mix=0.22)
        prog = [
            # Section A: Ashen Banner (Ember) vs. Crown leitmotif clash in Dm
            ("Dm", 4), ("Bb", 4), ("C", 4), ("Dm", 4),
            ("Gm", 4), ("Bb", 4), ("A", 4), ("A7", 4),
            # Section B: Frantic cathedral modulation to Fm (Crown & Ember intertwined)
            ("Fm", 4), ("Db", 4), ("Eb", 4), ("Fm", 4),
            ("Bbm", 4), ("Fm", 4), ("Db", 4), ("C7", 4),
            # Section C: Two-Nation Grand Convergence back in Dm
            ("Bb", 4), ("C", 4), ("Dm", 4), ("F", 4),
            ("Gm", 4), ("Dm", 4), ("Bb", 4), ("A7", 4),
        ]
        mel = [
            # A (Ember / Ashen Banner motif unleashed)
            ("D5", 1.5, 1.08), ("F5", 0.5, 1.00), ("A5", 1.0, 1.12), ("G5", 1.0, 1.04),
            ("F5", 1.5, 1.06), ("E5", 0.5, 0.98), ("D5", 2.0, 1.00),
            ("E5", 1.0, 1.02), ("G5", 1.0, 1.06), ("A5", 1.0, 1.10), ("G5", 1.0, 1.02),
            ("F5", 2.5, 1.08), (None, 0.5), ("A5", 1.0, 1.04),
            ("Bb5", 1.0, 1.10), ("A5", 0.5, 1.02), ("G5", 0.5, 0.98), ("D5", 1.0, 1.00), ("G5", 1.0, 1.06),
            ("F5", 1.0, 1.02), ("G5", 0.5, 1.00), ("A5", 0.5, 1.04), ("Bb5", 2.0, 1.10),
            ("A5", 1.5, 1.08), ("G5", 0.5, 1.00), ("F5", 1.0, 1.04), ("E5", 1.0, 1.00),
            ("C#5", 3.0, 1.10), (None, 1.0),
            # B (Fm cataclysm)
            ("F5", 0.5, 1.04), ("Ab5", 0.5, 1.06), ("C6", 1.0, 1.12), ("Bb5", 0.5, 1.04), ("Ab5", 0.5, 1.00), ("G5", 1.0, 1.04),
            ("Ab5", 1.5, 1.08), ("F5", 0.5, 0.98), ("Db5", 2.0, 1.00),
            ("Eb5", 0.5, 1.00), ("G5", 0.5, 1.04), ("Bb5", 1.0, 1.10), ("C6", 1.0, 1.12), ("Bb5", 1.0, 1.04),
            ("Ab5", 2.5, 1.08), (None, 0.5), ("C6", 1.0, 1.06),
            ("Db6", 1.0, 1.12), ("C6", 0.5, 1.04), ("Bb5", 0.5, 1.00), ("F5", 1.0, 1.02), ("Bb5", 1.0, 1.08),
            ("C6", 1.5, 1.10), ("Ab5", 0.5, 1.00), ("F5", 2.0, 1.02),
            ("Db6", 1.0, 1.12), ("C6", 1.0, 1.08), ("Bb5", 1.0, 1.04), ("Ab5", 1.0, 1.00),
            ("G5", 3.0, 1.10), (None, 1.0),
            # C (Heroic Twin-Seal Climax in Dm)
            ("Bb5", 1.5, 1.10), ("A5", 0.5, 1.02), ("F5", 1.0, 1.04), ("Bb5", 1.0, 1.10),
            ("C6", 1.5, 1.12), ("Bb5", 0.5, 1.02), ("G5", 2.0, 1.04),
            ("D6", 1.5, 1.14), ("C6", 0.5, 1.04), ("A5", 1.0, 1.08), ("F5", 1.0, 1.02),
            ("C6", 2.0, 1.12), ("A5", 1.0, 1.06), ("F5", 1.0, 1.00),
            ("G5", 1.0, 1.06), ("Bb5", 1.0, 1.10), ("D6", 1.0, 1.14), ("Bb5", 1.0, 1.06),
            ("A5", 1.5, 1.10), ("F5", 0.5, 1.00), ("D5", 2.0, 1.02),
            ("F5", 1.0, 1.04), ("G5", 1.0, 1.08), ("A5", 1.0, 1.12), ("F5", 1.0, 1.04),
            ("E5", 3.0, 1.12), (None, 1.0),
        ]
        # Grand French Horn Twin-Seal Counterpoint:
        # Section A quotes the CROWN (Soren's Burden) motif against Ember; Section B quotes EMBER in Fm;
        # Section C unites the heroic EMBER fanfare beneath soaring Crown choir!
        horn_twin_seals = [
            # A: Crown / Soren's Burden motif in Dm (A - D - F - E | D - Bb)
            ("A3", 1.5, 1.06), ("D4", 0.5, 1.02), ("F4", 1.5, 1.12), ("E4", 0.5, 1.04),
            ("D4", 2.0, 1.08), ("Bb3", 2.0, 1.00),
            ("C4", 1.5, 1.04), ("E4", 0.5, 1.02), ("G4", 1.0, 1.10), ("E4", 1.0, 1.02),
            ("D4", 2.5, 1.08), (None, 0.5), ("A3", 1.0, 1.00),
            ("G4", 1.5, 1.08), ("Bb4", 0.5, 1.04), ("A4", 1.0, 1.10), ("G4", 1.0, 1.02),
            ("F4", 2.0, 1.06), ("D4", 2.0, 1.00),
            ("E4", 1.5, 1.06), ("A4", 0.5, 1.04), ("G4", 1.0, 1.08), ("F4", 1.0, 1.02),
            ("E4", 2.5, 1.10), (None, 1.5),
            # B: Ember (Ashen Banner) motif transposed to Fm (F - Ab - C - Bb | Ab - G - F)
            ("F4", 1.5, 1.08), ("Ab4", 0.5, 1.02), ("C5", 1.0, 1.14), ("Bb4", 1.0, 1.06),
            ("Ab4", 1.5, 1.08), ("G4", 0.5, 1.00), ("F4", 2.0, 1.02),
            ("G4", 1.0, 1.04), ("Bb4", 1.0, 1.08), ("Ab4", 1.0, 1.06), ("G4", 1.0, 1.02),
            ("F4", 2.5, 1.08), (None, 0.5), ("C4", 1.0, 1.00),
            ("F4", 1.5, 1.06), ("Bb4", 0.5, 1.04), ("Db5", 1.0, 1.12), ("Bb4", 1.0, 1.04),
            ("C5", 2.0, 1.10), ("Ab4", 2.0, 1.02),
            ("Ab4", 1.5, 1.08), ("F4", 0.5, 1.00), ("Db4", 2.0, 1.00),
            ("G4", 1.5, 1.08), ("C5", 1.5, 1.12), (None, 1.0),
            # C: Grand Ember & Crown Fanfare Convergence in Dm
            ("D4", 1.5, 1.08), ("F4", 0.5, 1.04), ("Bb4", 1.0, 1.12), ("A4", 1.0, 1.06),
            ("G4", 1.5, 1.08), ("E4", 0.5, 1.00), ("C4", 2.0, 1.02),
            ("D4", 1.5, 1.10), ("F4", 0.5, 1.04), ("A4", 1.0, 1.14), ("G4", 1.0, 1.06),
            ("F4", 1.5, 1.08), ("E4", 0.5, 1.00), ("C4", 2.0, 1.02),
            ("D4", 1.0, 1.04), ("G4", 1.0, 1.08), ("Bb4", 1.0, 1.12), ("G4", 1.0, 1.04),
            ("A4", 2.0, 1.12), ("F4", 2.0, 1.04),
            ("D4", 1.5, 1.08), ("F4", 0.5, 1.04), ("A4", 1.0, 1.12), ("G4", 1.0, 1.06),
            ("A4", 2.5, 1.12), (None, 1.5),
        ]
        # Grand Choir & High Flute Crown Counter-Descant across Section B & C
        choir_crown_descant = [
            # B: Crown motif in Fm soprano choir (C5 - F5 - Ab5 - G5 | F5 - Db5)
            ("C5", 1.5, 1.04), ("F5", 0.5, 1.00), ("Ab5", 1.5, 1.10), ("G5", 0.5, 1.02),
            ("F5", 2.0, 1.06), ("Db5", 2.0, 0.98),
            ("Eb5", 1.5, 1.04), ("G5", 0.5, 1.00), ("Bb5", 1.0, 1.10), ("G5", 1.0, 1.02),
            ("Ab5", 3.0, 1.08), (None, 1.0),
            ("Bb5", 1.5, 1.08), ("Ab5", 0.5, 1.00), ("F5", 2.0, 1.02),
            ("Ab5", 2.0, 1.06), ("C6", 2.0, 1.12),
            ("Bb5", 1.5, 1.08), ("Ab5", 0.5, 1.00), ("F5", 2.0, 1.00),
            ("G5", 3.0, 1.08), (None, 1.0),
            # C: Radiant Sovereign Crown climax soaring over Dm
            ("F5", 2.0, 1.08), ("D5", 1.0, 1.02), ("F5", 1.0, 1.08),
            ("G5", 2.0, 1.08), ("E5", 2.0, 1.02),
            ("A5", 1.5, 1.12), ("D6", 0.5, 1.06), ("F6", 1.0, 1.14), ("E6", 1.0, 1.06),
            ("C6", 2.0, 1.10), ("A5", 2.0, 1.04),
            ("Bb5", 2.0, 1.08), ("D6", 2.0, 1.12),
            ("A5", 2.0, 1.08), ("F5", 2.0, 1.02),
            ("G5", 1.5, 1.06), ("Bb5", 0.5, 1.04), ("A5", 1.0, 1.10), ("G5", 1.0, 1.04),
            ("A5", 3.0, 1.12), (None, 1.0),
        ]
        tr.play_chords_pad("organ", prog, vel=0.52, pan=0.0, gain=0.60)
        tr.play_chords_pad("choir", prog, vel=0.56, pan=0.0, gain=0.66, base_oct=4, spread=0.58)
        tr.play_chords_pad("strings_tremolo", prog, vel=0.40, pan=-0.10, gain=0.46, base_oct=4, spread=0.54)
        tr.play_arpeggio("harpsichord", prog, step_beats=0.5, pattern="updown", vel=0.42, pan=0.30, gain=0.38)
        tr.play_bass("cello", prog, style="ostinato", vel=0.84, pan=0.0, gain=0.84)
        tr.play_bass("low_brass", prog, style="half", vel=0.72, pan=-0.22, gain=0.64)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.86, pan=-0.18, gain=0.82)
        tr.play_melody("trumpet", mel, start_beat=0.0, vel=0.76, pan=0.20, gain=0.68, octave_shift=-1)
        tr.play_melody("brass_horn", horn_twin_seals, start_beat=0.0, vel=0.80, pan=0.26, gain=0.74)
        tr.play_melody("choir", choir_crown_descant, start_beat=32.0, vel=0.76, pan=-0.14, gain=0.64)
        tr.play_melody("flute", choir_crown_descant[22:], start_beat=64.0, vel=0.66, pan=-0.28, gain=0.52)
        # Cathedral bronze bells & apocalyptic timpani rolls into each modulation
        for bt, b_n in [(0.0, "D3"), (32.0, "F3"), (64.0, "Bb3"), (92.0, "A3")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.60, pan=-0.28, gain=0.54)
        tr.play_timpani_roll("A2", 30.0, 2.0, vel_start=0.32, vel_end=0.92, pan=-0.12, gain=0.78)
        tr.play_timpani_roll("C2", 62.0, 2.0, vel_start=0.32, vel_end=0.92, pan=0.12, gain=0.78)
        tr.play_timpani_roll("A2", 94.0, 2.0, vel_start=0.34, vel_end=0.92, pan=-0.10, gain=0.78)
        tr.play_percussion("boss", prog, gain=0.90)
        return tr.finalize(-13.0), {"title": "Eclipse of the Twin Seals", "category": "battle", "key": "D minor", "bpm": 154, "meter": "4/4"}

    # 31. VICTORY: "Triumph of the Stars" (Bb major, 132 BPM, 4/4, 16 bars = 29.09s)
    if track_id == "bgm_victory":
        tr = TrackRenderer(132, 4, 16, seed, reverb_wet=0.26, reverb_decay=0.74, hall_size="concert", hall_mix=0.18)
        prog = [
            ("Bb", 4), ("F", 4), ("Eb", 4), ("Bb", 4),
            ("Gm", 4), ("Eb", 4), ("F", 4), ("Bb", 4),
            ("Eb", 4), ("F", 4), ("Dm", 4), ("Gm", 4),
            ("Cm", 4), ("F", 4), ("Bb", 4), ("F7", 4),
        ]
        mel = [
            # Fanfare A
            ("F5", 0.5, 1.02), ("F5", 0.5, 1.04), ("F5", 0.5, 1.06), ("Bb5", 1.5, 1.12), ("D6", 1.0, 1.14),
            ("C6", 1.5, 1.08), ("A5", 0.5, 1.00), ("F5", 2.0, 1.00),
            ("G5", 1.0, 1.04), ("Bb5", 1.0, 1.08), ("Eb6", 1.0, 1.14), ("D6", 1.0, 1.06),
            ("D6", 2.5, 1.10), (None, 0.5), ("Bb5", 1.0, 1.02),
            ("Bb5", 1.0, 1.08), ("A5", 0.5, 1.02), ("G5", 0.5, 1.00), ("D5", 1.0, 0.98), ("G5", 1.0, 1.04),
            ("G5", 1.0, 1.04), ("F5", 0.5, 1.00), ("Eb5", 0.5, 0.98), ("G5", 2.0, 1.04),
            ("F5", 1.0, 1.02), ("G5", 1.0, 1.06), ("A5", 1.0, 1.10), ("C6", 1.0, 1.14),
            ("Bb5", 3.0, 1.10), (None, 1.0),
            # Celebratory B
            ("G5", 1.0, 1.04), ("Bb5", 1.0, 1.08), ("Eb6", 1.0, 1.14), ("Bb5", 1.0, 1.04),
            ("A5", 1.0, 1.06), ("C6", 1.0, 1.10), ("F6", 1.0, 1.14), ("C6", 1.0, 1.06),
            ("D6", 1.5, 1.12), ("A5", 0.5, 1.02), ("F5", 1.0, 1.02), ("A5", 1.0, 1.06),
            ("Bb5", 2.0, 1.10), ("G5", 1.0, 1.02), ("D5", 1.0, 0.98),
            ("Eb5", 1.0, 1.02), ("G5", 1.0, 1.06), ("C6", 1.0, 1.12), ("Bb5", 1.0, 1.04),
            ("A5", 1.5, 1.08), ("G5", 0.5, 1.00), ("F5", 2.0, 1.02),
            ("Bb5", 1.0, 1.08), ("D6", 1.0, 1.12), ("F6", 1.0, 1.14), ("D6", 1.0, 1.08),
            ("C6", 3.0, 1.12), (None, 1.0),
        ]
        # Heroic French horn counter-fanfare answering the victory trumpet (64 beats)
        horn_victory_counter = [
            ("Bb3", 1.5, 1.06), ("D4", 0.5, 1.04), ("F4", 2.0, 1.12),
            ("A4", 1.5, 1.08), ("F4", 0.5, 1.00), ("C4", 2.0, 1.02),
            ("Eb4", 2.0, 1.06), ("G4", 1.0, 1.08), ("Bb4", 1.0, 1.12),
            ("F4", 2.5, 1.08), (None, 1.5),
            ("G4", 2.0, 1.08), ("D4", 2.0, 1.02),
            ("Eb4", 2.0, 1.06), ("Bb4", 2.0, 1.10),
            ("C4", 1.0, 1.02), ("F4", 1.0, 1.06), ("A4", 2.0, 1.12),
            ("F4", 2.0, 1.08), ("D4", 1.5, 1.04), (None, 0.5),
            # B triumphant horn surge
            ("Eb4", 2.0, 1.08), ("G4", 1.0, 1.08), ("Bb4", 1.0, 1.12),
            ("F4", 2.0, 1.08), ("A4", 1.0, 1.10), ("C5", 1.0, 1.14),
            ("A4", 2.0, 1.10), ("F4", 2.0, 1.04),
            ("G4", 2.0, 1.08), ("Bb4", 2.0, 1.10),
            ("G4", 2.0, 1.08), ("Eb4", 2.0, 1.02),
            ("F4", 2.0, 1.08), ("C4", 2.0, 1.02),
            ("D4", 1.0, 1.04), ("F4", 1.0, 1.08), ("Bb4", 2.0, 1.14),
            ("A4", 2.5, 1.12), (None, 1.5),
        ]
        # Jubilant bright strings counterpoint in Section B (32 beats)
        strings_victory_b = [
            ("Bb5", 1.0, 1.04), ("G5", 1.0, 1.00), ("Bb5", 1.0, 1.08), ("G5", 1.0, 1.02),
            ("C6", 1.0, 1.08), ("A5", 1.0, 1.02), ("C6", 1.0, 1.10), ("A5", 1.0, 1.04),
            ("A5", 1.5, 1.08), ("F5", 0.5, 1.00), ("D5", 1.0, 1.00), ("F5", 1.0, 1.04),
            ("G5", 2.0, 1.06), ("D5", 2.0, 1.00),
            ("G5", 1.0, 1.04), ("Eb5", 1.0, 1.00), ("G5", 1.0, 1.08), ("Eb5", 1.0, 1.02),
            ("F5", 1.5, 1.06), ("Eb5", 0.5, 1.00), ("C5", 2.0, 1.00),
            ("F5", 1.0, 1.04), ("Bb5", 1.0, 1.10), ("D6", 1.0, 1.14), ("Bb5", 1.0, 1.06),
            ("A5", 3.0, 1.10), (None, 1.0),
        ]
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.50, pan=0.28, gain=0.54)
        tr.play_arpeggio("celesta", prog[8:], step_beats=1.0, pattern="updown", vel=0.40, pan=-0.34, gain=0.44, base_oct=4, start_beat=32.0)
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=-0.10, gain=0.66)
        tr.play_chords_pad("choir", prog[8:], vel=0.42, pan=0.0, gain=0.48, base_oct=4, spread=0.55, start_beat=32.0)
        tr.play_bass("cello", prog, style="march", vel=0.74, pan=0.0, gain=0.78)
        tr.play_melody("trumpet", mel, start_beat=0.0, vel=0.80, pan=0.14, gain=0.74, octave_shift=-1)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.74, pan=-0.20, gain=0.72)
        tr.play_melody("brass_horn", horn_victory_counter, start_beat=0.0, vel=0.76, pan=0.26, gain=0.68)
        tr.play_melody("strings_lead", strings_victory_b, start_beat=32.0, vel=0.72, pan=-0.24, gain=0.62)
        for bt, b_n in [(0.0, "Bb4"), (32.0, "Eb5")]:
            tr.play_note("bell", b_n, bt, 1.8, vel=0.46, pan=-0.30, gain=0.42)
        tr.play_snare_roll(14.5, 1.5, vel_start=0.24, vel_end=0.78, pan=0.18, gain=0.62, step_beats=0.25)
        tr.play_timpani_roll("F2", 30.0, 2.0, vel_start=0.26, vel_end=0.84, pan=-0.12, gain=0.68)
        tr.play_timpani_roll("F2", 62.0, 2.0, vel_start=0.26, vel_end=0.84, pan=0.12, gain=0.68)
        tr.play_percussion("march", prog, gain=0.74)
        return tr.finalize(-14.0), {"title": "Triumph of the Stars", "category": "fanfare", "key": "Bb major", "bpm": 132, "meter": "4/4"}

    # 32. GAMEOVER: "Fallen Banner" (Cm, 66 BPM, 4/4, 8 bars = 29.09s)
    if track_id == "bgm_gameover":
        tr = TrackRenderer(66, 4, 8, seed, reverb_wet=0.46, reverb_decay=0.88, hall_size="cathedral", hall_mix=0.28)
        prog = [
            ("Cm", 4), ("Ab", 4), ("Fm", 4), ("G", 4),
            ("Ab", 4), ("Fm", 4), ("Cm", 4), ("G", 4),
        ]
        mel = [
            ("G5", 2.0, 1.00), ("Eb5", 1.0, 0.94), ("D5", 1.0, 0.90),
            ("C5", 3.0, 0.92), (None, 1.0),
            ("F5", 1.5, 1.02), ("Eb5", 0.5, 0.94), ("D5", 1.0, 0.92), ("C5", 1.0, 0.88),
            ("B4", 3.0, 0.90), (None, 1.0),
            ("Eb5", 2.0, 0.98), ("C5", 1.0, 0.92), ("Ab4", 1.0, 0.88),
            ("C5", 2.0, 0.94), ("Ab4", 2.0, 0.86),
            ("G4", 2.0, 0.92), ("Eb4", 1.0, 0.88), ("G4", 1.0, 0.90),
            ("D4", 3.0, 0.86), (None, 1.0),
        ]
        # Devastating solo cello elegy quoting a shattered shadow of the Ashen Banner (32 beats)
        solo_cello_fallen = [
            ("C3", 1.5, 0.98), ("Eb3", 0.5, 0.96), ("G3", 1.0, 1.04), ("F3", 1.0, 0.96),
            ("Eb3", 2.0, 0.98), ("Ab2", 2.0, 0.90),
            ("C3", 1.5, 0.96), ("F3", 0.5, 1.00), ("Ab3", 1.0, 1.04), ("G3", 1.0, 0.96),
            ("D3", 2.5, 0.96), (None, 1.5),
            ("C3", 2.0, 1.00), ("Ab3", 1.0, 1.04), ("G3", 1.0, 0.96),
            ("F3", 2.0, 0.98), ("C3", 2.0, 0.90),
            ("Eb3", 2.0, 0.96), ("C3", 2.0, 0.90),
            ("B2", 2.5, 0.90), (None, 1.5),
        ]
        # Fragile grieving oboe echo & weeping upper strings appoggiaturas in bars 5-8 (16 beats)
        oboe_fallen_b = [
            (None, 2.0), ("Eb4", 1.0, 0.88), ("C4", 1.0, 0.84),
            ("F4", 2.0, 0.90), ("Eb4", 2.0, 0.84),
            ("Eb4", 2.0, 0.88), ("C4", 2.0, 0.82),
            ("B3", 3.0, 0.82), (None, 1.0),
        ]
        weeping_strings_fallen = [
            (None, 2.0), ("G5", 1.5, 0.78), ("F5", 0.5, 0.68),
            ("Eb5", 2.5, 0.80), ("C5", 1.5, 0.66),
            (None, 2.0), ("Ab5", 1.5, 0.80), ("G5", 0.5, 0.70),
            ("G5", 2.5, 0.76), (None, 1.5),
            ("Ab5", 2.0, 0.80), ("G5", 2.0, 0.72),
            ("F5", 2.0, 0.76), ("Eb5", 2.0, 0.68),
            ("Eb5", 2.0, 0.74), ("D5", 2.0, 0.68),
            ("D5", 3.0, 0.66), (None, 1.0),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.44, pan=0.0, gain=0.72)
        tr.play_chords_pad("organ", prog, vel=0.40, pan=0.0, gain=0.54)
        tr.play_chords_pad("choir", prog[4:], vel=0.38, pan=0.0, gain=0.48, base_oct=4, spread=0.52, start_beat=16.0)
        tr.play_bass("cello", prog, style="sustained", vel=0.64, pan=0.06, gain=0.72)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.76, pan=-0.16, gain=0.84)
        tr.play_melody("solo_cello", solo_cello_fallen, start_beat=0.0, vel=0.82, pan=-0.12, gain=0.84)
        tr.play_melody("strings_lead", weeping_strings_fallen, start_beat=0.0, vel=0.58, pan=0.20, gain=0.54)
        tr.play_melody("oboe", oboe_fallen_b, start_beat=16.0, vel=0.56, pan=0.26, gain=0.52)
        # Sparse sorrowful harp teardrops & solemn cathedral funeral bells
        for bt, h_n in [(0.0, "G3"), (2.0, "Eb4"), (4.0, "Eb3"), (6.0, "C4"), (8.0, "C3"), (10.0, "Ab3"), (16.0, "Eb3"), (20.0, "C4"), (24.0, "G3"), (28.0, "B3")]:
            tr.play_note("harp", h_n, bt, 2.4, vel=0.44, pan=0.28, gain=0.52)
        for bar, note in [(0, "C4"), (4, "Ab3"), (6, "C4")]:
            tr.play_note("bell", note, bar * 4.0, 2.4, vel=0.52, pan=0.24, gain=0.58)
        return tr.finalize(-16.5), {"title": "Fallen Banner", "category": "story", "key": "C minor", "bpm": 66, "meter": "4/4"}

    # 33. TRUE ENDING: "Where the 108 Stars Gather" (D major, 84 BPM, 4/4, 12 bars = 34.29s)
    if track_id == "bgm_true_ending":
        tr = TrackRenderer(84, 4, 12, seed, reverb_wet=0.36, reverb_decay=0.84, hall_size="cathedral", hall_mix=0.24)
        prog = [
            # Ashen Banner leitmotif reborn in radiant D major!
            ("D", 4), ("G", 4), ("A", 4), ("D", 4),
            ("Bm", 4), ("G", 4), ("D", 4), ("A", 4),
            ("G", 4), ("A", 4), ("F#m", 4), ("Bm", 4),
        ]
        mel_a = [
            ("D5", 1.5), ("F#5", 0.5), ("A5", 1.0), ("G5", 1.0),
            ("F#5", 1.5), ("E5", 0.5), ("D5", 2.0),
            ("E5", 1.0), ("G5", 1.0), ("F#5", 1.0), ("E5", 1.0),
            ("D5", 3.0), (None, 1.0),
        ]
        counter_oboe_a = [
            (None, 2.0), ("F#4", 1.0), ("E4", 1.0),
            ("D4", 1.5), ("B4", 0.5), ("G4", 2.0),
            ("C#5", 1.5), ("B4", 0.5), ("A4", 1.0), ("G4", 1.0),
            ("F#4", 2.5), ("A4", 1.0), (None, 0.5),
        ]
        mel_b = [
            ("B5", 1.5), ("A5", 0.5), ("F#5", 1.0), ("D5", 1.0),
            ("G5", 1.5), ("A5", 0.5), ("B5", 2.0),
            ("A5", 1.5), ("F#5", 0.5), ("D5", 1.0), ("F#5", 1.0),
            ("E5", 3.0), (None, 1.0),
            ("G5", 1.5), ("B5", 0.5), ("D6", 1.0), ("B5", 1.0),
            ("C#6", 1.5), ("A5", 0.5), ("E5", 2.0),
            ("A5", 1.5), ("C#6", 0.5), ("B5", 1.0), ("A5", 1.0),
            ("F#5", 3.0), (None, 1.0),
        ]
        descant_flute_b = [
            (None, 2.0), ("D6", 1.0), ("F#6", 1.0),
            ("D6", 1.5), ("E6", 0.5), ("G6", 2.0),
            ("F#6", 1.5), ("D6", 0.5), ("A5", 2.0),
            ("C#6", 2.5), (None, 1.5),
            ("B5", 1.5), ("D6", 0.5), ("G6", 1.0), ("F#6", 1.0),
            ("E6", 1.5), ("C#6", 0.5), ("A5", 2.0),
            ("C#6", 1.5), ("E6", 0.5), ("D6", 1.0), ("C#6", 1.0),
            ("D6", 3.0), (None, 1.0),
        ]
        horn_counter_b = [
            ("F#4", 2.0), ("B4", 1.0), ("F#4", 1.0),
            ("D4", 2.0), ("G4", 2.0),
            ("F#4", 2.0), ("A4", 2.0),
            ("E4", 2.0), ("A4", 1.5), (None, 0.5),
            ("D4", 2.0), ("G4", 1.0), ("B4", 1.0),
            ("A4", 2.0), ("E4", 2.0),
            ("F#4", 2.0), ("A4", 2.0),
            ("B4", 2.0), ("D5", 1.5), (None, 0.5),
        ]
        tr.add_river_shimmer(level=0.020)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.58, pan=0.30, gain=0.70)
        tr.play_arpeggio("lute", prog, step_beats=0.5, pattern="alberti", vel=0.40, pan=-0.30, gain=0.40)
        tr.play_arpeggio("celesta", prog, step_beats=1.0, pattern="updown", vel=0.42, pan=-0.32, gain=0.48, base_oct=4)
        tr.play_chords_pad("strings_pad", prog, vel=0.54, pan=0.0, gain=0.80)
        tr.play_chords_pad("choir", prog, vel=0.46, pan=0.0, gain=0.62, base_oct=4, spread=0.55)
        tr.play_bass("cello", prog, style="sustained", vel=0.76, pan=0.0, gain=0.82)
        tr.play_melody("flute", mel_a, start_beat=0.0, vel=0.86, pan=-0.18, gain=0.92)
        tr.play_melody("oboe", counter_oboe_a, start_beat=0.0, vel=0.62, pan=0.22, gain=0.58)
        tr.play_melody("strings_lead", mel_b, start_beat=16.0, vel=0.86, pan=-0.16, gain=0.88)
        tr.play_melody("flute", descant_flute_b, start_beat=16.0, vel=0.64, pan=-0.30, gain=0.54)
        tr.play_melody("brass_horn", horn_counter_b, start_beat=16.0, vel=0.74, pan=0.24, gain=0.72)
        tr.play_melody("brass_horn", mel_b, start_beat=16.0, vel=0.52, pan=0.14, gain=0.42, octave_shift=-1)
        tr.play_percussion("timpani_dramatic", prog, gain=0.58)
        return tr.finalize(-14.5), {"title": "Where the 108 Stars Gather", "category": "ending", "key": "D major", "bpm": 84, "meter": "4/4"}

    # 34. EPILOGUE 108: "Chronicle of Destiny" (F major, 96 BPM, 3/4, 16 bars = 30.00s)
    if track_id == "bgm_epilogue_108":
        tr = TrackRenderer(96, 3, 16, seed, reverb_wet=0.38, reverb_decay=0.82, hall_size="concert", hall_mix=0.22)
        prog = [
            ("F", 3), ("C", 3), ("Dm", 3), ("Am", 3),
            ("Bb", 3), ("F", 3), ("Gm", 3), ("C", 3),
            ("Dm", 3), ("Am", 3), ("Bb", 3), ("F", 3),
            ("Gm", 3), ("F", 3), ("Bb", 3), ("C7", 3),
        ]
        mel_a = [
            ("C5", 1.0, 0.96), ("F5", 1.5, 1.06), ("G5", 0.5, 1.00), ("A5", 2.0, 1.10), ("G5", 1.0, 1.00),
            ("F5", 1.5, 1.04), ("D5", 0.5, 0.96), ("A5", 1.0, 1.08), ("E5", 2.5, 1.00), (None, 0.5),
            ("D5", 1.0, 0.98), ("F5", 1.0, 1.04), ("Bb5", 1.0, 1.12), ("A5", 2.0, 1.06), ("F5", 1.0, 0.98),
            ("G5", 1.5, 1.04), ("A5", 0.5, 1.02), ("G5", 1.0, 1.02), ("E5", 2.5, 0.98), (None, 0.5),
        ]
        mel_b = [
            ("A5", 2.0, 1.10), ("F5", 1.0, 1.00), ("G5", 1.5, 1.06), ("E5", 0.5, 0.98), ("C5", 1.0, 0.96),
            ("F5", 1.5, 1.04), ("G5", 0.5, 1.02), ("Bb5", 1.0, 1.12), ("A5", 3.0, 1.10),
            ("G5", 2.0, 1.06), ("Bb5", 1.0, 1.10), ("A5", 2.0, 1.08), ("F5", 1.0, 0.98),
            ("D5", 1.5, 1.00), ("F5", 0.5, 1.00), ("A5", 1.0, 1.10), ("G5", 2.5, 1.04), (None, 0.5),
        ]
        # Warm nostalgic oboe counter-melody turning the pages of the 108 Stars' fates (48 beats)
        oboe_epilogue = [
            (None, 1.5), ("A4", 0.5, 0.94), ("C5", 1.0, 1.02), ("E5", 2.0, 1.04), ("C5", 1.0, 0.96),
            ("D5", 2.0, 1.04), ("A4", 1.0, 0.96), ("C5", 2.0, 1.00), (None, 1.0),
            ("F4", 1.5, 0.98), ("Bb4", 0.5, 1.02), ("D5", 1.0, 1.08), ("C5", 2.0, 1.04), ("A4", 1.0, 0.96),
            ("Bb4", 1.5, 1.02), ("C5", 0.5, 1.00), ("Bb4", 1.0, 1.00), ("G4", 2.0, 0.96), (None, 1.0),
            # B warm duet
            ("F4", 2.0, 1.02), ("A4", 1.0, 1.04), ("E4", 2.0, 1.00), ("A4", 1.0, 1.02),
            ("D5", 2.0, 1.06), ("F5", 1.0, 1.10), ("C5", 3.0, 1.06),
            ("Bb4", 2.0, 1.04), ("D5", 1.0, 1.08), ("C5", 2.0, 1.06), ("A4", 1.0, 0.98),
            ("F4", 2.0, 1.02), ("D5", 1.0, 1.06), ("C5", 2.0, 1.02), (None, 1.0),
        ]
        # Singing solo cello & golden French horn bloom in Section B (24 beats each)
        solo_cello_epilogue_b = [
            ("D3", 2.0, 1.02), ("A3", 1.0, 1.04), ("E3", 2.0, 1.00), ("A3", 1.0, 1.02),
            ("F3", 2.0, 1.04), ("Bb3", 1.0, 1.08), ("A3", 2.0, 1.06), ("F3", 1.0, 0.98),
            ("G3", 2.0, 1.04), ("Bb3", 1.0, 1.08), ("A3", 2.0, 1.06), ("C4", 1.0, 1.08),
            ("Bb3", 2.0, 1.06), ("F3", 1.0, 0.98), ("G3", 2.0, 1.02), (None, 1.0),
        ]
        horn_epilogue_b = [
            ("F4", 3.0, 1.04), ("E4", 3.0, 1.02),
            ("D4", 2.0, 1.04), ("F4", 1.0, 1.08), ("F4", 3.0, 1.06),
            ("G4", 2.0, 1.06), ("D4", 1.0, 1.00), ("F4", 3.0, 1.06),
            ("D4", 2.0, 1.02), ("F4", 1.0, 1.06), ("E4", 2.5, 1.04), (None, 0.5),
        ]
        tr.play_arpeggio("celesta", prog, step_beats=0.5, pattern="waltz", vel=0.44, pan=-0.30, gain=0.52, base_oct=4)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="waltz", vel=0.50, pan=0.28, gain=0.62)
        tr.play_strum_waltz("lute", prog, vel=0.42, pan=0.18, gain=0.48)
        tr.play_arpeggio("mandolin", prog[8:], step_beats=1.0, pattern="updown", vel=0.36, pan=-0.34, gain=0.38, base_oct=4, add_octave=False, start_beat=24.0)
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=0.0, gain=0.72)
        tr.play_chords_pad("choir", prog[8:], vel=0.38, pan=0.0, gain=0.46, base_oct=4, spread=0.56, start_beat=24.0)
        tr.play_bass("cello", prog, style="waltz", vel=0.64, pan=0.0, gain=0.72)
        tr.play_melody("flute", mel_a + mel_b, start_beat=0.0, vel=0.82, pan=-0.18, gain=0.84)
        tr.play_melody("oboe", oboe_epilogue, start_beat=0.0, vel=0.60, pan=0.22, gain=0.56)
        tr.play_melody("strings_lead", mel_b, start_beat=24.0, vel=0.76, pan=0.14, gain=0.74)
        tr.play_melody("solo_cello", solo_cello_epilogue_b, start_beat=24.0, vel=0.70, pan=-0.14, gain=0.62)
        tr.play_melody("brass_horn", horn_epilogue_b, start_beat=24.0, vel=0.66, pan=0.26, gain=0.58)
        tr.play_note("bell", "F4", 24.0, 2.2, vel=0.44, pan=-0.30, gain=0.42)
        return tr.finalize(-15.0), {"title": "Chronicle of Destiny", "category": "ending", "key": "F major", "bpm": 96, "meter": "3/4"}

    # 35. WILLOW SHRINE MEMORY: "Whispers of Willow Shrine" (D major / B minor, 78 BPM, 3/4, 16 bars = 36.92s)
    if track_id == "bgm_willow_shrine_memory":
        tr = TrackRenderer(78, 3, 16, seed, reverb_wet=0.42, reverb_decay=0.86, hall_size="concert", hall_mix=0.22)
        prog = [
            # Section A: sunlit nostalgic D major memory
            ("D", 3), ("A", 3), ("Bm", 3), ("F#m", 3),
            ("G", 3), ("D", 3), ("Em", 3), ("A", 3),
            # Section B: bittersweet B minor reflection returning warmly to D
            ("Bm", 3), ("F#m", 3), ("G", 3), ("D", 3),
            ("Em", 3), ("Bm", 3), ("G", 3), ("A7", 3),
        ]
        mel = [
            ("F#5", 1.5, 1.02), ("A5", 0.5, 1.06), ("D5", 1.0, 0.94),
            ("E5", 2.0, 1.00), ("C#5", 1.0, 0.92),
            ("D5", 1.5, 0.98), ("E5", 0.5, 0.98), ("F#5", 1.0, 1.06),
            ("C#5", 2.5, 0.96), (None, 0.5),
            ("B4", 1.0, 0.96), ("D5", 1.0, 1.02), ("G5", 1.0, 1.08),
            ("F#5", 2.0, 1.04), ("D5", 1.0, 0.96),
            ("E5", 1.5, 1.02), ("F#5", 0.5, 1.02), ("G5", 1.0, 1.06),
            ("E5", 2.5, 0.98), (None, 0.5),
            # B section (B minor memory swell)
            ("F#5", 2.0, 1.08), ("D5", 1.0, 0.98),
            ("C#5", 1.5, 1.02), ("A4", 0.5, 0.94), ("F#5", 1.0, 1.08),
            ("G5", 1.5, 1.10), ("F#5", 0.5, 1.00), ("D5", 1.0, 0.98),
            ("A5", 2.0, 1.12), ("F#5", 1.0, 1.00),
            ("G5", 1.5, 1.06), ("E5", 0.5, 0.98), ("B4", 1.0, 0.94),
            ("F#5", 2.0, 1.06), ("D5", 1.0, 0.96),
            ("E5", 1.5, 1.02), ("D5", 0.5, 0.96), ("B4", 1.0, 0.94),
            ("C#5", 2.5, 0.96), (None, 0.5),
        ]
        # Tender childhood-memory oboe duet weaving in warm 3rds & suspensions (48 beats)
        oboe_willow_duet = [
            (None, 1.5), ("D5", 0.5, 0.94), ("A4", 1.0, 0.92),
            ("C#5", 2.0, 0.98), ("A4", 1.0, 0.90),
            ("B4", 2.0, 0.98), ("D5", 1.0, 1.02),
            ("A4", 2.0, 0.94), (None, 1.0),
            ("G4", 1.5, 0.96), ("B4", 0.5, 0.98), ("D5", 1.0, 1.04),
            ("D5", 2.0, 1.02), ("A4", 1.0, 0.94),
            ("B4", 2.0, 1.00), ("E5", 1.0, 1.04),
            ("C#5", 2.0, 0.98), (None, 1.0),
            # B bittersweet willow reflection
            ("D5", 2.0, 1.04), ("B4", 1.0, 0.96),
            ("A4", 2.0, 1.00), ("C#5", 1.0, 1.04),
            ("B4", 2.0, 1.04), ("D5", 1.0, 1.06),
            ("F#5", 2.0, 1.08), ("D5", 1.0, 0.98),
            ("B4", 2.0, 1.02), ("G4", 1.0, 0.94),
            ("D5", 2.0, 1.04), ("B4", 1.0, 0.96),
            ("B4", 2.0, 1.00), ("G4", 1.0, 0.94),
            ("A4", 2.0, 0.96), (None, 1.0),
        ]
        # Heartfelt solo cello entering in Section B (24 beats)
        solo_cello_willow_b = [
            ("B3", 2.0, 1.04), ("F#3", 1.0, 0.96),
            ("A3", 2.0, 1.02), ("F#3", 1.0, 0.94),
            ("G3", 2.0, 1.04), ("B3", 1.0, 1.06),
            ("A3", 2.0, 1.06), ("F#3", 1.0, 0.96),
            ("G3", 2.0, 1.02), ("E3", 1.0, 0.94),
            ("F#3", 2.0, 1.04), ("D3", 1.0, 0.94),
            ("G3", 2.0, 1.02), ("B3", 1.0, 1.04),
            ("A3", 2.0, 1.00), (None, 1.0),
        ]
        # Delicate upper-register harp willow-breeze harmonics
        harp_willow_orn = [
            (2.0, "A5"), (5.0, "E5"), (8.0, "F#5"), (11.0, "A5"),
            (14.0, "B5"), (17.0, "A5"), (20.0, "G5"), (23.0, "E5"),
            (26.0, "D6"), (29.0, "A5"), (32.0, "B5"), (35.0, "F#5"),
            (38.0, "E5"), (41.0, "D5"), (44.0, "B5"), (47.0, "A5"),
        ]
        tr.add_river_shimmer(level=0.036)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="waltz", vel=0.58, pan=0.28, gain=0.78)
        tr.play_arpeggio("celesta", prog, step_beats=1.5, pattern="updown", vel=0.34, pan=-0.34, gain=0.40, base_oct=4)
        tr.play_chords_pad("strings_pad", prog[8:], vel=0.38, pan=0.0, gain=0.56, start_beat=24.0)
        tr.play_bass("cello", prog, style="waltz", vel=0.56, pan=0.06, gain=0.64)
        tr.play_melody("flute", mel, start_beat=0.0, vel=0.84, pan=-0.18, gain=0.90)
        tr.play_melody("oboe", oboe_willow_duet, start_beat=0.0, vel=0.58, pan=0.22, gain=0.54)
        tr.play_melody("solo_cello", solo_cello_willow_b, start_beat=24.0, vel=0.74, pan=-0.12, gain=0.68)
        for bt, h_n in harp_willow_orn:
            tr.play_note("harp", h_n, bt, 2.0, vel=0.42, pan=-0.28, gain=0.46)
        return tr.finalize(-16.0), {"title": "Whispers of Willow Shrine", "category": "story", "key": "D major / B minor", "bpm": 78, "meter": "3/4"}

    # 36. MALAKOR THEME: "Shadow of Prince Malakor" (C minor, 106 BPM, 4/4, 14 bars = 31.70s)
    if track_id == "bgm_malakor_theme":
        tr = TrackRenderer(106, 4, 14, seed, reverb_wet=0.34, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.22)
        prog = [
            ("Cm", 4), ("Ab", 4), ("Fm", 4), ("G7", 4),
            ("Cm", 4), ("Db", 4), ("Bdim", 4), ("G", 4),
            ("Fm", 4), ("Cm", 4), ("Ab", 4), ("G7", 4),
            ("Ab", 4), ("G7", 4),
        ]
        mel_a = [
            ("C3", 1.5, 1.06), ("Eb3", 0.5, 0.98), ("G3", 1.5, 1.10), ("F#3", 0.5, 1.12),
            ("G3", 1.0, 1.06), ("Eb3", 1.0, 1.00), ("C3", 2.0, 1.02),
            ("F3", 1.5, 1.04), ("Ab3", 0.5, 1.00), ("G3", 1.0, 1.08), ("F3", 1.0, 1.00),
            ("D3", 2.5, 1.08), (None, 0.5), ("G2", 1.0, 1.04),
            ("C3", 1.5, 1.08), ("G3", 0.5, 1.02), ("Ab3", 1.0, 1.12), ("G3", 1.0, 1.04),
            ("F3", 1.5, 1.08), ("Db3", 0.5, 1.04), ("Ab2", 2.0, 1.02),
            ("B2", 1.0, 1.04), ("D3", 1.0, 1.08), ("F3", 1.0, 1.12), ("Ab3", 1.0, 1.14),
            ("G3", 3.0, 1.12), (None, 1.0),
        ]
        # Chilling aristocratic oboe counter-melody weaving chromatic menace over Section A
        oboe_menace_a = [
            (None, 2.0), ("Eb5", 1.0, 0.96), ("D5", 1.0, 1.02),
            ("C5", 2.0, 0.98), ("Ab4", 2.0, 0.92),
            (None, 1.5), ("C5", 0.5, 0.96), ("B4", 1.0, 1.04), ("C5", 1.0, 0.98),
            ("B4", 2.5, 1.04), (None, 1.5),
            (None, 2.0), ("Eb5", 1.0, 1.02), ("D5", 1.0, 1.06),
            ("Db5", 2.0, 1.08), ("C5", 2.0, 0.98),
            ("B4", 1.0, 1.02), ("D5", 1.0, 1.06), ("F5", 1.0, 1.10), ("Eb5", 1.0, 1.04),
            ("D5", 2.5, 1.08), (None, 1.5),
        ]
        mel_b = [
            ("Ab4", 1.5, 1.08), ("G4", 0.5, 1.00), ("F4", 1.0, 1.04), ("C4", 1.0, 1.00),
            ("G4", 1.5, 1.08), ("Eb4", 0.5, 0.98), ("C4", 2.0, 1.02),
            ("Ab4", 1.0, 1.08), ("Bb4", 0.5, 1.04), ("Ab4", 0.5, 1.00), ("G4", 1.0, 1.06), ("Eb4", 1.0, 1.00),
            ("D4", 2.5, 1.10), (None, 0.5), ("G4", 1.0, 1.06),
            ("Ab4", 1.5, 1.10), ("F4", 0.5, 1.02), ("Eb4", 1.0, 1.04), ("C4", 1.0, 1.00),
            ("B3", 2.0, 1.10), ("D4", 1.0, 1.06), (None, 1.0),
        ]
        # Stalking contrabass low-brass ostinato with sinister tritone inflections (Section B)
        low_brass_ostinato_b = [
            ("F2", 0.5, 1.08), ("C3", 0.5, 0.94), ("B2", 0.5, 1.04), ("C3", 0.5, 0.96), ("F2", 1.0, 1.08), ("Ab2", 1.0, 1.02),
            ("C2", 0.5, 1.08), ("G2", 0.5, 0.94), ("F#2", 0.5, 1.06), ("G2", 0.5, 0.96), ("C2", 1.0, 1.08), ("Eb2", 1.0, 1.02),
            ("Ab2", 0.5, 1.08), ("Eb3", 0.5, 0.96), ("D3", 0.5, 1.04), ("Eb3", 0.5, 0.96), ("Ab2", 1.0, 1.08), ("C3", 1.0, 1.02),
            ("G2", 1.0, 1.10), ("D3", 1.0, 1.04), ("F2", 1.0, 1.06), ("G2", 1.0, 1.10),
            ("Ab2", 0.5, 1.10), ("C3", 0.5, 0.98), ("B2", 0.5, 1.06), ("C3", 0.5, 0.98), ("Ab2", 1.0, 1.10), ("Eb2", 1.0, 1.04),
            ("G2", 1.0, 1.12), ("F#2", 1.0, 1.10), ("G2", 1.5, 1.12), (None, 0.5),
        ]
        # Imperial contrary-motion French horn counter-fanfare (Section B)
        horn_imperial_b = [
            ("C4", 2.0, 1.06), ("F4", 1.0, 1.08), ("Ab4", 1.0, 1.12),
            ("Eb4", 2.0, 1.06), ("G4", 2.0, 1.08),
            ("C4", 1.5, 1.04), ("Eb4", 0.5, 1.02), ("Ab4", 1.0, 1.10), ("G4", 1.0, 1.04),
            ("F#4", 1.5, 1.10), ("G4", 1.5, 1.12), (None, 1.0),
            ("C4", 2.0, 1.08), ("Ab4", 2.0, 1.12),
            ("G4", 2.0, 1.10), ("F4", 1.0, 1.04), (None, 1.0),
        ]
        # Dark dissonant upper-register string tremolos (chromatic semitone & tritone rub!)
        dissonant_trem_notes = [
            (0.0, 4.0, "G4"), (0.0, 4.0, "F#4"),
            (4.0, 4.0, "Ab4"), (4.0, 4.0, "G4"),
            (8.0, 4.0, "C5"), (8.0, 4.0, "B4"),
            (12.0, 4.0, "B4"), (12.0, 4.0, "F4"),
            (16.0, 4.0, "G4"), (16.0, 4.0, "F#4"),
            (20.0, 4.0, "Db5"), (20.0, 4.0, "C5"),
            (24.0, 4.0, "B4"), (24.0, 4.0, "F5"),
            (28.0, 4.0, "D5"), (28.0, 4.0, "G4"),
        ]
        for bt, d_b, p_n in dissonant_trem_notes:
            tr.play_note("strings_tremolo", p_n, bt, d_b * 0.96, vel=0.38, pan=-0.30 if int(bt) % 8 == 0 else 0.30, gain=0.44)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.46, pan=0.0, gain=0.56, base_oct=4, spread=0.58, start_beat=32.0)
        tr.play_arpeggio("harpsichord", prog, step_beats=0.5, pattern="alberti", vel=0.60, pan=0.28, gain=0.68)
        tr.play_chords_pad("strings_pad", prog, vel=0.42, pan=-0.12, gain=0.58)
        tr.play_chords_pad("organ", prog[8:], vel=0.44, pan=0.0, gain=0.56, start_beat=32.0)
        tr.play_chords_pad("choir", prog[8:], vel=0.46, pan=0.0, gain=0.54, base_oct=4, spread=0.56, start_beat=32.0)
        tr.play_bass("cello", prog, style="ostinato", vel=0.74, pan=0.0, gain=0.74)
        tr.play_melody("low_brass", mel_a, start_beat=0.0, vel=0.88, pan=-0.12, gain=0.94)
        tr.play_melody("oboe", oboe_menace_a, start_beat=0.0, vel=0.66, pan=0.24, gain=0.60)
        tr.play_melody("low_brass", low_brass_ostinato_b, start_beat=32.0, vel=0.84, pan=-0.16, gain=0.86)
        tr.play_melody("brass_horn", horn_imperial_b, start_beat=32.0, vel=0.80, pan=0.22, gain=0.76)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.78, pan=-0.20, gain=0.74, octave_shift=1)
        # Ominous timpani crescendo rolls & tolling cathedral iron bells
        tr.play_timpani_roll("G2", 14.0, 2.0, vel_start=0.24, vel_end=0.84, pan=-0.12, gain=0.76)
        tr.play_timpani_roll("G2", 30.0, 2.0, vel_start=0.28, vel_end=0.92, pan=0.12, gain=0.82)
        tr.play_timpani_roll("G2", 46.0, 2.0, vel_start=0.26, vel_end=0.86, pan=-0.12, gain=0.76)
        tr.play_timpani_roll("G2", 54.0, 2.0, vel_start=0.30, vel_end=0.92, pan=0.10, gain=0.82)
        for bt, b_n in [(0.0, "C3"), (28.0, "G2"), (32.0, "F3"), (52.0, "G3")]:
            tr.play_note("bell", b_n, bt, 2.2, vel=0.54, pan=-0.28, gain=0.48)
        tr.play_percussion("timpani_dramatic", prog, gain=0.82)
        return tr.finalize(-14.2), {"title": "Shadow of Prince Malakor", "category": "character", "key": "C minor", "bpm": 106, "meter": "4/4"}

    # 37. ELENA WAR ROOM: "Council of Alabaster" (A minor, 102 BPM, 4/4, 14 bars = 32.94s)
    if track_id == "bgm_elena_war_room":
        tr = TrackRenderer(102, 4, 14, seed, reverb_wet=0.28, reverb_decay=0.76, hall_size="chamber", hall_mix=0.16)
        prog = [
            ("Am", 4), ("Em", 4), ("F", 4), ("C", 4),
            ("Dm", 4), ("Am", 4), ("Bdim", 4), ("E7", 4),
            ("F", 4), ("G", 4), ("Em", 4), ("Am", 4),
            ("Dm", 4), ("E7", 4),
        ]
        mel_a = [
            ("E5", 1.5, 1.04), ("C5", 0.5, 0.96), ("A4", 1.0, 0.98), ("B4", 1.0, 1.00),
            ("B4", 1.5, 1.02), ("G4", 0.5, 0.94), ("E4", 2.0, 0.94),
            ("A4", 1.0, 0.98), ("C5", 1.0, 1.02), ("F5", 1.0, 1.10), ("E5", 1.0, 1.02),
            ("E5", 2.5, 1.04), (None, 0.5), ("C5", 1.0, 0.98),
            ("D5", 1.5, 1.02), ("F5", 0.5, 1.04), ("E5", 1.0, 1.04), ("D5", 1.0, 0.96),
            ("C5", 1.5, 1.02), ("A4", 0.5, 0.94), ("E5", 2.0, 1.06),
            ("D5", 1.0, 1.02), ("B4", 1.0, 0.98), ("F5", 1.0, 1.10), ("D5", 1.0, 1.00),
            ("E5", 3.0, 1.06), (None, 1.0),
        ]
        mel_b = [
            ("A5", 1.5, 1.10), ("G5", 0.5, 1.02), ("F5", 1.0, 1.04), ("C5", 1.0, 0.98),
            ("G5", 1.5, 1.08), ("F5", 0.5, 1.00), ("D5", 2.0, 1.00),
            ("G5", 1.0, 1.06), ("E5", 1.0, 1.00), ("B4", 1.0, 0.96), ("E5", 1.0, 1.02),
            ("C5", 2.0, 1.04), ("A4", 1.0, 0.96), ("E5", 1.0, 1.04),
            ("F5", 1.5, 1.08), ("E5", 0.5, 1.00), ("D5", 1.0, 1.00), ("A4", 1.0, 0.96),
            ("B4", 2.5, 1.04), (None, 1.5),
        ]
        # Analytical solo cello tactical counter-line weaving beneath Elena's war table (56 beats)
        solo_cello_council = [
            ("A3", 2.0, 1.00), ("E3", 1.0, 0.96), ("C4", 1.0, 1.04),
            ("B3", 2.0, 1.02), ("G3", 2.0, 0.96),
            ("A3", 2.0, 1.02), ("F3", 2.0, 0.98),
            ("G3", 2.0, 1.02), ("E3", 1.5, 0.96), (None, 0.5),
            ("F3", 2.0, 1.02), ("D3", 2.0, 0.96),
            ("E3", 2.0, 1.00), ("A3", 2.0, 1.04),
            ("F3", 2.0, 1.04), ("D3", 2.0, 0.98),
            ("G#3", 2.5, 1.06), (None, 1.5),
            # B decisive maneuver
            ("C4", 2.0, 1.06), ("A3", 2.0, 1.00),
            ("B3", 2.0, 1.06), ("G3", 2.0, 0.98),
            ("B3", 2.0, 1.04), ("E3", 2.0, 0.98),
            ("A3", 2.0, 1.06), ("C4", 2.0, 1.08),
            ("D4", 2.0, 1.08), ("A3", 2.0, 1.02),
            ("G#3", 2.5, 1.06), (None, 1.5),
        ]
        # Resolute French horn strategic cues entering in Section B (24 beats)
        horn_council_b = [
            ("A3", 2.0, 1.04), ("C4", 2.0, 1.08),
            ("B3", 2.0, 1.06), ("D4", 2.0, 1.08),
            ("E4", 2.0, 1.08), ("B3", 2.0, 1.00),
            ("C4", 2.0, 1.06), ("E4", 2.0, 1.10),
            ("D4", 2.0, 1.08), ("F4", 2.0, 1.10),
            ("E4", 2.5, 1.08), (None, 1.5),
        ]
        tr.play_arpeggio("pizzicato", prog, step_beats=0.5, pattern="alberti", vel=0.60, pan=-0.24, gain=0.78)
        tr.play_arpeggio("harp", prog, step_beats=1.0, pattern="updown", vel=0.42, pan=0.28, gain=0.50)
        tr.play_arpeggio("harpsichord", prog[8:], step_beats=0.5, pattern="alberti", vel=0.42, pan=0.30, gain=0.42, start_beat=32.0)
        tr.play_chords_pad("strings_pad", prog[8:], vel=0.40, pan=0.0, gain=0.56, start_beat=32.0)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.32, pan=-0.12, gain=0.38, base_oct=4, spread=0.52, start_beat=32.0)
        tr.play_bass("pizzicato", prog, style="march", vel=0.72, pan=-0.06, gain=0.78)
        tr.play_melody("oboe", mel_a, start_beat=0.0, vel=0.84, pan=0.14, gain=0.88)
        tr.play_melody("solo_cello", solo_cello_council, start_beat=0.0, vel=0.76, pan=-0.18, gain=0.70)
        tr.play_melody("flute", mel_b, start_beat=32.0, vel=0.82, pan=-0.18, gain=0.84)
        tr.play_melody("oboe", mel_b, start_beat=32.0, vel=0.62, pan=0.20, gain=0.60, octave_shift=-1)
        tr.play_melody("brass_horn", horn_council_b, start_beat=32.0, vel=0.68, pan=0.26, gain=0.62)
        tr.play_snare_roll(30.5, 1.5, vel_start=0.20, vel_end=0.72, pan=0.18, gain=0.58, step_beats=0.25)
        tr.play_snare_roll(54.5, 1.5, vel_start=0.20, vel_end=0.72, pan=0.18, gain=0.58, step_beats=0.25)
        tr.play_percussion("council_snare", prog, gain=0.74)
        return tr.finalize(-15.0), {"title": "Council of Alabaster", "category": "story", "key": "A minor", "bpm": 102, "meter": "4/4"}

    # 38. CINDERPEAK FORGE: "Anvils of Cinderpeak" (E Dorian, 110 BPM, 4/4, 16 bars = 34.91s)
    if track_id == "bgm_cinderpeak_forge":
        tr = TrackRenderer(110, 4, 16, seed, reverb_wet=0.34, reverb_decay=0.80, hall_size="cathedral", hall_mix=0.20)
        prog = [
            ("Em", 4), ("D", 4), ("A", 4), ("Em", 4),
            ("G", 4), ("D", 4), ("C", 4), ("B7", 4),
            ("Em", 4), ("G", 4), ("A", 4), ("Em", 4),
            ("C", 4), ("D", 4), ("Em", 4), ("B7", 4),
        ]
        mel_a = [
            ("E4", 1.0, 1.02), ("G4", 0.5, 0.98), ("A4", 0.5, 1.02), ("B4", 1.5, 1.10), ("A4", 0.5, 1.00),
            ("A4", 1.5, 1.06), ("F#4", 0.5, 0.98), ("D4", 2.0, 1.00),
            ("E4", 1.0, 1.00), ("A4", 1.0, 1.06), ("C#5", 1.0, 1.12), ("A4", 1.0, 1.02),
            ("B4", 2.5, 1.08), (None, 0.5), ("G4", 1.0, 1.00),
            ("B4", 1.5, 1.08), ("D5", 0.5, 1.06), ("B4", 1.0, 1.04), ("G4", 1.0, 0.98),
            ("A4", 1.5, 1.06), ("F#4", 0.5, 0.98), ("D4", 2.0, 1.00),
            ("E4", 1.0, 1.02), ("G4", 1.0, 1.06), ("A4", 1.0, 1.08), ("G4", 1.0, 1.00),
            ("F#4", 3.0, 1.08), (None, 1.0),
        ]
        # Earthy dwarven low-brass antiphonal work-song responses (Section A: 32 beats)
        low_brass_forge_a = [
            (None, 2.0), ("E3", 1.0, 1.06), ("B2", 1.0, 1.04),
            ("D3", 2.0, 1.08), ("A2", 2.0, 1.02),
            (None, 2.0), ("C#3", 1.0, 1.08), ("A2", 1.0, 1.02),
            ("E3", 2.0, 1.10), ("B2", 1.5, 1.04), (None, 0.5),
            ("G3", 2.0, 1.10), ("D3", 2.0, 1.04),
            ("F#3", 2.0, 1.08), ("D3", 2.0, 1.02),
            ("C3", 2.0, 1.08), ("E3", 2.0, 1.10),
            ("B2", 2.5, 1.12), (None, 1.5),
        ]
        mel_b = [
            ("B4", 1.5, 1.08), ("E5", 0.5, 1.06), ("D5", 1.0, 1.06), ("B4", 1.0, 1.00),
            ("D5", 1.5, 1.10), ("B4", 0.5, 1.00), ("G4", 2.0, 1.02),
            ("C#5", 1.0, 1.08), ("E5", 1.0, 1.12), ("D5", 1.0, 1.08), ("C#5", 1.0, 1.02),
            ("B4", 2.5, 1.08), (None, 0.5), ("E5", 1.0, 1.06),
            ("E5", 1.5, 1.12), ("C5", 0.5, 1.02), ("G4", 1.0, 1.00), ("C5", 1.0, 1.06),
            ("D5", 1.5, 1.10), ("A4", 0.5, 1.00), ("F#4", 2.0, 1.02),
            ("G4", 1.0, 1.02), ("B4", 1.0, 1.08), ("A4", 1.0, 1.06), ("G4", 1.0, 1.00),
            ("F#4", 3.0, 1.10), (None, 1.0),
        ]
        # Fiery highland-pipe oboe counter-melody blazing above the volcanic anvils (Section B: 32 beats)
        oboe_forge_b = [
            (None, 1.5), ("G5", 0.5, 1.04), ("F#5", 1.0, 1.08), ("E5", 1.0, 1.02),
            ("G5", 1.5, 1.10), ("D5", 0.5, 1.00), ("B4", 2.0, 1.00),
            ("E5", 1.0, 1.06), ("G5", 1.0, 1.10), ("F#5", 1.0, 1.08), ("E5", 1.0, 1.02),
            ("E5", 2.5, 1.08), (None, 1.5),
            ("G5", 1.5, 1.10), ("E5", 0.5, 1.02), ("C5", 1.0, 1.00), ("E5", 1.0, 1.06),
            ("F#5", 1.5, 1.10), ("D5", 0.5, 1.00), ("A4", 2.0, 1.00),
            ("B4", 1.0, 1.02), ("E5", 1.0, 1.08), ("D5", 1.0, 1.06), ("B4", 1.0, 1.00),
            ("D#5", 2.5, 1.10), (None, 1.5),
        ]
        tr.play_chords_pad("strings_pad", prog, vel=0.46, pan=-0.16, gain=0.66, base_oct=3)
        tr.play_chords_pad("strings_tremolo", prog[8:], vel=0.36, pan=0.0, gain=0.42, base_oct=4, spread=0.52, start_beat=32.0)
        tr.play_arpeggio("lute", prog, step_beats=0.5, pattern="alberti", vel=0.44, pan=-0.28, gain=0.48)
        tr.play_bass("cello", prog, style="march", vel=0.80, pan=0.0, gain=0.82)
        tr.play_melody("brass_horn", mel_a + mel_b, start_beat=0.0, vel=0.86, pan=0.12, gain=0.86)
        tr.play_melody("low_brass", low_brass_forge_a, start_beat=0.0, vel=0.78, pan=-0.18, gain=0.74)
        tr.play_melody("low_brass", mel_b, start_beat=32.0, vel=0.72, pan=-0.16, gain=0.68, octave_shift=-1)
        tr.play_melody("strings_lead", mel_b, start_beat=32.0, vel=0.68, pan=-0.22, gain=0.60, octave_shift=1)
        tr.play_melody("oboe", oboe_forge_b, start_beat=32.0, vel=0.66, pan=0.24, gain=0.58)
        for bt, b_n in [(0.0, "E3"), (32.0, "E4"), (48.0, "C4")]:
            tr.play_note("bell", b_n, bt, 2.0, vel=0.50, pan=-0.28, gain=0.46)
        tr.play_timpani_roll("B2", 30.0, 2.0, vel_start=0.28, vel_end=0.86, pan=-0.12, gain=0.70)
        tr.play_timpani_roll("B2", 62.0, 2.0, vel_start=0.28, vel_end=0.86, pan=0.12, gain=0.70)
        tr.play_percussion("forge", prog, gain=0.86)
        return tr.finalize(-14.2), {"title": "Anvils of Cinderpeak", "category": "field", "key": "E Dorian", "bpm": 110, "meter": "4/4"}

    # 39. SUNHAVEN TAVERN: "Lanterns of the Sunhaven Inn" (G major, 122 BPM, 6/8, 12 bars = 35.41s)
    if track_id == "bgm_sunhaven_tavern":
        tr = TrackRenderer(122, 6, 12, seed, reverb_wet=0.22, reverb_decay=0.70, hall_size="chamber", hall_mix=0.14)
        prog = [
            ("G", 6), ("D", 6), ("Em", 6), ("C", 6),
            ("G", 6), ("D7", 6),
            ("C", 6), ("G", 6), ("Am", 6), ("D", 6),
            ("C", 6), ("D7", 6),
        ]
        mel_a = [
            ("D5", 1.0, 1.00), ("G5", 1.0, 1.04), ("B5", 1.0, 1.10), ("A5", 1.5, 1.06), ("G5", 0.5, 0.98), ("D5", 1.0, 0.98),
            ("F#5", 1.0, 1.02), ("A5", 1.0, 1.08), ("F#5", 1.0, 1.02), ("D5", 2.0, 1.00), ("E5", 1.0, 0.98),
            ("G5", 1.0, 1.04), ("B5", 1.0, 1.10), ("G5", 1.0, 1.02), ("E5", 1.5, 1.02), ("G5", 0.5, 1.00), ("B5", 1.0, 1.08),
            ("C6", 2.0, 1.12), ("G5", 1.0, 1.02), ("E5", 2.0, 1.00), (None, 1.0),
            ("D5", 1.0, 1.00), ("G5", 1.0, 1.04), ("B5", 1.0, 1.10), ("D6", 2.0, 1.14), ("B5", 1.0, 1.04),
            ("A5", 1.5, 1.08), ("B5", 0.5, 1.04), ("A5", 1.0, 1.04), ("F#5", 2.0, 1.00), (None, 1.0),
        ]
        # Playful coastal tavern flute counter-melody answering the mandolin (Section A: 36 beats)
        flute_tavern_a = [
            (None, 3.0), ("D6", 1.0, 1.02), ("B5", 1.0, 1.00), ("G5", 1.0, 0.96),
            (None, 3.0), ("A5", 1.0, 1.02), ("F#5", 1.0, 0.98), ("D5", 1.0, 0.96),
            (None, 3.0), ("B5", 1.0, 1.04), ("G5", 1.0, 0.98), ("E5", 1.0, 0.96),
            ("G5", 2.0, 1.04), ("C6", 1.0, 1.08), ("G5", 2.0, 1.00), (None, 1.0),
            (None, 3.0), ("B5", 1.0, 1.04), ("G5", 1.0, 1.00), ("D5", 1.0, 0.96),
            ("F#5", 2.0, 1.04), ("A5", 1.0, 1.06), ("D6", 2.0, 1.10), (None, 1.0),
        ]
        mel_b = [
            ("E5", 1.0, 1.02), ("G5", 1.0, 1.06), ("C6", 1.0, 1.12), ("B5", 1.5, 1.08), ("A5", 0.5, 1.00), ("G5", 1.0, 1.00),
            ("B5", 1.0, 1.06), ("D6", 1.0, 1.14), ("B5", 1.0, 1.06), ("G5", 2.0, 1.02), ("D5", 1.0, 0.98),
            ("A5", 1.0, 1.06), ("C6", 1.0, 1.12), ("B5", 1.0, 1.06), ("A5", 2.0, 1.04), ("E5", 1.0, 0.98),
            ("F#5", 1.0, 1.04), ("A5", 1.0, 1.08), ("D6", 1.0, 1.14), ("A5", 2.0, 1.06), ("F#5", 1.0, 1.00),
            ("G5", 1.0, 1.04), ("C6", 1.0, 1.12), ("B5", 1.0, 1.08), ("A5", 1.5, 1.06), ("G5", 0.5, 1.00), ("E5", 1.0, 0.98),
            ("F#5", 2.0, 1.06), ("A5", 2.0, 1.10), (None, 2.0),
        ]
        # Lively fiddle harmony & jaunty solo cello walking counter-line in Section B (36 beats each)
        fiddle_tavern_b = [
            ("G5", 1.0, 1.02), ("C6", 1.0, 1.08), ("E6", 1.0, 1.12), ("D6", 1.5, 1.08), ("C6", 0.5, 1.00), ("B5", 1.0, 1.02),
            ("D6", 1.0, 1.08), ("G6", 1.0, 1.12), ("D6", 1.0, 1.06), ("B5", 2.0, 1.02), ("G5", 1.0, 0.98),
            ("C6", 1.0, 1.06), ("E6", 1.0, 1.10), ("D6", 1.0, 1.06), ("C6", 2.0, 1.04), ("A5", 1.0, 0.98),
            ("A5", 1.0, 1.04), ("D6", 1.0, 1.10), ("F#6", 1.0, 1.14), ("D6", 2.0, 1.06), ("A5", 1.0, 1.00),
            ("C6", 1.0, 1.06), ("E6", 1.0, 1.12), ("D6", 1.0, 1.08), ("C6", 1.5, 1.06), ("B5", 0.5, 1.00), ("G5", 1.0, 0.98),
            ("A5", 2.0, 1.06), ("D6", 2.0, 1.10), (None, 2.0),
        ]
        solo_cello_tavern_b = [
            ("C3", 2.0, 1.04), ("E3", 1.0, 1.00), ("G3", 2.0, 1.06), ("E3", 1.0, 0.98),
            ("G3", 2.0, 1.06), ("B3", 1.0, 1.04), ("D4", 2.0, 1.08), ("B3", 1.0, 1.00),
            ("A3", 2.0, 1.04), ("C4", 1.0, 1.06), ("E3", 2.0, 1.00), ("A3", 1.0, 1.02),
            ("D3", 2.0, 1.04), ("F#3", 1.0, 1.02), ("A3", 2.0, 1.08), ("F#3", 1.0, 1.00),
            ("C3", 2.0, 1.04), ("G3", 1.0, 1.04), ("E3", 2.0, 1.02), ("C3", 1.0, 0.98),
            ("D3", 2.0, 1.06), ("A3", 2.0, 1.08), (None, 2.0),
        ]
        tr.play_strum_waltz("lute", prog, vel=0.60, pan=-0.26, gain=0.72)
        tr.play_arpeggio("mandolin", prog, step_beats=1.0, pattern="updown", vel=0.42, pan=0.30, gain=0.48)
        tr.play_arpeggio("harp", prog[6:], step_beats=1.0, pattern="updown", vel=0.44, pan=0.32, gain=0.46, start_beat=36.0)
        tr.play_bass("pizzicato", prog, style="jig", vel=0.74, pan=0.0, gain=0.78)
        tr.play_melody("mandolin", mel_a + mel_b, start_beat=0.0, vel=0.86, pan=0.16, gain=0.84)
        tr.play_melody("accordion", mel_a, start_beat=0.0, vel=0.60, pan=-0.16, gain=0.62, octave_shift=-1)
        tr.play_melody("flute", flute_tavern_a, start_beat=0.0, vel=0.64, pan=-0.24, gain=0.58)
        tr.play_melody("accordion", mel_b, start_beat=36.0, vel=0.78, pan=-0.14, gain=0.76, octave_shift=-1)
        tr.play_melody("flute", mel_b, start_beat=36.0, vel=0.68, pan=-0.26, gain=0.62)
        tr.play_melody("strings_lead", fiddle_tavern_b, start_beat=36.0, vel=0.64, pan=0.26, gain=0.54)
        tr.play_melody("solo_cello", solo_cello_tavern_b, start_beat=36.0, vel=0.70, pan=-0.10, gain=0.60)
        tr.play_percussion("folk_68", prog, gain=0.74)
        return tr.finalize(-14.5), {"title": "Lanterns of the Sunhaven Inn", "category": "town", "key": "G major", "bpm": 122, "meter": "6/8"}

    # 40. SUPERBOSS DRAGON: "Wings of the Ashen Sky" (Em -> Gm -> Em, 164 BPM, 4/4, 24 bars = 35.12s)
    if track_id == "bgm_superboss_dragon":
        tr = TrackRenderer(164, 4, 24, seed, reverb_wet=0.32, reverb_decay=0.82, hall_size="cathedral", hall_mix=0.22)
        prog = [
            # Section A: Skyward Ascent (Em)
            ("Em", 4), ("C", 4), ("D", 4), ("Em", 4),
            ("Am", 4), ("C", 4), ("B", 4), ("B7", 4),
            # Section B: Cathedral Fury Modulation (Gm)
            ("Gm", 4), ("Eb", 4), ("F", 4), ("Gm", 4),
            ("Cm", 4), ("Gm", 4), ("Eb", 4), ("D7", 4),
            # Section C: Mythic Soaring Climax & Heroic Return (Em)
            ("C", 4), ("D", 4), ("Em", 4), ("G", 4),
            ("Am", 4), ("Em", 4), ("C", 4), ("B7", 4),
        ]
        mel = [
            # A
            ("E5", 1.0, 1.04), ("G5", 0.5, 1.00), ("B5", 0.5, 1.04), ("E6", 1.5, 1.14), ("D6", 0.5, 1.04),
            ("C6", 1.5, 1.08), ("B5", 0.5, 1.00), ("G5", 2.0, 1.02),
            ("A5", 1.0, 1.04), ("D6", 1.0, 1.10), ("C6", 1.0, 1.06), ("A5", 1.0, 1.00),
            ("B5", 2.5, 1.08), (None, 0.5), ("E5", 1.0, 1.02),
            ("A5", 1.0, 1.06), ("C6", 0.5, 1.04), ("E6", 0.5, 1.10), ("D6", 1.0, 1.08), ("C6", 1.0, 1.04),
            ("B5", 1.0, 1.06), ("G5", 1.0, 1.02), ("E5", 2.0, 1.00),
            ("F#5", 1.0, 1.06), ("B5", 1.0, 1.10), ("D#6", 1.0, 1.14), ("B5", 1.0, 1.04),
            ("F#5", 3.0, 1.08), (None, 1.0),
            # B (Gm soaring shift)
            ("G5", 1.0, 1.06), ("Bb5", 0.5, 1.02), ("D6", 0.5, 1.06), ("G6", 1.5, 1.14), ("F6", 0.5, 1.04),
            ("Eb6", 1.5, 1.10), ("D6", 0.5, 1.02), ("Bb5", 2.0, 1.02),
            ("C6", 1.0, 1.06), ("F6", 1.0, 1.12), ("Eb6", 1.0, 1.08), ("C6", 1.0, 1.02),
            ("D6", 2.5, 1.10), (None, 0.5), ("G5", 1.0, 1.02),
            ("C6", 1.0, 1.08), ("Eb6", 0.5, 1.04), ("G6", 0.5, 1.12), ("F6", 1.0, 1.08), ("Eb6", 1.0, 1.04),
            ("D6", 1.5, 1.10), ("Bb5", 0.5, 1.00), ("G5", 2.0, 1.02),
            ("Eb6", 1.0, 1.10), ("D6", 1.0, 1.06), ("C6", 1.0, 1.04), ("Bb5", 1.0, 1.00),
            ("A5", 3.0, 1.10), (None, 1.0),
            # C (Em majestic climax)
            ("C6", 1.5, 1.10), ("B5", 0.5, 1.02), ("G5", 1.0, 1.04), ("C6", 1.0, 1.10),
            ("D6", 1.5, 1.12), ("C6", 0.5, 1.04), ("A5", 2.0, 1.04),
            ("E6", 1.5, 1.14), ("D6", 0.5, 1.04), ("B5", 1.0, 1.08), ("G5", 1.0, 1.02),
            ("D6", 2.0, 1.12), ("B5", 1.0, 1.06), ("G5", 1.0, 1.02),
            ("A5", 1.0, 1.06), ("C6", 1.0, 1.10), ("E6", 1.0, 1.14), ("C6", 1.0, 1.06),
            ("B5", 1.5, 1.10), ("G5", 0.5, 1.00), ("E5", 2.0, 1.02),
            ("G5", 1.0, 1.04), ("C6", 1.0, 1.08), ("B5", 1.0, 1.08), ("A5", 1.0, 1.04),
            ("F#5", 3.0, 1.12), (None, 1.0),
        ]
        # Ancient Mythic Brass Fanfare Counter-Melody (wide open-fifth & octave dragon-flight leaps!)
        horn_dragon_fanfare = [
            # A (Em skyward fifths)
            ("E4", 2.0, 1.08), ("B4", 1.0, 1.10), ("E5", 1.0, 1.14),
            ("G4", 2.0, 1.06), ("C5", 2.0, 1.10),
            ("F#4", 2.0, 1.06), ("D5", 1.0, 1.12), ("A4", 1.0, 1.04),
            ("B4", 2.5, 1.10), (None, 0.5), ("G4", 1.0, 1.02),
            ("A4", 2.0, 1.08), ("E5", 2.0, 1.12),
            ("G4", 2.0, 1.06), ("C5", 2.0, 1.08),
            ("F#4", 1.5, 1.08), ("B4", 0.5, 1.04), ("D#5", 2.0, 1.14),
            ("B4", 2.5, 1.10), (None, 1.5),
            # B (Gm mythic dragon roar fanfares)
            ("G4", 2.0, 1.10), ("D5", 1.0, 1.12), ("G5", 1.0, 1.14),
            ("Bb4", 2.0, 1.08), ("Eb5", 2.0, 1.12),
            ("A4", 2.0, 1.08), ("F5", 1.0, 1.14), ("C5", 1.0, 1.06),
            ("D5", 2.5, 1.12), (None, 0.5), ("Bb4", 1.0, 1.04),
            ("C5", 2.0, 1.10), ("G5", 2.0, 1.14),
            ("Bb4", 2.0, 1.08), ("D5", 2.0, 1.10),
            ("Eb5", 1.5, 1.10), ("C5", 0.5, 1.04), ("G4", 2.0, 1.04),
            ("A4", 1.5, 1.10), ("D5", 1.5, 1.12), (None, 1.0),
            # C (Em glorious soaring climax counterpoint)
            ("G4", 2.0, 1.08), ("C5", 1.0, 1.10), ("E5", 1.0, 1.14),
            ("A4", 2.0, 1.08), ("D5", 2.0, 1.12),
            ("B4", 2.0, 1.10), ("E5", 1.0, 1.14), ("B4", 1.0, 1.08),
            ("G4", 2.0, 1.08), ("D5", 2.0, 1.12),
            ("E4", 1.5, 1.06), ("A4", 0.5, 1.04), ("C5", 2.0, 1.12),
            ("G4", 2.0, 1.08), ("B4", 2.0, 1.10),
            ("C5", 1.5, 1.10), ("G4", 0.5, 1.02), ("E4", 2.0, 1.04),
            ("F#4", 1.5, 1.10), ("B4", 1.5, 1.12), (None, 1.0),
        ]
        # Skyward flute descant soaring above the Section C dragon climax
        flute_sky_descant_c = [
            ("E6", 1.5, 1.08), ("D6", 0.5, 1.02), ("C6", 1.0, 1.04), ("E6", 1.0, 1.10),
            ("F#6", 1.5, 1.12), ("E6", 0.5, 1.04), ("D6", 2.0, 1.04),
            ("G6", 1.5, 1.14), ("F#6", 0.5, 1.04), ("E6", 1.0, 1.08), ("B5", 1.0, 1.02),
            ("F#6", 2.0, 1.10), ("D6", 2.0, 1.04),
            ("C6", 1.0, 1.06), ("E6", 1.0, 1.10), ("A6", 1.0, 1.14), ("E6", 1.0, 1.06),
            ("G6", 1.5, 1.12), ("E6", 0.5, 1.02), ("B5", 2.0, 1.02),
            ("E6", 1.0, 1.08), ("D6", 1.0, 1.06), ("C6", 1.0, 1.04), ("B5", 1.0, 1.02),
            ("D#6", 3.0, 1.12), (None, 1.0),
        ]
        tr.play_chords_pad("choir", prog, vel=0.60, pan=0.0, gain=0.72, base_oct=4, spread=0.62)
        tr.play_chords_pad("organ", prog, vel=0.52, pan=0.0, gain=0.60)
        tr.play_chords_pad("strings_tremolo", prog[16:], vel=0.40, pan=0.0, gain=0.46, base_oct=4, spread=0.56, start_beat=64.0)
        tr.play_arpeggio("harp", prog, step_beats=0.5, pattern="updown", vel=0.50, pan=0.34, gain=0.48)
        tr.play_arpeggio("celesta", prog, step_beats=1.0, pattern="updown", vel=0.48, pan=-0.34, gain=0.52, base_oct=5)
        tr.play_arpeggio("strings_lead", prog[:16], step_beats=0.5, pattern="updown", vel=0.40, pan=-0.30, gain=0.38, base_oct=3)
        tr.play_bass("cello", prog, style="ostinato", vel=0.84, pan=0.0, gain=0.84)
        tr.play_bass("low_brass", prog, style="half", vel=0.74, pan=-0.16, gain=0.64)
        tr.play_melody("strings_lead", mel, start_beat=0.0, vel=0.86, pan=-0.18, gain=0.80)
        tr.play_melody("trumpet", mel, start_beat=0.0, vel=0.78, pan=0.18, gain=0.70, octave_shift=-1)
        tr.play_melody("brass_horn", horn_dragon_fanfare, start_beat=0.0, vel=0.80, pan=0.26, gain=0.74)
        tr.play_melody("flute", flute_sky_descant_c, start_beat=64.0, vel=0.66, pan=-0.28, gain=0.54)
        # Ancient mythic chimes & crystalline starlight bells + colossal dragon timpani rolls
        for bar, note in [(0, "E4"), (4, "B3"), (8, "G4"), (12, "D4"), (16, "C4"), (20, "E4")]:
            tr.play_note("bell", note, bar * 4.0, 2.0, vel=0.60, pan=-0.28 if bar % 8 == 0 else 0.28, gain=0.56)
        tr.play_timpani_roll("B2", 30.0, 2.0, vel_start=0.32, vel_end=0.92, pan=-0.14, gain=0.78)
        tr.play_timpani_roll("D2", 62.0, 2.0, vel_start=0.32, vel_end=0.92, pan=0.14, gain=0.78)
        tr.play_timpani_roll("B2", 94.0, 2.0, vel_start=0.34, vel_end=0.92, pan=-0.12, gain=0.78)
        tr.play_percussion("dragon_boss", prog, gain=0.88)
        return tr.finalize(-13.0), {"title": "Wings of the Ashen Sky", "category": "battle", "key": "E minor", "bpm": 164, "meter": "4/4"}

    raise ValueError(f"Unknown BGM track: {track_id}")


# ---------------------------------------------------------------------------
# All 55 Crisp RPG Sound Effects
# ---------------------------------------------------------------------------
def _sfx_stereo(mono: np.ndarray, pan: float = 0.0, rev_wet: float = 0.14, rev_dec: float = 0.55) -> np.ndarray:
    n = len(mono)
    out = np.zeros((n, 2), dtype=np.float64)
    add_mono_to_stereo(out, mono, 0, pan=pan, gain=1.0)
    if rev_wet > 0.01:
        # Pad short tail for natural reverb decay
        pad = int(0.18 * SR)
        padded = np.vstack([out, np.zeros((pad, 2), dtype=np.float64)])
        padded = hall_reverb(padded, wet=rev_wet, decay=rev_dec, damp=0.35)
        # Smooth end fade
        fn = min(int(0.04 * SR), len(padded) // 4)
        if fn > 2:
            padded[-fn:] *= np.linspace(1.0, 0.0, fn)[:, None]
        return padded
    fn = min(int(0.012 * SR), n // 4)
    if fn > 2:
        out[-fn:] *= np.linspace(1.0, 0.0, fn)[:, None]
    return out


def _sweep(f0: float, f1: float, dur: float, exp: bool = True) -> np.ndarray:
    n = int(dur * SR)
    t = np.linspace(0.0, 1.0, n)
    freqs = f0 * ((f1 / max(f0, 1.0)) ** t) if exp else (f0 + (f1 - f0) * t)
    ph = np.cumsum(TWO_PI * freqs / SR)
    return np.sin(ph)


def synth_sfx(sfx_id: str) -> tuple[np.ndarray, dict[str, Any]]:
    rng = np.random.default_rng(_seed_for(sfx_id))

    # --- UI & SYSTEM ---
    if sfx_id == "sfx_cursor":
        n = int(0.085 * SR)
        t = np.arange(n) / SR
        sig = (np.sin(TWO_PI * 1046.5 * t) + 0.35 * np.sin(TWO_PI * 2093.0 * t)) * np.exp(-t * 48.0)
        sig *= np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.05), -16.0, 0.84), {"category": "ui"}

    if sfx_id == "sfx_confirm":
        n = int(0.24 * SR)
        buf = np.zeros(n)
        for offset, f in [(0.0, 1046.5), (0.055, 1567.98)]:
            i0 = int(offset * SR)
            m = n - i0
            t = np.arange(m) / SR
            tone = (np.sin(TWO_PI * f * t) + 0.30 * np.sin(TWO_PI * f * 2.0 * t)) * np.exp(-t * 15.0)
            buf[i0:] += tone * np.clip(t / 0.003, 0.0, 1.0)
        return master_audio(_sfx_stereo(buf, 0.0, 0.14), -15.0, 0.84), {"category": "ui"}

    if sfx_id == "sfx_cancel":
        n = int(0.18 * SR)
        buf = np.zeros(n)
        for offset, f in [(0.0, 587.3), (0.045, 392.0)]:
            i0 = int(offset * SR)
            m = n - i0
            t = np.arange(m) / SR
            tone = (np.sin(TWO_PI * f * t) + 0.25 * np.sin(TWO_PI * f * 2.0 * t)) * np.exp(-t * 20.0)
            buf[i0:] += tone * np.clip(t / 0.003, 0.0, 1.0)
        return master_audio(_sfx_stereo(buf, 0.0, 0.08), -15.5, 0.84), {"category": "ui"}

    if sfx_id == "sfx_error":
        n = int(0.28 * SR)
        buf = np.zeros(n)
        for offset in (0.0, 0.11):
            i0 = int(offset * SR)
            m = min(int(0.11 * SR), n - i0)
            t = np.arange(m) / SR
            tone = (np.sin(TWO_PI * 196.0 * t) + 0.7 * np.sin(TWO_PI * 207.65 * t) + 0.4 * np.sin(TWO_PI * 392.0 * t))
            tone = lowpass(np.tanh(tone * 1.4), 1200.0) * np.exp(-t * 16.0) * np.clip(t / 0.004, 0.0, 1.0)
            buf[i0 : i0 + m] += tone
        return master_audio(_sfx_stereo(buf, 0.0, 0.06), -14.5, 0.84), {"category": "ui"}

    if sfx_id == "sfx_menu_open":
        n = int(0.24 * SR)
        buf = np.zeros(n)
        for k, note in enumerate(("D5", "F#5", "A5", "D6")):
            s = synth_harp(note_to_hz(note), 0.16, 0.75, rng)
            i0 = int(k * 0.028 * SR)
            m = min(len(s), n - i0)
            buf[i0 : i0 + m] += s[:m]
        return master_audio(_sfx_stereo(buf, 0.0, 0.18), -15.0, 0.84), {"category": "ui"}

    if sfx_id == "sfx_page_turn":
        n = int(0.26 * SR)
        t = np.arange(n) / SR
        noise = rng.standard_normal(n)
        swish1 = bandpass(noise, 1400.0, 5200.0) * np.exp(-((t - 0.06) / 0.038) ** 2)
        swish2 = bandpass(rng.standard_normal(n), 2200.0, 7500.0) * np.exp(-((t - 0.14) / 0.045) ** 2) * 0.7
        sig = (swish1 + swish2) * np.clip(t / 0.006, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.05, 0.08), -17.0, 0.84), {"category": "ui"}

    if sfx_id == "sfx_save_chime":
        n = int(1.35 * SR)
        st = np.zeros((n, 2))
        for k, note in enumerate(("D5", "A5", "D6", "F#6", "A6")):
            s = synth_celesta(note_to_hz(note), 0.75, 0.85, rng)
            add_mono_to_stereo(st, s, int(k * 0.09 * SR), pan=-0.25 + 0.12 * k, gain=0.9)
            h = synth_harp(note_to_hz(note) * 0.5, 0.85, 0.65, rng)
            add_mono_to_stereo(st, h, int(k * 0.09 * SR), pan=0.20 - 0.08 * k, gain=0.65)
        st = hall_reverb(st, wet=0.35, decay=0.80)
        st[-int(0.12 * SR) :] *= np.linspace(1.0, 0.0, int(0.12 * SR))[:, None]
        return master_audio(st, -14.5, 0.84), {"category": "ui"}

    if sfx_id == "sfx_coin":
        n = int(0.40 * SR)
        buf = np.zeros(n)
        for off, f0 in [(0.0, 2637.0), (0.075, 3520.0)]:
            i0 = int(off * SR)
            m = n - i0
            t = np.arange(m) / SR
            clink = (np.sin(TWO_PI * f0 * t) + 0.5 * np.sin(TWO_PI * f0 * 1.498 * t) + 0.3 * np.sin(TWO_PI * f0 * 2.75 * t))
            buf[i0:] += clink * np.exp(-t * 14.0) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(buf, 0.0, 0.15), -14.5, 0.84), {"category": "ui"}

    if sfx_id == "sfx_equip":
        n = int(0.28 * SR)
        t = np.arange(n) / SR
        leather = lowpass(rng.standard_normal(n), 950.0) * np.exp(-t * 32.0) * 0.6
        t2 = np.maximum(t - 0.055, 0.0)
        buckle = (
            np.sin(TWO_PI * 1680.0 * t2) + 0.6 * np.sin(TWO_PI * 2940.0 * t2) + 0.4 * np.sin(TWO_PI * 4210.0 * t2)
        ) * np.exp(-t2 * 26.0) * (t >= 0.055)
        sig = (leather + buckle) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.10), -14.5, 0.84), {"category": "ui"}

    if sfx_id == "sfx_text_blip":
        n = int(0.065 * SR)
        t = np.arange(n) / SR
        sig = (np.sin(TWO_PI * 680.0 * t) + 0.25 * np.sin(TWO_PI * 1360.0 * t)) * np.exp(-t * 62.0) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.02), -17.5, 0.84), {"category": "ui"}

    # --- PROGRESSION / WORLD ---
    if sfx_id == "sfx_level_up":
        n = int(1.65 * SR)
        st = np.zeros((n, 2))
        notes = [("C5", 0.0, 0.14), ("E5", 0.13, 0.14), ("G5", 0.26, 0.14), ("C6", 0.40, 0.85)]
        for note, off, d in notes:
            i0 = int(off * SR)
            add_mono_to_stereo(st, synth_trumpet(note_to_hz(note), d, 0.82, rng), i0, 0.12, 0.78)
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note) * 2.0, d + 0.3, 0.65, rng), i0, -0.18, 0.58)
        for ch_n in ("C4", "E4", "G4"):
            add_mono_to_stereo(st, synth_strings_pad(note_to_hz(ch_n), 0.9, 0.65, rng), int(0.40 * SR), 0.0, 0.50)
        st = hall_reverb(st, wet=0.32, decay=0.78)
        st[-int(0.15 * SR) :] *= np.linspace(1.0, 0.0, int(0.15 * SR))[:, None]
        return master_audio(st, -13.5, 0.84), {"category": "progression"}

    if sfx_id == "sfx_star_recruited":
        # Iconic magical 108-Star Destiny chime!
        n = int(2.25 * SR)
        st = np.zeros((n, 2))
        gliss = ["D4", "F#4", "A4", "D5", "E5", "F#5", "A5", "D6", "F#6", "A6"]
        for k, note in enumerate(gliss):
            i0 = int(k * 0.065 * SR)
            pan = -0.45 + 0.10 * k
            add_mono_to_stereo(st, synth_harp(note_to_hz(note), 0.9, 0.78, rng), i0, pan, 0.72)
            if k >= 4:
                add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 1.1, 0.72, rng), i0, -pan * 0.7, 0.60)
        # Radiant choir + strings swell on arrival
        for ch_n, p in [("D4", -0.25), ("A4", 0.0), ("F#5", 0.25)]:
            add_mono_to_stereo(st, synth_choir(note_to_hz(ch_n), 1.25, 0.70, rng), int(0.55 * SR), p, 0.62)
            add_mono_to_stereo(st, synth_strings_pad(note_to_hz(ch_n), 1.25, 0.65, rng), int(0.55 * SR), -p, 0.55)
        add_mono_to_stereo(st, synth_bell(note_to_hz("D5"), 1.3, 0.65, rng), int(0.58 * SR), 0.0, 0.52)
        st = hall_reverb(st, wet=0.40, decay=0.84)
        st[-int(0.22 * SR) :] *= np.linspace(1.0, 0.0, int(0.22 * SR))[:, None]
        return master_audio(st, -13.8, 0.84), {"category": "progression"}

    if sfx_id == "sfx_castle_upgrade":
        n = int(2.05 * SR)
        st = np.zeros((n, 2))
        # Timpani roll into heroic brass chord + bell
        for k in range(8):
            add_mono_to_stereo(st, synth_timpani(note_to_hz("D2"), 0.35, 0.40 + 0.07 * k, rng), int(k * 0.07 * SR), 0.0, 0.75)
        fanfare = [("D4", 0.55, 0.18), ("A4", 0.73, 0.18), ("D5", 0.92, 0.95)]
        for note, off, d in fanfare:
            add_mono_to_stereo(st, synth_brass_horn(note_to_hz(note), d, 0.85, rng), int(off * SR), -0.15, 0.82)
            add_mono_to_stereo(st, synth_trumpet(note_to_hz(note), d, 0.78, rng), int(off * SR), 0.15, 0.72)
        for ch_n in ("D4", "F#4", "A4", "D5"):
            add_mono_to_stereo(st, synth_strings_pad(note_to_hz(ch_n), 0.95, 0.65, rng), int(0.92 * SR), 0.0, 0.50)
        add_mono_to_stereo(st, synth_bell(note_to_hz("D5"), 1.0, 0.65, rng), int(0.92 * SR), 0.0, 0.55)
        st = hall_reverb(st, wet=0.36, decay=0.80)
        st[-int(0.18 * SR) :] *= np.linspace(1.0, 0.0, int(0.18 * SR))[:, None]
        return master_audio(st, -13.5, 0.84), {"category": "progression"}

    if sfx_id == "sfx_chest_open":
        n = int(0.80 * SR)
        st = np.zeros((n, 2))
        # Wood latch creak
        creak_n = int(0.24 * SR)
        tc = np.arange(creak_n) / SR
        creak = np.sin(TWO_PI * (240.0 + 180.0 * tc + 30.0 * np.sin(TWO_PI * 22.0 * tc)) * tc)
        creak = bandpass(np.tanh(creak * 2.0), 300.0, 1800.0) * np.sin(np.pi * tc / 0.24) * 0.55
        add_mono_to_stereo(st, creak, 0, -0.1, 0.8)
        for k, note in enumerate(("G5", "B5", "D6", "G6")):
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 0.4, 0.8, rng), int((0.20 + k * 0.065) * SR), 0.1 * (k - 1.5), 0.85)
        st = hall_reverb(st, wet=0.24, decay=0.72)
        st[-int(0.08 * SR) :] *= np.linspace(1.0, 0.0, int(0.08 * SR))[:, None]
        return master_audio(st, -14.5, 0.84), {"category": "world"}

    if sfx_id == "sfx_door_open":
        n = int(0.58 * SR)
        t = np.arange(n) / SR
        # Heavy wooden creak + hollow oak thud
        creak_f = 160.0 + 120.0 * np.sin(np.pi * np.clip(t / 0.38, 0.0, 1.0)) + 25.0 * np.sin(TWO_PI * 19.0 * t)
        creak = np.tanh(np.sin(np.cumsum(TWO_PI * creak_f / SR)) * 2.2)
        creak = bandpass(creak, 180.0, 1400.0) * np.exp(-((t - 0.18) / 0.12) ** 2) * 0.65
        t_thud = np.maximum(t - 0.34, 0.0)
        thud = (np.sin(TWO_PI * 92.0 * t_thud) + 0.5 * lowpass(rng.standard_normal(n), 320.0)) * np.exp(-t_thud * 18.0) * (t >= 0.34)
        sig = (creak + thud) * np.clip(t / 0.005, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.22), -15.0, 0.84), {"category": "world"}

    if sfx_id == "sfx_footstep_grass":
        n = int(0.16 * SR)
        t = np.arange(n) / SR
        noise = rng.standard_normal(n)
        rustle = bandpass(noise, 1200.0, 6200.0) * np.exp(-t * 24.0) * 0.75
        thump = lowpass(rng.standard_normal(n), 260.0) * np.exp(-t * 36.0) * 0.55
        sig = (rustle + thump) * np.clip(t / 0.006, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.04), -17.0, 0.84), {"category": "world"}

    if sfx_id == "sfx_footstep_stone":
        n = int(0.15 * SR)
        t = np.arange(n) / SR
        tap = bandpass(rng.standard_normal(n), 600.0, 3800.0) * np.exp(-t * 48.0)
        body = np.sin(TWO_PI * 220.0 * t) * np.exp(-t * 40.0) * 0.65
        sig = (tap + body) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.18, 0.52), -16.0, 0.84), {"category": "world"}

    # --- PHYSICAL COMBAT ---
    if sfx_id == "sfx_sword_slash":
        n = int(0.32 * SR)
        t = np.arange(n) / SR
        whoosh = bandpass(rng.standard_normal(n), 1400.0, 7800.0) * np.exp(-((t - 0.06) / 0.045) ** 2)
        ring = (np.sin(TWO_PI * 2850.0 * t) + 0.6 * np.sin(TWO_PI * 4320.0 * t)) * np.exp(-t * 16.0) * 0.45
        edge = _sweep(2400.0, 420.0, 0.32) * np.exp(-t * 18.0) * 0.35
        sig = (whoosh * 1.1 + ring + edge) * np.clip(t / 0.003, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.14), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_heavy_strike":
        n = int(0.45 * SR)
        t = np.arange(n) / SR
        boom = _sweep(180.0, 38.0, 0.45) * np.exp(-t * 9.0)
        crunch = bandpass(rng.standard_normal(n), 320.0, 3400.0) * np.exp(-t * 16.0) * 0.9
        sig = np.tanh((boom * 1.3 + crunch) * 1.35) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.18), -12.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_spear_thrust":
        n = int(0.30 * SR)
        t = np.arange(n) / SR
        zip_s = _sweep(3200.0, 680.0, 0.30) * np.exp(-t * 20.0) * 0.6
        air = bandpass(rng.standard_normal(n), 2000.0, 8800.0) * np.exp(-((t - 0.045) / 0.032) ** 2)
        snap = bandpass(rng.standard_normal(n), 700.0, 2800.0) * np.exp(-np.maximum(t - 0.06, 0.0) * 30.0) * (t >= 0.06)
        sig = (zip_s + air + snap * 0.9) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.12), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_bow_shoot":
        n = int(0.34 * SR)
        t = np.arange(n) / SR
        twang = synth_karplus(145.0, 0.18, 0.85, rng, decay=0.975, pluck_pos=0.30, brightness=0.55)[:n]
        if len(twang) < n:
            twang = np.pad(twang, (0, n - len(twang)))
        whistle = bandpass(rng.standard_normal(n), 2400.0, 6500.0) * np.exp(-((t - 0.11) / 0.055) ** 2) * 0.8
        sig = (twang * 1.1 + whistle) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.10), -14.0, 0.84), {"category": "combat"}

    if sfx_id == "sfx_arrow_hit":
        n = int(0.22 * SR)
        t = np.arange(n) / SR
        thwack = lowpass(rng.standard_normal(n), 1800.0) * np.exp(-t * 42.0)
        wood = (np.sin(TWO_PI * 340.0 * t) + 0.5 * np.sin(TWO_PI * 520.0 * t)) * np.exp(-t * 28.0)
        sig = np.tanh((thwack + wood) * 1.4) * np.clip(t / 0.0015, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.08), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_claw_swipe":
        n = int(0.35 * SR)
        buf = np.zeros(n)
        for off, f0 in [(0.0, 2600.0), (0.065, 3100.0), (0.13, 2800.0)]:
            i0 = int(off * SR)
            m = min(int(0.14 * SR), n - i0)
            t = np.arange(m) / SR
            tear = bandpass(rng.standard_normal(m), 1600.0, 8200.0) * np.exp(-t * 24.0)
            wh = _sweep(f0, 520.0, m / SR)[:m] * np.exp(-t * 26.0) * 0.55
            buf[i0 : i0 + m] += (tear + wh) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(buf, 0.0, 0.12), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_staff_hit":
        n = int(0.28 * SR)
        t = np.arange(n) / SR
        bonk = _sweep(420.0, 125.0, 0.28) * np.exp(-t * 20.0)
        knock = bandpass(rng.standard_normal(n), 500.0, 2200.0) * np.exp(-t * 36.0) * 0.7
        hum = np.sin(TWO_PI * 587.3 * t) * np.exp(-t * 14.0) * 0.25
        sig = (bonk + knock + hum) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.12), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_crit_hit":
        n = int(0.58 * SR)
        t = np.arange(n) / SR
        boom = _sweep(240.0, 42.0, 0.58) * np.exp(-t * 7.5)
        flash = bandpass(rng.standard_normal(n), 1500.0, 9500.0) * np.exp(-t * 12.0)
        ring = (np.sin(TWO_PI * 1760.0 * t) + 0.65 * np.sin(TWO_PI * 2637.0 * t) + 0.45 * np.sin(TWO_PI * 3520.0 * t)) * np.exp(-t * 9.0) * 0.65
        sig = np.tanh((boom * 1.2 + flash * 0.9 + ring) * 1.3) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.22), -12.0, 0.84), {"category": "combat"}

    if sfx_id == "sfx_miss_whoosh":
        n = int(0.28 * SR)
        t = np.arange(n) / SR
        env = np.sin(np.pi * np.clip(t / 0.26, 0.0, 1.0)) ** 1.5
        sig = bandpass(rng.standard_normal(n), 380.0, 2400.0) * env
        return master_audio(_sfx_stereo(sig, 0.0, 0.08), -16.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_block_clang":
        n = int(0.50 * SR)
        t = np.arange(n) / SR
        freqs = (820.0, 1290.0, 1985.0, 2870.0, 4120.0, 5610.0)
        metal = np.zeros(n)
        for k, f in enumerate(freqs):
            metal += (1.0 / (k + 1.0)) * np.sin(TWO_PI * f * t) * np.exp(-t * (6.5 + 2.8 * k))
        strike = bandpass(rng.standard_normal(n), 1800.0, 8500.0) * np.exp(-t * 55.0) * 0.85
        sig = np.tanh((metal * 1.3 + strike) * 1.2) * np.clip(t / 0.0015, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.22), -13.0, 0.84), {"category": "combat"}

    if sfx_id == "sfx_enemy_death":
        n = int(0.74 * SR)
        t = np.arange(n) / SR
        drop = _sweep(520.0, 68.0, 0.74) * np.exp(-t * 4.2)
        dissolve = bandpass(rng.standard_normal(n), 500.0, 4600.0) * np.exp(-t * 4.8) * (0.6 + 0.4 * np.sin(TWO_PI * 16.0 * t))
        sig = (drop * 0.85 + dissolve * 0.75) * np.clip(t / 0.005, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.26), -13.5, 0.84), {"category": "combat"}

    if sfx_id == "sfx_flee":
        n = int(0.60 * SR)
        buf = np.zeros(n)
        for k in range(5):
            i0 = int(k * 0.085 * SR)
            m = min(int(0.08 * SR), n - i0)
            t = np.arange(m) / SR
            step = bandpass(rng.standard_normal(m), 500.0, 3200.0) * np.exp(-t * 40.0) * (1.0 - 0.14 * k)
            buf[i0 : i0 + m] += step
        t_all = np.arange(n) / SR
        dash = bandpass(rng.standard_normal(n), 900.0, 4800.0) * np.sin(np.pi * t_all / 0.60) * 0.55
        return master_audio(_sfx_stereo(buf + dash, 0.0, 0.12), -15.0, 0.84), {"category": "combat"}

    # --- SKILLS / ITEMS / BUFFS ---
    if sfx_id == "sfx_unite_activate":
        n = int(1.15 * SR)
        st = np.zeros((n, 2))
        t = np.arange(n) / SR
        # Rising heroic surge + twin steel ring + brass hit
        surge = _sweep(330.0, 1320.0, 0.55) * np.sin(np.pi * np.linspace(0, 1, int(0.55 * SR)))
        add_mono_to_stereo(st, surge * 0.55, 0, 0.0, 0.75)
        for off, p in [(0.12, -0.35), (0.28, 0.35)]:
            m = int(0.45 * SR)
            tm = np.arange(m) / SR
            ring = (np.sin(TWO_PI * 2240.0 * tm) + 0.6 * np.sin(TWO_PI * 3420.0 * tm)) * np.exp(-tm * 10.0)
            add_mono_to_stereo(st, ring, int(off * SR), p, 0.65)
        for note, p in [("D4", -0.2), ("A4", 0.0), ("D5", 0.2), ("F#5", 0.0)]:
            add_mono_to_stereo(st, synth_trumpet(note_to_hz(note), 0.55, 0.82, rng), int(0.42 * SR), p, 0.60)
        st = hall_reverb(st, wet=0.30, decay=0.78)
        st[-int(0.14 * SR) :] *= np.linspace(1.0, 0.0, int(0.14 * SR))[:, None]
        return master_audio(st, -13.0, 0.84), {"category": "skill"}

    if sfx_id == "sfx_potion_drink":
        n = int(0.58 * SR)
        buf = np.zeros(n)
        for k, off in enumerate((0.0, 0.14, 0.28)):
            i0 = int(off * SR)
            m = min(int(0.13 * SR), n - i0)
            t = np.arange(m) / SR
            gulp = _sweep(240.0 + 40.0 * k, 560.0 + 60.0 * k, m / SR)[:m] * np.sin(np.pi * t / (m / SR))
            buf[i0 : i0 + m] += gulp * 0.75
        # Soft sparkle finish
        s = synth_celesta(note_to_hz("A5"), 0.22, 0.65, rng)
        i0 = int(0.36 * SR)
        m = min(len(s), n - i0)
        buf[i0 : i0 + m] += s[:m] * 0.6
        return master_audio(_sfx_stereo(buf, 0.0, 0.16), -14.5, 0.84), {"category": "item"}

    if sfx_id == "sfx_buff_up":
        n = int(0.70 * SR)
        st = np.zeros((n, 2))
        for k, note in enumerate(("C5", "E5", "G5", "B5", "C6")):
            i0 = int(k * 0.065 * SR)
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 0.35, 0.78, rng), i0, -0.25 + 0.12 * k, 0.80)
        shimmer = _sweep(440.0, 1760.0, 0.55) * np.sin(np.pi * np.linspace(0, 1, int(0.55 * SR))) * 0.32
        add_mono_to_stereo(st, shimmer, 0, 0.0, 0.75)
        st = hall_reverb(st, wet=0.28, decay=0.76)
        st[-int(0.08 * SR) :] *= np.linspace(1.0, 0.0, int(0.08 * SR))[:, None]
        return master_audio(st, -14.0, 0.84), {"category": "skill"}

    if sfx_id == "sfx_debuff_down":
        n = int(0.70 * SR)
        t = np.arange(n) / SR
        drop1 = _sweep(620.0, 155.0, 0.70) * np.exp(-t * 3.5)
        drop2 = _sweep(585.0, 142.0, 0.70) * np.exp(-t * 3.8)
        sig = lowpass(drop1 + 0.8 * drop2, 1600.0) * np.clip(t / 0.01, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.25), -14.0, 0.84), {"category": "skill"}

    # --- RUNE MAGIC & TRUE RUNES ---
    if sfx_id == "sfx_rune_cast":
        n = int(0.78 * SR)
        st = np.zeros((n, 2))
        for k, note in enumerate(("A4", "E5", "A5", "C#6")):
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 0.5, 0.75, rng), int(k * 0.07 * SR), -0.3 + 0.2 * k, 0.75)
        add_mono_to_stereo(st, synth_choir(note_to_hz("A4"), 0.55, 0.70, rng), int(0.05 * SR), 0.0, 0.72)
        t = np.arange(n) / SR
        whoosh = bandpass(rng.standard_normal(n), 1200.0, 6200.0) * np.sin(np.pi * t / 0.78) * 0.35
        add_mono_to_stereo(st, whoosh, 0, 0.0, 0.65)
        st = hall_reverb(st, wet=0.36, decay=0.82)
        st[-int(0.10 * SR) :] *= np.linspace(1.0, 0.0, int(0.10 * SR))[:, None]
        return master_audio(st, -14.0, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_fire":
        n = int(0.95 * SR)
        t = np.arange(n) / SR
        env = np.clip(t / 0.06, 0.0, 1.0) * np.exp(-np.maximum(t - 0.14, 0.0) * 3.8)
        roar = bandpass(rng.standard_normal(n), 140.0, 1600.0) * env * 1.15
        crackle_mask = (rng.random(n) > 0.996).astype(np.float64)
        crackle = bandpass(signal.lfilter([1.0], [1.0, -0.7], crackle_mask), 2500.0, 8500.0) * env * 2.2
        boom = _sweep(145.0, 45.0, 0.95) * np.exp(-t * 5.0) * 0.7
        sig = np.tanh((roar + crackle + boom) * 1.2)
        return master_audio(_sfx_stereo(sig, 0.0, 0.24), -13.0, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_water":
        n = int(0.95 * SR)
        t = np.arange(n) / SR
        env = np.sin(np.pi * np.clip(t / 0.92, 0.0, 1.0)) ** 0.8
        wave = bandpass(rng.standard_normal(n), 320.0, 4200.0) * env * (0.7 + 0.3 * np.sin(TWO_PI * 5.5 * t))
        # Liquid resonant bubbles
        bubbles = np.zeros(n)
        for k in range(8):
            i0 = int(rng.uniform(0.05, 0.65) * SR)
            m = min(int(0.09 * SR), n - i0)
            f0 = rng.uniform(380.0, 920.0)
            tb = np.arange(m) / SR
            bubbles[i0 : i0 + m] += _sweep(f0, f0 * 1.9, m / SR)[:m] * np.sin(np.pi * tb / (m / SR)) * 0.45
        sig = wave * 0.85 + bubbles * 0.65
        return master_audio(_sfx_stereo(sig, 0.0, 0.28), -13.5, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_lightning":
        n = int(0.92 * SR)
        t = np.arange(n) / SR
        crack = highpass(rng.standard_normal(n), 1800.0) * (np.exp(-t * 28.0) + 0.7 * np.exp(-np.maximum(t - 0.08, 0.0) * 32.0) * (t >= 0.08))
        zap = np.sign(np.sin(TWO_PI * (900.0 + 600.0 * np.sin(TWO_PI * 42.0 * t)) * t)) * np.exp(-t * 14.0) * 0.45
        zap = bandpass(zap, 800.0, 6500.0)
        thunder = lowpass(rng.standard_normal(n), 240.0) * np.exp(-np.maximum(t - 0.06, 0.0) * 3.2) * 1.4
        sig = np.tanh((crack * 1.2 + zap + thunder) * 1.25) * np.clip(t / 0.002, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.30), -12.5, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_earth":
        n = int(1.05 * SR)
        t = np.arange(n) / SR
        rumble = lowpass(rng.standard_normal(n), 190.0) * np.clip(t / 0.08, 0.0, 1.0) * np.exp(-np.maximum(t - 0.2, 0.0) * 2.8) * 1.6
        # Tumbling stone impacts
        rocks = np.zeros(n)
        for k in range(6):
            i0 = int((0.04 + k * 0.12 + rng.uniform(0, 0.04)) * SR)
            m = min(int(0.18 * SR), n - i0)
            tr = np.arange(m) / SR
            hit = bandpass(rng.standard_normal(m), 180.0, 1400.0) * np.exp(-tr * 18.0) * (1.0 - 0.1 * k)
            rocks[i0 : i0 + m] += hit
        sig = np.tanh((rumble + rocks * 0.9) * 1.3)
        return master_audio(_sfx_stereo(sig, 0.0, 0.25), -12.8, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_wind":
        n = int(0.90 * SR)
        t = np.arange(n) / SR
        env = np.sin(np.pi * np.clip(t / 0.88, 0.0, 1.0)) ** 0.9
        gale = bandpass(rng.standard_normal(n), 450.0, 3200.0) * env * (0.7 + 0.35 * np.sin(TWO_PI * 7.0 * t))
        whistle = _sweep(520.0, 1650.0, 0.45)
        whistle2 = _sweep(1650.0, 480.0, 0.45)
        wh = np.concatenate([whistle, whistle2])[:n] * env * 0.30
        sig = gale * 0.9 + wh
        return master_audio(_sfx_stereo(sig, 0.0, 0.26), -14.0, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_heal":
        n = int(1.18 * SR)
        st = np.zeros((n, 2))
        for k, note in enumerate(("G4", "B4", "D5", "F#5", "G5", "B5", "D6", "G6")):
            i0 = int(k * 0.065 * SR)
            pan = -0.35 + 0.10 * k
            add_mono_to_stereo(st, synth_harp(note_to_hz(note), 0.55, 0.78, rng), i0, pan, 0.70)
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 0.65, 0.68, rng), i0, -pan, 0.58)
        add_mono_to_stereo(st, synth_strings_pad(note_to_hz("G4"), 0.85, 0.55, rng), int(0.1 * SR), 0.0, 0.65)
        st = hall_reverb(st, wet=0.38, decay=0.82)
        st[-int(0.15 * SR) :] *= np.linspace(1.0, 0.0, int(0.15 * SR))[:, None]
        return master_audio(st, -14.0, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_light":
        n = int(1.08 * SR)
        st = np.zeros((n, 2))
        for note, p in [("E5", -0.25), ("G#5", 0.0), ("B5", 0.25), ("E6", 0.0)]:
            add_mono_to_stereo(st, synth_choir(note_to_hz(note), 0.75, 0.72, rng), int(0.06 * SR), p, 0.65)
            add_mono_to_stereo(st, synth_celesta(note_to_hz(note), 0.80, 0.78, rng), int(0.02 * SR), -p, 0.62)
        t = np.arange(n) / SR
        beam = _sweep(880.0, 3520.0, 0.45) * np.exp(-np.arange(int(0.45 * SR)) / (0.18 * SR)) * 0.40
        add_mono_to_stereo(st, beam, 0, 0.0, 0.75)
        st = hall_reverb(st, wet=0.38, decay=0.82)
        st[-int(0.14 * SR) :] *= np.linspace(1.0, 0.0, int(0.14 * SR))[:, None]
        return master_audio(st, -13.5, 0.84), {"category": "magic"}

    if sfx_id == "sfx_magic_dark":
        n = int(1.15 * SR)
        st = np.zeros((n, 2))
        t = np.arange(n) / SR
        sub = _sweep(130.0, 42.0, 1.15) * np.sin(np.pi * t / 1.15) * 0.9
        add_mono_to_stereo(st, sub, 0, 0.0, 0.85)
        for note, p in [("C3", -0.3), ("F#3", 0.3), ("Eb4", 0.0)]:
            add_mono_to_stereo(st, synth_choir(note_to_hz(note), 0.85, 0.75, rng), int(0.05 * SR), p, 0.72)
        void = bandpass(rng.standard_normal(n), 220.0, 1500.0) * np.sin(np.pi * t / 1.15) * 0.55
        add_mono_to_stereo(st, void, 0, 0.0, 0.70)
        st = hall_reverb(st, wet=0.40, decay=0.84)
        st[-int(0.15 * SR) :] *= np.linspace(1.0, 0.0, int(0.15 * SR))[:, None]
        return master_audio(st, -13.2, 0.84), {"category": "magic"}

    if sfx_id == "sfx_true_rune_ember":
        n = int(1.95 * SR)
        st = np.zeros((n, 2))
        t = np.arange(n) / SR
        # Volcanic rise -> mythic detonation -> sacred ember bells
        rise = _sweep(95.0, 440.0, 0.55) * np.linspace(0.1, 1.0, int(0.55 * SR)) * 0.65
        add_mono_to_stereo(st, rise, 0, 0.0, 0.80)
        t_det = np.maximum(t - 0.45, 0.0)
        eruption = (
            lowpass(rng.standard_normal(n), 320.0) * 1.4
            + bandpass(rng.standard_normal(n), 350.0, 2800.0) * 1.1
        ) * np.exp(-t_det * 2.2) * (t >= 0.45)
        add_mono_to_stereo(st, np.tanh(eruption), 0, 0.0, 0.90)
        for note, p in [("D3", -0.3), ("A3", 0.0), ("F4", 0.3), ("D5", 0.0)]:
            add_mono_to_stereo(st, synth_bell(note_to_hz(note), 1.2, 0.78, rng), int(0.46 * SR), p, 0.65)
            add_mono_to_stereo(st, synth_brass_horn(note_to_hz(note), 1.1, 0.72, rng), int(0.48 * SR), -p, 0.55)
        st = hall_reverb(st, wet=0.40, decay=0.85)
        st[-int(0.22 * SR) :] *= np.linspace(1.0, 0.0, int(0.22 * SR))[:, None]
        return master_audio(st, -12.5, 0.84), {"category": "true_rune"}

    if sfx_id == "sfx_true_rune_crown":
        n = int(2.05 * SR)
        st = np.zeros((n, 2))
        # Sovereign harmonic shockwave + cathedral organ & golden choir + chime cascade
        for k, note in enumerate(("D4", "A4", "D5", "F#5", "A5", "D6")):
            add_mono_to_stereo(st, synth_bell(note_to_hz(note), 1.4, 0.78, rng), int((0.05 + k * 0.055) * SR), -0.35 + 0.14 * k, 0.62)
        for note, p in [("D3", -0.25), ("A3", 0.25), ("D4", 0.0), ("F#4", -0.2), ("A4", 0.2)]:
            add_mono_to_stereo(st, synth_organ(note_to_hz(note), 1.35, 0.75, rng), int(0.22 * SR), p, 0.58)
            add_mono_to_stereo(st, synth_choir(note_to_hz(note), 1.35, 0.78, rng), int(0.25 * SR), -p, 0.62)
        boom = _sweep(140.0, 38.0, 0.85) * np.exp(-np.arange(int(0.85 * SR)) / (0.28 * SR))
        add_mono_to_stereo(st, boom, int(0.22 * SR), 0.0, 0.85)
        st = hall_reverb(st, wet=0.42, decay=0.86)
        st[-int(0.24 * SR) :] *= np.linspace(1.0, 0.0, int(0.24 * SR))[:, None]
        return master_audio(st, -12.5, 0.84), {"category": "true_rune"}

    # --- DUELS, WAR BATTLES & MINIGAMES ---
    if sfx_id == "sfx_duel_clash":
        n = int(0.70 * SR)
        t = np.arange(n) / SR
        metal = np.zeros(n)
        for k, f in enumerate((940.0, 1510.0, 2380.0, 3590.0, 5120.0)):
            metal += (1.0 / (k + 1.0)) * np.sin(TWO_PI * f * t) * np.exp(-t * (4.5 + 2.0 * k))
        sparks = highpass(rng.standard_normal(n), 3200.0) * np.exp(-t * 14.0) * (0.6 + 0.4 * np.sin(TWO_PI * 38.0 * t))
        impact = _sweep(220.0, 55.0, 0.28) * np.exp(-np.arange(int(0.28 * SR)) / (0.06 * SR))
        sig = np.tanh((metal * 1.2 + sparks * 0.8) * 1.2)
        sig[: len(impact)] += impact * 0.7
        sig *= np.clip(t / 0.0015, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.24), -12.8, 0.84), {"category": "duel"}

    if sfx_id == "sfx_duel_parry":
        n = int(0.45 * SR)
        t = np.arange(n) / SR
        glint = (
            np.sin(TWO_PI * 1980.0 * t)
            + 0.75 * np.sin(TWO_PI * 3140.0 * t)
            + 0.55 * np.sin(TWO_PI * 4820.0 * t)
        ) * np.exp(-t * 10.5)
        flick = _sweep(1800.0, 4200.0, 0.14) * np.exp(-np.arange(int(0.14 * SR)) / (0.04 * SR)) * 0.5
        sig = glint.copy()
        sig[: len(flick)] += flick
        sig *= np.clip(t / 0.0015, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.20), -13.5, 0.84), {"category": "duel"}

    if sfx_id == "sfx_duel_wild":
        n = int(0.68 * SR)
        t = np.arange(n) / SR
        surge = bandpass(rng.standard_normal(n), 450.0, 4200.0) * np.exp(-((t - 0.16) / 0.11) ** 2) * 1.1
        boom = _sweep(260.0, 46.0, 0.68) * np.exp(-np.maximum(t - 0.16, 0.0) * 6.5) * (t >= 0.14)
        steel = (np.sin(TWO_PI * 2240.0 * t) + 0.6 * np.sin(TWO_PI * 3680.0 * t)) * np.exp(-np.maximum(t - 0.16, 0.0) * 11.0) * (t >= 0.16) * 0.65
        sig = np.tanh((surge + boom * 1.2 + steel) * 1.25) * np.clip(t / 0.004, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.24), -12.5, 0.84), {"category": "duel"}

    if sfx_id == "sfx_war_horn":
        n = int(1.85 * SR)
        st = np.zeros((n, 2))
        add_mono_to_stereo(st, synth_brass_horn(note_to_hz("Bb2"), 0.50, 0.85, rng), 0, -0.1, 0.90)
        add_mono_to_stereo(st, synth_brass_horn(note_to_hz("F3"), 1.05, 0.92, rng), int(0.45 * SR), 0.1, 0.95)
        add_mono_to_stereo(st, synth_brass_horn(note_to_hz("Bb3"), 1.05, 0.72, rng), int(0.48 * SR), 0.0, 0.65)
        st = hall_reverb(st, wet=0.38, decay=0.84)
        st[-int(0.22 * SR) :] *= np.linspace(1.0, 0.0, int(0.22 * SR))[:, None]
        return master_audio(st, -13.0, 0.84), {"category": "war"}

    if sfx_id == "sfx_cavalry_charge":
        n = int(1.55 * SR)
        st = np.zeros((n, 2))
        # Thundering galloping hoof triplets across stereo field
        for g in range(14):
            base_t = 0.04 + g * 0.10
            pan = -0.5 + (g / 13.0) * 1.0
            for sub, v in [(0.0, 0.85), (0.032, 0.65), (0.064, 0.72)]:
                i0 = int((base_t + sub) * SR)
                m = min(int(0.055 * SR), n - i0)
                if m > 10:
                    th = np.arange(m) / SR
                    hoof = (np.sin(TWO_PI * (140.0 + rng.uniform(-25, 25)) * th) + 0.6 * bandpass(rng.standard_normal(m), 300.0, 1800.0)) * np.exp(-th * 45.0)
                    add_mono_to_stereo(st, hoof * v, i0, pan, 0.80)
        # Distant bugle call layered over gallop
        add_mono_to_stereo(st, synth_trumpet(note_to_hz("F4"), 0.35, 0.65, rng), int(0.25 * SR), -0.2, 0.52)
        add_mono_to_stereo(st, synth_trumpet(note_to_hz("Bb4"), 0.75, 0.72, rng), int(0.58 * SR), 0.15, 0.56)
        st = hall_reverb(st, wet=0.25, decay=0.72)
        st[-int(0.14 * SR) :] *= np.linspace(1.0, 0.0, int(0.14 * SR))[:, None]
        return master_audio(st, -13.5, 0.84), {"category": "war"}

    if sfx_id == "sfx_arrow_volley":
        n = int(1.35 * SR)
        st = np.zeros((n, 2))
        for k in range(26):
            i0 = int(rng.uniform(0.0, 0.88) * SR)
            m = min(int(0.24 * SR), n - i0)
            t = np.arange(m) / SR
            pan = rng.uniform(-0.75, 0.75)
            f0 = rng.uniform(1900.0, 3600.0)
            wh = _sweep(f0, f0 * 0.42, m / SR)[:m] * np.sin(np.pi * t / (m / SR)) * 0.25
            air = bandpass(rng.standard_normal(m), 1800.0, 7200.0) * np.sin(np.pi * t / (m / SR)) * 0.45
            add_mono_to_stereo(st, wh + air, i0, pan, 0.55)
            # Distant impact thud
            i1 = min(n - 500, i0 + int(0.18 * SR))
            m2 = min(int(0.06 * SR), n - i1)
            if m2 > 20:
                th = np.arange(m2) / SR
                thud = lowpass(rng.standard_normal(m2), 900.0) * np.exp(-th * 45.0) * 0.45
                add_mono_to_stereo(st, thud, i1, pan, 0.55)
        st = hall_reverb(st, wet=0.22, decay=0.68)
        st[-int(0.12 * SR) :] *= np.linspace(1.0, 0.0, int(0.12 * SR))[:, None]
        return master_audio(st, -14.0, 0.84), {"category": "war"}

    if sfx_id == "sfx_unit_march":
        n = int(1.20 * SR)
        st = np.zeros((n, 2))
        for step in range(4):
            base = step * 0.27
            for soldier in range(5):
                i0 = int((base + rng.uniform(0.0, 0.028)) * SR)
                m = min(int(0.11 * SR), n - i0)
                t = np.arange(m) / SR
                boot = (np.sin(TWO_PI * 105.0 * t) + 0.55 * bandpass(rng.standard_normal(m), 250.0, 1400.0)) * np.exp(-t * 32.0)
                armor = bandpass(rng.standard_normal(m), 2800.0, 6800.0) * np.exp(-t * 44.0) * 0.22
                add_mono_to_stereo(st, boot + armor, i0, rng.uniform(-0.4, 0.4), 0.65)
        st = hall_reverb(st, wet=0.18, decay=0.62)
        st[-int(0.08 * SR) :] *= np.linspace(1.0, 0.0, int(0.08 * SR))[:, None]
        return master_audio(st, -14.0, 0.84), {"category": "war"}

    if sfx_id == "sfx_anvil_hammer":
        n = int(0.80 * SR)
        t = np.arange(n) / SR
        # Pure iconic blacksmith iron anvil chime
        partials = [(1180.0, 1.0, 4.2), (1765.0, 0.72, 5.5), (2690.0, 0.55, 7.2), (3840.0, 0.38, 9.5), (5210.0, 0.22, 13.0)]
        ring = np.zeros(n)
        for f, a, d in partials:
            ring += a * np.sin(TWO_PI * f * t) * np.exp(-t * d)
        strike = bandpass(rng.standard_normal(n), 1400.0, 9000.0) * np.exp(-t * 65.0) * 0.85
        sig = np.tanh((ring + strike) * 1.15) * np.clip(t / 0.001, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.26), -13.0, 0.84), {"category": "minigame"}

    if sfx_id == "sfx_dice_roll":
        n = int(0.85 * SR)
        st = np.zeros((n, 2))
        # Ceramic bowl clatter + bouncing ivory dice decelerating clicks
        hits = [0.02, 0.06, 0.11, 0.15, 0.21, 0.28, 0.36, 0.46, 0.58, 0.69]
        for k, off in enumerate(hits):
            i0 = int(off * SR)
            m = min(int(0.06 * SR), n - i0)
            t = np.arange(m) / SR
            f0 = rng.uniform(1650.0, 3200.0)
            click = (
                np.sin(TWO_PI * f0 * t)
                + 0.6 * np.sin(TWO_PI * f0 * 1.68 * t)
                + 0.4 * bandpass(rng.standard_normal(m), 1500.0, 6500.0)
            ) * np.exp(-t * 72.0) * (1.0 - 0.06 * k)
            add_mono_to_stereo(st, click, i0, rng.uniform(-0.35, 0.35), 0.90)
        st = hall_reverb(st, wet=0.14, decay=0.52)
        return master_audio(st, -14.5, 0.84), {"category": "minigame"}

    if sfx_id == "sfx_cooking_sizzle":
        n = int(1.10 * SR)
        t = np.arange(n) / SR
        env = np.clip(t / 0.04, 0.0, 1.0) * np.exp(-np.maximum(t - 0.35, 0.0) * 2.2)
        hiss = highpass(rng.standard_normal(n), 3400.0) * env * 0.78
        pops_mask = (rng.random(n) > 0.994).astype(np.float64)
        pops = bandpass(signal.lfilter([1.0], [1.0, -0.55], pops_mask), 2200.0, 9500.0) * env * 2.0
        sig = (hiss + pops) * (0.85 + 0.15 * np.sin(TWO_PI * 11.0 * t))
        return master_audio(_sfx_stereo(sig, 0.0, 0.08), -14.5, 0.84), {"category": "minigame"}

    if sfx_id == "sfx_judge_bell":
        n = int(1.38 * SR)
        t = np.arange(n) / SR
        # Bright resonant brass service/judge bell ("DING!")
        partials = [(1568.0, 1.0, 2.6), (3136.0, 0.48, 3.8), (4290.0, 0.35, 5.2), (6180.0, 0.20, 7.5)]
        sig = np.zeros(n)
        for f, a, d in partials:
            sig += a * np.sin(TWO_PI * f * t) * np.exp(-t * d)
        ping = bandpass(rng.standard_normal(n), 3500.0, 9000.0) * np.exp(-t * 95.0) * 0.5
        sig = (sig + ping) * np.clip(t / 0.001, 0.0, 1.0)
        return master_audio(_sfx_stereo(sig, 0.0, 0.24), -13.5, 0.84), {"category": "minigame"}

    raise ValueError(f"Unknown SFX id: {sfx_id}")


# ---------------------------------------------------------------------------
# Parallel Worker Entry Points
# ---------------------------------------------------------------------------
def write_ogg_checked(stereo: np.ndarray, out_path: Path, quality: int = 5, max_decoded_peak: float = 0.94) -> dict[str, Any]:
    """Encode OGG Vorbis and guarantee decoded peak <= max_decoded_peak (compensates for MDCT overshoot)."""
    cur = stereo
    stats = {}
    for _ in range(3):
        write_ogg(cur, out_path, quality=quality)
        stats = analyze_ogg(out_path)
        if stats["peak"] <= max_decoded_peak:
            return stats
        cur = cur * (0.88 / stats["peak"])
    return stats


def _render_bgm_job(track_id: str) -> dict[str, Any]:
    t0 = time.time()
    stereo, meta = compose_bgm(track_id)
    out_path = BGM_DIR / f"{track_id}.ogg"
    stats = write_ogg_checked(stereo, out_path, quality=5, max_decoded_peak=0.94)
    dt = round(time.time() - t0, 2)
    return {
        "kind": "bgm",
        "id": track_id,
        "dt": dt,
        "entry": {
            "id": track_id,
            "title": meta["title"],
            "path": f"res://assets/audio/bgm/{track_id}.ogg",
            "rel_path": f"assets/audio/bgm/{track_id}.ogg",
            "category": meta["category"],
            "key": meta["key"],
            "bpm": meta["bpm"],
            "meter": meta["meter"],
            "duration": stats["duration"],
            "loop": True,
            "loop_start": 0.0,
            "loop_end": stats["duration"],
            "rms_dbfs": stats["rms_dbfs"],
            "peak": stats["peak"],
            "bytes": stats["bytes"],
        },
    }


def _render_sfx_job(sfx_id: str) -> dict[str, Any]:
    t0 = time.time()
    stereo, meta = synth_sfx(sfx_id)
    out_path = SFX_DIR / f"{sfx_id}.ogg"
    stats = write_ogg_checked(stereo, out_path, quality=5, max_decoded_peak=0.94)
    dt = round(time.time() - t0, 2)
    return {
        "kind": "sfx",
        "id": sfx_id,
        "dt": dt,
        "entry": {
            "id": sfx_id,
            "path": f"res://assets/audio/sfx/{sfx_id}.ogg",
            "rel_path": f"assets/audio/sfx/{sfx_id}.ogg",
            "category": meta["category"],
            "duration": stats["duration"],
            "rms_dbfs": stats["rms_dbfs"],
            "peak": stats["peak"],
            "bytes": stats["bytes"],
        },
    }


def _verify_file_job(args: tuple[str, str, Path]) -> tuple[str, str, bool, str, dict[str, Any]]:
    kind, aid, path = args
    if not path.exists():
        return kind, aid, False, "missing file", {}
    if path.stat().st_size == 0:
        return kind, aid, False, "empty file", {}
    try:
        st = analyze_ogg(path)
    except Exception as exc:
        return kind, aid, False, str(exc), {}
    errs = []
    if st["codec"] != "vorbis":
        errs.append(f"codec={st['codec']} (expected vorbis)")
    if st["sample_rate"] != SR:
        errs.append(f"sr={st['sample_rate']} (expected {SR})")
    if st["channels"] != 2:
        errs.append(f"ch={st['channels']} (expected 2)")
    if kind == "bgm" and not (24.0 <= st["duration"] <= 44.0):
        errs.append(f"bgm duration={st['duration']}s outside [24, 44]")
    if kind == "sfx" and st["duration"] < 0.04:
        errs.append(f"sfx duration={st['duration']}s too short")
    if not (-20.0 <= st["rms_dbfs"] <= -11.0):
        errs.append(f"rms={st['rms_dbfs']} dBFS outside [-20.0, -11.0]")
    if st["peak"] > 0.96:
        errs.append(f"peak={st['peak']} (> 0.96)")
    if kind == "bgm" and st["loop_seam_diff"] > 0.08:
        errs.append(f"loop seam jump={st['loop_seam_diff']} (> 0.08)")
    return kind, aid, len(errs) == 0, "; ".join(errs), st


# ---------------------------------------------------------------------------
# CLI Actions
# ---------------------------------------------------------------------------
def cmd_generate(workers: int) -> int:
    t_start = time.time()
    BGM_DIR.mkdir(parents=True, exist_ok=True)
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)

    print(f"Rendering {len(BGM_IDS)} BGM tracks + {len(SFX_IDS)} SFX using {workers} worker processes...")
    bgm_entries: dict[str, Any] = {}
    sfx_entries: dict[str, Any] = {}

    with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as ex:
        futs = [ex.submit(_render_bgm_job, tid) for tid in BGM_IDS] + [ex.submit(_render_sfx_job, sid) for sid in SFX_IDS]
        done = 0
        total = len(futs)
        for fut in concurrent.futures.as_completed(futs):
            res = fut.result()
            done += 1
            e = res["entry"]
            if res["kind"] == "bgm":
                bgm_entries[res["id"]] = e
            else:
                sfx_entries[res["id"]] = e
            if done % 15 == 0 or done == total:
                print(f"  [{done:2d}/{total}] {res['id']:26s} dur={e['duration']:6.2f}s  rms={e['rms_dbfs']:6.2f} dBFS  peak={e['peak']:.3f}  ({res['dt']}s)")

    # Preserve canonical ordering in manifest
    manifest = {
        "version": "1.0.0",
        "project": "The Ashen Banner",
        "sample_rate": SR,
        "channels": 2,
        "format": "ogg",
        "bgm_count": len(BGM_IDS),
        "sfx_count": len(SFX_IDS),
        "bgm": {tid: bgm_entries[tid] for tid in BGM_IDS},
        "sfx": {sid: sfx_entries[sid] for sid in SFX_IDS},
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    elapsed = round(time.time() - t_start, 2)
    print(f"Generated {len(bgm_entries)} BGM + {len(sfx_entries)} SFX and wrote {MANIFEST_PATH} in {elapsed}s.")
    return 0


def cmd_verify(workers: int) -> int:
    t0 = time.time()
    failures: list[str] = []

    if not MANIFEST_PATH.exists():
        failures.append(f"Missing manifest: {MANIFEST_PATH}")
        manifest = {}
    else:
        try:
            manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
        except Exception as exc:
            failures.append(f"Invalid JSON in manifest: {exc}")
            manifest = {}

    if manifest:
        m_bgm = manifest.get("bgm", {})
        m_sfx = manifest.get("sfx", {})
        for tid in BGM_IDS:
            if tid not in m_bgm:
                failures.append(f"Manifest missing BGM entry: {tid}")
        for sid in SFX_IDS:
            if sid not in m_sfx:
                failures.append(f"Manifest missing SFX entry: {sid}")

    jobs = [("bgm", tid, BGM_DIR / f"{tid}.ogg") for tid in BGM_IDS] + [
        ("sfx", sid, SFX_DIR / f"{sid}.ogg") for sid in SFX_IDS
    ]
    passed = 0
    rms_vals = []
    max_peak = 0.0
    max_seam = 0.0
    bgm_durs = []

    with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as ex:
        for kind, aid, ok, msg, st in ex.map(_verify_file_job, jobs):
            if ok:
                passed += 1
                rms_vals.append(st["rms_dbfs"])
                max_peak = max(max_peak, st["peak"])
                if kind == "bgm":
                    bgm_durs.append(st["duration"])
                    max_seam = max(max_seam, st["loop_seam_diff"])
            else:
                failures.append(f"{kind}/{aid}: {msg}")

    dt = round(time.time() - t0, 2)
    if failures:
        print(f"AUDIO VERIFY FAILED ({passed}/{len(jobs)} passed, {len(failures)} failures) in {dt}s:")
        for f in failures:
            print(f"  FAIL: {f}")
        return 1

    print(
        f"AUDIO VERIFY PASSED: {passed}/{len(jobs)} assets "
        f"({len(BGM_IDS)} BGM [{min(bgm_durs):.1f}s..{max(bgm_durs):.1f}s], {len(SFX_IDS)} SFX), "
        f"RMS [{min(rms_vals):.1f}..{max(rms_vals):.1f}] dBFS, max_peak={max_peak:.4f} <= 0.96, "
        f"max_loop_seam={max_seam:.4f} <= 0.08 ({dt}s)"
    )
    return 0


def cmd_generate_bgm(workers: int, track_filter: list[str] | None = None) -> int:
    t_start = time.time()
    BGM_DIR.mkdir(parents=True, exist_ok=True)
    targets = [tid for tid in BGM_IDS if not track_filter or tid in track_filter]
    print(f"Rendering {len(targets)} BGM tracks using {workers} worker processes...")
    with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as ex:
        futs = [ex.submit(_render_bgm_job, tid) for tid in targets]
        done = 0
        total = len(futs)
        for fut in concurrent.futures.as_completed(futs):
            res = fut.result()
            done += 1
            e = res["entry"]
            if done % 10 == 0 or done == total or total <= 10:
                print(f"  [{done:2d}/{total}] {res['id']:26s} dur={e['duration']:6.2f}s  rms={e['rms_dbfs']:6.2f} dBFS  peak={e['peak']:.3f}  ({res['dt']}s)")
    elapsed = round(time.time() - t_start, 2)
    print(f"Generated {len(targets)} BGM OGG tracks in {elapsed}s.")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="The Ashen Banner — 32-bit JRPG Audio Pipeline")
    ap.add_argument("--generate", action="store_true", help=f"Synthesize all {len(BGM_IDS)} BGM + {len(SFX_IDS)} SFX and write manifest")
    ap.add_argument("--generate-bgm", action="store_true", help="Synthesize BGM OGG tracks only (preserves SFX & manifest)")
    ap.add_argument("--tracks", type=str, default="", help="Optional comma-separated BGM track IDs for --generate-bgm")
    ap.add_argument("--verify", action="store_true", help="Verify all audio assets and manifest")
    ap.add_argument("--workers", type=int, default=min(20, os.cpu_count() or 4), help="Parallel worker processes")
    args = ap.parse_args()

    if not args.generate and not args.generate_bgm and not args.verify:
        ap.print_help()
        return 2

    rc = 0
    if args.generate:
        rc = cmd_generate(args.workers)
        if rc != 0:
            return rc
    elif args.generate_bgm:
        tfilter = [t.strip() for t in args.tracks.split(",") if t.strip()] if args.tracks else None
        rc = cmd_generate_bgm(args.workers, track_filter=tfilter)
        if rc != 0:
            return rc
    if args.verify:
        rc = cmd_verify(args.workers)
    return rc


if __name__ == "__main__":
    sys.exit(main())
