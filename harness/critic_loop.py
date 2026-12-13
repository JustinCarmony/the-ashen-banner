#!/usr/bin/env python3
"""Tracks adversarial critic & polish cycles across the 24-hour run."""
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_PATH = ROOT / "harness" / "critic_cycles.json"


def load_state() -> dict:
    if STATE_PATH.exists():
        return json.loads(STATE_PATH.read_text())
    return {"cycles": []}


def save_state(data: dict) -> None:
    STATE_PATH.write_text(json.dumps(data, indent=2) + "\n")


def main() -> int:
    data = load_state()
    if "--status" in sys.argv or len(sys.argv) < 2:
        print(f"Critic/Polish cycles recorded: {len(data['cycles'])}")
        for c in data["cycles"][-10:]:
            print(f"  #{c['cycle']} [{c['domain']}] reviewer={c['reviewer']} score={c['score']}/10 fixed={c['fixed']}/{c['findings']} — {c['summary']}")
        return 0
    if sys.argv[1] == "record" and len(sys.argv) >= 7:
        entry = {
            "cycle": len(data["cycles"]) + 1,
            "ts": int(time.time()),
            "domain": sys.argv[2],
            "reviewer": sys.argv[3],
            "score": float(sys.argv[4]),
            "findings": int(sys.argv[5]),
            "fixed": int(sys.argv[6]),
            "summary": " ".join(sys.argv[7:]),
        }
        data["cycles"].append(entry)
        save_state(data)
        print(f"Recorded critic cycle #{entry['cycle']}: {entry['domain']} ({entry['score']}/10)")
        return 0
    print("Usage: critic_loop.py [--status | record <domain> <reviewer> <score> <findings> <fixed> <summary...>]")
    return 1


if __name__ == "__main__":
    sys.exit(main())
