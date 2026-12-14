#!/usr/bin/env python3
"""Multi-Difficulty Monte Carlo Combat, 3-Party Raid, Boss & Army War Balance Simulator for The Ashen Banner."""
from __future__ import annotations

import argparse
import json
import random
import sys
from collections import deque
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

DIFFICULTIES: tuple[str, ...] = ("story", "classic", "tactician")
DIFFICULTY_MULTS: dict[str, float] = {
    "story": 0.72,
    "classic": 1.00,
    "tactician": 1.28,
}

# Mirrors src/core/ArmyEngine.gd exactly
TERRAIN_DATA: dict[str, dict[str, int]] = {
    "plain": {"move_cost": 1, "def_bonus": 0},
    "forest": {"move_cost": 2, "def_bonus": 3},
    "hill": {"move_cost": 2, "def_bonus": 4},
    "bridge": {"move_cost": 1, "def_bonus": 1},
    "fort": {"move_cost": 1, "def_bonus": 6},
    "river": {"move_cost": 99, "def_bonus": 0},
    "mountain": {"move_cost": 99, "def_bonus": 5},
    "wall": {"move_cost": 99, "def_bonus": 8},
}

MATCHUP_BONUS: dict[str, float] = {
    "cavalry:archer": 1.35,
    "archer:mage": 1.30,
    "mage:infantry": 1.35,
    "infantry:cavalry": 1.30,
}

ACT_EXPECTED_STARS: dict[int, int] = {
    1: 18,
    2: 45,
    3: 75,
    4: 100,
}

CORE_SQUAD_1: list[str] = ["kaelen", "garrick", "brennan", "liora", "talia", "mireille"]
RAID_SQUAD_2: list[str] = ["torin", "isolde", "cedric", "vesper", "nyx", "seraphina"]
RAID_SQUAD_3: list[str] = ["roderick", "fenris", "calista_solano", "aeliana", "orion", "magdalena"]

SUPPORT_WAR_RUNES: set[str] = {"healing_wind", "shield_wall", "ember_rally"}
EXTENDED_RANGE_WAR_RUNES: set[str] = {"fire_spear", "lightning_volley", "imperial_barrage"}


def load(rel: str) -> dict[str, Any]:
    return json.loads((DATA / rel).read_text())


def hero_at_level(star: dict[str, Any], lv: int, wlv: int, slot: int = 0) -> dict[str, Any]:
    """Build a level-appropriate combatant mirroring GameState.get_character_stats + baseline armor."""
    b = star.get("stats", {})
    g = star.get("growth", {})
    # Baseline armor progression (+1 DEF, +0.8 MDEF per level) matching GameState + shop gear
    gear_def = lv
    gear_mdef = int(lv * 0.8)

    max_hp = int(b.get("hp", 45)) + int(g.get("hp", 8)) * (lv - 1)
    str_v = int(b.get("str", 10)) + int(g.get("str", 2)) * (lv - 1) + wlv * 4
    def_v = int(b.get("def", 8)) + int(g.get("def", 2)) * (lv - 1) + gear_def
    mag_v = int(b.get("mag", 8)) + int(g.get("mag", 2)) * (lv - 1)
    mdef_v = int(b.get("mdef", 8)) + int(g.get("mdef", 2)) * (lv - 1) + gear_mdef
    spd_v = int(b.get("spd", 10)) + int(g.get("spd", 2)) * (lv - 1)
    skl_v = int(b.get("skl", 10)) + int(g.get("skl", 2)) * (lv - 1)
    lck_v = int(b.get("lck", 10)) + int(g.get("lck", 1)) * (lv - 1)

    innate = str(star.get("innate_rune") or "")
    fury_mult = 1.45 if innate == "rune_fury" else 1.0
    is_caster = mag_v > str_v * 0.95 or innate in ("rune_water", "rune_light", "rune_shadow", "rune_blinking")
    is_healer = innate in ("rune_water", "rune_light", "rune_seal_ember") or star["id"] in ("mireille", "magdalena", "kaelen")

    return {
        "id": star["id"],
        "name": star["name"],
        "row": "front" if slot < 3 else "back",
        "range": str(star.get("weapon_range", "S")),
        "hp": max_hp,
        "max_hp": max_hp,
        "str": max(1, str_v),
        "def": max(1, def_v),
        "mag": max(1, mag_v),
        "mdef": max(1, mdef_v),
        "spd": max(1, spd_v),
        "skl": max(1, skl_v),
        "lck": max(1, lck_v),
        "fury_mult": fury_mult,
        "is_caster": is_caster,
        "is_healer": is_healer,
        "mp_charges": max(4, 3 + lv // 6),
        "burn": 0,
        "stun": 0,
    }


def _build_enemy(e: dict[str, Any], diff_mult: float) -> dict[str, Any]:
    st = e.get("stats", e)
    base_hp = int(st.get("hp", e.get("hp", 60)))
    scaled_hp = max(10, int(round(base_hp * diff_mult)))
    base_str = int(st.get("atk", st.get("str", 12)))
    base_mag = int(st.get("mag", 10))
    return {
        "id": e["id"],
        "name": e.get("name", e["id"]),
        "hp": scaled_hp,
        "max_hp": scaled_hp,
        "base_str": max(1, int(round(base_str * diff_mult))),
        "str": max(1, int(round(base_str * diff_mult))),
        "base_def": max(1, int(st.get("def", 8))),
        "def": max(1, int(st.get("def", 8))),
        "mag": max(1, int(round(base_mag * diff_mult))),
        "mdef": max(1, int(st.get("mdef", 8))),
        "spd": max(1, int(st.get("spd", 10))),
        "skl": max(1, int(st.get("skl", st.get("spd", 10)))),
        "lck": max(1, int(st.get("luck", st.get("lck", 5)))),
        "is_boss": bool(e.get("is_boss", False)),
        "skills": list(e.get("skills", [])),
        "phases": list(e.get("phases", [])),
        "current_phase": 0,
        "atk_buff": 1.0,
    }


def _pick_weighted_skill(skills: list[dict[str, Any]], rng: random.Random) -> dict[str, Any]:
    weights = [max(0.05, float(s.get("weight", 1.0))) for s in skills]
    total = sum(weights)
    roll = rng.uniform(0.0, total)
    acc = 0.0
    for sk, w in zip(skills, weights):
        acc += w
        if roll <= acc:
            return sk
    return skills[-1]


def _enemy_turn(
    foe: dict[str, Any],
    allies: list[dict[str, Any]],
    rng: random.Random,
) -> None:
    alive_a = [a for a in allies if a["hp"] > 0]
    if not alive_a:
        return
    skills = foe.get("skills", [])
    use_skill = bool(skills) and rng.random() < (0.45 if foe.get("is_boss") else 0.25)

    if use_skill:
        sk = _pick_weighted_skill(skills, rng)
        sk_type = str(sk.get("type", "physical"))
        sk_target = str(sk.get("target", "single"))
        power = float(sk.get("power", 100))

        if sk_type == "buff" or sk_target == "self":
            if str(sk.get("buff_stat", "")) == "atk":
                foe["atk_buff"] = min(1.5, foe["atk_buff"] + float(sk.get("buff_pct", 0.2)))
            return

        if sk_target in ("all", "all_enemies"):
            targets = alive_a
        elif sk_target in ("row", "row_enemy"):
            front = [a for a in alive_a if a["row"] == "front"]
            targets = front if front else alive_a
        else:
            targets = [rng.choice(alive_a)]

        is_phys = sk_type == "physical"
        atk_stat = float(foe["str"]) * foe["atk_buff"] if is_phys else float(foe["mag"])
        for tgt in targets:
            if tgt["hp"] <= 0:
                continue
            def_stat = float(tgt["def"]) * 0.55 if is_phys else float(tgt["mdef"]) * 0.50
            # Matches CombatEngine._perform_rune_spell damage formula
            raw = (power * 0.38 + atk_stat * 1.55 - def_stat) * rng.uniform(0.92, 1.08)
            dmg = max(1, int(round(raw)))
            tgt["hp"] = max(0, tgt["hp"] - dmg)
            st_eff = str(sk.get("status_effect", ""))
            st_ch = float(sk.get("status_chance", 0.0))
            if tgt["hp"] > 0 and st_eff and rng.random() < st_ch:
                if st_eff in ("burn", "poison"):
                    tgt["burn"] = 3
                elif st_eff == "stun":
                    tgt["stun"] = 1
        return

    # Basic physical attack targeting front row preferentially
    front = [a for a in alive_a if a["row"] == "front"]
    tgt = rng.choice(front if front else alive_a)
    hit_chance = min(0.99, max(0.45, 0.88 + (foe["skl"] - tgt["spd"]) * 0.007))
    if rng.random() > hit_chance:
        return
    raw = (float(foe["str"]) * foe["atk_buff"] * 1.65 - float(tgt["def"]) * 0.72) * rng.uniform(0.92, 1.08)
    if rng.random() < 0.08:
        raw *= 1.55
    dmg = max(1, int(round(raw)))
    tgt["hp"] = max(0, tgt["hp"] - dmg)


def sim_fight(
    party: list[dict[str, Any]],
    enemies: list[dict[str, Any]],
    rng: random.Random,
    difficulty: str = "classic",
    raid_squads: list[list[dict[str, Any]]] | None = None,
) -> tuple[bool, int, float]:
    """Simulate a single boss/combat encounter.

    Returns (won, rounds, survival_rate) where survival_rate is fraction of heroes alive at end.
    """
    diff_mult = DIFFICULTY_MULTS.get(difficulty, 1.0)
    if raid_squads is not None and len(raid_squads) > 0:
        squads = [[dict(a) for a in sq] for sq in raid_squads]
        squad_idx = 0
        allies = squads[0]
        total_heroes = sum(len(sq) for sq in squads)
    else:
        squads = []
        squad_idx = 0
        allies = [dict(a) for a in party]
        total_heroes = len(allies)

    foes = [_build_enemy(e, diff_mult) for e in enemies]
    # Party healing item reserve (medicines / mega medicines / feast rations)
    heals_left = 10 if raid_squads else 8

    for rnd in range(1, 61):
        actors = [(a, "a") for a in allies if a["hp"] > 0] + [(f, "e") for f in foes if f["hp"] > 0]
        actors.sort(key=lambda x: x[0].get("spd", 10), reverse=True)

        for act, side in actors:
            if act["hp"] <= 0:
                continue
            if side == "a":
                if act.get("stun", 0) > 0:
                    act["stun"] = 0
                    continue
                alive_f = [f for f in foes if f["hp"] > 0]
                if not alive_f:
                    alive_total = sum(1 for a in allies if a["hp"] > 0) + sum(
                        len(sq) for sq in squads[squad_idx + 1 :]
                    )
                    return True, rnd, alive_total / max(1, total_heroes)

                # Party healing logic: heal critically wounded allies (< 45% HP)
                low_a = sorted(
                    [a for a in allies if 0 < a["hp"] < a["max_hp"] * 0.45],
                    key=lambda x: x["hp"] / max(1, x["max_hp"]),
                )
                if low_a and act["is_healer"] and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    if len(low_a) >= 2:
                        # Group heal spell
                        for ally in allies:
                            if ally["hp"] > 0:
                                heal = max(40, int(act["mag"] * 1.7 + ally["max_hp"] * 0.35))
                                ally["hp"] = min(ally["max_hp"], ally["hp"] + heal)
                    else:
                        tgt = low_a[0]
                        heal = max(60, int(act["mag"] * 2.1 + tgt["max_hp"] * 0.45))
                        tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + heal)
                    continue
                if low_a and heals_left > 0 and low_a[0]["hp"] < low_a[0]["max_hp"] * 0.35:
                    heals_left -= 1
                    tgt = low_a[0]
                    tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + int(tgt["max_hp"] * 0.55))
                    continue

                tgt = alive_f[0]
                if act["is_caster"] and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    spell_pow = 90.0 + act["mag"] * 0.45
                    raw = (spell_pow * 0.38 + float(act["mag"]) * 1.55 - float(tgt["mdef"]) * 0.50) * rng.uniform(0.92, 1.08)
                    dmg = max(1, int(round(raw)))
                    tgt["hp"] = max(0, tgt["hp"] - dmg)
                else:
                    hit_chance = min(0.99, max(0.45, 0.88 + (act["skl"] - tgt["spd"]) * 0.007))
                    if rng.random() > hit_chance:
                        continue
                    crit_chance = min(0.72, max(0.05, 0.08 + (act["lck"] + act["skl"]) * 0.0035))
                    raw = (float(act["str"]) * 1.65 - float(tgt["def"]) * 0.72) * act["fury_mult"]
                    raw *= rng.uniform(0.92, 1.08)
                    if rng.random() < crit_chance:
                        raw *= 1.55
                    dmg = max(1, int(round(raw)))
                    tgt["hp"] = max(0, tgt["hp"] - dmg)
            else:
                _enemy_turn(act, allies, rng)

        # End-of-turn DoTs and boss phase triggers
        for a in allies:
            if a["hp"] > 0 and a.get("burn", 0) > 0:
                dot = max(1, int(a["max_hp"] * 0.07))
                a["hp"] = max(0, a["hp"] - dot)
                a["burn"] -= 1

        for f in foes:
            if f["hp"] > 0 and f["phases"]:
                hp_pct = f["hp"] / max(1, f["max_hp"])
                for pi, ph in enumerate(f["phases"]):
                    thr = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
                    if pi > f["current_phase"] and hp_pct <= thr:
                        f["current_phase"] = pi
                        f["str"] = max(1, int(round(f["base_str"] * float(ph.get("atk_mult", 1.15)))))
                        f["def"] = max(1, int(round(f["base_def"] * float(ph.get("def_mult", 1.0)))))

        if not any(f["hp"] > 0 for f in foes):
            alive_total = sum(1 for a in allies if a["hp"] > 0) + sum(
                len(sq) for sq in squads[squad_idx + 1 :]
            )
            return True, rnd, alive_total / max(1, total_heroes)

        if not any(a["hp"] > 0 for a in allies):
            if squads and squad_idx + 1 < len(squads):
                squad_idx += 1
                allies = squads[squad_idx]
                heals_left = 8
            else:
                return False, rnd, 0.0

    alive_total = sum(1 for a in allies if a["hp"] > 0) + sum(
        len(sq) for sq in squads[squad_idx + 1 :]
    )
    return False, 60, alive_total / max(1, total_heroes)


# ==============================================================================
# TACTICAL ARMY WAR BATTLE SIMULATOR (Mirrors src/core/ArmyEngine.gd)
# ==============================================================================
def _build_terrain_grid(wd: dict[str, Any]) -> list[list[str]]:
    w = int(wd.get("grid_width", 12))
    h = int(wd.get("grid_height", 9))
    if isinstance(wd.get("terrain"), list) and len(wd["terrain"]) > 0:
        return [list(row) for row in wd["terrain"]]
    legend = {".": "plain", "F": "forest", "H": "hill", "~": "river", "=": "bridge", "C": "fort", "^": "mountain", "#": "wall"}
    rows = wd.get("terrain_rows", [])
    grid: list[list[str]] = []
    for y in range(h):
        src = str(rows[y]) if y < len(rows) else ""
        grid.append([legend.get(src[x] if x < len(src) else ".", "plain") for x in range(w)])
    return grid


def _war_reachable(
    unit: dict[str, Any],
    units: list[dict[str, Any]],
    grid: list[list[str]],
    width: int,
    height: int,
) -> list[tuple[int, int]]:
    start = (unit["x"], unit["y"])
    visited: dict[tuple[int, int], int] = {start: 0}
    queue: deque[tuple[tuple[int, int], int]] = deque([(start, 0)])
    result: list[tuple[int, int]] = []
    max_mov = unit["mov"]
    is_navy = unit["unit_type"] == "navy"
    occ_map = {(u["x"], u["y"]): u for u in units if u["alive"]}

    while queue:
        (px, py), cost = queue.popleft()
        result.append((px, py))
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = px + dx, py + dy
            if nx < 0 or nx >= width or ny < 0 or ny >= height:
                continue
            t = grid[ny][nx]
            step_cost = 1 if (is_navy and t == "river") else TERRAIN_DATA.get(t, {}).get("move_cost", 1)
            if step_cost >= 99:
                continue
            occ = occ_map.get((nx, ny))
            if occ is not None and occ["side"] != unit["side"]:
                continue
            nc = cost + step_cost
            if nc <= max_mov and (nc < visited.get((nx, ny), 9999)):
                visited[(nx, ny)] = nc
                queue.append(((nx, ny), nc))
    return result


def _war_attack(
    atk_u: dict[str, Any],
    def_u: dict[str, Any],
    grid: list[list[str]],
    rng: random.Random,
    use_skill: bool = False,
) -> None:
    dist = abs(atk_u["x"] - def_u["x"]) + abs(atk_u["y"] - def_u["y"])
    eff_range = atk_u["range"] + (1 if (use_skill and atk_u["skill"] in EXTENDED_RANGE_WAR_RUNES) else 0)
    if dist > eff_range:
        return
    bonus = MATCHUP_BONUS.get(f"{atk_u['unit_type']}:{def_u['unit_type']}", 1.0)
    if use_skill and atk_u["skill_uses"] > 0:
        atk_u["skill_uses"] -= 1
        bonus *= 1.50
    t_def = TERRAIN_DATA.get(grid[def_u["y"]][def_u["x"]], {}).get("def_bonus", 0)
    variance = rng.uniform(0.88, 1.12)
    dmg_to_def = max(1, int(round((atk_u["atk"] * bonus - (def_u["def"] + t_def) * 0.45) * 0.44 * variance)))
    def_u["hp"] = max(0, def_u["hp"] - dmg_to_def)
    if def_u["hp"] <= 0:
        def_u["alive"] = False
    elif dist <= def_u["range"] and not (use_skill and atk_u["skill"] == "shadow_ambush"):
        c_var = rng.uniform(0.88, 1.12)
        dmg_to_atk = max(0, int(round((def_u["atk"] - atk_u["def"] * 0.55) * 0.25 * c_var)))
        atk_u["hp"] = max(0, atk_u["hp"] - dmg_to_atk)
        if atk_u["hp"] <= 0:
            atk_u["alive"] = False
    atk_u["acted"] = True


def _war_support_rune(u: dict[str, Any], units: list[dict[str, Any]]) -> bool:
    if not u["alive"] or u["acted"] or u["skill_uses"] <= 0:
        return False
    sk = u["skill"]
    u["skill_uses"] -= 1
    u["acted"] = True
    for ally in units:
        if ally["side"] == u["side"] and ally["alive"]:
            if sk == "healing_wind":
                ally["hp"] = min(ally["max_hp"], ally["hp"] + 4)
            elif sk == "shield_wall":
                ally["def"] += 3
            else:
                ally["atk"] += 2
                ally["hp"] = min(ally["max_hp"], ally["hp"] + 2)
    return True


def _eval_war_outcome(
    units: list[dict[str, Any]],
    vc: dict[str, Any],
    turn_number: int,
) -> tuple[str, str]:
    p_cmd_alive = False
    e_cmd_alive = False
    p_any = False
    e_any = False
    cap_arr = vc.get("capture_tile")
    cap_tile = (int(cap_arr[0]), int(cap_arr[1])) if isinstance(cap_arr, list) and len(cap_arr) >= 2 else (-1, -1)
    captured = False

    for u in units:
        if not u["alive"]:
            continue
        if u["side"] == "player":
            p_any = True
            if u["is_commander"]:
                p_cmd_alive = True
            if cap_tile[0] >= 0 and (u["x"], u["y"]) == cap_tile:
                captured = True
        else:
            e_any = True
            if u["is_commander"]:
                e_cmd_alive = True

    survive_turns = int(vc.get("survive_turns", 0))
    if captured:
        return "victory", "capture"
    if not e_any or not e_cmd_alive:
        return "victory", "commander"
    if survive_turns > 0 and turn_number > survive_turns and p_cmd_alive:
        return "victory", "survive"
    if not p_any or not p_cmd_alive:
        return "defeat", "commander_lost"
    return "ongoing", ""


def sim_war_battle(
    wd: dict[str, Any],
    stars_map: dict[str, dict[str, Any]],
    rng: random.Random,
    difficulty: str = "classic",
) -> tuple[bool, int, float, str]:
    """Simulate a single Tactical Army War Battle (war_01..war_08)."""
    width = int(wd.get("grid_width", 12))
    height = int(wd.get("grid_height", 9))
    grid = _build_terrain_grid(wd)
    vc = wd.get("victory_condition", {})
    dc = wd.get("defeat_condition", {})
    vc_tgt = str(vc.get("target_unit", ""))
    dc_tgt = str(dc.get("target_unit", ""))
    act = int(wd.get("act", 1))
    star_bonus = ACT_EXPECTED_STARS.get(act, 45) // 15
    diff_mult = DIFFICULTY_MULTS.get(difficulty, 1.0)

    units: list[dict[str, Any]] = []
    for idx, u in enumerate(wd.get("player_units", [])):
        cid = str(u.get("commander_id", ""))
        army_role = stars_map.get(cid, {}).get("army_role", {})
        sub_bonus = len(u.get("sub_officers", []))
        uid = str(u.get("id", f"player_{idx}"))
        max_hp = int(u.get("max_hp", u.get("hp", 10)))
        utype = str(u.get("unit_type", army_role.get("unit_type", "infantry")))
        units.append({
            "uid": uid,
            "side": "player",
            "unit_type": utype,
            "x": max(0, min(width - 1, int(u.get("x", 0)))),
            "y": max(0, min(height - 1, int(u.get("y", 0)))),
            "hp": int(u.get("hp", max_hp)),
            "max_hp": max_hp,
            "atk": int(u.get("atk", army_role.get("atk", 10))) + star_bonus + sub_bonus,
            "def": int(u.get("def", army_role.get("def", 8))) + (star_bonus // 2) + sub_bonus,
            "mov": int(u.get("move", u.get("mov", army_role.get("mov", 4)))),
            "range": int(u.get("range", 2 if utype in ("archer", "mage") else 1)),
            "is_commander": bool(u.get("is_commander", idx == 0)) or uid == dc_tgt,
            "skill": str(u.get("war_rune", u.get("skill", army_role.get("commander_skill", "ember_rally")))),
            "skill_uses": 2,
            "acted": False,
            "alive": True,
        })

    for idx, u in enumerate(wd.get("enemy_units", [])):
        cid = str(u.get("commander_id", ""))
        army_role = stars_map.get(cid, {}).get("army_role", {})
        uid = str(u.get("id", f"enemy_{idx}"))
        base_hp = int(u.get("max_hp", u.get("hp", 10)))
        scaled_hp = max(3, int(round(base_hp * diff_mult)))
        base_atk = int(u.get("atk", army_role.get("atk", 10)))
        utype = str(u.get("unit_type", army_role.get("unit_type", "infantry")))
        units.append({
            "uid": uid,
            "side": "enemy",
            "unit_type": utype,
            "x": max(0, min(width - 1, int(u.get("x", 0)))),
            "y": max(0, min(height - 1, int(u.get("y", 0)))),
            "hp": scaled_hp,
            "max_hp": scaled_hp,
            "atk": max(1, int(round(base_atk * diff_mult))),
            "def": int(u.get("def", army_role.get("def", 8))),
            "mov": int(u.get("move", u.get("mov", army_role.get("mov", 4)))),
            "range": int(u.get("range", 2 if utype in ("archer", "mage") else 1)),
            "is_commander": bool(u.get("is_commander", idx == 0)) or uid == vc_tgt,
            "skill": str(u.get("war_rune", u.get("skill", "ember_rally"))),
            "skill_uses": 2,
            "acted": False,
            "alive": True,
        })

    total_p = sum(1 for u in units if u["side"] == "player")
    vtype = str(vc.get("type", "defeat_commander"))
    cap_arr = vc.get("capture_tile")
    cap_tile = (int(cap_arr[0]), int(cap_arr[1])) if isinstance(cap_arr, list) and len(cap_arr) >= 2 else None
    is_survive = "survive" in vtype

    for turn in range(1, 31):
        # --- Player Turn (Competent Tactical AI with Monte Carlo jitter) ---
        p_units = [u for u in units if u["side"] == "player" and u["alive"]]
        rng.shuffle(p_units)
        for pu in p_units:
            if not pu["alive"] or pu["acted"]:
                continue
            outcome, reason = _eval_war_outcome(units, vc, turn)
            if outcome != "ongoing":
                alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
                return outcome == "victory", turn, alive_p / max(1, total_p), reason

            alive_e = [u for u in units if u["side"] == "enemy" and u["alive"]]
            if not alive_e:
                break

            # Support war rune priority: heal if allies wounded, or rally/shield early
            wounded_allies = [a for a in units if a["side"] == "player" and a["alive"] and a["hp"] <= a["max_hp"] * 0.65]
            if pu["skill"] in SUPPORT_WAR_RUNES and pu["skill_uses"] > 0:
                if (pu["skill"] == "healing_wind" and len(wounded_allies) >= 1) or (
                    pu["skill"] in ("shield_wall", "ember_rally") and turn <= 2
                ):
                    _war_support_rune(pu, units)
                    continue

            reach = _war_reachable(pu, units, grid, width, height)
            occ_map = {(u["x"], u["y"]): u for u in units if u["alive"] and u["uid"] != pu["uid"]}
            free_reach = [t for t in reach if t not in occ_map]
            if not free_reach:
                free_reach = [(pu["x"], pu["y"])]

            # Direct capture if reachable!
            if cap_tile is not None and cap_tile in free_reach and not is_survive:
                pu["x"], pu["y"] = cap_tile
                pu["acted"] = True
                outcome, reason = _eval_war_outcome(units, vc, turn)
                if outcome != "ongoing":
                    alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
                    return outcome == "victory", turn, alive_p / max(1, total_p), reason
                continue

            # Pick tactical goal: enemy commander if close or capture tile if available, else nearest enemy
            e_cmd = next((e for e in alive_e if e["is_commander"]), alive_e[0])
            if is_survive and pu["is_commander"]:
                # Commander holds defensible fort/hill away from danger
                best_t = max(
                    free_reach,
                    key=lambda t: (
                        TERRAIN_DATA.get(grid[t[1]][t[0]], {}).get("def_bonus", 0) * 2
                        + min(abs(t[0] - e["x"]) + abs(t[1] - e["y"]) for e in alive_e)
                    ),
                )
                pu["x"], pu["y"] = best_t
            else:
                if cap_tile is not None and pu["unit_type"] == "cavalry" and not pu["is_commander"]:
                    goal = cap_tile
                elif pu["is_commander"] and pu["hp"] < pu["max_hp"] * 0.5:
                    # Injured commander pulls back slightly
                    goal = (max(0, pu["x"] - 2), pu["y"])
                else:
                    nearest = min(alive_e, key=lambda e: abs(pu["x"] - e["x"]) + abs(pu["y"] - e["y"]))
                    dist_cmd = abs(pu["x"] - e_cmd["x"]) + abs(pu["y"] - e_cmd["y"])
                    dist_near = abs(pu["x"] - nearest["x"]) + abs(pu["y"] - nearest["y"])
                    target_e = e_cmd if dist_cmd <= dist_near + 2 else nearest
                    goal = (target_e["x"], target_e["y"])

                best_t = min(
                    free_reach,
                    key=lambda t: (
                        abs(t[0] - goal[0]) + abs(t[1] - goal[1])
                        - TERRAIN_DATA.get(grid[t[1]][t[0]], {}).get("def_bonus", 0) * 0.15
                        + rng.uniform(0.0, 0.35)
                    ),
                )
                pu["x"], pu["y"] = best_t

            # Attack best in-range enemy (prefer commander or low-HP enemy)
            use_sk = pu["skill"] not in SUPPORT_WAR_RUNES and pu["skill_uses"] > 0
            eff_rng = pu["range"] + (1 if (use_sk and pu["skill"] in EXTENDED_RANGE_WAR_RUNES) else 0)
            in_rng = [e for e in alive_e if abs(pu["x"] - e["x"]) + abs(pu["y"] - e["y"]) <= eff_rng]
            if in_rng:
                tgt = min(in_rng, key=lambda e: (0 if e["is_commander"] else 1, e["hp"]))
                _war_attack(pu, tgt, grid, rng, use_skill=use_sk)
            else:
                pu["acted"] = True

            outcome, reason = _eval_war_outcome(units, vc, turn)
            if outcome != "ongoing":
                alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
                return outcome == "victory", turn, alive_p / max(1, total_p), reason

        # --- Enemy AI Turn (mirrors ArmyEngine.end_player_turn) ---
        for eu in units:
            if eu["side"] != "enemy" or not eu["alive"]:
                continue
            outcome, reason = _eval_war_outcome(units, vc, turn)
            if outcome != "ongoing":
                alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
                return outcome == "victory", turn, alive_p / max(1, total_p), reason
            alive_p_list = [u for u in units if u["side"] == "player" and u["alive"]]
            if not alive_p_list:
                break
            target = min(alive_p_list, key=lambda p: abs(eu["x"] - p["x"]) + abs(eu["y"] - p["y"]))
            reach = _war_reachable(eu, units, grid, width, height)
            occ_map = {(u["x"], u["y"]): u for u in units if u["alive"] and u["uid"] != eu["uid"]}
            free_reach = [t for t in reach if t not in occ_map]
            if free_reach:
                best_tile = min(
                    free_reach,
                    key=lambda t: abs(t[0] - target["x"]) + abs(t[1] - target["y"]) + rng.uniform(0.0, 0.25),
                )
                eu["x"], eu["y"] = best_tile
            if abs(eu["x"] - target["x"]) + abs(eu["y"] - target["y"]) <= eu["range"]:
                _war_attack(eu, target, grid, rng, use_skill=False)

        for pu in units:
            if pu["side"] == "player" and pu["alive"]:
                pu["acted"] = False

        outcome, reason = _eval_war_outcome(units, vc, turn + 1)
        if outcome != "ongoing":
            alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
            return outcome == "victory", turn, alive_p / max(1, total_p), reason

    alive_p = sum(1 for u in units if u["side"] == "player" and u["alive"])
    return False, 30, alive_p / max(1, total_p), "timeout"


def run_suite(
    stars: dict[str, dict[str, Any]],
    enemies: dict[str, dict[str, Any]],
    war_battles: list[dict[str, Any]],
    boss_trials_per_diff: int,
    war_trials_per_diff: int,
    seed: int = 2026,
    monte_carlo: bool = False,
) -> dict[str, Any]:
    rng = random.Random(seed)
    bosses = sorted([e for e in enemies.values() if e.get("is_boss")], key=lambda x: int(x.get("level", 1)))
    core_stars = [stars[sid] for sid in CORE_SQUAD_1 if sid in stars]
    raid_squad_stars = [
        [stars[sid] for sid in sq if sid in stars]
        for sq in (CORE_SQUAD_1, RAID_SQUAD_2, RAID_SQUAD_3)
    ]

    boss_results: dict[str, list[dict[str, Any]]] = {d: [] for d in DIFFICULTIES}
    war_results: dict[str, list[dict[str, Any]]] = {d: [] for d in DIFFICULTIES}
    flags: list[dict[str, Any]] = []
    warnings: list[str] = []
    errors: list[str] = []

    if len(bosses) != 20:
        errors.append(f"Expected 20 major bosses, found {len(bosses)}")
    if len(war_battles) != 8:
        errors.append(f"Expected 8 war battles, found {len(war_battles)}")

    total_boss_trials = 0
    for diff in DIFFICULTIES:
        for b in bosses:
            lv = max(1, int(b.get("level", 1)))
            wlv = min(16, max(1, 1 + lv // 4))
            is_raid = b["id"] == "boss_malakor_vanguard"
            party = [hero_at_level(s, lv, wlv, idx) for idx, s in enumerate(core_stars)]
            raid_squads = (
                [[hero_at_level(s, lv, wlv, idx) for idx, s in enumerate(sq)] for sq in raid_squad_stars]
                if is_raid
                else None
            )

            wins = 0
            win_turns_sum = 0
            all_turns_sum = 0
            surv_sum = 0.0
            for _ in range(boss_trials_per_diff):
                w, r, surv = sim_fight(party, [b], rng, difficulty=diff, raid_squads=raid_squads)
                total_boss_trials += 1
                all_turns_sum += r
                surv_sum += surv
                if w:
                    wins += 1
                    win_turns_sum += r

            win_rate = round(wins / max(1, boss_trials_per_diff), 3)
            avg_turns_win = round(win_turns_sum / wins, 2) if wins > 0 else round(all_turns_sum / max(1, boss_trials_per_diff), 2)
            avg_rounds = round(all_turns_sum / max(1, boss_trials_per_diff), 2)
            survival_rate = round(surv_sum / max(1, boss_trials_per_diff), 3)

            entry = {
                "boss": b["id"],
                "lv": lv,
                "hp": max(10, int(round(int(b.get("stats", b).get("hp", 0)) * DIFFICULTY_MULTS[diff]))),
                "is_raid": is_raid,
                "trials": boss_trials_per_diff,
                "win_rate": win_rate,
                "avg_turns_to_victory": avg_turns_win,
                "avg_rounds": avg_rounds,
                "survival_rate": survival_rate,
            }
            boss_results[diff].append(entry)

            if diff == "classic":
                if win_rate < 0.15:
                    msg = f"IMPOSSIBLE_CLASSIC: Boss {b['id']} (lv {lv}) win_rate={win_rate*100:.1f}% (< 15%)"
                    flags.append({"severity": "critical", "category": "boss", "id": b["id"], "issue": "impossible_classic", "detail": msg})
                    warnings.append(msg)
                if wins > 0 and avg_turns_win <= 1.0:
                    msg = f"TRIVIAL_1_TURN_KO: Boss {b['id']} (lv {lv}) avg_turns_to_victory={avg_turns_win} (<= 1.0)"
                    flags.append({"severity": "critical", "category": "boss", "id": b["id"], "issue": "trivial_1_turn_ko_classic", "detail": msg})
                    warnings.append(msg)

    total_war_trials = 0
    for diff in DIFFICULTIES:
        for wb in war_battles:
            wins = 0
            win_turns_sum = 0
            all_turns_sum = 0
            surv_sum = 0.0
            reasons: dict[str, int] = {}
            for _ in range(war_trials_per_diff):
                w, t, surv, reason = sim_war_battle(wb, stars, rng, difficulty=diff)
                total_war_trials += 1
                all_turns_sum += t
                surv_sum += surv
                reasons[reason] = reasons.get(reason, 0) + 1
                if w:
                    wins += 1
                    win_turns_sum += t

            win_rate = round(wins / max(1, war_trials_per_diff), 3)
            avg_turns_win = round(win_turns_sum / wins, 2) if wins > 0 else round(all_turns_sum / max(1, war_trials_per_diff), 2)
            survival_rate = round(surv_sum / max(1, war_trials_per_diff), 3)

            w_entry = {
                "war_id": wb["id"],
                "name": wb.get("name", wb["id"]),
                "act": int(wb.get("act", 1)),
                "trials": war_trials_per_diff,
                "win_rate": win_rate,
                "avg_turns_to_victory": avg_turns_win,
                "survival_rate": survival_rate,
                "outcomes": reasons,
            }
            war_results[diff].append(w_entry)

            if diff == "classic":
                if win_rate < 0.15:
                    msg = f"IMPOSSIBLE_CLASSIC: War Battle {wb['id']} win_rate={win_rate*100:.1f}% (< 15%)"
                    flags.append({"severity": "critical", "category": "war", "id": wb["id"], "issue": "impossible_classic", "detail": msg})
                    warnings.append(msg)
                if wins > 0 and avg_turns_win <= 1.0:
                    msg = f"TRIVIAL_1_TURN_KO: War Battle {wb['id']} avg_turns_to_victory={avg_turns_win} (<= 1.0)"
                    flags.append({"severity": "critical", "category": "war", "id": wb["id"], "issue": "trivial_1_turn_ko_classic", "detail": msg})
                    warnings.append(msg)

    diff_summary: dict[str, Any] = {}
    for diff in DIFFICULTIES:
        br = boss_results[diff]
        wr = war_results[diff]
        diff_summary[diff] = {
            "enemy_mult": DIFFICULTY_MULTS[diff],
            "boss_avg_win_rate": round(sum(x["win_rate"] for x in br) / max(1, len(br)), 3),
            "boss_avg_turns": round(sum(x["avg_turns_to_victory"] for x in br) / max(1, len(br)), 2),
            "boss_avg_survival": round(sum(x["survival_rate"] for x in br) / max(1, len(br)), 3),
            "war_avg_win_rate": round(sum(x["win_rate"] for x in wr) / max(1, len(wr)), 3),
            "war_avg_turns": round(sum(x["avg_turns_to_victory"] for x in wr) / max(1, len(wr)), 2),
            "war_avg_survival": round(sum(x["survival_rate"] for x in wr) / max(1, len(wr)), 3),
        }

    # Backward-compatible classic boss_balance view
    classic_boss_balance = [
        {
            "boss": x["boss"],
            "lv": x["lv"],
            "hp": x["hp"],
            "win_rate": x["win_rate"],
            "avg_rounds": x["avg_rounds"],
            "survival_rate": x["survival_rate"],
        }
        for x in boss_results["classic"]
    ]

    output: dict[str, Any] = {
        "mode": "monte_carlo" if monte_carlo else "standard",
        "total_trials": total_boss_trials + total_war_trials,
        "boss_trials": total_boss_trials,
        "war_trials": total_war_trials,
        "difficulties_tested": list(DIFFICULTIES),
        "summary_by_difficulty": diff_summary,
        "boss_balance": classic_boss_balance,
        "flags": flags,
        "warnings": warnings,
        "errors": errors,
    }
    if monte_carlo:
        output["boss_monte_carlo"] = boss_results
        output["war_monte_carlo"] = war_results
    else:
        output["war_balance_classic"] = [
            {
                "war_id": x["war_id"],
                "win_rate": x["win_rate"],
                "avg_turns_to_victory": x["avg_turns_to_victory"],
                "survival_rate": x["survival_rate"],
            }
            for x in war_results["classic"]
        ]
    return output


def main() -> int:
    ap = argparse.ArgumentParser(description="Multi-Difficulty Monte Carlo Balance Simulator for The Ashen Banner")
    ap.add_argument("--verify", action="store_true", help="Fast verification mode used by harness/verify.py")
    ap.add_argument("--monte-carlo", action="store_true", help="Run full 1,000+ trial multi-difficulty Monte Carlo suite")
    ap.add_argument("--trials", type=int, default=None, help="Trials per scenario (boss/war per difficulty)")
    ap.add_argument("--seed", type=int, default=2026, help="Deterministic RNG seed")
    ap.add_argument("--out", type=str, default=None, help="Optional path to write JSON balance report")
    args = ap.parse_args()

    stars = {s["id"]: s for s in load("characters/stars_108.json")["stars"]}
    enemies = {e["id"]: e for e in load("combat/enemies.json")["enemies"]}
    war_battles = load("army/war_battles.json")["war_battles"]

    if args.monte_carlo:
        # 20 bosses * 3 diffs * 20 = 1,200 + 8 wars * 3 diffs * 15 = 360 => 1,560 trials (>= 1,000)
        boss_t = args.trials if args.trials is not None else 20
        war_t = max(10, args.trials) if args.trials is not None else 15
    elif args.verify:
        # Fast L3 verification: 20 bosses * 3 * 5 = 300 + 8 wars * 3 * 3 = 72 => 372 trials (< 0.2s)
        boss_t = args.trials if args.trials is not None else 5
        war_t = 3
    else:
        # Default run: concise summary across all 3 difficulties + 20 bosses + 8 war battles
        boss_t = args.trials if args.trials is not None else 10
        war_t = 5

    report = run_suite(
        stars=stars,
        enemies=enemies,
        war_battles=war_battles,
        boss_trials_per_diff=boss_t,
        war_trials_per_diff=war_t,
        seed=args.seed,
        monte_carlo=args.monte_carlo,
    )

    rendered = json.dumps(report, indent=2)
    if args.out:
        out_path = Path(args.out)
        if not out_path.is_absolute():
            out_path = ROOT / out_path
        out_path.write_text(rendered + "\n")
    print(rendered)
    return 1 if report["errors"] else 0


if __name__ == "__main__":
    sys.exit(main())
