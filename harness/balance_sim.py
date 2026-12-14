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


# ==============================================================================
# ARENA BOSS RUSH GAUNTLET & AUTO-BATTLE 4-TACTIC ADVERSARIAL SIMULATORS
# ==============================================================================

# Exact 4-tier Arena Boss Rush Gauntlet from src/castle/CastleFacilityUI.gd
ARENA_GAUNTLET_TIERS: tuple[dict[str, Any], ...] = (
    {
        "tier": 1,
        "id": "arena_trial_1",
        "name": "Bronze Trial — Border Vanguard",
        "enemies": ["boss_reliquary_warden", "boss_aqueduct_hydra"],
        "ui_recommended_level": 15,
        "prepared_party_level": 35,
    },
    {
        "tier": 2,
        "id": "arena_trial_2",
        "name": "Silver Trial — Senate & Marsh Champions",
        "enemies": ["boss_undercroft_inquisitor", "boss_marsh_leviathan"],
        "ui_recommended_level": 28,
        "prepared_party_level": 45,
    },
    {
        "tier": 3,
        "id": "arena_trial_3",
        "name": "Gold Trial — Northern Titans",
        "enemies": ["boss_foundry_colossus", "boss_glacier_archon"],
        "ui_recommended_level": 48,
        "prepared_party_level": 53,
    },
    {
        "tier": 4,
        "id": "arena_trial_4",
        "name": "Sovereign Trial — The Covenant Dragon",
        "enemies": ["boss_covenant_dragon"],
        "ui_recommended_level": 60,
        "prepared_party_level": 59,
    },
)

AUTO_BATTLE_TACTICS: tuple[str, ...] = ("Balanced", "All-Out", "Conserve MP", "Heal First")

# Representative random encounters across Acts I-IV from data/combat/encounters.json
AUTO_BATTLE_SCENARIOS: tuple[dict[str, Any], ...] = (
    {"act": 1, "zone_id": "zone_sunken_reliquary", "group_idx": 0, "party_level": 9},
    {"act": 2, "zone_id": "zone_plague_catacombs", "group_idx": 1, "party_level": 27},
    {"act": 3, "zone_id": "zone_iron_pass_fort", "group_idx": 2, "party_level": 38},
    {"act": 4, "zone_id": "zone_ironcrown_palace", "group_idx": 2, "party_level": 52},
)


def endgame_hero_at_level(star: dict[str, Any], lv: int, slot: int = 0) -> dict[str, Any]:
    """Build an endgame-prepared combatant with Masterwork Forge (Lv 16), Tempering, Armor & Runes."""
    wlv = 16 if lv >= 45 else min(16, max(12, 1 + lv // 3))
    h = hero_at_level(star, lv, wlv, slot)
    sid = str(star["id"])
    # Endgame helm/shield/accessory bonuses above baseline shop gear (mirrors data/combat/items.json)
    h["max_hp"] += 120
    h["hp"] = h["max_hp"]
    h["def"] += 38
    h["mdef"] += 34
    h["extra_attacks"] = 0
    h["crit_mult"] = 1.0
    h["crit_dmg_bonus"] = 0.0
    h["dmg_taken_mult"] = 1.0

    # Torin's Elemental Tempering + Endgame Runes (Double-Beat, Killer, Fury, Shield, Water/Thunder)
    if sid == "kaelen":
        h["str"] += 18
        h["mag"] += 16
        h["lck"] += 14
        h["extra_attacks"] = 1  # rune_double_beat
        h["dmg_taken_mult"] = 1.15
    elif sid == "garrick":
        h["str"] += 32  # Warlord's Armband + Ember temper
        h["crit_mult"] = 2.0  # rune_killer + innate rune_fury
        h["crit_dmg_bonus"] = 0.25
    elif sid == "brennan":
        h["def"] += 30
        h["max_hp"] += 80
        h["hp"] = h["max_hp"]
        h["extra_attacks"] = 1
    elif sid == "liora":
        h["str"] += 18
        h["spd"] += 18
        h["extra_attacks"] = 1
    elif sid == "talia":
        h["str"] += 22
        h["spd"] += 16
        h["crit_mult"] = 2.0
        h["crit_dmg_bonus"] = 0.25
    elif sid == "mireille":
        h["mag"] += 30
        h["mdef"] += 24
        h["mp_charges"] = max(14, h["mp_charges"] + 4)
    return h


def sim_arena_fight(
    party: list[dict[str, Any]],
    enemies: list[dict[str, Any]],
    rng: random.Random,
    difficulty: str = "classic",
    use_unites: bool = True,
) -> tuple[bool, int, float]:
    """Simulate an Arena Boss Rush fight with full CombatEngine boss telegraphs, phases, runes & Unites."""
    diff_mult = DIFFICULTY_MULTS.get(difficulty, 1.0)
    allies = [dict(a) for a in party]
    foes = [_build_enemy(e, diff_mult) for e in enemies]
    for f in foes:
        f["boss_turn_count"] = 0
        f["charging_ultimate"] = False
        f["phase_2_triggered"] = False

    heals_left = 10
    for rnd in range(1, 61):
        any_charging = any(f["hp"] > 0 and f["charging_ultimate"] for f in foes)
        for a in allies:
            a["defending"] = False

        unite_used_this_round = False
        actors = [(a, "a") for a in allies if a["hp"] > 0] + [(f, "e") for f in foes if f["hp"] > 0]
        actors.sort(key=lambda x: x[0].get("spd", 10), reverse=True)
        already_acted: set[str] = set()

        for act, side in actors:
            if act["hp"] <= 0:
                continue
            if side == "a":
                if act["id"] in already_acted:
                    continue
                if act.get("stun", 0) > 0:
                    act["stun"] = 0
                    continue
                alive_f = [f for f in foes if f["hp"] > 0]
                if not alive_f:
                    return True, rnd, sum(1 for a in allies if a["hp"] > 0) / max(1, len(allies))

                # Guard telegraphed boss ultimates (mirrors CombatEngine._perform_boss_ultimate guard check)
                if any_charging:
                    low_a = sorted(
                        [a for a in allies if 0 < a["hp"] < a["max_hp"] * 0.55],
                        key=lambda x: x["hp"] / max(1, x["max_hp"]),
                    )
                    if low_a and act["is_healer"] and act["mp_charges"] > 0:
                        act["mp_charges"] -= 1
                        for ally in allies:
                            if ally["hp"] > 0:
                                heal = max(60, int(act["mag"] * 1.9 + ally["max_hp"] * 0.40))
                                ally["hp"] = min(ally["max_hp"], ally["hp"] + heal)
                    else:
                        act["defending"] = True
                    already_acted.add(act["id"])
                    continue

                low_a = sorted(
                    [a for a in allies if 0 < a["hp"] < a["max_hp"] * 0.50],
                    key=lambda x: x["hp"] / max(1, x["max_hp"]),
                )
                if low_a and act["is_healer"] and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    if len(low_a) >= 2:
                        for ally in allies:
                            if ally["hp"] > 0:
                                heal = max(60, int(act["mag"] * 1.9 + ally["max_hp"] * 0.40))
                                ally["hp"] = min(ally["max_hp"], ally["hp"] + heal)
                    else:
                        tgt = low_a[0]
                        heal = max(80, int(act["mag"] * 2.2 + tgt["max_hp"] * 0.48))
                        tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + heal)
                    already_acted.add(act["id"])
                    continue
                if low_a and heals_left > 0 and low_a[0]["hp"] < low_a[0]["max_hp"] * 0.35:
                    heals_left -= 1
                    tgt = low_a[0]
                    tgt["hp"] = min(tgt["max_hp"], tgt["hp"] + int(tgt["max_hp"] * 0.60))
                    already_acted.add(act["id"])
                    continue

                # Unite Attack: Ashen Vanguard (kaelen + garrick, 2.4x * 1.25 bond synergy)
                if use_unites and not unite_used_this_round and act["id"] in ("kaelen", "garrick"):
                    partner_id = "garrick" if act["id"] == "kaelen" else "kaelen"
                    partner = next(
                        (
                            a
                            for a in allies
                            if a["id"] == partner_id
                            and a["hp"] > 0
                            and partner_id not in already_acted
                            and a.get("stun", 0) == 0
                        ),
                        None,
                    )
                    if partner is not None:
                        unite_used_this_round = True
                        already_acted.add(act["id"])
                        already_acted.add(partner_id)
                        tgt = alive_f[0]
                        comb = (act["str"] + act["mag"] * 0.35) + (partner["str"] + partner["mag"] * 0.35)
                        raw = (comb * 0.85 * 2.4 * 1.25 - tgt["def"] * 0.5) * rng.uniform(0.95, 1.08)
                        tgt["hp"] = max(0, tgt["hp"] - max(5, int(round(raw))))
                        continue

                tgt = alive_f[0]
                if act["is_caster"] and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    spell_pow = 180.0 + act["mag"] * 0.55
                    raw = (spell_pow * 0.38 + float(act["mag"]) * 1.55 - float(tgt["mdef"]) * 0.50) * rng.uniform(0.92, 1.08)
                    tgt["hp"] = max(0, tgt["hp"] - max(1, int(round(raw))))
                else:
                    hits = 1 + int(act.get("extra_attacks", 0))
                    for _ in range(hits):
                        if tgt["hp"] <= 0:
                            break
                        hit_chance = min(0.99, max(0.45, 0.88 + (act["skl"] - tgt["spd"]) * 0.007))
                        if rng.random() > hit_chance:
                            continue
                        crit_base = 0.08 + (act["lck"] + act["skl"]) * 0.0035
                        crit_chance = min(0.72, max(0.05, crit_base * float(act.get("crit_mult", 1.0))))
                        raw = (float(act["str"]) * 1.65 - float(tgt["def"]) * 0.72) * act["fury_mult"]
                        raw *= rng.uniform(0.92, 1.08)
                        if rng.random() < crit_chance:
                            raw *= 1.55 + float(act.get("crit_dmg_bonus", 0.0))
                        tgt["hp"] = max(0, tgt["hp"] - max(1, int(round(raw))))
                already_acted.add(act["id"])
            else:
                if act["charging_ultimate"]:
                    act["charging_ultimate"] = False
                    act["boss_turn_count"] += 1
                    atk_p = max(float(act["str"]) * act["atk_buff"], float(act["mag"]))
                    for tgt in [a for a in allies if a["hp"] > 0]:
                        def_mit = (float(tgt["def"]) + float(tgt["mdef"])) * 0.36
                        raw = max(12.0, (atk_p * 1.65 - def_mit) * 1.45) * rng.uniform(0.94, 1.06)
                        raw *= float(tgt.get("dmg_taken_mult", 1.0))
                        if tgt.get("defending", False):
                            raw *= 0.35
                        tgt["hp"] = max(0, tgt["hp"] - max(1, int(round(raw))))
                elif act["is_boss"] and act["max_hp"] >= 1200 and (act["boss_turn_count"] + 1) % 3 == 0:
                    act["boss_turn_count"] += 1
                    act["charging_ultimate"] = True
                else:
                    act["boss_turn_count"] += 1
                    pre_hp = {a["id"]: a["hp"] for a in allies if a["hp"] > 0}
                    _enemy_turn(act, allies, rng)
                    for a in allies:
                        if a["id"] in pre_hp and a["hp"] < pre_hp[a["id"]]:
                            dealt = pre_hp[a["id"]] - a["hp"]
                            mult = float(a.get("dmg_taken_mult", 1.0)) * (0.45 if a.get("defending", False) else 1.0)
                            if mult != 1.0:
                                adj = max(1, int(round(dealt * mult)))
                                a["hp"] = max(0, pre_hp[a["id"]] - adj)

        for a in allies:
            if a["hp"] > 0 and a.get("burn", 0) > 0:
                a["hp"] = max(0, a["hp"] - max(1, int(a["max_hp"] * 0.07)))
                a["burn"] -= 1

        for f in foes:
            if f["hp"] > 0:
                hp_pct = f["hp"] / max(1, f["max_hp"])
                for pi, ph in enumerate(f["phases"]):
                    thr = float(ph.get("hp_threshold_pct", ph.get("hp_threshold", 0.5)))
                    if pi > f["current_phase"] and hp_pct <= thr:
                        f["current_phase"] = pi
                        f["str"] = max(1, int(round(f["base_str"] * float(ph.get("atk_mult", 1.15)))))
                        f["def"] = max(1, int(round(f["base_def"] * float(ph.get("def_mult", 1.0)))))
                        f["phase_2_triggered"] = True
                if f["is_boss"] and not f["phase_2_triggered"] and hp_pct <= 0.50:
                    f["phase_2_triggered"] = True
                    f["str"] = max(1, int(round(f["str"] * 1.12)))

        if not any(f["hp"] > 0 for f in foes):
            return True, rnd, sum(1 for a in allies if a["hp"] > 0) / max(1, len(allies))
        if not any(a["hp"] > 0 for a in allies):
            return False, rnd, 0.0

    return False, 60, sum(1 for a in allies if a["hp"] > 0) / max(1, len(allies))


def _can_target_melee(
    attacker: dict[str, Any],
    target: dict[str, Any],
    allies_grp: list[dict[str, Any]],
    enemies_grp: list[dict[str, Any]],
) -> bool:
    """Mirrors CombatEngine.can_target_melee S/M/L range & front/back row rules."""
    rng_type = str(attacker.get("range", "S"))
    if rng_type == "L":
        return True
    e_front = any(e["hp"] > 0 and e.get("row", "front") == "front" for e in enemies_grp)
    if rng_type == "M":
        return not (target.get("row", "front") == "back" and e_front)
    a_front = any(a["hp"] > 0 and a.get("row", "front") == "front" for a in allies_grp)
    if attacker.get("row", "front") == "back" and a_front:
        return False
    if target.get("row", "front") == "back" and e_front:
        return False
    return True


def sim_auto_battle_tactic(
    party: list[dict[str, Any]],
    enemies: list[dict[str, Any]],
    tactic: str,
    rng: random.Random,
    difficulty: str = "classic",
    start_hp_pct: float = 0.72,
    max_turns: int = 30,
) -> tuple[bool, int, int, float]:
    """Simulate a random encounter under one of CombatEngine's 4 Auto-Battle Tactics.

    Returns (won, rounds, mp_spent, avg_ending_hp_pct).
    """
    diff_mult = DIFFICULTY_MULTS.get(difficulty, 1.0)
    allies = [dict(a) for a in party]
    for a in allies:
        a["hp"] = max(1, int(round(a["max_hp"] * start_hp_pct)))
        a["defending"] = False

    foes: list[dict[str, Any]] = []
    for idx, e in enumerate(enemies):
        f = _build_enemy(e, diff_mult)
        f["row"] = "front" if idx < 3 else "back"
        foes.append(f)

    total_mp_spent = 0
    for rnd in range(1, max_turns + 1):
        for a in allies:
            a["defending"] = False
        alive_a = [a for a in allies if a["hp"] > 0]
        alive_f = [f for f in foes if f["hp"] > 0]
        if not alive_f:
            avg_hp = sum(a["hp"] / max(1, a["max_hp"]) for a in allies) / max(1, len(allies))
            return True, rnd - 1, total_mp_spent, avg_hp
        if not alive_a:
            return False, rnd - 1, total_mp_spent, 0.0

        cmds: dict[str, tuple[str, Any]] = {}
        booked: set[str] = set()

        if tactic == "Balanced":
            low_ally = next((a for a in alive_a if a["hp"] / max(1, a["max_hp"]) < 0.45), None)
            for a in alive_a:
                if low_ally is not None and a["is_healer"] and a["mp_charges"] > 0:
                    cmds[a["id"]] = ("heal", low_ally["id"])
                else:
                    tgt = next((f for f in alive_f if _can_target_melee(a, f, allies, foes)), None)
                    if tgt is not None:
                        cmds[a["id"]] = ("attack", tgt)
                    elif a["is_caster"] and a["mp_charges"] > 0:
                        cmds[a["id"]] = ("spell", alive_f[0])
                    else:
                        cmds[a["id"]] = ("defend", None)
        elif tactic == "All-Out":
            k = next((a for a in alive_a if a["id"] == "kaelen" and a.get("stun", 0) == 0), None)
            g = next((a for a in alive_a if a["id"] == "garrick" and a.get("stun", 0) == 0), None)
            if k is not None and g is not None:
                booked.add("kaelen")
                booked.add("garrick")
                cmds["kaelen"] = ("unite", (k, g, max(alive_f, key=lambda x: x["hp"])))
            for a in alive_a:
                if a["id"] in booked:
                    continue
                tgt = next((f for f in alive_f if _can_target_melee(a, f, allies, foes)), None)
                if a["is_caster"] and a["mp_charges"] > 0:
                    cmds[a["id"]] = ("spell", alive_f[0])
                elif tgt is not None:
                    cmds[a["id"]] = ("attack", tgt)
                elif a["mp_charges"] > 0:
                    cmds[a["id"]] = ("spell", alive_f[0])
                else:
                    cmds[a["id"]] = ("defend", None)
        elif tactic == "Conserve MP":
            for a in alive_a:
                tgt = next((f for f in alive_f if _can_target_melee(a, f, allies, foes)), None)
                if tgt is not None:
                    cmds[a["id"]] = ("attack", tgt)
                else:
                    cmds[a["id"]] = ("defend", None)
        else:  # Heal First
            wounded = [a for a in alive_a if a["hp"] / max(1, a["max_hp"]) < 0.75]
            most_wounded = min(wounded, key=lambda x: x["hp"] / max(1, x["max_hp"])) if wounded else None
            for a in alive_a:
                if most_wounded is not None and a["is_healer"] and a["mp_charges"] > 0:
                    cmds[a["id"]] = ("heal_party" if len(wounded) >= 2 else "heal", most_wounded["id"])
                    continue
                own_ratio = a["hp"] / max(1, a["max_hp"])
                if a["row"] == "back" and own_ratio < 0.50:
                    cmds[a["id"]] = ("defend", None)
                    continue
                if a["row"] == "front" and (own_ratio < 0.55 or most_wounded is not None):
                    cmds[a["id"]] = ("defend", None)
                    continue
                tgt = next((f for f in alive_f if _can_target_melee(a, f, allies, foes)), None)
                if tgt is not None:
                    cmds[a["id"]] = ("attack", tgt)
                else:
                    cmds[a["id"]] = ("defend", None)

        actors = [(a, "a") for a in alive_a if a["id"] in cmds] + [(f, "e") for f in alive_f]
        actors.sort(
            key=lambda x: x[0].get("spd", 10) + (500 if x[1] == "a" and cmds[x[0]["id"]][0] == "defend" else 0),
            reverse=True,
        )

        for act, side in actors:
            if act["hp"] <= 0:
                continue
            if side == "a":
                if act.get("stun", 0) > 0:
                    act["stun"] = 0
                    continue
                alive_f_now = [f for f in foes if f["hp"] > 0]
                if not alive_f_now:
                    break
                ctype, cval = cmds[act["id"]]
                if ctype == "defend":
                    act["defending"] = True
                elif ctype == "heal_party" and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    total_mp_spent += 1
                    for ally in allies:
                        if ally["hp"] > 0:
                            heal = max(50, int(act["mag"] * 1.6 + ally["max_hp"] * 0.35))
                            ally["hp"] = min(ally["max_hp"], ally["hp"] + heal)
                elif ctype == "heal" and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    total_mp_spent += 1
                    tgt_a = next((x for x in allies if x["id"] == cval and x["hp"] > 0), None)
                    if tgt_a is not None:
                        heal = max(65, int(act["mag"] * 2.0 + tgt_a["max_hp"] * 0.45))
                        tgt_a["hp"] = min(tgt_a["max_hp"], tgt_a["hp"] + heal)
                elif ctype == "unite":
                    k_u, g_u, utgt = cval
                    if utgt["hp"] <= 0:
                        utgt = alive_f_now[0]
                    comb = (k_u["str"] + k_u["mag"] * 0.35) + (g_u["str"] + g_u["mag"] * 0.35)
                    raw = (comb * 0.85 * 2.4 - utgt["def"] * 0.5) * rng.uniform(0.95, 1.08)
                    utgt["hp"] = max(0, utgt["hp"] - max(5, int(round(raw))))
                elif ctype == "spell" and act["mp_charges"] > 0:
                    act["mp_charges"] -= 1
                    total_mp_spent += 1
                    tgt = cval if cval["hp"] > 0 else alive_f_now[0]
                    spell_pow = 100.0 + act["mag"] * 0.45
                    raw = (spell_pow * 0.38 + float(act["mag"]) * 1.55 - float(tgt["mdef"]) * 0.50) * rng.uniform(0.92, 1.08)
                    tgt["hp"] = max(0, tgt["hp"] - max(1, int(round(raw))))
                elif ctype == "attack":
                    tgt = cval if cval["hp"] > 0 else alive_f_now[0]
                    hit_chance = min(0.99, max(0.45, 0.88 + (act["skl"] - tgt["spd"]) * 0.007))
                    if rng.random() <= hit_chance:
                        crit_chance = min(0.72, max(0.05, 0.08 + (act["lck"] + act["skl"]) * 0.0035))
                        raw = (float(act["str"]) * 1.65 - float(tgt["def"]) * 0.72) * act["fury_mult"]
                        raw *= rng.uniform(0.92, 1.08)
                        if rng.random() < crit_chance:
                            raw *= 1.55
                        tgt["hp"] = max(0, tgt["hp"] - max(1, int(round(raw))))
            else:
                alive_a_now = [a for a in allies if a["hp"] > 0]
                if not alive_a_now:
                    break
                pre_hp = {a["id"]: a["hp"] for a in alive_a_now}
                _enemy_turn(act, allies, rng)
                for a in alive_a_now:
                    if a.get("defending", False) and a["hp"] < pre_hp[a["id"]]:
                        dealt = pre_hp[a["id"]] - a["hp"]
                        a["hp"] = max(0, pre_hp[a["id"]] - max(1, int(round(dealt * 0.45))))

        for a in allies:
            if a["hp"] > 0 and a.get("burn", 0) > 0:
                a["hp"] = max(0, a["hp"] - max(1, int(a["max_hp"] * 0.07)))
                a["burn"] -= 1

        if not any(f["hp"] > 0 for f in foes):
            avg_hp = sum(a["hp"] / max(1, a["max_hp"]) for a in allies) / max(1, len(allies))
            return True, rnd, total_mp_spent, avg_hp
        if not any(a["hp"] > 0 for a in allies):
            return False, rnd, total_mp_spent, 0.0

    avg_hp = sum(a["hp"] / max(1, a["max_hp"]) for a in allies) / max(1, len(allies))
    return False, max_turns, total_mp_spent, avg_hp


def run_suite(
    stars: dict[str, dict[str, Any]],
    enemies: dict[str, dict[str, Any]],
    war_battles: list[dict[str, Any]],
    monster_hunts: list[dict[str, Any]],
    encounters: dict[str, dict[str, Any]],
    boss_trials_per_diff: int,
    war_trials_per_diff: int,
    hunt_trials_per_diff: int = 20,
    arena_trials_per_diff: int = 20,
    auto_trials_per_tactic: int = 10,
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
    if len(monster_hunts) != 12:
        errors.append(f"Expected 12 monster hunts, found {len(monster_hunts)}")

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

    # ==========================================================================
    # ADVERSARIAL AUDIT 1: 12 ELITE BOUNTY HUNTS (Rank D -> Rank SS)
    # ==========================================================================
    hunt_results: dict[str, list[dict[str, Any]]] = {d: [] for d in DIFFICULTIES}
    total_hunt_trials = 0
    prev_potch = 0
    potch_monotonic = True
    for h in monster_hunts:
        potch = int(h.get("potch_reward", 0))
        if potch <= prev_potch:
            potch_monotonic = False
            msg = f"NON_MONOTONIC_POTCH: Hunt {h['id']} ({h.get('rank')}) potch_reward={potch} <= previous {prev_potch}"
            flags.append({"severity": "critical", "category": "bounty_hunt", "id": h["id"], "issue": "non_monotonic_potch", "detail": msg})
            warnings.append(msg)
        prev_potch = potch

    for diff in DIFFICULTIES:
        for h in monster_hunts:
            hid = str(h["id"])
            lv = max(1, int(h.get("recommended_level", 10)))
            wlv = min(16, max(1, 1 + lv // 4))
            party = [hero_at_level(s, lv, wlv, idx) for idx, s in enumerate(core_stars)]
            h_enemies = [enemies[eid] for eid in h.get("enemies", []) if eid in enemies]

            wins = 0
            win_turns_sum = 0
            all_turns_sum = 0
            surv_sum = 0.0
            for _ in range(hunt_trials_per_diff):
                w, r, surv = sim_fight(party, h_enemies, rng, difficulty=diff)
                total_hunt_trials += 1
                all_turns_sum += r
                surv_sum += surv
                if w:
                    wins += 1
                    win_turns_sum += r

            win_rate = round(wins / max(1, hunt_trials_per_diff), 3)
            avg_turns = round(win_turns_sum / wins, 2) if wins > 0 else round(all_turns_sum / max(1, hunt_trials_per_diff), 2)
            survival_rate = round(surv_sum / max(1, hunt_trials_per_diff), 3)
            hunt_results[diff].append({
                "hunt_id": hid,
                "rank": str(h.get("rank", "?")),
                "recommended_level": lv,
                "potch_reward": int(h.get("potch_reward", 0)),
                "enemy_count": len(h_enemies),
                "trials": hunt_trials_per_diff,
                "win_rate": win_rate,
                "avg_turns": avg_turns,
                "survival_rate": survival_rate,
            })

            if diff in ("classic", "tactician"):
                if wins > 0 and avg_turns < 2.0:
                    msg = f"TRIVIAL_BOUNTY_HUNT: {hid} [{h.get('rank')}] ({diff}) avg_turns={avg_turns} (< 2.0)"
                    flags.append({"severity": "critical", "category": "bounty_hunt", "id": hid, "issue": f"trivial_1_turn_{diff}", "detail": msg})
                    warnings.append(msg)
                if avg_turns > 16.0:
                    msg = f"SPONGE_BOUNTY_HUNT: {hid} [{h.get('rank')}] ({diff}) avg_turns={avg_turns} (> 16.0)"
                    flags.append({"severity": "critical", "category": "bounty_hunt", "id": hid, "issue": f"sponge_{diff}", "detail": msg})
                    warnings.append(msg)
                if diff == "classic" and win_rate < 0.80:
                    msg = f"UNFAIR_CLASSIC_HUNT: {hid} [{h.get('rank')}] win_rate={win_rate*100:.1f}% (< 80%)"
                    flags.append({"severity": "critical", "category": "bounty_hunt", "id": hid, "issue": "unfair_classic", "detail": msg})
                    warnings.append(msg)
                if diff == "tactician" and win_rate < 0.60:
                    msg = f"UNFAIR_TACTICIAN_HUNT: {hid} [{h.get('rank')}] win_rate={win_rate*100:.1f}% (< 60%)"
                    flags.append({"severity": "critical", "category": "bounty_hunt", "id": hid, "issue": "unfair_tactician", "detail": msg})
                    warnings.append(msg)

    # ==========================================================================
    # ADVERSARIAL AUDIT 2: GARRICK'S 4-TIER ARENA BOSS RUSH GAUNTLET
    # ==========================================================================
    arena_results: dict[str, list[dict[str, Any]]] = {"classic": [], "tactician": []}
    total_arena_trials = 0
    for diff in ("classic", "tactician"):
        for tier_def in ARENA_GAUNTLET_TIERS:
            tid = str(tier_def["id"])
            lv = int(tier_def["prepared_party_level"])
            party = [endgame_hero_at_level(s, lv, idx) for idx, s in enumerate(core_stars)]
            t_enemies = [enemies[eid] for eid in tier_def["enemies"] if eid in enemies]

            wins = 0
            win_turns_sum = 0
            all_turns_sum = 0
            surv_sum = 0.0
            for _ in range(arena_trials_per_diff):
                w, r, surv = sim_arena_fight(party, t_enemies, rng, difficulty=diff, use_unites=True)
                total_arena_trials += 1
                all_turns_sum += r
                surv_sum += surv
                if w:
                    wins += 1
                    win_turns_sum += r

            win_rate = round(wins / max(1, arena_trials_per_diff), 3)
            avg_turns = round(win_turns_sum / wins, 2) if wins > 0 else round(all_turns_sum / max(1, arena_trials_per_diff), 2)
            survival_rate = round(surv_sum / max(1, arena_trials_per_diff), 3)
            arena_results[diff].append({
                "tier": int(tier_def["tier"]),
                "id": tid,
                "name": str(tier_def["name"]),
                "enemies": list(tier_def["enemies"]),
                "prepared_party_level": lv,
                "trials": arena_trials_per_diff,
                "win_rate": win_rate,
                "avg_turns": avg_turns,
                "survival_rate": survival_rate,
            })

            if diff == "classic" and win_rate < 0.85:
                msg = f"ARENA_UNFAIR_CLASSIC: {tid} (Lv {lv} prepared) win_rate={win_rate*100:.1f}% (< 85%)"
                flags.append({"severity": "critical", "category": "arena", "id": tid, "issue": "arena_unfair_classic", "detail": msg})
                warnings.append(msg)
            if diff == "tactician" and win_rate < 0.60:
                msg = f"ARENA_UNFAIR_TACTICIAN: {tid} (Lv {lv} prepared) win_rate={win_rate*100:.1f}% (< 60%)"
                flags.append({"severity": "critical", "category": "arena", "id": tid, "issue": "arena_unfair_tactician", "detail": msg})
                warnings.append(msg)
            if int(tier_def["tier"]) == 4:
                if wins > 0 and avg_turns < 3.0:
                    msg = f"SUPERBOSS_TRIVIAL: {tid} ({diff}) avg_turns={avg_turns} (< 3.0)"
                    flags.append({"severity": "critical", "category": "arena", "id": tid, "issue": f"superboss_trivial_{diff}", "detail": msg})
                    warnings.append(msg)
                if avg_turns > 22.0:
                    msg = f"SUPERBOSS_SPONGE: {tid} ({diff}) avg_turns={avg_turns} (> 22.0)"
                    flags.append({"severity": "critical", "category": "arena", "id": tid, "issue": f"superboss_sponge_{diff}", "detail": msg})
                    warnings.append(msg)

    # Under-leveled Lv 40 sanity check vs Tier 4 Covenant Dragon (MUST lose cleanly!)
    underlevel_check: dict[str, dict[str, Any]] = {}
    underlevel_trials = arena_trials_per_diff
    dragon_def = enemies["boss_covenant_dragon"]
    for diff in ("classic", "tactician"):
        p40 = [hero_at_level(s, 40, 11, idx) for idx, s in enumerate(core_stars)]
        wins = 0
        turns_sum = 0
        for _ in range(underlevel_trials):
            w, r, _ = sim_arena_fight(p40, [dragon_def], rng, difficulty=diff, use_unites=False)
            total_arena_trials += 1
            wins += int(w)
            turns_sum += r
        win_rate = round(wins / max(1, underlevel_trials), 3)
        avg_turns = round(turns_sum / max(1, underlevel_trials), 2)
        underlevel_check[diff] = {
            "party_level": 40,
            "boss": "boss_covenant_dragon",
            "trials": underlevel_trials,
            "win_rate": win_rate,
            "avg_turns": avg_turns,
            "prestigious_defeat_ok": win_rate <= 0.10,
        }
        if win_rate > 0.10:
            msg = f"SUPERBOSS_PRESTIGE_BROKEN: Lv 40 under-leveled party beat boss_covenant_dragon ({diff}) win_rate={win_rate*100:.1f}% (> 10%)"
            flags.append({"severity": "critical", "category": "arena", "id": "arena_trial_4_underleveled", "issue": f"superboss_too_weak_{diff}", "detail": msg})
            warnings.append(msg)

    # ==========================================================================
    # ADVERSARIAL AUDIT 3: AUTO-BATTLE 4-TACTIC SWEEP (Acts I-IV)
    # ==========================================================================
    auto_results: list[dict[str, Any]] = []
    total_auto_trials = 0
    conserve_mp_total_spent = 0
    max_auto_turns_observed = 0
    heal_first_highest_all_acts = True

    for sc in AUTO_BATTLE_SCENARIOS:
        act_num = int(sc["act"])
        zid = str(sc["zone_id"])
        gidx = int(sc["group_idx"])
        lv = int(sc["party_level"])
        wlv = min(16, max(1, 1 + lv // 4))
        zone = encounters.get(zid, {})
        groups = zone.get("groups", [])
        eids = groups[gidx]["enemies"] if gidx < len(groups) else []
        edefs = [enemies[eid] for eid in eids if eid in enemies]
        party = [hero_at_level(s, lv, wlv, idx) for idx, s in enumerate(core_stars)]

        tactic_stats: dict[str, dict[str, Any]] = {}
        for tac in AUTO_BATTLE_TACTICS:
            wins = 0
            turns_sum = 0
            max_t = 0
            mp_sum = 0
            end_hp_sum = 0.0
            for _ in range(auto_trials_per_tactic):
                w, r, mp_used, end_hp = sim_auto_battle_tactic(party, edefs, tac, rng, difficulty="classic", start_hp_pct=0.72)
                total_auto_trials += 1
                wins += int(w)
                turns_sum += r
                max_t = max(max_t, r)
                mp_sum += mp_used
                end_hp_sum += end_hp

            max_auto_turns_observed = max(max_auto_turns_observed, max_t)
            win_rate = round(wins / max(1, auto_trials_per_tactic), 3)
            avg_turns = round(turns_sum / max(1, auto_trials_per_tactic), 2)
            avg_end_hp = round(end_hp_sum / max(1, auto_trials_per_tactic), 3)
            tactic_stats[tac] = {
                "trials": auto_trials_per_tactic,
                "win_rate": win_rate,
                "avg_turns": avg_turns,
                "max_turns": max_t,
                "total_mp_spent": mp_sum,
                "avg_ending_hp_pct": avg_end_hp,
            }

            if max_t > 25 or win_rate < 1.0:
                msg = f"AUTO_BATTLE_STALEMATE: Act {act_num} ({zid}) tactic={tac} max_turns={max_t} win_rate={win_rate*100:.1f}%"
                flags.append({"severity": "critical", "category": "auto_battle", "id": f"act{act_num}_{tac}", "issue": "auto_battle_stalemate", "detail": msg})
                warnings.append(msg)
            if tac == "Conserve MP":
                conserve_mp_total_spent += mp_sum
                if mp_sum > 0:
                    msg = f"CONSERVE_MP_LEAK: Act {act_num} ({zid}) Conserve MP spent {mp_sum} MP (must be 0)"
                    flags.append({"severity": "critical", "category": "auto_battle", "id": f"act{act_num}_conserve_mp", "issue": "conserve_mp_leak", "detail": msg})
                    warnings.append(msg)

        hf_hp = tactic_stats["Heal First"]["avg_ending_hp_pct"]
        other_max_hp = max(tactic_stats[t]["avg_ending_hp_pct"] for t in AUTO_BATTLE_TACTICS if t != "Heal First")
        if hf_hp <= other_max_hp:
            heal_first_highest_all_acts = False
            msg = f"HEAL_FIRST_NOT_HIGHEST_HP: Act {act_num} ({zid}) Heal First={hf_hp*100:.1f}% <= other max={other_max_hp*100:.1f}%"
            flags.append({"severity": "critical", "category": "auto_battle", "id": f"act{act_num}_heal_first", "issue": "heal_first_not_highest_hp", "detail": msg})
            warnings.append(msg)

        auto_results.append({
            "act": act_num,
            "zone_id": zid,
            "party_level": lv,
            "enemies": list(eids),
            "tactics": tactic_stats,
        })

    diff_summary: dict[str, Any] = {}
    for diff in DIFFICULTIES:
        br = boss_results[diff]
        wr = war_results[diff]
        hr = hunt_results[diff]
        diff_summary[diff] = {
            "enemy_mult": DIFFICULTY_MULTS[diff],
            "boss_avg_win_rate": round(sum(x["win_rate"] for x in br) / max(1, len(br)), 3),
            "boss_avg_turns": round(sum(x["avg_turns_to_victory"] for x in br) / max(1, len(br)), 2),
            "boss_avg_survival": round(sum(x["survival_rate"] for x in br) / max(1, len(br)), 3),
            "war_avg_win_rate": round(sum(x["win_rate"] for x in wr) / max(1, len(wr)), 3),
            "war_avg_turns": round(sum(x["avg_turns_to_victory"] for x in wr) / max(1, len(wr)), 2),
            "war_avg_survival": round(sum(x["survival_rate"] for x in wr) / max(1, len(wr)), 3),
            "bounty_hunt_avg_win_rate": round(sum(x["win_rate"] for x in hr) / max(1, len(hr)), 3),
            "bounty_hunt_avg_turns": round(sum(x["avg_turns"] for x in hr) / max(1, len(hr)), 2),
            "bounty_hunt_avg_survival": round(sum(x["survival_rate"] for x in hr) / max(1, len(hr)), 3),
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

    grand_total_trials = total_boss_trials + total_war_trials + total_hunt_trials + total_arena_trials + total_auto_trials
    output: dict[str, Any] = {
        "mode": "monte_carlo" if monte_carlo else "standard",
        "total_trials": grand_total_trials,
        "boss_trials": total_boss_trials,
        "war_trials": total_war_trials,
        "bounty_hunt_trials": total_hunt_trials,
        "arena_trials": total_arena_trials,
        "auto_battle_trials": total_auto_trials,
        "difficulties_tested": list(DIFFICULTIES),
        "summary_by_difficulty": diff_summary,
        "boss_balance": classic_boss_balance,
        "bounty_hunts_summary": {
            "count": len(monster_hunts),
            "potch_monotonic_rank_d_to_ss": potch_monotonic,
            "classic_avg_win_rate": diff_summary["classic"]["bounty_hunt_avg_win_rate"],
            "classic_avg_turns": diff_summary["classic"]["bounty_hunt_avg_turns"],
            "tactician_avg_win_rate": diff_summary["tactician"]["bounty_hunt_avg_win_rate"],
            "tactician_avg_turns": diff_summary["tactician"]["bounty_hunt_avg_turns"],
        },
        "arena_boss_rush": {
            "tiers": arena_results,
            "underleveled_lv40_vs_covenant_dragon": underlevel_check,
        },
        "auto_battle_tactics_audit": {
            "max_turns_observed": max_auto_turns_observed,
            "stalemate_free": max_auto_turns_observed <= 25,
            "conserve_mp_total_spent": conserve_mp_total_spent,
            "heal_first_highest_ending_hp_all_acts": heal_first_highest_all_acts,
            "acts": auto_results if monte_carlo else [
                {
                    "act": a["act"],
                    "zone_id": a["zone_id"],
                    "heal_first_end_hp": a["tactics"]["Heal First"]["avg_ending_hp_pct"],
                    "conserve_mp_spent": a["tactics"]["Conserve MP"]["total_mp_spent"],
                    "max_turns": max(t["max_turns"] for t in a["tactics"].values()),
                }
                for a in auto_results
            ],
        },
        "flags": flags,
        "warnings": warnings,
        "errors": errors,
    }
    if monte_carlo:
        output["boss_monte_carlo"] = boss_results
        output["war_monte_carlo"] = war_results
        output["bounty_hunts_monte_carlo"] = hunt_results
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
    ap.add_argument("--monte-carlo", action="store_true", help="Run full 2,600+ trial multi-difficulty adversarial Monte Carlo suite")
    ap.add_argument("--trials", type=int, default=None, help="Trials per scenario (boss/war per difficulty)")
    ap.add_argument("--seed", type=int, default=2026, help="Deterministic RNG seed")
    ap.add_argument("--out", type=str, default=None, help="Optional path to write JSON balance report")
    args = ap.parse_args()

    stars = {s["id"]: s for s in load("characters/stars_108.json")["stars"]}
    enemies = {e["id"]: e for e in load("combat/enemies.json")["enemies"]}
    war_battles = load("army/war_battles.json")["war_battles"]
    monster_hunts = load("quests/monster_hunts.json")["hunts"]
    encounters = load("combat/encounters.json")["encounters"]

    if args.monte_carlo:
        # 20 bosses*3*20 (1,200) + 8 wars*3*15 (360) + 12 hunts*3*20 (720)
        # + 4 arena*2*20 + 2 underleveled*20 (200) + 4 acts*4 tactics*10 (160) => 2,640 trials!
        boss_t = args.trials if args.trials is not None else 20
        war_t = max(10, args.trials) if args.trials is not None else 15
        hunt_t = args.trials if args.trials is not None else 20
        arena_t = args.trials if args.trials is not None else 20
        auto_t = max(10, args.trials // 2) if args.trials is not None else 10
    elif args.verify:
        # Fast L3 verification (< 0.3s): covers bosses, wars, hunts, arena & auto-battle tactics
        boss_t = args.trials if args.trials is not None else 5
        war_t = 3
        hunt_t = 3
        arena_t = 3
        auto_t = 2
    else:
        # Default run (< 0.5s): concise summary across all audits
        boss_t = args.trials if args.trials is not None else 8
        war_t = 4
        hunt_t = 4
        arena_t = 4
        auto_t = 3

    report = run_suite(
        stars=stars,
        enemies=enemies,
        war_battles=war_battles,
        monster_hunts=monster_hunts,
        encounters=encounters,
        boss_trials_per_diff=boss_t,
        war_trials_per_diff=war_t,
        hunt_trials_per_diff=hunt_t,
        arena_trials_per_diff=arena_t,
        auto_trials_per_tactic=auto_t,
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
    return 1 if (report["errors"] or report["flags"]) else 0


if __name__ == "__main__":
    sys.exit(main())
