#!/usr/bin/env python3
"""20-Hour Campaign Economy, XP Pacing, Blacksmith & Boss Curve Simulator for The Ashen Banner."""
import json
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def load(rel: str) -> dict:
    return json.loads((DATA / rel).read_text())


def main() -> int:
    maps = load("graphs/world_graph.json")["maps"]
    enemies = {e["id"]: e for e in load("combat/enemies.json")["enemies"]}
    encounters = load("combat/encounters.json")["encounters"]
    shops_doc = load("castle/shops.json")
    wars = load("army/war_battles.json")["war_battles"]
    stars = load("characters/stars_108.json")["stars"]
    items = {i["id"]: i for i in load("combat/items.json")["items"]}

    # Simulate 20-hour progression across all 34 maps sorted by recommended_level
    ordered_maps = sorted(maps, key=lambda m: int(m.get("recommended_level", 1)))
    rng = random.Random(108)
    party_lv = 1
    party_xp = 0
    potch = 600
    battles_fought = 0
    bosses_beaten = 0
    map_trace = []

    for m in ordered_maps:
        rec_lv = max(1, int(m.get("recommended_level", 1)))
        zone = m.get("encounter_zone") or ""
        if zone and zone in encounters:
            groups = encounters[zone].get("groups", [])
            # Simulate ~6-10 random battles while exploring each encounter map
            num_fights = rng.randint(6, 10)
            for _ in range(num_fights):
                grp = rng.choice(groups)
                eids = grp.get("enemies", [])
                g_xp = sum(int(enemies[eid].get("xp", 50)) for eid in eids if eid in enemies)
                g_potch = sum(int(enemies[eid].get("potch", 40)) for eid in eids if eid in enemies)
                avg_elv = max([int(enemies[eid].get("level", 1)) for eid in eids if eid in enemies] or [rec_lv])
                norm_xp = max(120.0, min(520.0, float(g_xp)))
                mult = (1.30 ** (avg_elv - party_lv)) if avg_elv >= party_lv else (0.55 ** (party_lv - avg_elv))
                mult = max(0.02, min(5.0, mult))
                party_xp += max(5, int(round(norm_xp * mult)))
                while party_xp >= 1000 and party_lv < 99:
                    party_xp -= 1000
                    party_lv += 1
                potch += g_potch
                battles_fought += 1
        map_trace.append({"map": m["id"], "rec_lv": rec_lv, "sim_lv": party_lv, "potch": potch})

    # Add boss & war battle rewards
    for e in enemies.values():
        if e.get("is_boss"):
            bosses_beaten += 1
            potch += int(e.get("potch", 500))
    for w in wars:
        potch += int(w.get("rewards", {}).get("potch", 2000))

    # Total cost to sharpen 6 main party weapons from Lv 1 -> Lv 16
    bs_tiers = shops_doc.get("blacksmith_curve", shops_doc.get("blacksmith_tiers", []))
    full_sharpen_1 = sum(int(t.get("cost_to_next", t.get("cost", 0)) or 0) for t in bs_tiers)
    full_sharpen_6 = full_sharpen_1 * 6

    # Check equipment pricing across Acts I-IV
    armor_prices = sorted(int(i.get("price", i.get("buy_price", 0))) for i in items.values() if i.get("category") in ("armor", "equipment", "helm", "shield", "accessory") and int(i.get("price", i.get("buy_price", 0))) > 0)
    top_gear_set_6 = sum(armor_prices[-4:]) * 6 if len(armor_prices) >= 4 else 0

    summary = {
        "battles_simulated": battles_fought,
        "bosses_included": bosses_beaten,
        "final_party_level": party_lv,
        "total_campaign_potch_earned": potch,
        "cost_sharpen_6_weapons_lv1_to_16": full_sharpen_6,
        "cost_top_gear_set_6_heroes": top_gear_set_6,
        "potch_surplus_ratio": round(potch / max(1, full_sharpen_6 + top_gear_set_6), 2),
        "level_curve_sample": map_trace[::6] + [map_trace[-1]],
    }
    print(json.dumps(summary, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
