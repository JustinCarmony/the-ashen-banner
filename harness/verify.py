#!/usr/bin/env python3
"""Master verification suite (L0 -> L5) for The Ashen Banner."""
import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOG_PATH = ROOT / "harness" / "run_log.jsonl"


def run_step(name: str, cmd: str | list[str]) -> tuple[bool, str]:
    t0 = time.time()
    use_shell = isinstance(cmd, str)
    p = subprocess.run(cmd, shell=use_shell, cwd=ROOT, capture_output=True, text=True)
    dt = round(time.time() - t0, 2)
    ok = p.returncode == 0
    out = (p.stdout + "\n" + p.stderr).strip()
    print(f"[{'PASS' if ok else 'FAIL'}] {name} ({dt}s)")
    if not ok:
        print(out[-2500:])
    with LOG_PATH.open("a") as f:
        f.write(json.dumps({"ts": int(time.time()), "event": "verify_step", "name": name, "ok": ok, "dt": dt}) + "\n")
    return ok, out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--full", action="store_true")
    ap.add_argument("--release", action="store_true")
    args = ap.parse_args()

    steps = [
        ("L0_build_dag", "python3 harness/graph_runner.py validate"),
        ("L1_game_graphs", "python3 harness/verify_game_graphs.py --check all"),
        ("L1b_narrative_integrity", "python3 harness/verify_narrative.py"),
        ("L1c_quests_unites_reachability", "python3 harness/verify_reachability.py"),
        ("L1d_dialogue_wiring", "python3 harness/verify_dialogue_wiring.py --strict"),
        ("L1e_data_cross_references", "python3 harness/verify_data_integrity.py"),
        ("L1f_gdscript_hygiene", "python3 harness/verify_gdscript_hygiene.py"),
    ]
    if (ROOT / "tests" / "TestRunner.tscn").exists():
        steps.append(("L2_godot_unit_and_playthrough", "godot --headless --path . res://tests/TestRunner.tscn -- --suite all"))
    if (ROOT / "tests" / "DeepRunner.tscn").exists():
        steps.append(("L2b_godot_deep_7000_stress", "godot --headless --path . res://tests/DeepRunner.tscn"))
    if (ROOT / "tests" / "CampaignRunner.tscn").exists():
        steps.append(("L2c_full_campaign_3_endings", "godot --headless --path . res://tests/CampaignRunner.tscn"))
    if (ROOT / "tests" / "MemoryAuditRunner.tscn").exists():
        steps.append(("L2d_scene_memory_audit", "godot --headless --path . res://tests/MemoryAuditRunner.tscn"))
    if (ROOT / "tests" / "UILayoutAuditRunner.tscn").exists():
        steps.append(("L2e_ui_layout_audit", "godot --headless --path . res://tests/UILayoutAuditRunner.tscn"))
    audio_mix_script = ROOT / "harness" / "audit_audio_mix.py"
    audio_mix_step: tuple[str, list[str]] | None = (
        ("L4b_audio_mix_balance", [sys.executable, str(audio_mix_script)])
        if audio_mix_script.exists()
        else None
    )
    if args.full or args.release:
        if (ROOT / "tools" / "art_pipeline.py").exists():
            steps.append(("L4_art_assets", "python3 tools/art_pipeline.py --verify"))
        if (ROOT / "tools" / "sprite_pipeline.py").exists():
            steps.append(("L4_sprite_tileset_assets", "python3 tools/sprite_pipeline.py --verify"))
        if (ROOT / "tools" / "audio_pipeline.py").exists():
            steps.append(("L4_audio_assets", "python3 tools/audio_pipeline.py --verify"))
        if audio_mix_step is not None:
            steps.append(audio_mix_step)
        if (ROOT / "tools" / "map_compiler.py").exists():
            steps.append(("L4_world_maps", "python3 tools/map_compiler.py --verify"))
        if (ROOT / "harness" / "balance_sim.py").exists():
            steps.append(("L3_balance_sim", "python3 harness/balance_sim.py --verify"))
    elif audio_mix_step is not None:
        steps.append(audio_mix_step)
    if args.release:
        steps.append(("L5_clock_24h", "python3 harness/clock.py --require-complete"))
        steps.append(("L5_macos_bundle", "test -s export_builds/TheAshenBanner-macOS.zip"))

    failures = 0
    for name, cmd in steps:
        ok, _ = run_step(name, cmd)
        if not ok:
            failures += 1
    print(f"\nVerification summary: {len(steps) - failures}/{len(steps)} passed.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
