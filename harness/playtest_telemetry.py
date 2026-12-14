#!/usr/bin/env python3
"""20-Hour Content, Playtime Budget & Economy Telemetry Auditor for The Ashen Banner.

Combines:
  1. Deterministic 34-map XP curve, random-encounter, boss, war & Potch economy simulation
     (preserving `final_party_level` ~59 and balanced Potch surplus ratio).
  2. Dynamic content inventory & word-count audit directly from `data/` JSON files.
  3. Data-driven 20-Hour Playtime Budget Breakdown across three player profiles:
       - Critical Path (~16-18h)
       - Standard Thorough (~22-26h)
       - 100% Completionist (~35-42h)
  4. Economy & pacing validation checks (non-zero exit only on regression).
"""
from __future__ import annotations

import argparse
import json
import random
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

# Narrative pacing constants (classic Suikoden-style JRPG reading + dialogue UI cadence)
NARRATIVE_WPM = 180.0
ARENA_TRIAL_TIERS = 4  # Bronze, Silver, Gold, Sovereign Boss Rush Trials


def load_json(rel: str) -> Any:
    return json.loads((DATA / rel).read_text(encoding="utf-8"))


def _count_dialogue_words() -> dict[str, Any]:
    """Dynamically audit all dialogue JSON files under data/dialogue/."""
    by_category: dict[str, dict[str, int]] = {}
    for path in sorted((DATA / "dialogue").rglob("*.json")):
        cat = path.relative_to(DATA / "dialogue").parts[0]
        doc = json.loads(path.read_text(encoding="utf-8"))
        scenes = doc.get("scenes", doc.get("dialogues", []))
        if isinstance(scenes, dict):
            scenes = list(scenes.values())
        words = 0
        lines = 0
        for sc in scenes:
            sc_lines = sc.get("lines", [])
            lines += len(sc_lines)
            for ln in sc_lines:
                words += len(str(ln.get("text", "")).split())
        bucket = by_category.setdefault(cat, {"scenes": 0, "lines": 0, "words": 0})
        bucket["scenes"] += len(scenes)
        bucket["lines"] += lines
        bucket["words"] += words

    total_scenes = sum(v["scenes"] for v in by_category.values())
    total_lines = sum(v["lines"] for v in by_category.values())
    total_words = sum(v["words"] for v in by_category.values())
    return {
        "by_category": by_category,
        "total_scenes": total_scenes,
        "total_lines": total_lines,
        "total_words": total_words,
    }


def _audit_world_maps() -> dict[str, int]:
    """Dynamically count maps, dungeon rune puzzles, monument plaques & treasure chests."""
    map_files = sorted((DATA / "world" / "maps").glob("*.json"))
    puzzles = 0
    plaques = 0
    chests = 0
    for mp in map_files:
        doc = json.loads(mp.read_text(encoding="utf-8"))
        puzzles += len(doc.get("puzzles", []))
        plaques += len(doc.get("plaques", []))
        chests += len(doc.get("chests", []))
    return {
        "maps": len(map_files),
        "dungeon_rune_puzzles": puzzles,
        "monument_plaques": plaques,
        "treasure_chests": chests,
    }


def _audit_content_inventory(
    enemies: dict[str, dict[str, Any]],
    wars: list[dict[str, Any]],
    stars: list[dict[str, Any]],
) -> dict[str, Any]:
    """Collect dynamic counts & lore word totals across every Fortress & world pillar."""
    dlg = _count_dialogue_words()
    world_stats = _audit_world_maps()

    duels = load_json("duels/duels.json").get("duels", [])
    side_quests = load_json("quests/side_quests.json").get("side_quests", [])
    side_quest_stages = sum(len(q.get("stages", [])) for q in side_quests)
    monster_hunts = load_json("quests/monster_hunts.json").get("hunts", [])
    caravan_missions = load_json("castle/caravan_missions.json").get("missions", [])
    crafting_recipes = load_json("castle/crafting_recipes.json").get("recipes", [])
    cooking_rivals = load_json("castle/cooking_rivals.json").get("rivals", [])
    cooking_recipes = load_json("castle/cooking_recipes.json").get("recipes", [])
    fishing_doc = load_json("castle/fishing_species.json")
    fishing_species = fishing_doc.get("species", [])
    fishing_spots = fishing_doc.get("spots", [])
    theater_plays = load_json("castle/theater_plays.json").get("plays", [])
    suggestion_box = load_json("castle/suggestion_box.json").get("letters", [])
    old_books = load_json("lore/old_books.json").get("books", [])
    world_codex = load_json("lore/world_codex.json").get("entries", [])
    runes = load_json("combat/runes.json").get("runes", [])
    unites_base = load_json("combat/unite_attacks.json").get("unite_attacks", [])
    unites_ext = load_json("combat/unite_attacks_extended.json").get("unite_attacks", [])

    # Supplemental lore & letter word counts
    old_books_words = sum(len(str(pg).split()) for b in old_books for pg in b.get("pages", []))
    codex_words = sum(len(str(c.get("body", "")).split()) for c in world_codex)
    letters_words = sum(
        len(str(lt.get("body", "")).split()) + len(str(lt.get("kaelen_reply_note", "")).split())
        for lt in suggestion_box
    )
    lore_words = old_books_words + codex_words + letters_words

    # Fortress economy supplements
    bounties_potch_total = sum(int(h.get("potch_reward", h.get("reward_potch", 0))) for h in monster_hunts)
    dispatches_base_potch = sum(int(m.get("potch_reward", 0)) for m in caravan_missions)
    dispatches_affinity_potch = sum(
        int(m.get("potch_reward", 0)) + int(round(int(m.get("potch_reward", 0)) * 0.35))
        for m in caravan_missions
    )
    crafting_potch_total = sum(int(r.get("potch_cost", 0)) for r in crafting_recipes)

    boss_count = sum(1 for e in enemies.values() if e.get("is_boss"))
    bonds_count = dlg["by_category"].get("bonds", {}).get("scenes", 0)
    theater_beats = sum(len(p.get("script_beats", [])) for p in theater_plays)

    return {
        "dialogue": dlg,
        "lore_and_letters_words": {
            "old_books_words": old_books_words,
            "world_codex_words": codex_words,
            "suggestion_box_words": letters_words,
            "total_lore_words": lore_words,
            "grand_total_authored_words": dlg["total_words"] + lore_words,
        },
        "world": world_stats,
        "combat_and_setpieces": {
            "enemy_species": len(enemies),
            "major_bosses": boss_count,
            "three_party_night_raid": 1,
            "duels": len(duels),
            "tactical_army_battles": len(wars),
            "runes": len(runes),
            "unite_attacks": len(unites_base) + len(unites_ext),
        },
        "fortress_alabaster_pillars": {
            "stars_of_destiny": len(stars),
            "companion_bonds": bonds_count,
            "side_quests": len(side_quests),
            "side_quest_stages": side_quest_stages,
            "bounty_hunts": len(monster_hunts),
            "expedition_dispatches": len(caravan_missions),
            "crafting_recipes": len(crafting_recipes),
            "cooking_rivals": len(cooking_rivals),
            "cooking_recipes": len(cooking_recipes),
            "fishing_species": len(fishing_species),
            "fishing_spots": len(fishing_spots),
            "theater_plays": len(theater_plays),
            "theater_beats": theater_beats,
            "arena_boss_rush_trials": ARENA_TRIAL_TIERS,
            "suggestion_box_letters": len(suggestion_box),
            "old_books": len(old_books),
            "world_codex_scrolls": len(world_codex),
        },
        "fortress_economy": {
            "bounty_hunts_total_potch": bounties_potch_total,
            "dispatches_base_total_potch": dispatches_base_potch,
            "dispatches_affinity35_total_potch": dispatches_affinity_potch,
            "crafting_18_total_potch_cost": crafting_potch_total,
        },
    }


def _mins_to_hrs(mins: float) -> float:
    return round(mins / 60.0, 2)


def _compute_playtime_budget(inv: dict[str, Any], battles_simulated: int) -> dict[str, Any]:
    """Compute data-driven playtime budgets (Critical Path, Standard Thorough, 100% Completionist)."""
    dlg_cat = inv["dialogue"]["by_category"]
    main_w = dlg_cat.get("main_story", {}).get("words", 0)
    rec_w = dlg_cat.get("recruits", {}).get("words", 0)
    bond_w = dlg_cat.get("bonds", {}).get("words", 0)
    banter_w = dlg_cat.get("castle_banter", {}).get("words", 0)
    lore_w = inv["lore_and_letters_words"]["total_lore_words"]

    world = inv["world"]
    n_maps = world["maps"]
    n_puzzles = world["dungeon_rune_puzzles"]
    n_plaques = world["monument_plaques"]

    combat = inv["combat_and_setpieces"]
    n_bosses = combat["major_bosses"]
    n_duels = combat["duels"]
    n_wars = combat["tactical_army_battles"]

    fp = inv["fortress_alabaster_pillars"]
    n_stars = fp["stars_of_destiny"]
    n_bonds = fp["companion_bonds"]
    n_sq_stages = fp["side_quest_stages"]
    n_bounties = fp["bounty_hunts"]
    n_dispatches = fp["expedition_dispatches"]
    n_crafts = fp["crafting_recipes"]
    n_rivals = fp["cooking_rivals"]
    n_fish = fp["fishing_species"]
    n_plays = fp["theater_plays"]
    n_arena = fp["arena_boss_rush_trials"]
    n_letters = fp["suggestion_box_letters"]
    n_books = fp["old_books"]
    n_codex = fp["world_codex_scrolls"]

    # Helper to compute one profile in minutes across the 4 macro buckets
    def build_profile(
        *,
        # Narrative word engagement shares
        rec_word_share: float,
        bond_word_share: float,
        banter_word_share: float,
        lore_word_share: float,
        # Exploration rates
        map_share: float,
        min_per_map: float,
        puzzle_share: float,
        min_per_puzzle: float,
        plaque_share: float,
        min_per_plaque: float,
        # Combat / Setpieces
        encounter_mult: float,
        min_per_encounter: float,
        boss_share: float,
        min_per_boss: float,
        raid_mins: float,
        duel_share: float,
        min_per_duel: float,
        min_per_war: float,
        # Fortress Pillars (gameplay/travel/management beyond raw dialogue reading)
        star_share: float,
        min_per_star_errand: float,
        bond_visit_share: float,
        min_per_bond_visit: float,
        sq_stage_share: float,
        min_per_sq_stage: float,
        bounty_share: float,
        min_per_bounty: float,
        dispatch_share: float,
        min_per_dispatch: float,
        craft_share: float,
        base_forge_gear_mins: float,
        min_per_craft: float,
        rival_share: float,
        min_per_rival: float,
        fish_share: float,
        min_per_fish: float,
        play_share: float,
        min_per_play: float,
        arena_share: float,
        min_per_arena: float,
        archive_browse_mins: float,
    ) -> dict[str, Any]:
        words_read = int(
            round(
                main_w
                + rec_w * rec_word_share
                + bond_w * bond_word_share
                + banter_w * banter_word_share
                + lore_w * lore_word_share
            )
        )
        narrative_mins = words_read / NARRATIVE_WPM

        exploration_mins = (
            (n_maps * map_share) * min_per_map
            + (n_puzzles * puzzle_share) * min_per_puzzle
            + (n_plaques * plaque_share) * min_per_plaque
        )

        enc_mins = (battles_simulated * encounter_mult) * min_per_encounter
        boss_raid_mins = (n_bosses * boss_share) * min_per_boss + raid_mins
        duel_mins = (n_duels * duel_share) * min_per_duel
        war_mins = n_wars * min_per_war
        combat_setpieces_mins = enc_mins + boss_raid_mins + duel_mins + war_mins

        fortress_pillars_mins = (
            (n_stars * star_share) * min_per_star_errand
            + (n_bonds * bond_visit_share) * min_per_bond_visit
            + (n_sq_stages * sq_stage_share) * min_per_sq_stage
            + (n_bounties * bounty_share) * min_per_bounty
            + (n_dispatches * dispatch_share) * min_per_dispatch
            + base_forge_gear_mins
            + (n_crafts * craft_share) * min_per_craft
            + (n_rivals * rival_share) * min_per_rival
            + (n_fish * fish_share) * min_per_fish
            + (n_plays * play_share) * min_per_play
            + (n_arena * arena_share) * min_per_arena
            + archive_browse_mins
        )

        total_mins = narrative_mins + exploration_mins + combat_setpieces_mins + fortress_pillars_mins
        return {
            "total_hours": _mins_to_hrs(total_mins),
            "words_read_est": words_read,
            "breakdown_hours": {
                "narrative_and_cutscenes": _mins_to_hrs(narrative_mins),
                "exploration_puzzles_plaques": _mins_to_hrs(exploration_mins),
                "combat_bosses_raid_duels_wars": _mins_to_hrs(combat_setpieces_mins),
                "fortress_alabaster_pillars": _mins_to_hrs(fortress_pillars_mins),
            },
            "combat_sub_breakdown_hours": {
                "random_encounters": _mins_to_hrs(enc_mins),
                "major_bosses_and_3party_raid": _mins_to_hrs(boss_raid_mins),
                "duels": _mins_to_hrs(duel_mins),
                "tactical_army_battles": _mins_to_hrs(war_mins),
            },
        }

    # 1. Critical Path (~16-18h): Main story + core Stars, primary dungeons/bosses/raid/wars/duels, light HQ prep
    critical = build_profile(
        rec_word_share=0.38,
        bond_word_share=0.16,
        banter_word_share=0.25,
        lore_word_share=0.15,
        map_share=0.82,
        min_per_map=4.4,
        puzzle_share=0.55,
        min_per_puzzle=3.5,
        plaque_share=0.35,
        min_per_plaque=0.75,
        encounter_mult=0.72,
        min_per_encounter=1.35,
        boss_share=0.85,
        min_per_boss=5.5,
        raid_mins=25.0,
        duel_share=0.86,
        min_per_duel=4.0,
        min_per_war=8.5,
        star_share=0.45,
        min_per_star_errand=1.0,
        bond_visit_share=0.18,
        min_per_bond_visit=0.4,
        sq_stage_share=0.22,
        min_per_sq_stage=1.8,
        bounty_share=0.25,
        min_per_bounty=5.0,
        dispatch_share=0.25,
        min_per_dispatch=1.5,
        craft_share=0.22,
        base_forge_gear_mins=24.0,
        min_per_craft=1.5,
        rival_share=0.17,
        min_per_rival=6.0,
        fish_share=0.125,
        min_per_fish=2.0,
        play_share=0.0,
        min_per_play=7.5,
        arena_share=0.25,
        min_per_arena=9.0,
        archive_browse_mins=6.0,
    )

    # 2. Standard Thorough (~22-26h): Rich exploration, ~72-78 Stars, ~45-50% side quests, HQ activities & bonds
    standard = build_profile(
        rec_word_share=0.68,
        bond_word_share=0.30,
        banter_word_share=0.45,
        lore_word_share=0.35,
        map_share=1.0,
        min_per_map=5.0,
        puzzle_share=0.75,
        min_per_puzzle=4.0,
        plaque_share=0.65,
        min_per_plaque=0.8,
        encounter_mult=0.95,
        min_per_encounter=1.35,
        boss_share=0.95,
        min_per_boss=5.5,
        raid_mins=25.0,
        duel_share=1.0,
        min_per_duel=4.0,
        min_per_war=9.5,
        star_share=0.72,
        min_per_star_errand=1.0,
        bond_visit_share=0.30,
        min_per_bond_visit=0.45,
        sq_stage_share=0.45,
        min_per_sq_stage=1.8,
        bounty_share=0.50,
        min_per_bounty=5.5,
        dispatch_share=0.50,
        min_per_dispatch=1.75,
        craft_share=0.50,
        base_forge_gear_mins=30.0,
        min_per_craft=1.8,
        rival_share=0.50,
        min_per_rival=6.0,
        fish_share=0.44,
        min_per_fish=2.5,
        play_share=0.50,
        min_per_play=7.5,
        arena_share=0.50,
        min_per_arena=10.0,
        archive_browse_mins=12.0,
    )

    # 3. 100% Completionist (~35-42h): All 15 Mastery Pillars, 108/108 Stars & Bonds, full script + lore
    completionist = build_profile(
        rec_word_share=1.0,
        bond_word_share=1.0,
        banter_word_share=1.0,
        lore_word_share=1.0,
        map_share=1.0,
        min_per_map=6.8,
        puzzle_share=1.0,
        min_per_puzzle=4.5,
        plaque_share=1.0,
        min_per_plaque=1.0,
        encounter_mult=1.30,
        min_per_encounter=1.35,
        boss_share=1.0,
        min_per_boss=6.0,
        raid_mins=30.0,
        duel_share=1.0,
        min_per_duel=4.5,
        min_per_war=10.5,
        star_share=1.0,
        min_per_star_errand=1.20,
        bond_visit_share=1.0,
        min_per_bond_visit=0.50,
        sq_stage_share=1.0,
        min_per_sq_stage=2.0,
        bounty_share=1.0,
        min_per_bounty=6.0,
        dispatch_share=1.0,
        min_per_dispatch=2.0,
        craft_share=1.0,
        base_forge_gear_mins=42.0,
        min_per_craft=2.0,
        rival_share=1.0,
        min_per_rival=6.5,
        fish_share=1.0,
        min_per_fish=3.5,
        play_share=1.0,
        min_per_play=8.0,
        arena_share=1.0,
        min_per_arena=12.0,
        archive_browse_mins=float(n_letters * 0.25 + n_books * 0.6 + n_codex * 0.6),
    )

    dialogue_100pct_hours = round(inv["dialogue"]["total_words"] / (NARRATIVE_WPM * 60.0), 2)

    return {
        "reading_pace_wpm": NARRATIVE_WPM,
        "dialogue_script_100pct_reading_hours": dialogue_100pct_hours,
        "critical_path_hours": critical["total_hours"],
        "standard_thorough_hours": standard["total_hours"],
        "completionist_100pct_hours": completionist["total_hours"],
        "profiles": {
            "critical_path": critical,
            "standard_thorough": standard,
            "completionist_100pct": completionist,
        },
    }


def _print_human_summary(report: dict[str, Any]) -> None:
    pb = report["playtime_budget_hours"]
    inv = report["content_inventory"]
    fe = inv["fortress_economy"]
    val = report["validation"]
    print("=" * 74)
    print("  THE ASHEN BANNER — 20-HOUR CONTENT, PLAYTIME & ECONOMY TELEMETRY")
    print("=" * 74)
    print(f"  Dialogue Script       : {inv['dialogue']['total_words']:,} words ({inv['dialogue']['total_scenes']} scenes, {inv['dialogue']['total_lines']:,} lines)")
    print(f"  Lore & Letters        : {inv['lore_and_letters_words']['total_lore_words']:,} words (12 Books + 12 Codex + 48 Letters)")
    print(f"  Grand Total Authored  : {inv['lore_and_letters_words']['grand_total_authored_words']:,} words (@ {pb['reading_pace_wpm']:.0f} WPM -> {pb['dialogue_script_100pct_reading_hours']:.2f}h dialogue)")
    print("-" * 74)
    print(f"  Critical Path Est.    : {pb['critical_path_hours']:.2f} hours (target 16-18h)")
    print(f"  Standard Thorough Est.: {pb['standard_thorough_hours']:.2f} hours (target 22-26h)")
    print(f"  100% Completionist    : {pb['completionist_100pct_hours']:.2f} hours (target 35-42h)")
    print("-" * 74)
    print(f"  Simulated Battles     : {report['battles_simulated']} random + {report['bosses_included']} bosses -> Final Party Lv {report['final_party_level']}")
    print(f"  Core Potch Earned     : {report['total_campaign_potch_earned']:,} (Sharpen 6x Lv16: {report['cost_sharpen_6_weapons_lv1_to_16']:,} | Top Gear 6x: {report['cost_top_gear_set_6_heroes']:,})")
    print(f"  Core Potch Ratio      : {report['potch_surplus_ratio']}x | +Bounties {fe['bounty_hunts_total_potch']:,} | +Dispatches(+35%) {fe['dispatches_affinity35_total_potch']:,} | -18 Crafts {fe['crafting_18_total_potch_cost']:,}")
    print(f"  Validation Status     : {'PASS' if val['all_passed'] else 'FAIL'} ({len(val['checks'])} checks)")
    print("=" * 74)


def main() -> int:
    ap = argparse.ArgumentParser(description="20-Hour Content, Playtime & Economy Telemetry Auditor")
    ap.add_argument("--summary", action="store_true", help="Print a human-readable table instead of JSON")
    args = ap.parse_args()

    maps = load_json("graphs/world_graph.json")["maps"]
    enemies = {e["id"]: e for e in load_json("combat/enemies.json")["enemies"]}
    encounters = load_json("combat/encounters.json")["encounters"]
    shops_doc = load_json("castle/shops.json")
    wars = load_json("army/war_battles.json")["war_battles"]
    stars = load_json("characters/stars_108.json")["stars"]
    items = {i["id"]: i for i in load_json("combat/items.json")["items"]}

    # Preserve exact deterministic 20-hour combat/XP/Potch progression across all 34 maps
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
    armor_prices = sorted(
        int(i.get("price", i.get("buy_price", 0)))
        for i in items.values()
        if i.get("category") in ("armor", "equipment", "helm", "shield", "accessory")
        and int(i.get("price", i.get("buy_price", 0))) > 0
    )
    top_gear_set_6 = sum(armor_prices[-4:]) * 6 if len(armor_prices) >= 4 else 0
    core_potch_ratio = round(potch / max(1, full_sharpen_6 + top_gear_set_6), 2)

    # Audit full repo content inventory & compute 20-Hour Playtime Budget
    inventory = _audit_content_inventory(enemies, wars, stars)
    playtime_budget = _compute_playtime_budget(inventory, battles_fought)

    fe = inventory["fortress_economy"]
    completionist_potch_earned = potch + fe["bounty_hunts_total_potch"] + fe["dispatches_affinity35_total_potch"]
    completionist_potch_sinks = full_sharpen_6 + top_gear_set_6 + fe["crafting_18_total_potch_cost"]
    completionist_potch_ratio = round(completionist_potch_earned / max(1, completionist_potch_sinks), 2)

    # Validation checks across XP curve, Potch balance & 20-hour playtime targets
    checks = {
        "xp_final_level_in_range_55_65": 55 <= party_lv <= 65,
        "core_potch_ratio_balanced_1.0_to_1.6": 1.0 <= core_potch_ratio <= 1.6,
        "completionist_potch_ratio_balanced_1.0_to_1.8": 1.0 <= completionist_potch_ratio <= 1.8,
        "dialogue_words_gte_145848": inventory["dialogue"]["total_words"] >= 145848,
        "maps_34_puzzles_11_plaques_14": (
            inventory["world"]["maps"] == 34
            and inventory["world"]["dungeon_rune_puzzles"] == 11
            and inventory["world"]["monument_plaques"] == 14
        ),
        "fortress_pillars_complete": (
            inventory["fortress_alabaster_pillars"]["stars_of_destiny"] == 108
            and inventory["fortress_alabaster_pillars"]["companion_bonds"] == 108
            and inventory["fortress_alabaster_pillars"]["side_quests"] == 24
            and inventory["fortress_alabaster_pillars"]["side_quest_stages"] == 85
            and inventory["fortress_alabaster_pillars"]["bounty_hunts"] == 12
            and inventory["fortress_alabaster_pillars"]["expedition_dispatches"] == 12
            and inventory["fortress_alabaster_pillars"]["crafting_recipes"] == 18
            and inventory["fortress_alabaster_pillars"]["cooking_rivals"] == 6
            and inventory["fortress_alabaster_pillars"]["fishing_species"] == 16
            and inventory["fortress_alabaster_pillars"]["theater_plays"] == 4
            and inventory["fortress_alabaster_pillars"]["arena_boss_rush_trials"] == 4
            and inventory["fortress_alabaster_pillars"]["suggestion_box_letters"] == 48
            and inventory["fortress_alabaster_pillars"]["old_books"] == 12
            and inventory["fortress_alabaster_pillars"]["world_codex_scrolls"] == 12
        ),
        "critical_path_in_16_to_18h": 16.0 <= playtime_budget["critical_path_hours"] <= 18.0,
        "standard_thorough_in_22_to_26h": 22.0 <= playtime_budget["standard_thorough_hours"] <= 26.0,
        "completionist_in_35_to_42h": 35.0 <= playtime_budget["completionist_100pct_hours"] <= 42.0,
    }
    all_passed = all(checks.values())

    report = {
        # Legacy top-level keys preserved verbatim for downstream compatibility
        "battles_simulated": battles_fought,
        "bosses_included": bosses_beaten,
        "final_party_level": party_lv,
        "total_campaign_potch_earned": potch,
        "cost_sharpen_6_weapons_lv1_to_16": full_sharpen_6,
        "cost_top_gear_set_6_heroes": top_gear_set_6,
        "potch_surplus_ratio": core_potch_ratio,
        "completionist_potch_earned": completionist_potch_earned,
        "completionist_potch_sinks": completionist_potch_sinks,
        "completionist_potch_surplus_ratio": completionist_potch_ratio,
        "level_curve_sample": map_trace[::6] + [map_trace[-1]],
        # Comprehensive 20-Hour Content & Playtime Budget Telemetry
        "content_inventory": inventory,
        "playtime_budget_hours": playtime_budget,
        "validation": {
            "all_passed": all_passed,
            "checks": checks,
        },
    }

    if args.summary:
        _print_human_summary(report)
    else:
        print(json.dumps(report, indent=2))
    return 0 if all_passed else 1


if __name__ == "__main__":
    sys.exit(main())
