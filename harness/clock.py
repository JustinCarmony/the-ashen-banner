#!/usr/bin/env python3
"""24-hour wall-clock tracker and pacing monitor for The Ashen Banner build harness."""
import json
import os
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EPOCH_FILE = ROOT / ".run_start_epoch"
TARGET_HOURS = 24.0
TARGET_SECONDS = int(TARGET_HOURS * 3600)


def get_start_epoch() -> int:
    if EPOCH_FILE.exists():
        return int(EPOCH_FILE.read_text().strip())
    now = int(time.time())
    EPOCH_FILE.write_text(f"{now}\n")
    return now


def status() -> dict:
    start = get_start_epoch()
    now = int(time.time())
    elapsed = max(0, now - start)
    remaining = max(0, TARGET_SECONDS - elapsed)
    return {
        "start_epoch": start,
        "now_epoch": now,
        "elapsed_seconds": elapsed,
        "elapsed_hours": round(elapsed / 3600.0, 3),
        "remaining_seconds": remaining,
        "remaining_hours": round(remaining / 3600.0, 3),
        "target_hours": TARGET_HOURS,
        "target_met": elapsed >= TARGET_SECONDS,
        "progress_pct": round(min(100.0, (elapsed / TARGET_SECONDS) * 100.0), 2),
    }


if __name__ == "__main__":
    info = status()
    if "--json" in sys.argv:
        print(json.dumps(info, indent=2))
    else:
        print(
            f"[CLOCK] Elapsed: {info['elapsed_hours']:.2f}h / {info['target_hours']:.0f}h "
            f"({info['progress_pct']:.1f}%) | Remaining: {info['remaining_hours']:.2f}h | "
            f"Target Met: {info['target_met']}"
        )
    if "--require-complete" in sys.argv and not info["target_met"]:
        sys.exit(2)
