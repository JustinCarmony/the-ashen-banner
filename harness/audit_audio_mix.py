#!/usr/bin/env python3
"""Quantitative Broadcast & Game-Audio Loudness / Mix Balance Auditor for The Ashen Banner.

Decodes all 40 BGM .ogg tracks and 55 SFX .ogg assets to float32 PCM via ffprobe/ffmpeg
and audits technical fidelity, per-mood loudness cohesion, loop seams, DC offset, peak
headroom, and in-context BGM-vs-SFX mix balance (accounting for AudioManager.gd defaults).
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import math
import os
import statistics
import subprocess
import sys
from pathlib import Path
from typing import Any

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
BGM_DIR = ROOT / "assets" / "audio" / "bgm"
SFX_DIR = ROOT / "assets" / "audio" / "sfx"
MANIFEST_PATH = ROOT / "data" / "audio" / "manifest.json"

# AudioManager.gd default bus offsets (for in-context mix reporting)
GAME_BGM_OFFSET_DB = -4.0
GAME_SFX_OFFSET_DB = -2.0

# Audit thresholds
EXPECTED_BGM_COUNT = 40
EXPECTED_SFX_COUNT = 55
EXPECTED_SR = 44100
EXPECTED_CHANNELS = 2

MAX_DC_OFFSET = 0.01
CLIP_PEAK_DBFS = -0.3

BGM_MIN_RMS_DBFS = -24.0
BGM_MAX_RMS_DBFS = -11.0
BGM_MOOD_DEV_ERR_DB = 6.0
BGM_MOOD_DEV_WARN_DB = 4.0
BGM_MAX_LOOP_SEAM = 0.08

UI_MIN_RMS_DBFS = -18.0
UI_MAX_RMS_DBFS = -11.0
UI_MAX_PEAK_DBFS = -3.0

IMPACT_MIN_RMS_DBFS = -22.0
IMPACT_MAX_RMS_DBFS = -11.0

# Explicit SFX role classification (all 55 canonical SFX)
UI_FOLEY_IDS = {
    "sfx_cursor",
    "sfx_confirm",
    "sfx_cancel",
    "sfx_error",
    "sfx_menu_open",
    "sfx_page_turn",
    "sfx_coin",
    "sfx_equip",
    "sfx_text_blip",
    "sfx_footstep_grass",
    "sfx_footstep_stone",
    "sfx_door_open",
    "sfx_potion_drink",
    "sfx_dice_roll",
    "sfx_cooking_sizzle",
}

STINGER_FANFARE_IDS = {
    "sfx_level_up",
    "sfx_star_recruited",
    "sfx_castle_upgrade",
    "sfx_chest_open",
    "sfx_save_chime",
    "sfx_judge_bell",
}


def classify_bgm_mood(track_id: str, manifest_cat: str) -> str:
    """Group BGM tracks into cohesive RPG mood tiers for loudness spread auditing."""
    if manifest_cat in ("battle", "war", "duel") or any(
        k in track_id for k in ("battle", "boss", "war_drums", "war_desperate", "duel")
    ):
        return "battle_war_duel"
    if manifest_cat in ("overworld", "minigame", "fanfare") or track_id in (
        "bgm_cinderpeak_forge",
        "bgm_imperial_palace",
        "bgm_malakor_theme",
    ):
        return "active_exploration"
    if manifest_cat == "dungeon" or "dungeon" in track_id:
        return "dungeon_tension"
    return "calm_town_story"


def classify_sfx(sfx_id: str, manifest_cat: str) -> str:
    """Classify each SFX into ui_foley, combat_magic, or stinger_fanfare."""
    if sfx_id in UI_FOLEY_IDS:
        return "ui_foley"
    if sfx_id in STINGER_FANFARE_IDS:
        return "stinger_fanfare"
    if manifest_cat == "progression" or any(
        k in sfx_id for k in ("victory", "level_up", "recruit", "chest", "upgrade", "chime", "bell")
    ):
        return "stinger_fanfare"
    if manifest_cat == "ui" or any(
        k in sfx_id for k in ("cursor", "confirm", "cancel", "page", "equip", "blip", "footstep", "menu")
    ):
        return "ui_foley"
    return "combat_magic"


def analyze_audio_file(args: tuple[str, Path, str]) -> dict[str, Any]:
    """Probe and decode an OGG file to float32 PCM and compute broadcast/game-audio metrics."""
    kind, path, manifest_cat = args
    aid = path.stem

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
    codec = str(st.get("codec_name", ""))
    sr = int(st.get("sample_rate") or 0)
    ch = int(st.get("channels") or 0)
    dur = float(st.get("duration") or info.get("format", {}).get("duration") or 0.0)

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
        str(max(sr, EXPECTED_SR)),
        "pipe:1",
    ]
    d = subprocess.run(dec_cmd, capture_output=True)
    if d.returncode != 0:
        raise RuntimeError(f"ffmpeg decode failed on {path}: {d.stderr.decode(errors='replace')}")
    raw = np.frombuffer(d.stdout, dtype="<f4")
    if raw.size == 0:
        raise RuntimeError(f"Decoded 0 samples from {path}")
    if not np.all(np.isfinite(raw)):
        raise RuntimeError(f"Non-finite samples in {path}")

    n_frames = raw.size // max(ch, 1)
    arr = raw[: n_frames * max(ch, 1)].reshape(n_frames, max(ch, 1)).astype(np.float64)

    rms_lin = float(np.sqrt(np.mean(arr * arr) + 1e-18))
    rms_dbfs = 20.0 * math.log10(max(rms_lin, 1e-12))
    peak_lin = float(np.max(np.abs(arr)))
    peak_dbfs = 20.0 * math.log10(max(peak_lin, 1e-12))
    crest_db = peak_dbfs - rms_dbfs
    dc_offset = float(np.max(np.abs(np.mean(arr, axis=0))))
    loop_seam = float(np.max(np.abs(arr[-1] - arr[0]))) if n_frames >= 2 else 0.0

    group = classify_bgm_mood(aid, manifest_cat) if kind == "bgm" else classify_sfx(aid, manifest_cat)

    return {
        "kind": kind,
        "id": aid,
        "path": str(path.relative_to(ROOT)),
        "manifest_category": manifest_cat,
        "group": group,
        "codec": codec,
        "sample_rate": sr,
        "channels": ch,
        "duration_s": round(dur, 3),
        "rms_dbfs": round(rms_dbfs, 2),
        "peak_dbfs": round(peak_dbfs, 2),
        "peak_linear": round(peak_lin, 4),
        "crest_db": round(crest_db, 2),
        "dc_offset": round(dc_offset, 6),
        "loop_seam": round(loop_seam, 4),
        "bytes": path.stat().st_size,
    }


def _range_str(vals: list[float], suffix: str = " dBFS") -> str:
    if not vals:
        return "n/a"
    return f"[{min(vals):6.2f} .. {max(vals):6.2f}]{suffix} (med {statistics.median(vals):6.2f})"


def run_audit(workers: int, json_out: Path | None = None, quiet_tables: bool = False) -> int:
    manifest: dict[str, Any] = {}
    if MANIFEST_PATH.exists():
        manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    m_bgm = manifest.get("bgm", {})
    m_sfx = manifest.get("sfx", {})

    bgm_files = sorted(BGM_DIR.glob("*.ogg"))
    sfx_files = sorted(SFX_DIR.glob("*.ogg"))

    errors: list[str] = []
    warnings: list[str] = []

    if len(bgm_files) != EXPECTED_BGM_COUNT:
        errors.append(f"Expected {EXPECTED_BGM_COUNT} BGM .ogg files, found {len(bgm_files)}")
    if len(sfx_files) != EXPECTED_SFX_COUNT:
        errors.append(f"Expected {EXPECTED_SFX_COUNT} SFX .ogg files, found {len(sfx_files)}")

    jobs: list[tuple[str, Path, str]] = [
        ("bgm", p, str(m_bgm.get(p.stem, {}).get("category", "unknown"))) for p in bgm_files
    ] + [
        ("sfx", p, str(m_sfx.get(p.stem, {}).get("category", "unknown"))) for p in sfx_files
    ]

    with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as ex:
        results = list(ex.map(analyze_audio_file, jobs))

    bgm_rows = [r for r in results if r["kind"] == "bgm"]
    sfx_rows = [r for r in results if r["kind"] == "sfx"]

    # Mood group medians for BGM
    bgm_by_mood: dict[str, list[dict[str, Any]]] = {}
    for r in bgm_rows:
        bgm_by_mood.setdefault(r["group"], []).append(r)
    bgm_mood_medians = {
        g: statistics.median([x["rms_dbfs"] for x in rows]) for g, rows in bgm_by_mood.items()
    }

    # SFX class grouping
    sfx_by_class: dict[str, list[dict[str, Any]]] = {
        "ui_foley": [],
        "combat_magic": [],
        "stinger_fanfare": [],
    }
    for r in sfx_rows:
        sfx_by_class.setdefault(r["group"], []).append(r)

    combat_rms_vals = [r["rms_dbfs"] for r in sfx_by_class["combat_magic"]]
    combat_median_rms = statistics.median(combat_rms_vals) if combat_rms_vals else -14.5

    # Per-file checks
    for r in bgm_rows:
        r_errs: list[str] = []
        r_warns: list[str] = []
        if r["codec"] != "vorbis":
            r_errs.append(f"codec={r['codec']} (expected vorbis)")
        if r["sample_rate"] != EXPECTED_SR:
            r_errs.append(f"sr={r['sample_rate']} (expected {EXPECTED_SR})")
        if r["channels"] != EXPECTED_CHANNELS:
            r_errs.append(f"ch={r['channels']} (expected {EXPECTED_CHANNELS})")
        if r["dc_offset"] > MAX_DC_OFFSET:
            r_errs.append(f"dc_offset={r['dc_offset']:.5f} > {MAX_DC_OFFSET}")
        if r["peak_dbfs"] > CLIP_PEAK_DBFS:
            r_errs.append(f"clipping peak={r['peak_dbfs']:.2f} dBFS > {CLIP_PEAK_DBFS}")
        if r["rms_dbfs"] < BGM_MIN_RMS_DBFS:
            r_errs.append(f"too quiet rms={r['rms_dbfs']:.2f} dBFS < {BGM_MIN_RMS_DBFS}")
        if r["rms_dbfs"] > BGM_MAX_RMS_DBFS:
            r_errs.append(f"too loud/fatiguing rms={r['rms_dbfs']:.2f} dBFS > {BGM_MAX_RMS_DBFS}")
        med = bgm_mood_medians[r["group"]]
        dev = abs(r["rms_dbfs"] - med)
        r["mood_dev_db"] = round(r["rms_dbfs"] - med, 2)
        if dev > BGM_MOOD_DEV_ERR_DB:
            r_errs.append(
                f"mood deviation {r['mood_dev_db']:+.2f} dB from {r['group']} median ({med:.2f}) > {BGM_MOOD_DEV_ERR_DB} dB"
            )
        elif dev > BGM_MOOD_DEV_WARN_DB:
            r_warns.append(
                f"mood deviation {r['mood_dev_db']:+.2f} dB from {r['group']} median ({med:.2f}) > {BGM_MOOD_DEV_WARN_DB} dB"
            )
        if r["loop_seam"] > BGM_MAX_LOOP_SEAM:
            r_errs.append(f"loop_seam={r['loop_seam']:.4f} > {BGM_MAX_LOOP_SEAM}")
        r["errors"] = r_errs
        r["warnings"] = r_warns
        for e in r_errs:
            errors.append(f"BGM {r['id']}: {e}")
        for w in r_warns:
            warnings.append(f"BGM {r['id']}: {w}")

    for r in sfx_rows:
        r_errs = []
        r_warns = []
        if r["codec"] != "vorbis":
            r_errs.append(f"codec={r['codec']} (expected vorbis)")
        if r["sample_rate"] != EXPECTED_SR:
            r_errs.append(f"sr={r['sample_rate']} (expected {EXPECTED_SR})")
        if r["channels"] != EXPECTED_CHANNELS:
            r_errs.append(f"ch={r['channels']} (expected {EXPECTED_CHANNELS})")
        if r["dc_offset"] > MAX_DC_OFFSET:
            r_errs.append(f"dc_offset={r['dc_offset']:.5f} > {MAX_DC_OFFSET}")

        if r["group"] == "ui_foley":
            if r["peak_dbfs"] > UI_MAX_PEAK_DBFS:
                r_errs.append(
                    f"UI peak={r['peak_dbfs']:.2f} dBFS > {UI_MAX_PEAK_DBFS:.1f} dBFS (harsh/fatiguing over 20h menus)"
                )
            if r["rms_dbfs"] < UI_MIN_RMS_DBFS:
                r_errs.append(f"UI rms={r['rms_dbfs']:.2f} dBFS < {UI_MIN_RMS_DBFS:.1f} dBFS")
            if r["rms_dbfs"] > UI_MAX_RMS_DBFS:
                r_errs.append(f"UI rms={r['rms_dbfs']:.2f} dBFS > {UI_MAX_RMS_DBFS:.1f} dBFS")
            if r["rms_dbfs"] > combat_median_rms:
                r_errs.append(
                    f"UI rms={r['rms_dbfs']:.2f} dBFS louder than combat impact median ({combat_median_rms:.2f} dBFS)"
                )
        else:
            # combat_magic or stinger_fanfare
            if r["peak_dbfs"] > CLIP_PEAK_DBFS:
                r_errs.append(f"clipping peak={r['peak_dbfs']:.2f} dBFS > {CLIP_PEAK_DBFS}")
            if r["rms_dbfs"] < IMPACT_MIN_RMS_DBFS:
                r_errs.append(f"buried under BGM rms={r['rms_dbfs']:.2f} dBFS < {IMPACT_MIN_RMS_DBFS}")
            if r["rms_dbfs"] > IMPACT_MAX_RMS_DBFS:
                r_errs.append(f"over-loud rms={r['rms_dbfs']:.2f} dBFS > {IMPACT_MAX_RMS_DBFS}")

        r["errors"] = r_errs
        r["warnings"] = r_warns
        for e in r_errs:
            errors.append(f"SFX {r['id']} ({r['group']}): {e}")
        for w in r_warns:
            warnings.append(f"SFX {r['id']} ({r['group']}): {w}")

    # Cross-group In-Context Mix Balance Checks
    ui_rms_vals = [r["rms_dbfs"] for r in sfx_by_class["ui_foley"]]
    stinger_rms_vals = [r["rms_dbfs"] for r in sfx_by_class["stinger_fanfare"]]
    bgm_calm_rms = [r["rms_dbfs"] for r in bgm_by_mood.get("calm_town_story", [])]
    bgm_battle_rms = [r["rms_dbfs"] for r in bgm_by_mood.get("battle_war_duel", [])]

    ui_med = statistics.median(ui_rms_vals) if ui_rms_vals else -16.0
    stinger_med = statistics.median(stinger_rms_vals) if stinger_rms_vals else -14.0
    calm_med = statistics.median(bgm_calm_rms) if bgm_calm_rms else -15.0
    battle_med = statistics.median(bgm_battle_rms) if bgm_battle_rms else -13.2

    # In-game effective medians (AudioManager defaults: BGM -4 dB, SFX -2 dB)
    eff_calm_bgm = calm_med + GAME_BGM_OFFSET_DB
    eff_battle_bgm = battle_med + GAME_BGM_OFFSET_DB
    eff_ui_sfx = ui_med + GAME_SFX_OFFSET_DB
    eff_combat_sfx = combat_median_rms + GAME_SFX_OFFSET_DB
    eff_stinger_sfx = stinger_med + GAME_SFX_OFFSET_DB

    if ui_med >= combat_median_rms:
        errors.append(
            f"Mix hierarchy inverted: UI Foley median ({ui_med:.2f} dBFS) >= Combat Impact median ({combat_median_rms:.2f} dBFS)"
        )
    if eff_combat_sfx - eff_battle_bgm < 0.0:
        errors.append(
            f"Combat SFX buried under Battle BGM in-game: eff Combat ({eff_combat_sfx:.2f}) < eff Battle BGM ({eff_battle_bgm:.2f})"
        )
    if eff_stinger_sfx - eff_calm_bgm < 1.5:
        warnings.append(
            f"Stingers barely above Town BGM in-game: eff Stinger ({eff_stinger_sfx:.2f}) vs eff Calm BGM ({eff_calm_bgm:.2f})"
        )

    # Print diagnostic tables
    if not quiet_tables:
        print("=" * 114)
        print("THE ASHEN BANNER — AUDIO LOUDNESS & IN-CONTEXT BGM-VS-SFX MIX AUDIT")
        print("=" * 114)

        print(f"\n[1] BGM TRACKS ({len(bgm_rows)} files)")
        print(
            f"{'Track ID':28s} {'Mood Group':19s} {'Dur':>6s} {'SR':>5s} {'Ch':>2s} "
            f"{'RMS dB':>7s} {'Pk dB':>6s} {'Crest':>6s} {'DC Off':>8s} {'Seam':>6s} {'Dev':>6s}  Status"
        )
        print("-" * 114)
        for r in bgm_rows:
            status = "OK" if not r["errors"] and not r["warnings"] else (
                "FAIL" if r["errors"] else "WARN"
            )
            print(
                f"{r['id']:28s} {r['group']:19s} {r['duration_s']:6.2f} {r['sample_rate']:5d} {r['channels']:2d} "
                f"{r['rms_dbfs']:7.2f} {r['peak_dbfs']:6.2f} {r['crest_db']:6.2f} "
                f"{r['dc_offset']:8.5f} {r['loop_seam']:6.4f} {r['mood_dev_db']:+6.2f}  {status}"
            )

        print(f"\n[2] SFX ASSETS ({len(sfx_rows)} files)")
        print(
            f"{'SFX ID':26s} {'Mix Class':16s} {'Cat':11s} {'Dur':>5s} {'SR':>5s} {'Ch':>2s} "
            f"{'RMS dB':>7s} {'Pk dB':>6s} {'Crest':>6s} {'DC Off':>8s}  Status"
        )
        print("-" * 114)
        for r in sfx_rows:
            status = "OK" if not r["errors"] and not r["warnings"] else (
                "FAIL" if r["errors"] else "WARN"
            )
            print(
                f"{r['id']:26s} {r['group']:16s} {r['manifest_category']:11s} {r['duration_s']:5.2f} "
                f"{r['sample_rate']:5d} {r['channels']:2d} {r['rms_dbfs']:7.2f} {r['peak_dbfs']:6.2f} "
                f"{r['crest_db']:6.2f} {r['dc_offset']:8.5f}  {status}"
            )

    print("\n" + "=" * 114)
    print("SUMMARY BY GROUP (RAW FILE LEVELS)")
    print("=" * 114)

    all_bgm_rms = [r["rms_dbfs"] for r in bgm_rows]
    all_bgm_pk = [r["peak_dbfs"] for r in bgm_rows]
    all_bgm_seam = [r["loop_seam"] for r in bgm_rows]
    print(
        f"  ALL BGM ({len(bgm_rows):2d})          RMS: {_range_str(all_bgm_rms)}  "
        f"Peak: {_range_str(all_bgm_pk)}  MaxSeam: {max(all_bgm_seam):.4f}"
    )
    for g in ("calm_town_story", "dungeon_tension", "active_exploration", "battle_war_duel"):
        rows = bgm_by_mood.get(g, [])
        if not rows:
            continue
        rs = [r["rms_dbfs"] for r in rows]
        ps = [r["peak_dbfs"] for r in rows]
        max_dev = max(abs(r["mood_dev_db"]) for r in rows)
        print(
            f"    - {g:18s} ({len(rows):2d}) RMS: {_range_str(rs)}  Peak: {_range_str(ps)}  MaxDev: {max_dev:.2f} dB"
        )

    for g, label in (
        ("ui_foley", "UI / Ambient Foley"),
        ("combat_magic", "Combat / Magic SFX"),
        ("stinger_fanfare", "Stingers / Fanfares"),
    ):
        rows = sfx_by_class.get(g, [])
        rs = [r["rms_dbfs"] for r in rows]
        ps = [r["peak_dbfs"] for r in rows]
        print(f"  {label:20s} ({len(rows):2d}) RMS: {_range_str(rs)}  Peak: {_range_str(ps)}")

    print("\n" + "=" * 114)
    print(f"IN-CONTEXT GAME MIX BALANCE (AudioManager.gd defaults: BGM {GAME_BGM_OFFSET_DB:+.1f} dB, SFX {GAME_SFX_OFFSET_DB:+.1f} dB)")
    print("=" * 114)
    print(f"  Calm/Town BGM effective median:      {eff_calm_bgm:6.2f} dBFS")
    print(f"  Battle/War BGM effective median:     {eff_battle_bgm:6.2f} dBFS  ({eff_battle_bgm - eff_calm_bgm:+.2f} dB lift in combat)")
    print(f"  UI Foley SFX effective median:       {eff_ui_sfx:6.2f} dBFS  ({eff_ui_sfx - eff_calm_bgm:+.2f} dB over Town BGM; {eff_ui_sfx - eff_combat_sfx:+.2f} dB vs Combat SFX)")
    print(f"  Combat/Magic SFX effective median:   {eff_combat_sfx:6.2f} dBFS  ({eff_combat_sfx - eff_battle_bgm:+.2f} dB punch over Battle BGM)")
    print(f"  Stinger/Fanfare SFX effective med:   {eff_stinger_sfx:6.2f} dBFS  ({eff_stinger_sfx - eff_calm_bgm:+.2f} dB over Town BGM)")

    max_dc = max((r["dc_offset"] for r in results), default=0.0)
    print(f"\n  Max DC offset across all 95 assets:  {max_dc:.6f} (limit <= {MAX_DC_OFFSET})")

    if warnings:
        print(f"\nWARNINGS ({len(warnings)}):")
        for w in warnings:
            print(f"  [WARN] {w}")
    if errors:
        print(f"\nERRORS ({len(errors)}):")
        for e in errors:
            print(f"  [FAIL] {e}")

    summary = {
        "bgm_count": len(bgm_rows),
        "sfx_count": len(sfx_rows),
        "errors": errors,
        "warnings": warnings,
        "bgm": bgm_rows,
        "sfx": sfx_rows,
        "in_context_db": {
            "calm_bgm": round(eff_calm_bgm, 2),
            "battle_bgm": round(eff_battle_bgm, 2),
            "ui_sfx": round(eff_ui_sfx, 2),
            "combat_sfx": round(eff_combat_sfx, 2),
            "stinger_sfx": round(eff_stinger_sfx, 2),
        },
    }
    if json_out is not None:
        json_out.parent.mkdir(parents=True, exist_ok=True)
        json_out.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

    print("\n" + "=" * 114)
    if errors or warnings:
        print(f"AUDIO MIX AUDIT FAILED: {len(errors)} error(s), {len(warnings)} warning(s).")
        return 1
    print(f"AUDIO MIX AUDIT PASSED: {len(bgm_rows)} BGM + {len(sfx_rows)} SFX — 0 errors, 0 warnings!")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Audit BGM & SFX loudness, headroom, seams, and mix balance.")
    ap.add_argument("--workers", type=int, default=min(16, os.cpu_count() or 4), help="Parallel decode workers")
    ap.add_argument("--json", type=Path, default=None, help="Optional path to write full JSON audit report")
    ap.add_argument("--summary-only", action="store_true", help="Suppress per-file tables and show summary only")
    args = ap.parse_args()
    return run_audit(workers=args.workers, json_out=args.json, quiet_tables=args.summary_only)


if __name__ == "__main__":
    sys.exit(main())
