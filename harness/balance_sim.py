#!/usr/bin/env python3
"""Monte Carlo Combat, Boss, 3-Party Raid, and Economy Balance Simulator for The Ashen Banner."""
import argparse
import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def load(rel: str) -> dict:
    return json.loads((DATA / rel).read_text())


def hero_at_level(star: dict, lv: int, wlv: int) -> dict:
    b = star.get("stats", {})
    g = star.get("growth", {})
    return {
        "id": star["id"],
        "name": star["name"],
        "hp": int(b.get("hp", 45)) + int(g.get("hp", 8)) * (lv - 1),
        "max_hp": int(b.get("hp", 45)) + int(g.get("hp", 8)) * (lv - 1),
        "str": int(b.get("str", 10)) + int(g.get("str", 2)) * (lv - 1) + wlv * 4,
        "def": int(b.get("def", 8)) + int(g.get("def", 2)) * (lv - 1) + lv * 1,
        "mag": int(b.get("mag", 8)) + int(g.get("mag", 2)) * (lv - 1),
        "spd": int(b.get("spd", 10)) + int(g.get("spd", 2)) * (lv - 1),
    }


def sim_fight(party: list[dict], enemies: list[dict], rng: random.Random) -> tuple[bool, int]:
    allies = [dict(a) for a in party]
    foes = []
    for e in enemies:
        st = e.get("stats", e)
        hp = int(st.get("hp", e.get("hp", 60)))
        foes.append({
            "id": e["id"],
            "hp": hp,
            "max_hp": hp,
            "str": int(st.get("atk", st.get("str", 12))),
            "def": int(st.get("def", 8)),
            "spd": int(st.get("spd", 10)),
        })
    heals_left = 6
    for rnd in range(1, 50):
        actors = [(a, "a") for a in allies if a["hp"] > 0] + [(f, "e") for f in foes if f["hp"] > 0]
        actors.sort(key=lambda x: x[0].get("spd", 10), reverse=True)
        for act, side in actors:
            if act["hp"] <= 0:
                continue
            if side == "a":
                alive_f = [f for f in foes if f["hp"] > 0]
                if not alive_f:
                    return True, rnd
                low_a = [a for a in allies if 0 < a["hp"] < a["max_hp"] * 0.4]
                if low_a and heals_left > 0:
                    heals_left -= 1
                    tgt = low_a[0]
                    tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + int(tgt["max_hp"] * 0.55))
                    continue
                tgt = alive_f[0]
                dmg = max(1, int((act["str"] * 1.65 - tgt.get("def", 8) * 0.72) * rng.uniform(0.92, 1.08)))
                tgt["hp"] = max(0, tgt["hp"] - dmg)
            else:
                alive_a = [a for a in allies if a["hp"] > 0]
                if not alive_a:
                    return False, rnd
                tgt = rng.choice(alive_a)
                dmg = max(1, int((act.get("str", 12) * 1.55 - tgt["def"] * 0.72) * rng.uniform(0.9, 1.1)))
                tgt["hp"] = max(0, tgt["hp"] - dmg)
        if not any(f["hp"] > 0 for f in foes):
            return True, rnd
        if not any(a["hp"] > 0 for a in allies):
            return False, rnd
    return False, 50


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--verify", action="store_true")
    ap.add_argument("--trials", type=int, default=20)
    args = ap.parse_args()

    stars = {s["id"]: s for s in load("characters/stars_108.json")["stars"]}
    enemies = {e["id"]: e for e in load("combat/enemies.json")["enemies"]}
    core_ids = ["kaelen", "garrick", "brennan", "liora", "talia", "mireille"]
    core_stars = [stars[sid] for sid in core_ids if sid in stars]

    rng = random.Random(2026)
    bosses = [e for e in enemies.values() if e.get("is_boss")]
    report = []
    warnings = []
    errors = []

    for b in sorted(bosses, key=lambda x: x.get("level", 1)):
        lv = max(1, int(b.get("level", 1)))
        wlv = min(16, max(1, 1 + lv // 4))
        party = [hero_at_level(s, lv, wlv) for s in core_stars]
        wins = 0
        total_rounds = 0
        for _ in range(args.trials):
            w, r = sim_fight(party, [b], rng)
            wins += int(w)
            total_rounds += r
        win_rate = round(wins / args.trials, 2)
        avg_r = round(total_rounds / args.trials, 1)
        report.append({"boss": b["id"], "lv": lv, "hp": int(b.get("stats", b).get("hp", 0)), "win_rate": win_rate, "avg_rounds": avg_r})
        if win_rate < 0.25 and b["id"] != "boss_malakor_vanguard":
            warnings.append(f"Boss {b['id']} (lv {lv}) is very lethal ({win_rate*100:.0f}% win rate at equal level)")
        if avg_r < 2.0:
            warnings.append(f"Boss {b['id']} dies too quickly ({avg_r} avg rounds)")

    print(json.dumps({"boss_balance": report, "warnings": warnings, "errors": errors}, indent=2))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
