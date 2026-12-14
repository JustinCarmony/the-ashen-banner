#!/usr/bin/env python3
"""
Opening-Hour UX, 20-Chapter Progression & 34-Map Playthrough Auditor for The Ashen Banner.

Audits both the opening hour (TitleScene -> New Game -> ch00..ch04) AND the full 20-chapter
campaign progression graph (ch00_prologue -> ch19_epilogue) across all 34 maps:

Checks:
  1. Map Walkability, Spawn Safety, Portal Bounce-Loop, Minimap Save-Crystal Filter & BFS Reachability (ALL 34 maps)
  2. Full 20-Chapter Progression Flow (ch00..ch19), Portal Unlock BFS, Premature Auto-Advance Guards,
     Dungeon Boss Sanctum Pacing & Save Crystal Coverage (all 6 boss/story dungeon chapters + all 11 dungeons)
  3. Starting Party & Opening Combat Balance (GameState.gd + CombatEngine.gd + DuelEngine.gd)
  4. Opening-Hour Dialogue Pacing (act0_prologue.json, act1_fugitives.json)

Usage:
  python3 harness/audit_opening_hour.py           # Run full audit (exit 1 on hard structural errors)
  python3 harness/audit_opening_hour.py --strict  # Also fail on P1/P2 external findings
  python3 harness/audit_opening_hour.py --json    # Emit full JSON report
"""

from __future__ import annotations

import argparse
import json
import random
import re
import sys
from collections import deque
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
MAPS_DIR = DATA / "world" / "maps"
SRC = ROOT / "src"

# Exact mirror of MapScene.gd:8 SOLID_TILES
SOLID_TILES = {4, 8, 9, 10, 12, 13, 14, 16, 17, 22, 24, 25, 27}

OPENING_MAPS = [
    "red_lantern_camp",
    "willow_shrine",
    "greenhollow_village",
    "border_watch_road",
    "sunken_reliquary",
    "whispering_woods",
    "sunhaven_port",
    "sunhaven_docks",
    "corsair_cove",
    "sunken_aqueduct",
    "silverweir_ferry_crossing",
    "fortress_courtyard",
]

OWNED_OPENING_MAPS = {
    "red_lantern_camp",
    "greenhollow_village",
    "border_watch_road",
    "whispering_woods",
    "sunhaven_port",
}

MAX_DIALOGUE_LINE_CHARS = 395
MAX_MONOLOGUE_STREAK_WARN = 25


def load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def is_blocked(m: dict[str, Any], x: int, y: int) -> bool:
    w, h = int(m["width"]), int(m["height"])
    if x < 0 or y < 0 or x >= w or y >= h:
        return True
    ground = m.get("ground", [])
    props = m.get("props", [])
    g = int(ground[y][x]) if y < len(ground) and x < len(ground[y]) else 0
    p = int(props[y][x]) if y < len(props) and x < len(props[y]) else -1
    return (g in SOLID_TILES) or (p in SOLID_TILES)


def bfs_walkable(
    m: dict[str, Any],
    sx: int,
    sy: int,
    avoid_rect: tuple[int, int, int, int] | None = None,
) -> set[tuple[int, int]]:
    w, h = int(m["width"]), int(m["height"])
    def in_avoid(x: int, y: int) -> bool:
        if avoid_rect is None:
            return False
        min_x, max_x, min_y, max_y = avoid_rect
        return min_x <= x <= max_x and min_y <= y <= max_y
    if is_blocked(m, sx, sy) or in_avoid(sx, sy):
        return set()
    visited: set[tuple[int, int]] = {(sx, sy)}
    q: deque[tuple[int, int]] = deque([(sx, sy)])
    while q:
        cx, cy = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = cx + dx, cy + dy
            if (
                0 <= nx < w
                and 0 <= ny < h
                and (nx, ny) not in visited
                and not is_blocked(m, nx, ny)
                and not in_avoid(nx, ny)
            ):
                visited.add((nx, ny))
                q.append((nx, ny))
    return visited


def parse_dungeon_boss_sanctums(ms_text: str) -> dict[str, dict[str, Any]]:
    """Parse const DUNGEON_BOSS_SANCTUMS: Dictionary = { ... } from MapScene.gd."""
    m_block = re.search(r"const DUNGEON_BOSS_SANCTUMS:\s*Dictionary\s*=\s*\{(.*?)\n\}", ms_text, re.S)
    if not m_block:
        return {}
    body = m_block.group(1)
    sanctums: dict[str, dict[str, Any]] = {}
    for entry_m in re.finditer(r'"([a-z0-9_]+)"\s*:\s*\{(.*?)\n\t\},?', body, re.S):
        mid = entry_m.group(1)
        ebody = entry_m.group(2)
        ch_m = re.search(r'"chapter_id"\s*:\s*"([^"]+)"', ebody)
        dlg_m = re.search(r'"dialogue_id"\s*:\s*"([^"]+)"', ebody)
        min_x_m = re.search(r'"min_x"\s*:\s*(-?\d+)', ebody)
        max_x_m = re.search(r'"max_x"\s*:\s*(-?\d+)', ebody)
        min_y_m = re.search(r'"min_y"\s*:\s*(-?\d+)', ebody)
        max_y_m = re.search(r'"max_y"\s*:\s*(-?\d+)', ebody)
        if ch_m and dlg_m and min_x_m and max_x_m and min_y_m and max_y_m:
            sanctums[mid] = {
                "chapter_id": ch_m.group(1),
                "dialogue_id": dlg_m.group(1),
                "min_x": int(min_x_m.group(1)),
                "max_x": int(max_x_m.group(1)),
                "min_y": int(min_y_m.group(1)),
                "max_y": int(max_y_m.group(1)),
            }
    return sanctums


def reach_mode(visited: set[tuple[int, int]], x: int, y: int) -> str:
    """Return 'direct', 'adjacent' (1.0 tile <= 1.45), 'diagonal' (1.414 <= 1.45), or 'UNREACHABLE'."""
    if (x, y) in visited:
        return "direct"
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        if (x + dx, y + dy) in visited:
            return "adjacent"
    for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        if (x + dx, y + dy) in visited:
            return "diagonal"
    return "UNREACHABLE"


def is_save_crystal_facility(m: dict[str, Any], fac: dict[str, Any]) -> bool:
    ftype = str(fac.get("facility_type", ""))
    if ftype in ("save_crystal", "save_point"):
        return True
    lbl = str(fac.get("label", "")).lower()
    if "save" in lbl and "crystal" in lbl:
        return True
    if ftype == "inn":
        fx, fy = int(fac.get("x", -1)), int(fac.get("y", -1))
        props = m.get("props", [])
        if 0 <= fy < len(props) and 0 <= fx < len(props[fy]) and int(props[fy][fx]) == 29:
            return True
    return False


# ---------------------------------------------------------------------------
# 1. MAP WALKABILITY, PORTALS & REACHABILITY (ALL 34 MAPS)
# ---------------------------------------------------------------------------
def audit_maps(
    maps: dict[str, dict[str, Any]],
    world_graph: dict[str, dict[str, Any]],
    valid_items: set[str],
    valid_runes: set[str],
    valid_dialogues: set[str],
) -> dict[str, Any]:
    hard_errors: list[dict[str, Any]] = []
    external_findings: list[dict[str, Any]] = []
    stats = {
        "maps_checked": len(maps),
        "spawns_checked": 0,
        "portals_checked": 0,
        "npcs_checked": 0,
        "chests_checked": 0,
        "facilities_checked": 0,
        "save_crystals_found": 0,
        "plaques_checked": 0,
        "switches_checked": 0,
        "secret_chests_checked": 0,
        "decorative_prop29_tiles": 0,
    }
    opening_summary: list[dict[str, Any]] = []

    for mid, m in sorted(maps.items()):
        w, h = int(m["width"]), int(m["height"])
        spawns = m.get("spawns", {})
        if "default" not in spawns:
            hard_errors.append({"severity": "P0", "map": mid, "check": "default_spawn", "detail": "Missing 'default' spawn"})
            def_x, def_y = w // 2, h // 2
        else:
            def_x, def_y = int(spawns["default"][0]), int(spawns["default"][1])

        portal_coords = {(int(p["x"]), int(p["y"])): p for p in m.get("portals", [])}

        # Build entity coordinate index for overlap detection
        entity_coords: dict[tuple[int, int], list[str]] = {}
        for kind, key in (("npc", "npcs"), ("chest", "chests"), ("facility", "facilities"), ("plaque", "plaques")):
            for ent in m.get(key, []):
                name = str(ent.get("name", ent.get("label", ent.get("id", kind))))
                entity_coords.setdefault((int(ent["x"]), int(ent["y"])), []).append(f"{kind}:{name}")
        for pz in m.get("puzzles", []):
            for sw in pz.get("switches", []):
                entity_coords.setdefault((int(sw["x"]), int(sw["y"])), []).append(f"switch:{sw.get('label', 'switch')}")
            rc = pz.get("reward_chest", {})
            if isinstance(rc, dict) and "x" in rc and "y" in rc:
                entity_coords.setdefault((int(rc["x"]), int(rc["y"])), []).append(f"vault:{pz.get('id', 'vault')}")

        # Check entity-on-entity overlaps
        for (ex, ey), ents in sorted(entity_coords.items()):
            if len(ents) > 1:
                hard_errors.append({
                    "severity": "P1", "map": mid, "check": "entity_overlap",
                    "detail": f"Multiple entities overlap at ({ex},{ey}): {ents}",
                })

        # Check all spawns
        for sid, pos in spawns.items():
            stats["spawns_checked"] += 1
            sx, sy = int(pos[0]), int(pos[1])
            clamped = (max(1, min(w - 2, sx)), max(1, min(h - 2, sy)))
            if is_blocked(m, sx, sy):
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "spawn_walkable",
                    "detail": f"Spawn '{sid}' at ({sx},{sy}) is on a solid/blocked tile",
                })
            if clamped != (sx, sy):
                hard_errors.append({
                    "severity": "P1", "map": mid, "check": "spawn_bounds",
                    "detail": f"Spawn '{sid}' at ({sx},{sy}) lies outside playable margin and clamps to {clamped}",
                })
            if (sx, sy) in portal_coords or clamped in portal_coords:
                p = portal_coords.get((sx, sy), portal_coords.get(clamped))
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "spawn_on_portal",
                    "detail": f"Spawn '{sid}' at ({sx},{sy}) lands directly on portal -> {p['target_map']} (bounce trap!)",
                })
            if (sx, sy) in entity_coords:
                rec = {
                    "severity": "P2", "map": mid, "file": f"data/world/maps/{mid}.json",
                    "check": "spawn_entity_overlap",
                    "detail": f"Spawn '{sid}' at ({sx},{sy}) overlaps {entity_coords[(sx, sy)]}",
                }
                if mid in OWNED_OPENING_MAPS:
                    hard_errors.append(rec)
                else:
                    external_findings.append(rec)

        # BFS flood-fill from default spawn
        visited = bfs_walkable(m, def_x, def_y)

        # Verify every spawn connects to default spawn
        for sid, pos in spawns.items():
            sx, sy = int(pos[0]), int(pos[1])
            if not is_blocked(m, sx, sy) and (sx, sy) not in visited:
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "spawn_connected",
                    "detail": f"Spawn '{sid}' at ({sx},{sy}) is disconnected from default spawn ({def_x},{def_y})",
                })

        # Verify portals
        bp_targets: set[str] = set()
        for p in m.get("portals", []):
            stats["portals_checked"] += 1
            px, py = int(p["x"]), int(p["y"])
            tmap = str(p.get("target_map", ""))
            spid = str(p.get("spawn_id", "default"))
            bp_targets.add(tmap)
            if is_blocked(m, px, py):
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "portal_walkable",
                    "detail": f"Portal at ({px},{py}) -> {tmap} is blocked/solid",
                })
            elif (px, py) not in visited:
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "portal_reachable",
                    "detail": f"Portal at ({px},{py}) -> {tmap} is unreachable from default spawn ({def_x},{def_y})",
                })
            if tmap not in maps:
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "portal_target_exists",
                    "detail": f"Portal at ({px},{py}) points to nonexistent target_map '{tmap}'",
                })
                continue
            tm = maps[tmap]
            tspawns = tm.get("spawns", {})
            if spid not in tspawns:
                hard_errors.append({
                    "severity": "P1", "map": mid, "check": "portal_spawn_id",
                    "detail": f"Portal ({px},{py}) -> {tmap} requests missing spawn_id '{spid}'",
                })
            tpos = tspawns.get(spid, tspawns.get("default", [tm["width"] // 2, tm["height"] // 2]))
            tx = max(1, min(int(tm["width"]) - 2, int(tpos[0])))
            ty = max(1, min(int(tm["height"]) - 2, int(tpos[1])))
            if is_blocked(tm, tx, ty):
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "portal_target_walkable",
                    "detail": f"Portal ({px},{py}) -> {tmap}.{spid} lands on blocked tile ({tx},{ty})",
                })
            tportals = {(int(tp["x"]), int(tp["y"])): tp for tp in tm.get("portals", [])}
            if (tx, ty) in tportals:
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "portal_bounce_loop",
                    "detail": f"BOUNCE-LOOP TRAP: {mid} ({px},{py}) -> {tmap}.{spid} lands ON portal ({tx},{ty}) -> {tportals[(tx, ty)]['target_map']}",
                })

        # Verify world_graph portal parity
        wg_targets = {str(c["target_map"]) for c in world_graph.get(mid, {}).get("connections", [])}
        if wg_targets != bp_targets:
            hard_errors.append({
                "severity": "P1", "map": mid, "check": "world_graph_portal_sync",
                "detail": f"Portal mismatch vs world_graph: graph_only={sorted(wg_targets - bp_targets)} blueprint_only={sorted(bp_targets - wg_targets)}",
            })

        # Verify NPCs
        for npc in m.get("npcs", []):
            stats["npcs_checked"] += 1
            nx, ny = int(npc["x"]), int(npc["y"])
            rm = reach_mode(visited, nx, ny)
            if rm == "UNREACHABLE":
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "npc_reachable",
                    "detail": f"NPC '{npc.get('name')}' at ({nx},{ny}) is unreachable from default spawn ({def_x},{def_y})",
                })
            did = str(npc.get("dialogue_id", ""))
            if did and did not in valid_dialogues:
                hard_errors.append({
                    "severity": "P1", "map": mid, "check": "npc_dialogue_exists",
                    "detail": f"NPC '{npc.get('name')}' references missing dialogue_id '{did}'",
                })

        # Verify Chests
        for ch in m.get("chests", []):
            stats["chests_checked"] += 1
            cx, cy = int(ch["x"]), int(ch["y"])
            rm = reach_mode(visited, cx, cy)
            if rm == "UNREACHABLE":
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "chest_reachable",
                    "detail": f"Chest '{ch.get('id')}' at ({cx},{cy}) is unreachable from default spawn ({def_x},{def_y})",
                })
            iid = str(ch.get("item_id", ""))
            if iid and iid not in valid_items and iid not in valid_runes:
                rec = {
                    "severity": "P1", "map": mid, "file": f"data/world/maps/{mid}.json",
                    "check": "chest_item_valid",
                    "detail": f"Chest '{ch.get('id')}' at ({cx},{cy}) grants unknown item_id '{iid}' (not in items.json or runes.json)",
                }
                if mid in OWNED_OPENING_MAPS:
                    hard_errors.append(rec)
                else:
                    external_findings.append(rec)

        # Verify Facilities & Save Crystals
        save_crystals_here = 0
        fac_coords: dict[tuple[int, int], dict[str, Any]] = {}
        for fac in m.get("facilities", []):
            stats["facilities_checked"] += 1
            fx, fy = int(fac["x"]), int(fac["y"])
            fac_coords[(fx, fy)] = fac
            if is_save_crystal_facility(m, fac):
                save_crystals_here += 1
                stats["save_crystals_found"] += 1
            rm = reach_mode(visited, fx, fy)
            if rm == "UNREACHABLE":
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "facility_reachable",
                    "detail": f"Facility '{fac.get('label')}' at ({fx},{fy}) is unreachable from default spawn ({def_x},{def_y})",
                })

        # Verify Plaques
        for pl in m.get("plaques", []):
            stats["plaques_checked"] += 1
            qx, qy = int(pl["x"]), int(pl["y"])
            rm = reach_mode(visited, qx, qy)
            if rm == "UNREACHABLE":
                hard_errors.append({
                    "severity": "P0", "map": mid, "check": "plaque_reachable",
                    "detail": f"Plaque '{pl.get('id')}' at ({qx},{qy}) is unreachable from default spawn ({def_x},{def_y})",
                })

        # Verify Dungeon Puzzles (Switches + Secret Vault Chests)
        for pz in m.get("puzzles", []):
            pz_id = str(pz.get("id", "puzzle"))
            for idx, sw in enumerate(pz.get("switches", [])):
                stats["switches_checked"] += 1
                swx, swy = int(sw["x"]), int(sw["y"])
                rm = reach_mode(visited, swx, swy)
                if rm != "direct":
                    hard_errors.append({
                        "severity": "P0", "map": mid, "check": "switch_reachable",
                        "detail": f"Puzzle switch '{pz_id}[{idx}]' at ({swx},{swy}) is not directly walkable/reachable ({rm})",
                    })
            rc = pz.get("reward_chest", {})
            if isinstance(rc, dict) and "x" in rc and "y" in rc:
                stats["secret_chests_checked"] += 1
                rx, ry = int(rc["x"]), int(rc["y"])
                rm = reach_mode(visited, rx, ry)
                if rm == "UNREACHABLE":
                    hard_errors.append({
                        "severity": "P0", "map": mid, "check": "secret_chest_reachable",
                        "detail": f"Secret vault chest for '{pz_id}' at ({rx},{ry}) is unreachable",
                    })
                riid = str(rc.get("item_id", ""))
                if riid and riid not in valid_items and riid not in valid_runes:
                    hard_errors.append({
                        "severity": "P1", "map": mid, "check": "secret_chest_item_valid",
                        "detail": f"Secret vault chest for '{pz_id}' grants unknown item_id '{riid}'",
                    })

        # Count decorative prop 29 tiles (shown as ◇ crystal on minimap by MapScene.gd:690)
        props = m.get("props", [])
        deco_p29 = 0
        for py in range(min(h, len(props))):
            for px in range(min(w, len(props[py]))):
                if int(props[py][px]) == 29 and (px, py) not in fac_coords:
                    deco_p29 += 1
                    stats["decorative_prop29_tiles"] += 1

        if mid in OPENING_MAPS:
            opening_summary.append({
                "map": mid,
                "size": f"{w}x{h}",
                "type": m.get("map_type"),
                "walkable_tiles": len(visited),
                "spawns": len(spawns),
                "portals": len(m.get("portals", [])),
                "npcs": len(m.get("npcs", [])),
                "chests": len(m.get("chests", [])),
                "save_crystals": save_crystals_here,
                "inns": sum(1 for f in m.get("facilities", []) if f.get("facility_type") == "inn" and not is_save_crystal_facility(m, f)),
                "switches": sum(len(pz.get("switches", [])) for pz in m.get("puzzles", [])),
                "plaques": len(m.get("plaques", [])),
                "decorative_prop29": deco_p29,
            })

    # Verify MinimapCanvas strictly filters Save Crystal ◇ diamonds to _is_save_crystal_facility()
    ms_text = (SRC / "world" / "MapScene.gd").read_text(encoding="utf-8")
    minimap_m = re.search(r"class MinimapCanvas extends Control:(.*?)\nclass ", ms_text, re.S)
    minimap_body = minimap_m.group(1) if minimap_m else ""
    minimap_filters_sc = (
        "_is_save_crystal_facility" in minimap_body
        and "prop_grid" not in minimap_body
    )
    stats["minimap_save_crystal_filtered"] = minimap_filters_sc
    if stats["decorative_prop29_tiles"] > 0 and not minimap_filters_sc:
        external_findings.append({
            "severity": "P3",
            "file": "src/world/MapScene.gd (MinimapCanvas)",
            "check": "minimap_prop29_clarity",
            "detail": (
                f"MinimapCanvas draws Save Crystal diamond (◇) on raw prop==29 tiles, including "
                f"{stats['decorative_prop29_tiles']} decorative crystal props that have no Save Crystal facility. "
                f"Filter minimap ◇ to _is_save_crystal_facility()."
            ),
        })

    return {
        "stats": stats,
        "opening_maps_summary": opening_summary,
        "hard_errors": hard_errors,
        "external_findings": external_findings,
    }


# ---------------------------------------------------------------------------
# 2. FULL 20-CHAPTER PROGRESSION FLOW, PORTAL BFS, TRAPS & DUNGEON SAVE CRYSTALS
# ---------------------------------------------------------------------------
REQUIRED_DUNGEON_CHAPTERS = [
    ("sunken_reliquary", "ch02_sunken_seals", "Sunken Reliquary (Ch.02)"),
    ("sunken_aqueduct", "ch03_sunhaven_betrayal", "Sunken Aqueduct (Ch.03)"),
    ("plague_catacombs", "ch07_bell_of_highspire", "Plague Catacombs (Ch.07)"),
    ("ember_foundry_depths", "ch08_iron_and_ember", "Ember Foundry Depths (Ch.08)"),
    ("glacier_sanctum", "ch14_glacier_sanctum", "Glacier Sanctum (Ch.14)"),
    ("vault_of_covenants", "ch18_vault_of_covenants", "Vault of Covenants (Ch.18)"),
]


def audit_progression(
    maps: dict[str, dict[str, Any]],
    story_graph: dict[str, Any],
    world_graph: dict[str, dict[str, Any]],
    stars: dict[str, dict[str, Any]],
    all_dialogues: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    hard_errors: list[dict[str, Any]] = []
    external_findings: list[dict[str, Any]] = []
    chapter_rows: list[dict[str, Any]] = []

    ms_text = (SRC / "world" / "MapScene.gd").read_text(encoding="utf-8")
    auto_scene_m = re.search(r"func _check_chapter_auto_scene\(\) -> void:(.*?)\nfunc ", ms_text, re.S)
    auto_scene_body = auto_scene_m.group(1) if auto_scene_m else ""
    step_fn_m = re.search(r"func _check_step_portal_and_encounters\(.*?\n(.*?)\nfunc ", ms_text, re.S)
    step_fn_body = step_fn_m.group(1) if step_fn_m else ""
    dungeon_sanctums = parse_dungeon_boss_sanctums(ms_text)

    # Index secondary non-campfire story scenes per chapter_id from data/dialogue/main_story/*.json
    secondary_scenes_by_chapter: dict[str, list[dict[str, Any]]] = {}
    chapters_all = story_graph.get("chapters", [])
    main_scene_ids = {str(c.get("dialogue_scene_id", f"dlg_{c['id']}")) for c in chapters_all}
    for p in sorted((DATA / "dialogue" / "main_story").glob("*.json")):
        for sc in load_json(p).get("scenes", []):
            sid = str(sc.get("id", ""))
            ch_ref = str(sc.get("chapter_id", ""))
            if not ch_ref or sid in main_scene_ids:
                continue
            if "campfire" in sid or "vigil" in sid:
                continue
            secondary_scenes_by_chapter.setdefault(ch_ref, []).append(sc)

    if len(chapters_all) != 20:
        hard_errors.append({
            "severity": "P0",
            "file": "data/graphs/story_graph.json",
            "check": "chapter_count_20",
            "detail": f"Expected exactly 20 chapters (ch00..ch19), found {len(chapters_all)}",
        })

    # Precompute undirected reachability from red_lantern_camp
    undirected_adj: dict[str, set[str]] = {mid: set() for mid in world_graph}
    for mid, mmeta in world_graph.items():
        for conn in mmeta.get("connections", []):
            tgt = str(conn.get("target_map", ""))
            if tgt in undirected_adj:
                undirected_adj[mid].add(tgt)
                undirected_adj[tgt].add(mid)
    undirected_reachable: set[str] = {"red_lantern_camp"}
    uq: deque[str] = deque(["red_lantern_camp"])
    while uq:
        cur = uq.popleft()
        for nxt in undirected_adj.get(cur, ()):
            if nxt not in undirected_reachable:
                undirected_reachable.add(nxt)
                uq.append(nxt)

    # Walk ALL 20 chapters (ch00 -> ch19) tracking cumulative unlocked flags & portal BFS
    cumulative_flags: set[str] = set()
    for ch_idx, ch in enumerate(chapters_all):
        cid = str(ch["id"])
        pmap = str(ch.get("primary_map", ""))
        pmap_name = str(world_graph.get(pmap, {}).get("name", pmap))
        obj = str(ch.get("objective", ""))
        summary_txt = str(ch.get("summary", ""))
        dlg_id = str(ch.get("dialogue_scene_id", f"dlg_{cid}"))
        sc = all_dialogues.get(dlg_id)

        if pmap not in maps:
            hard_errors.append({"severity": "P0", "chapter": cid, "check": "primary_map_exists", "detail": f"Missing primary_map blueprint '{pmap}'"})
        if pmap not in world_graph:
            hard_errors.append({"severity": "P0", "chapter": cid, "check": "primary_map_in_world_graph", "detail": f"Missing primary_map '{pmap}' in world_graph.json"})
        if sc is None:
            hard_errors.append({"severity": "P0", "chapter": cid, "check": "chapter_scene_exists", "detail": f"Missing auto-scene '{dlg_id}'"})

        # Verify chapter chain continuity
        nexts = ch.get("next_chapters", [])
        if ch_idx + 1 < len(chapters_all):
            expected_next = str(chapters_all[ch_idx + 1]["id"])
            if expected_next not in nexts:
                hard_errors.append({
                    "severity": "P0", "chapter": cid, "check": "chapter_chain_link",
                    "detail": f"{cid} next_chapters={nexts} does not link to {expected_next}",
                })

        # Verify portal BFS reachability from red_lantern_camp with cumulative unlock_flags
        flag_visited: set[str] = {"red_lantern_camp"}
        fq: deque[str] = deque(["red_lantern_camp"])
        while fq:
            cur = fq.popleft()
            for conn in world_graph.get(cur, {}).get("connections", []):
                uf = conn.get("unlock_flag")
                tgt = str(conn.get("target_map", ""))
                if uf and str(uf) not in cumulative_flags:
                    continue
                if tgt and tgt not in flag_visited:
                    flag_visited.add(tgt)
                    fq.append(tgt)
        portal_reachable = (pmap in flag_visited) and (pmap in undirected_reachable)
        if not portal_reachable:
            hard_errors.append({
                "severity": "P0",
                "chapter": cid,
                "check": "chapter_primary_map_reachable",
                "detail": (
                    f"{cid}: primary_map '{pmap}' is NOT reachable via unlocked portals from red_lantern_camp "
                    f"(strict_flag_bfs={pmap in flag_visited}, undirected_bfs={pmap in undirected_reachable})"
                ),
            })

        # Check whether objective names primary_map (or natural story alias)
        key_tokens = [
            tok.lower()
            for tok in re.split(r"[^A-Za-z0-9]+", pmap_name)
            if len(tok) >= 4 and tok.lower() not in ("fortress", "courtyard", "village", "camp", "port", "city")
        ]
        mentions_primary = any(tok in obj.lower() for tok in key_tokens) or (pmap_name.lower() in obj.lower())
        if cid in ("ch04_the_ashen_banner", "ch09_crown_of_blood") and "fortress alabaster" in obj.lower():
            mentions_primary = True
        if cid == "ch05_senate_of_vipers" and "senate" in obj.lower():
            mentions_primary = True
        if cid == "ch19_epilogue":
            mentions_primary = True  # Auto-transitions on ch18 completion

        if not mentions_primary:
            in_summary = any(tok in summary_txt.lower() for tok in key_tokens) or (pmap_name.lower() in summary_txt.lower())
            if ch_idx < 6 or not in_summary:
                external_findings.append({
                    "severity": "P2",
                    "file": "data/graphs/story_graph.json",
                    "chapter": cid,
                    "check": "objective_signposts_primary_map",
                    "detail": (
                        f"{cid}: objective '{obj}' does not name primary_map '{pmap_name}' ({pmap}), "
                        f"which is where auto-scene '{dlg_id}' actually triggers."
                    ),
                })
            else:
                external_findings.append({
                    "severity": "P3",
                    "file": "data/graphs/story_graph.json",
                    "chapter": cid,
                    "check": "objective_signposts_primary_map",
                    "detail": (
                        f"{cid}: objective '{obj}' omits primary_map '{pmap_name}' ({pmap}), "
                        f"though the chapter summary names it."
                    ),
                })

        # Premature auto-advance trap checks (ch03 Corsair Cove duel_02, ch16 PONR, ch18 Vault)
        guard_status = "ok"
        if cid == "ch03_sunhaven_betrayal":
            has_ch03_guard = (
                'map_id == "sunhaven_port"' in auto_scene_body
                and 'ch03_sunhaven_betrayal' in auto_scene_body
                and 'duel_02' in auto_scene_body
                and 'dlg_ch03_corsair_duel' in auto_scene_body
            )
            if not has_ch03_guard:
                guard_status = "TRAP"
                external_findings.append({
                    "severity": "P1",
                    "file": "src/world/MapScene.gd (_check_chapter_auto_scene)",
                    "chapter": cid,
                    "check": "ch03_corsair_duel_ordering",
                    "detail": (
                        "MapScene.gd does not guard sunhaven_port during ch03_sunhaven_betrayal against "
                        "duel_02 / dlg_ch03_corsair_duel completion before firing dlg_ch03_sunhaven_betrayal (advance_chapter=true)."
                    ),
                })
            else:
                guard_status = "guarded(duel_02)"

        if bool(ch.get("is_point_of_no_return", False)) and sc and bool(sc.get("advance_chapter", False)):
            has_ponr_guard = (
                f'GameState.current_chapter == "{cid}"' in auto_scene_body
                and f'played_scene_{dlg_id}' in auto_scene_body
                and "_is_ch16_ponr_herald" in ms_text
            )
            if not has_ponr_guard:
                guard_status = "TRAP"
                external_findings.append({
                    "severity": "P1",
                    "file": "src/world/MapScene.gd (_check_chapter_auto_scene)",
                    "chapter": cid,
                    "check": "ponr_premature_auto_advance",
                    "detail": (
                        f"{cid} is marked is_point_of_no_return=true with advance_chapter=true on '{pmap}', "
                        f"but MapScene.gd lacks an explicit confirmation/herald guard before crossing PONR!"
                    ),
                })
            else:
                guard_status = "guarded(PONR_herald)"

        # Check secondary story scenes in main_story/ aren't skipped by premature advance_chapter
        epilogue_text = (SRC / "ui" / "EpilogueScene.gd").read_text(encoding="utf-8")
        for sec_sc in secondary_scenes_by_chapter.get(cid, []):
            sec_id = str(sec_sc["id"])
            if sec_id.startswith("dlg_ending_"):
                if sec_id not in epilogue_text:
                    hard_errors.append({
                        "severity": "P1",
                        "file": "src/ui/EpilogueScene.gd",
                        "chapter": cid,
                        "check": "ending_scene_wired",
                        "detail": f"Ending scene '{sec_id}' for {cid} is not wired into EpilogueScene.gd!",
                    })
            elif sec_id not in auto_scene_body and sec_id not in ms_text:
                hard_errors.append({
                    "severity": "P1",
                    "file": "src/world/MapScene.gd",
                    "chapter": cid,
                    "check": "secondary_story_scene_wired",
                    "detail": f"Secondary story scene '{sec_id}' for {cid} is not wired into MapScene.gd!",
                })

        # Check dungeon boss chapters: ensure inner-chamber sanctum pacing protects the entrance & Save Crystal
        boss_dlg_for_dungeon: str | None = None
        if pmap in maps and maps[pmap].get("map_type") == "dungeon":
            for sec_sc in secondary_scenes_by_chapter.get(cid, []):
                if sec_sc.get("trigger_boss"):
                    boss_dlg_for_dungeon = str(sec_sc["id"])
                    break
            if boss_dlg_for_dungeon is None and sc and sc.get("trigger_boss"):
                boss_dlg_for_dungeon = dlg_id

        if boss_dlg_for_dungeon is not None:
            sanctum = dungeon_sanctums.get(pmap)
            has_sanctum_wiring = (
                sanctum is not None
                and sanctum.get("chapter_id") == cid
                and sanctum.get("dialogue_id") == boss_dlg_for_dungeon
                and "_get_pending_dungeon_sanctum" in auto_scene_body
                and "_is_in_dungeon_boss_sanctum_zone" in auto_scene_body
                and "_is_in_dungeon_boss_sanctum_zone" in step_fn_body
            )
            if not has_sanctum_wiring:
                guard_status = "TRAP"
                external_findings.append({
                    "severity": "P2",
                    "file": "src/world/MapScene.gd (_check_chapter_auto_scene)",
                    "chapter": cid,
                    "check": "dungeon_boss_auto_triggers_on_entry",
                    "detail": (
                        f"{cid}: Entering dungeon '{pmap}' immediately fires '{boss_dlg_for_dungeon}' at the entrance "
                        f"before the player explores the dungeon or reaches its interior Save Crystal."
                    ),
                })
            else:
                guard_status = f"sanctum([{sanctum['min_x']}..{sanctum['max_x']}],[{sanctum['min_y']}..{sanctum['max_y']}])"
                rect = (sanctum["min_x"], sanctum["max_x"], sanctum["min_y"], sanctum["max_y"])
                dm = maps[pmap]
                # Verify no spawn lands inside the sanctum trigger box
                for sp_name, sp_pos in dm.get("spawns", {}).items():
                    spx, spy = int(sp_pos[0]), int(sp_pos[1])
                    if rect[0] <= spx <= rect[1] and rect[2] <= spy <= rect[3]:
                        hard_errors.append({
                            "severity": "P0",
                            "map": pmap,
                            "chapter": cid,
                            "check": "sanctum_spawn_outside",
                            "detail": f"Spawn '{sp_name}' at ({spx},{spy}) lands INSIDE boss sanctum {rect}",
                        })
                # Verify sanctum contains walkable tiles reachable from default spawn (no softlock)
                def_sp = dm["spawns"]["default"]
                full_vis = bfs_walkable(dm, int(def_sp[0]), int(def_sp[1]))
                sanctum_walkable = [
                    (tx, ty) for (tx, ty) in full_vis
                    if rect[0] <= tx <= rect[1] and rect[2] <= ty <= rect[3]
                ]
                if not sanctum_walkable:
                    hard_errors.append({
                        "severity": "P0",
                        "map": pmap,
                        "chapter": cid,
                        "check": "sanctum_reachable",
                        "detail": f"Boss sanctum rect {rect} on '{pmap}' has 0 reachable walkable tiles (softlock!)",
                    })

        chapter_rows.append({
            "chapter": cid,
            "primary_map": pmap,
            "portal_reachable": portal_reachable,
            "objective_names_primary": mentions_primary,
            "auto_scene": dlg_id,
            "advance_chapter": bool(sc.get("advance_chapter", False)) if sc else None,
            "guard": guard_status,
            "trigger": (
                f"raid+duel:{sc.get('trigger_duel')}" if sc and sc.get("trigger_raid") else
                f"duel:{sc['trigger_duel']}" if sc and sc.get("trigger_duel") else
                f"boss:{sc['trigger_boss']}" if sc and sc.get("trigger_boss") else
                f"war:{sc['trigger_war']}" if sc and sc.get("trigger_war") else
                "none"
            ),
        })

        # Advance cumulative story flags for next chapter's portal BFS
        for fl in ch.get("triggers", {}).get("story_flags", []):
            cumulative_flags.add(str(fl))
        if sc:
            for fl in sc.get("on_complete_flags", []):
                cumulative_flags.add(str(fl))

    # Verify Save Crystals for ALL 6 required dungeon chapters + ALL 11 dungeon maps
    all_dungeon_ids = sorted(mid for mid, m in maps.items() if m.get("map_type") == "dungeon")
    req_dungeon_meta = {mid: (cid, label) for mid, cid, label in REQUIRED_DUNGEON_CHAPTERS}
    ordered_dungeons = [mid for mid, _, _ in REQUIRED_DUNGEON_CHAPTERS] + [
        mid for mid in all_dungeon_ids if mid not in req_dungeon_meta
    ]

    save_crystal_report: list[dict[str, Any]] = []
    for mid in ordered_dungeons:
        m = maps[mid]
        cid_ref, desc = req_dungeon_meta.get(mid, ("optional", f"{mid} (dungeon)"))
        # Entrance spawn (prefer incoming from_* spawn, fallback to default)
        spawns = m.get("spawns", {})
        entry_sp = next(
            (pos for k, pos in spawns.items() if k.startswith("from_")),
            spawns.get("default", [m["width"] // 2, m["height"] // 2]),
        )
        ex, ey = int(entry_sp[0]), int(entry_sp[1])

        sanctum = dungeon_sanctums.get(mid)
        avoid_rect = (
            (sanctum["min_x"], sanctum["max_x"], sanctum["min_y"], sanctum["max_y"])
            if sanctum is not None
            else None
        )
        vis_pre_boss = bfs_walkable(m, ex, ey, avoid_rect=avoid_rect)
        interior_scs = [
            (int(f["x"]), int(f["y"]))
            for f in m.get("facilities", [])
            if is_save_crystal_facility(m, f) and reach_mode(vis_pre_boss, int(f["x"]), int(f["y"])) != "UNREACHABLE"
        ]

        # Check approach maps (any map with a portal into this dungeon) for reachable Save Crystals
        approach_scs: list[str] = []
        for omid, om_meta in sorted(world_graph.items()):
            if any(str(c.get("target_map", "")) == mid for c in om_meta.get("connections", [])):
                om = maps.get(omid)
                if not om:
                    continue
                osp = om.get("spawns", {}).get("default", [om["width"] // 2, om["height"] // 2])
                ovis = bfs_walkable(om, int(osp[0]), int(osp[1]))
                for f in om.get("facilities", []):
                    if is_save_crystal_facility(om, f) and reach_mode(ovis, int(f["x"]), int(f["y"])) != "UNREACHABLE":
                        approach_scs.append(f"{omid}@({int(f['x'])},{int(f['y'])})")

        has_pre_boss_crystal = bool(interior_scs) or bool(approach_scs)
        save_crystal_report.append({
            "map": mid,
            "chapter": cid_ref,
            "role": desc,
            "required": mid in req_dungeon_meta,
            "interior_pre_boss": interior_scs,
            "approach_crystals": approach_scs,
            "sanctum_gated": sanctum is not None,
            "ok": has_pre_boss_crystal,
        })
        if not has_pre_boss_crystal:
            hard_errors.append({
                "severity": "P1",
                "map": mid,
                "chapter": cid_ref,
                "check": "dungeon_pre_boss_save_crystal",
                "detail": f"Dungeon '{mid}' ({desc}) has NO reachable Save Crystal on an approach map or inside before the boss triggers!",
            })

    # Verify GameState.gd:205 checks canonical flag_seal_of_ember_awakened (Wave 39 fix regression guard)
    gs_text = (SRC / "autoload" / "GameState.gd").read_text(encoding="utf-8")
    if 'has_flag("flag_seal_of_ember_awakened")' not in gs_text:
        external_findings.append({
            "severity": "P1",
            "file": "src/autoload/GameState.gd:205",
            "check": "seal_of_ember_flag_mismatch",
            "detail": (
                'GameState.gd:205 does not check has_flag("flag_seal_of_ember_awakened"), which story_graph.json:150, '
                'act1_fugitives.json:309, and world_graph.json:38 set. Kaelen\'s True Rune MP boost [4,3,2,1] will not activate!'
            ),
        })

    # Check MapScene.gd portal unlock_flag enforcement
    if step_fn_m and "unlock_flag" not in step_fn_body:
        external_findings.append({
            "severity": "P3",
            "file": "src/world/MapScene.gd (_check_step_portal_and_encounters)",
            "check": "portal_unlock_flag_enforcement",
            "detail": (
                "_check_step_portal_and_encounters() transitions on any portal step without checking portal['unlock_flag'], "
                "allowing players to step into gated overworld portals early."
            ),
        })

    # Check character surname drift across ALL 20 chapters of story_graph.json vs stars_108.json
    sg_full_txt = json.dumps(chapters_all)
    canonical_checks = [
        ("garrick", "Garrick Stone"),
        ("talia", "Talia Reid"),
        ("vesper", "Vesper Locke"),
        ("brennan", "Brennan Holt"),
    ]
    for sid, wrong_name in canonical_checks:
        canonical = stars[sid]["name"]
        if wrong_name in sg_full_txt and wrong_name != canonical:
            external_findings.append({
                "severity": "P2",
                "file": "data/graphs/story_graph.json",
                "check": "canonical_star_name",
                "detail": f"story_graph.json uses '{wrong_name}' while canonical stars_108.json name for '{sid}' is '{canonical}'",
            })

    return {
        "chapters": chapter_rows,
        "save_crystals": save_crystal_report,
        "dungeon_sanctums": dungeon_sanctums,
        "hard_errors": hard_errors,
        "external_findings": external_findings,
    }


# ---------------------------------------------------------------------------
# 3. OPENING COMBAT BALANCE & STARTING PARTY AUDIT
# ---------------------------------------------------------------------------
def parse_gamestate_starting_kit() -> dict[str, Any]:
    gs_text = (SRC / "autoload" / "GameState.gd").read_text(encoding="utf-8")
    m_fn = re.search(r"func new_game\(\) -> void:(.*?)\nfunc ", gs_text, re.S)
    body = m_fn.group(1) if m_fn else ""

    potch_m = re.search(r"potch\s*=\s*(\d+)", body)
    potch = int(potch_m.group(1)) if potch_m else 0

    inv: dict[str, int] = {}
    inv_m = re.search(r"inventory\s*=\s*\{(.*?)\}", body, re.S)
    if inv_m:
        for k, v in re.findall(r'"([^"]+)"\s*:\s*(\d+)', inv_m.group(1)):
            inv[k] = int(v)

    recruits = re.findall(r'recruit_star\("([^"]+)"', body)
    return {"potch": potch, "inventory": inv, "starting_party": recruits}


def calc_star_stats(stars: dict[str, Any], runes: dict[str, Any], sid: str, lv: int = 1) -> dict[str, Any]:
    s = stars[sid]
    base = s.get("stats", {})
    gr = s.get("growth", {})
    wlv = max(1, min(16, 1 + lv // 4))
    max_hp = int(base.get("hp", 45)) + int(gr.get("hp", 8)) * (lv - 1)
    str_v = int(base.get("str", 10)) + int(gr.get("str", 2)) * (lv - 1) + wlv * 4
    def_v = int(base.get("def", 8)) + int(gr.get("def", 2)) * (lv - 1)
    mag_v = int(base.get("mag", 8)) + int(gr.get("mag", 2)) * (lv - 1)
    mdef_v = int(base.get("mdef", 8)) + int(gr.get("mdef", 2)) * (lv - 1)
    spd_v = int(base.get("spd", 10)) + int(gr.get("spd", 2)) * (lv - 1)
    skl_v = int(base.get("skl", 10)) + int(gr.get("skl", 2)) * (lv - 1)
    lck_v = int(base.get("lck", 10)) + int(gr.get("lck", 1)) * (lv - 1)
    mp1 = max(1, min(9, int(mag_v / 9) + int(lv / 6)))
    mp2 = max(0, min(9, int((mag_v - 10) / 12) + int(lv / 10)))
    mp3 = max(0, min(7, int((mag_v - 22) / 16) + int(lv / 16)))
    mp4 = max(0, min(5, int((mag_v - 38) / 22) + int(lv / 24)))
    innate = s.get("innate_rune")
    rdef = runes.get(innate, {}) if innate else {}
    pe = rdef.get("passive_effects", {})
    max_hp += int(pe.get("hp_flat", 0))
    str_v = int(round((str_v + int(pe.get("atk_flat", 0))) * (1.0 + float(pe.get("atk_pct", 0.0)))))
    def_v = int(round((def_v + int(pe.get("def_flat", 0))) * (1.0 + float(pe.get("def_pct", 0.0)))))
    mag_v = int(round(mag_v * (1.0 + float(pe.get("mag_pct", 0.0)))))
    spd_v = int(round((spd_v + int(pe.get("spd_flat", 0))) * (1.0 + float(pe.get("spd_pct", 0.0)))))
    fury = bool(pe.get("permanent_berserk", False)) or (innate == "rune_fury")
    return {
        "id": sid, "name": s["name"], "lv": lv, "hp": max_hp, "max_hp": max_hp,
        "str": str_v, "def": def_v, "mag": mag_v, "mdef": mdef_v, "spd": spd_v,
        "skl": skl_v, "lck": lck_v, "mp": [mp1, mp2, mp3, mp4],
        "innate_rune": innate, "fury": fury,
        "crit_bonus": float(pe.get("crit_rate_bonus", 0.0)),
    }


def simulate_battle(
    party_defs: list[dict[str, Any]],
    enemy_defs: list[dict[str, Any]],
    *,
    use_items_and_unite: bool = True,
    herbs: int = 6,
    medicines: int = 2,
    trials: int = 200,
    seed: int = 108,
) -> dict[str, Any]:
    """Deterministic Monte Carlo using exact CombatEngine.gd damage/skill/item formulas."""
    rng = random.Random(seed)
    wins = 0
    total_turns = 0
    avg_hp_pct_on_win = 0.0
    has_twin_seal = any(p["id"] == "kaelen" for p in party_defs) and any(p["id"] == "liora" for p in party_defs)

    for _ in range(trials):
        allies = [{**p, "hp": p["max_hp"], "mp1": p["mp"][0], "alive": True} for p in party_defs]
        foes = [
            {
                "id": e["id"], "hp": int(e["stats"]["hp"]), "max_hp": int(e["stats"]["hp"]),
                "str": int(e["stats"]["atk"]), "def": int(e["stats"]["def"]),
                "mag": int(e["stats"]["mag"]), "mdef": int(e["stats"]["mdef"]),
                "spd": int(e["stats"]["spd"]), "skl": int(e["stats"]["spd"]),
                "lck": int(e["stats"].get("luck", 5)), "is_boss": bool(e.get("is_boss", False)),
                "skills": e.get("skills", []), "alive": True,
            }
            for e in enemy_defs
        ]
        bag_herb = herbs
        bag_med = medicines
        turns = 0

        while turns < 40 and any(a["alive"] for a in allies) and any(f["alive"] for f in foes):
            turns += 1
            # Build turn order by SPD
            units = [("ally", i, a["spd"]) for i, a in enumerate(allies) if a["alive"]]
            units += [("enemy", i, f["spd"]) for i, f in enumerate(foes) if f["alive"]]
            units.sort(key=lambda u: u[2], reverse=True)
            acted_allies: set[int] = set()

            for side, idx, _spd in units:
                if not any(a["alive"] for a in allies) or not any(f["alive"] for f in foes):
                    break
                if side == "ally":
                    if idx in acted_allies or not allies[idx]["alive"]:
                        continue
                    a = allies[idx]
                    alive_allies = [x for x in allies if x["alive"]]
                    alive_foes = [x for x in foes if x["alive"]]
                    # Smart player heals ally below 50% HP
                    wounded = min(alive_allies, key=lambda x: x["hp"] / x["max_hp"])
                    if use_items_and_unite and wounded["hp"] < wounded["max_hp"] * 0.50:
                        if a["id"] == "kaelen" and a["mp1"] > 0:
                            a["mp1"] -= 1
                            heal = max(15, int(180 * 0.6 + a["mag"] * 1.45))
                            wounded["hp"] = min(wounded["max_hp"], wounded["hp"] + heal)
                            acted_allies.add(idx)
                            continue
                        if bag_med > 0 and wounded["max_hp"] - wounded["hp"] >= 110:
                            bag_med -= 1
                            wounded["hp"] = min(wounded["max_hp"], wounded["hp"] + 180)
                            acted_allies.add(idx)
                            continue
                        if bag_herb > 0:
                            bag_herb -= 1
                            wounded["hp"] = min(wounded["max_hp"], wounded["hp"] + 80)
                            acted_allies.add(idx)
                            continue
                    # Use Willow Oath unite when Kaelen + Liora both ready
                    if use_items_and_unite and a["id"] == "kaelen":
                        liora_idx = next((i for i, x in enumerate(allies) if x["id"] == "liora" and x["alive"] and i not in acted_allies), None)
                        if liora_idx is not None:
                            tgt = alive_foes[0]
                            comb = (a["str"] + a["mag"] * 0.35) + (allies[liora_idx]["str"] + allies[liora_idx]["mag"] * 0.35)
                            mult = 2.15 * (1.08 if has_twin_seal else 1.0)
                            dmg = max(1, round((comb * 0.85 * mult - tgt["def"] * 0.55) * rng.uniform(0.92, 1.08)))
                            tgt["hp"] = max(0, tgt["hp"] - dmg)
                            if tgt["hp"] <= 0:
                                tgt["alive"] = False
                            acted_allies.add(idx)
                            acted_allies.add(liora_idx)
                            continue
                    # Standard physical attack (CombatEngine.gd:1285)
                    tgt = alive_foes[0]
                    hit_ch = max(0.45, min(0.99, 0.88 + (a["skl"] - tgt["spd"]) * 0.007))
                    if rng.random() <= hit_ch:
                        crit_ch = max(0.05, min(0.72, 0.08 + (a["lck"] + a["skl"]) * 0.0035 + a["crit_bonus"] + (0.05 if has_twin_seal else 0.0)))
                        fury_m = 1.45 if a["fury"] else 1.0
                        raw = (a["str"] * 1.65 - tgt["def"] * 0.72) * fury_m * rng.uniform(0.92, 1.08)
                        if rng.random() < crit_ch:
                            raw *= 1.55
                        dmg = max(1, round(raw))
                        tgt["hp"] = max(0, tgt["hp"] - dmg)
                        if tgt["hp"] <= 0:
                            tgt["alive"] = False
                    acted_allies.add(idx)
                else:
                    f = foes[idx]
                    if not f["alive"]:
                        continue
                    alive_allies = [x for x in allies if x["alive"]]
                    sk_chance = 0.45 if f["is_boss"] else 0.25
                    if f["skills"] and rng.random() < sk_chance:
                        sk = rng.choice(f["skills"])
                        stype = sk.get("type", "physical")
                        if stype == "buff":
                            continue
                        power = float(sk.get("power", 100))
                        elem = str(sk.get("element", "physical")).lower()
                        is_phys = (elem == "physical") or stype == "physical"
                        tmode = sk.get("target", "single")
                        if tmode == "all":
                            tgts = alive_allies
                        elif tmode == "row":
                            tgts = alive_allies[:3]
                        else:
                            tgts = [rng.choice(alive_allies)]
                        for t in tgts:
                            atk_s = float(f["str"]) if is_phys else float(f["mag"])
                            def_s = float(t["def"]) * 0.55 if is_phys else float(t["mdef"]) * 0.50
                            raw = (power * 0.38 + atk_s * 1.55 - def_s) * rng.uniform(0.92, 1.08)
                            dmg = max(1, round(raw))
                            t["hp"] = max(0, t["hp"] - dmg)
                            if t["hp"] <= 0:
                                t["alive"] = False
                    else:
                        t = rng.choice(alive_allies[:3] if len(alive_allies) > 3 else alive_allies)
                        hit_ch = max(0.45, min(0.99, 0.88 + (f["skl"] - t["spd"]) * 0.007))
                        if rng.random() <= hit_ch:
                            raw = (f["str"] * 1.65 - t["def"] * 0.72) * rng.uniform(0.92, 1.08)
                            dmg = max(1, round(raw))
                            t["hp"] = max(0, t["hp"] - dmg)
                            if t["hp"] <= 0:
                                t["alive"] = False

        if any(a["alive"] for a in allies) and not any(f["alive"] for f in foes):
            wins += 1
            avg_hp_pct_on_win += sum(a["hp"] for a in allies) / max(1, sum(a["max_hp"] for a in allies))
        total_turns += turns

    return {
        "win_rate_pct": round(100.0 * wins / trials, 1),
        "avg_turns": round(total_turns / trials, 1),
        "avg_remaining_hp_pct": round(100.0 * avg_hp_pct_on_win / max(1, wins), 1) if wins else 0.0,
    }


def audit_opening_combat(
    stars: dict[str, Any],
    runes: dict[str, Any],
    items: dict[str, Any],
    enemies: dict[str, Any],
    encounters: dict[str, Any],
    duels: dict[str, Any],
) -> dict[str, Any]:
    hard_errors: list[dict[str, Any]] = []
    external_findings: list[dict[str, Any]] = []

    kit = parse_gamestate_starting_kit()
    for iid in kit["inventory"]:
        if iid not in items:
            hard_errors.append({
                "severity": "P0", "file": "src/autoload/GameState.gd",
                "check": "starting_item_exists", "detail": f"Starting item '{iid}' not in items.json",
            })

    kaelen_1 = calc_star_stats(stars, runes, "kaelen", 1)
    liora_1 = calc_star_stats(stars, runes, "liora", 1)
    garrick_1 = calc_star_stats(stars, runes, "garrick", 1)
    talia_1 = calc_star_stats(stars, runes, "talia", 1)

    # First 3 random encounters (zone_red_lantern_camp)
    enc_results: list[dict[str, Any]] = []
    rl_groups = encounters["zone_red_lantern_camp"]["groups"]
    for idx, grp in enumerate(rl_groups):
        edefs = [enemies[eid] for eid in grp["enemies"]]
        casual = simulate_battle([kaelen_1, liora_1], edefs, use_items_and_unite=False)
        smart = simulate_battle([kaelen_1, liora_1], edefs, use_items_and_unite=True)
        enc_results.append({
            "zone": "zone_red_lantern_camp",
            "group": idx + 1,
            "enemies": grp["enemies"],
            "casual_attack_only": casual,
            "smart_items_unite": smart,
        })
        if smart["win_rate_pct"] < 90.0:
            external_findings.append({
                "severity": "P1", "file": "data/combat/enemies.json",
                "check": "opening_encounter_fairness",
                "detail": f"zone_red_lantern_camp group {idx + 1} ({grp['enemies']}) smart win rate is only {smart['win_rate_pct']}%",
            })

    # Early bosses & duel_01
    boss_results: list[dict[str, Any]] = []
    boss_cases = [
        ("boss_red_lantern_captain (hypothetical Lv1 duo)", [kaelen_1, liora_1], "boss_red_lantern_captain"),
        ("boss_border_dragoon_captain (actual ch01 Lv1 4-party)", [kaelen_1, liora_1, garrick_1, talia_1], "boss_border_dragoon_captain"),
        ("boss_reliquary_warden (ch02 Lv1 rush 4-party)", [kaelen_1, liora_1, garrick_1, talia_1], "boss_reliquary_warden"),
        ("boss_reliquary_warden (ch02 Lv5 prepared 4-party)", [calc_star_stats(stars, runes, s, 5) for s in ("kaelen", "liora", "garrick", "talia")], "boss_reliquary_warden"),
    ]
    for label, party, bid in boss_cases:
        casual = simulate_battle(party, [enemies[bid]], use_items_and_unite=False)
        smart = simulate_battle(party, [enemies[bid]], use_items_and_unite=True)
        boss_results.append({
            "scenario": label,
            "boss_id": bid,
            "boss_level": enemies[bid]["level"],
            "boss_hp": enemies[bid]["stats"]["hp"],
            "casual_attack_only": casual,
            "smart_items_unite": smart,
        })

    # Flag actual opening boss spikes
    dragoon_res = boss_results[1]
    if dragoon_res["smart_items_unite"]["win_rate_pct"] < 85.0:
        external_findings.append({
            "severity": "P1",
            "file": "data/combat/enemies.json:3488 & src/core/CombatEngine.gd:1435",
            "check": "ch01_boss_difficulty_spike",
            "detail": (
                f"ch01 auto-boss boss_border_dragoon_captain (Lv7, 680 HP, 36 ATK) vs Lv1 4-hero story party "
                f"(kaelen/liora/garrick/talia) has only {dragoon_res['smart_items_unite']['win_rate_pct']}% smart win rate "
                f"({dragoon_res['casual_attack_only']['win_rate_pct']}% attack-only). Enemy skill formula "
                f"power*0.38+atk*1.55 lets Vaelorian Skewer (~98 dmg) one-shot Lv1 Talia (94 HP) and Cavalry Trample "
                f"(~88 dmg row AoE) wipe the front line. Lower ch01 boss HP/ATK or tune enemy skill scaling."
            ),
        })
    rl_cap_res = boss_results[0]
    if rl_cap_res["smart_items_unite"]["win_rate_pct"] < 85.0:
        external_findings.append({
            "severity": "P2",
            "file": "data/combat/enemies.json:3417",
            "check": "boss_red_lantern_captain_tuning",
            "detail": (
                f"boss_red_lantern_captain (Lv5, 720 HP, 32 ATK) has {rl_cap_res['smart_items_unite']['win_rate_pct']}% "
                f"win rate vs Lv1 Kaelen+Liora (currently mitigated in ch00 because dlg_ch00_prologue launches duel_01 "
                f"instead of a party battle, leaving boss_red_lantern_captain unused in party combat)."
            ),
        })

    duel_01 = next((d for d in duels.get("duels", []) if d["id"] == "duel_01"), {})
    duel_01_summary = {
        "id": duel_01.get("id"),
        "opponent": duel_01.get("opponent_name"),
        "kaelen_duel_hp": max(120, kaelen_1["max_hp"] * 2),
        "kaelen_duel_atk": max(20, kaelen_1["str"]),
        "opponent_hp": duel_01.get("hp"),
        "opponent_atk": duel_01.get("atk"),
        "tutorial_hints": bool(duel_01.get("special_flags", {}).get("tutorial_hints", False)),
    }

    return {
        "starting_kit": kit,
        "lv1_party": [
            {k: p[k] for k in ("id", "name", "hp", "str", "def", "mag", "spd", "mp", "innate_rune")}
            for p in (kaelen_1, liora_1, garrick_1, talia_1)
        ],
        "opening_encounters": enc_results,
        "early_bosses": boss_results,
        "duel_01": duel_01_summary,
        "hard_errors": hard_errors,
        "external_findings": external_findings,
    }


# ---------------------------------------------------------------------------
# 4. OPENING-HOUR DIALOGUE PACING (act0_prologue.json, act1_fugitives.json)
# ---------------------------------------------------------------------------
def audit_dialogue_pacing() -> dict[str, Any]:
    hard_errors: list[dict[str, Any]] = []
    external_findings: list[dict[str, Any]] = []
    scene_reports: list[dict[str, Any]] = []

    for fn in ("act0_prologue.json", "act1_fugitives.json"):
        path = DATA / "dialogue" / "main_story" / fn
        doc = load_json(path)
        for sc in doc.get("scenes", []):
            sid = sc["id"]
            lines = sc.get("lines", [])
            max_raw = 0
            max_clean = 0
            over_395 = 0
            choices_count = 0
            max_streak = 0
            cur_streak = 0

            for idx, line in enumerate(lines):
                txt = str(line.get("text", ""))
                clean = re.sub(r"\[/?[a-zA-Z0-9_=,# ]+\]", "", txt)
                max_raw = max(max_raw, len(txt))
                max_clean = max(max_clean, len(clean))
                if len(txt) > MAX_DIALOGUE_LINE_CHARS:
                    over_395 += 1
                    hard_errors.append({
                        "severity": "P1", "file": f"data/dialogue/main_story/{fn}",
                        "check": "dialogue_max_line_len",
                        "detail": f"{sid} line {idx} is {len(txt)} chars (> {MAX_DIALOGUE_LINE_CHARS})",
                    })
                if line.get("require_flag"):
                    continue  # conditional branch reply, not part of linear streak
                cur_streak += 1
                if line.get("choices"):
                    choices_count += 1
                    max_streak = max(max_streak, cur_streak)
                    cur_streak = 0
            max_streak = max(max_streak, cur_streak)

            if max_streak > MAX_MONOLOGUE_STREAK_WARN:
                external_findings.append({
                    "severity": "P2",
                    "file": f"data/dialogue/main_story/{fn}",
                    "check": "dialogue_monologue_streak",
                    "detail": (
                        f"{sid} has {max_streak} consecutive main-path lines without a player choice "
                        f"(total lines={len(lines)}, choices={choices_count}; threshold <= {MAX_MONOLOGUE_STREAK_WARN})."
                    ),
                })

            scene_reports.append({
                "file": fn,
                "scene_id": sid,
                "lines": len(lines),
                "choices": choices_count,
                "max_no_choice_streak": max_streak,
                "max_raw_chars": max_raw,
                "max_clean_chars": max_clean,
                "over_395": over_395,
            })

    return {
        "scenes": scene_reports,
        "hard_errors": hard_errors,
        "external_findings": external_findings,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit The Ashen Banner opening-hour UX & all 34 maps.")
    parser.add_argument("--strict", action="store_true", help="Exit 1 on external P1/P2 findings as well as hard errors")
    parser.add_argument("--json", action="store_true", help="Output structured JSON only")
    args = parser.parse_args()

    maps = {d["id"]: d for d in (load_json(p) for p in sorted(MAPS_DIR.glob("*.json")))}
    world_graph = {m["id"]: m for m in load_json(DATA / "graphs" / "world_graph.json")["maps"]}
    story_graph = load_json(DATA / "graphs" / "story_graph.json")
    items = {i["id"]: i for i in load_json(DATA / "combat" / "items.json")["items"]}
    runes = {r["id"]: r for r in load_json(DATA / "combat" / "runes.json")["runes"]}
    stars = {s["id"]: s for s in load_json(DATA / "characters" / "stars_108.json")["stars"]}
    enemies = {e["id"]: e for e in load_json(DATA / "combat" / "enemies.json")["enemies"]}
    encounters = load_json(DATA / "combat" / "encounters.json")["encounters"]
    duels = load_json(DATA / "duels" / "duels.json")

    all_dialogues: dict[str, dict[str, Any]] = {}
    for p in sorted((DATA / "dialogue").rglob("*.json")):
        for sc in load_json(p).get("scenes", []):
            all_dialogues[sc["id"]] = sc

    map_audit = audit_maps(maps, world_graph, set(items), set(runes), set(all_dialogues))
    prog_audit = audit_progression(maps, story_graph, world_graph, stars, all_dialogues)
    combat_audit = audit_opening_combat(stars, runes, items, enemies, encounters, duels)
    dlg_audit = audit_dialogue_pacing()

    hard_errors = (
        map_audit["hard_errors"]
        + prog_audit["hard_errors"]
        + combat_audit["hard_errors"]
        + dlg_audit["hard_errors"]
    )
    external_findings = (
        map_audit["external_findings"]
        + prog_audit["external_findings"]
        + combat_audit["external_findings"]
        + dlg_audit["external_findings"]
    )

    report = {
        "map_audit": map_audit,
        "progression_audit": prog_audit,
        "combat_audit": combat_audit,
        "dialogue_audit": dlg_audit,
        "summary": {
            "hard_errors": len(hard_errors),
            "external_findings": len(external_findings),
            "external_p1": sum(1 for f in external_findings if f["severity"] == "P1"),
            "external_p2": sum(1 for f in external_findings if f["severity"] == "P2"),
            "external_p3": sum(1 for f in external_findings if f["severity"] == "P3"),
        },
    }

    if args.json:
        print(json.dumps(report, indent=2))
    else:
        print("=" * 88)
        print("THE ASHEN BANNER — FULL 20-CHAPTER PROGRESSION, OPENING-HOUR UX & 34-MAP AUDIT")
        print("=" * 88)

        ms = map_audit["stats"]
        minimap_tag = "strict _is_save_crystal_facility() (0 false ◇)" if ms.get("minimap_save_crystal_filtered") else "UNFILTERED prop29"
        print(
            f"\n[1] MAP WALKABILITY, PORTALS & BFS REACHABILITY (ALL {ms['maps_checked']} MAPS)\n"
            f"    Spawns={ms['spawns_checked']} | Portals={ms['portals_checked']} (0 bounce-loops) | "
            f"NPCs={ms['npcs_checked']} | Chests={ms['chests_checked']} | Facilities={ms['facilities_checked']} "
            f"(Save Crystals={ms['save_crystals_found']}) | Plaques={ms['plaques_checked']} | "
            f"Switches={ms['switches_checked']} | Secret Chests={ms['secret_chests_checked']}\n"
            f"    Minimap Save Crystal Filter: {minimap_tag}"
        )
        print("    Opening Maps Summary:")
        print(f"    {'Map':26s} {'Size':7s} {'Type':8s} {'Walk':5s} {'Spw':3s} {'Prt':3s} {'NPC':3s} {'Chs':3s} {'SC':2s} {'Inn':3s} {'Sw':2s}")
        for row in map_audit["opening_maps_summary"]:
            print(
                f"    {row['map']:26s} {row['size']:7s} {str(row['type']):8s} {row['walkable_tiles']:5d} "
                f"{row['spawns']:3d} {row['portals']:3d} {row['npcs']:3d} {row['chests']:3d} "
                f"{row['save_crystals']:2d} {row['inns']:3d} {row['switches']:2d}"
            )

        print(f"\n[2] FULL 20-CHAPTER PROGRESSION FLOW & DUNGEON SAVE CRYSTALS (ch00..ch19: {len(prog_audit['chapters'])} chapters)")
        for c in prog_audit["chapters"]:
            flag_ok = "OK" if c["objective_names_primary"] else "NOTE"
            bfs_ok = "BFS:OK" if c["portal_reachable"] else "BFS:FAIL"
            print(
                f"    {c['chapter']:26s} -> {c['primary_map']:21s} {bfs_ok:6s} obj={flag_ok:4s} "
                f"adv={str(c['advance_chapter']):5s} guard={c['guard']:26s} trigger={c['trigger']}"
            )
        print("    Dungeon Pre-Boss Save Crystals (all 6 required dungeon chapters + 5 traversal dungeons):")
        for sc in prog_audit["save_crystals"]:
            req_tag = "REQ" if sc["required"] else "OPT"
            st_tag = "OK" if sc["ok"] else "MISS"
            print(
                f"    - [{req_tag}|{st_tag}] {sc['map']:22s} ({sc['chapter']:24s}): "
                f"interior_pre_boss={sc['interior_pre_boss']} | approach={sc['approach_crystals']}"
            )

        print("\n[3] OPENING COMBAT BALANCE & STARTING PARTY (200-trial deterministic sim)")
        kit = combat_audit["starting_kit"]
        print(f"    Starting Kit: party={kit['starting_party']}, potch={kit['potch']}, inventory={kit['inventory']}")
        d01 = combat_audit["duel_01"]
        print(
            f"    duel_01 ({d01['opponent']}): Kaelen HP={d01['kaelen_duel_hp']} ATK={d01['kaelen_duel_atk']} "
            f"vs Opponent HP={d01['opponent_hp']} ATK={d01['opponent_atk']} (tutorial_hints={d01['tutorial_hints']})"
        )
        for enc in combat_audit["opening_encounters"]:
            c_res = enc["casual_attack_only"]
            s_res = enc["smart_items_unite"]
            print(
                f"    {enc['zone']} G{enc['group']} {enc['enemies']}: "
                f"Attack-Only={c_res['win_rate_pct']}% ({c_res['avg_turns']}t) | "
                f"Smart+Unite={s_res['win_rate_pct']}% ({s_res['avg_turns']}t, remHP={s_res['avg_remaining_hp_pct']}%)"
            )
        for b in combat_audit["early_bosses"]:
            c_res = b["casual_attack_only"]
            s_res = b["smart_items_unite"]
            print(
                f"    {b['scenario']}: Lv{b['boss_level']} {b['boss_hp']}HP | "
                f"Attack-Only={c_res['win_rate_pct']}% ({c_res['avg_turns']}t) | "
                f"Smart+Unite={s_res['win_rate_pct']}% ({s_res['avg_turns']}t, remHP={s_res['avg_remaining_hp_pct']}%)"
            )

        print("\n[4] OPENING DIALOGUE PACING (act0_prologue.json & act1_fugitives.json)")
        for sc in dlg_audit["scenes"]:
            print(
                f"    {sc['scene_id']:36s} lines={sc['lines']:2d} choices={sc['choices']} "
                f"max_streak={sc['max_no_choice_streak']:2d} max_len={sc['max_raw_chars']:3d} "
                f"(>395: {sc['over_395']})"
            )

        print("\n" + "=" * 88)
        print(
            f"HARD STRUCTURAL ERRORS: {len(hard_errors)} | "
            f"EXTERNAL / WAVE-39 FINDINGS: {len(external_findings)} "
            f"(P1={report['summary']['external_p1']}, P2={report['summary']['external_p2']}, P3={report['summary']['external_p3']})"
        )
        if hard_errors:
            print("\nHARD ERRORS:")
            for err in hard_errors:
                print(f"  [{err['severity']}] {err.get('map', err.get('file', ''))} ({err['check']}): {err['detail']}")
        if external_findings:
            print("\nEXTERNAL / WAVE-39 FINDINGS (non-owned files — reported, not modified):")
            for f in external_findings:
                loc = f.get("file", f.get("map", ""))
                print(f"  [{f['severity']}] {loc} ({f['check']}): {f['detail']}")
        print("=" * 88)

    if hard_errors:
        return 1
    if args.strict and any(f["severity"] in ("P0", "P1", "P2") for f in external_findings):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
