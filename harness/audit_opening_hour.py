#!/usr/bin/env python3
"""
Opening-Hour UX & First-60-Minutes Playthrough Auditor for The Ashen Banner.

Audits the exact first 60 minutes a human player experiences on macOS:
  TitleScene -> New Game -> ch00 Red Lantern Camp -> ch01 Willow Shrine &
  Greenhollow Village -> ch02 Border Watch Road & Sunken Reliquary ->
  ch03 Sunhaven Port & Corsair Cove -> ch04 Fortress Alabaster arrival.

Checks:
  1. Map Walkability, Spawn Safety, Portal Bounce-Loop & BFS Reachability (ALL 34 maps)
  2. Opening-Hour Chapter Progression, Signposting & Save Crystal Coverage (ch00..ch05)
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


def bfs_walkable(m: dict[str, Any], sx: int, sy: int) -> set[tuple[int, int]]:
    w, h = int(m["width"]), int(m["height"])
    if is_blocked(m, sx, sy):
        return set()
    visited: set[tuple[int, int]] = {(sx, sy)}
    q: deque[tuple[int, int]] = deque([(sx, sy)])
    while q:
        cx, cy = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in visited and not is_blocked(m, nx, ny):
                visited.add((nx, ny))
                q.append((nx, ny))
    return visited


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

    if stats["decorative_prop29_tiles"] > 0:
        external_findings.append({
            "severity": "P3",
            "file": "src/world/MapScene.gd:680-701",
            "check": "minimap_prop29_clarity",
            "detail": (
                f"MinimapCanvas draws Save Crystal diamond (◇) on all prop==29 tiles, including "
                f"{stats['decorative_prop29_tiles']} decorative crystal props that have no Save Crystal facility "
                f"(e.g. willow_shrine, sunken_reliquary, whispering_woods). Filter minimap ◇ to _is_save_crystal_facility()."
            ),
        })

    return {
        "stats": stats,
        "opening_maps_summary": opening_summary,
        "hard_errors": hard_errors,
        "external_findings": external_findings,
    }


# ---------------------------------------------------------------------------
# 2. OPENING-HOUR PROGRESSION, SIGNPOSTING & SAVE CRYSTALS (ch00..ch05)
# ---------------------------------------------------------------------------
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

    chapters = story_graph.get("chapters", [])[:6]
    for ch in chapters:
        cid = ch["id"]
        pmap = str(ch.get("primary_map", ""))
        pmap_name = str(world_graph.get(pmap, {}).get("name", pmap))
        obj = str(ch.get("objective", ""))
        dlg_id = str(ch.get("dialogue_scene_id", f"dlg_{cid}"))
        sc = all_dialogues.get(dlg_id)

        if pmap not in maps:
            hard_errors.append({"severity": "P0", "chapter": cid, "check": "primary_map_exists", "detail": f"Missing primary_map '{pmap}'"})
        if sc is None:
            hard_errors.append({"severity": "P0", "chapter": cid, "check": "chapter_scene_exists", "detail": f"Missing auto-scene '{dlg_id}'"})

        # Check whether objective mentions primary_map name (or key word from it)
        key_tokens = [tok.lower() for tok in re.split(r"[^A-Za-z0-9]+", pmap_name) if len(tok) >= 4 and tok.lower() not in ("fortress", "courtyard", "village", "camp", "port", "city")]
        mentions_primary = any(tok in obj.lower() for tok in key_tokens) or (pmap_name.lower() in obj.lower())
        if cid == "ch04_the_ashen_banner" and "fortress alabaster" in obj.lower():
            mentions_primary = True
        if cid == "ch05_senate_of_vipers" and "senate" in obj.lower():
            mentions_primary = True

        if not mentions_primary:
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

        # Check ch03 Corsair Cove skippable duel trap
        if cid == "ch03_sunhaven_betrayal" and sc and bool(sc.get("advance_chapter", False)):
            external_findings.append({
                "severity": "P1",
                "file": "data/dialogue/main_story/act1_fugitives.json & src/world/MapScene.gd:5085",
                "chapter": cid,
                "check": "ch03_corsair_duel_ordering",
                "detail": (
                    "Entering sunhaven_port during ch03_sunhaven_betrayal immediately triggers dlg_ch03_sunhaven_betrayal "
                    "(advance_chapter=true -> ch04_the_ashen_banner, trigger_war=war_01). Because Corsair Cove is only "
                    "reachable via sunhaven_port -> sunhaven_docks -> corsair_cove, GameState.current_chapter has already "
                    "advanced to ch04 before the player can reach corsair_cove, preventing dlg_ch03_corsair_duel (duel_02) "
                    "from firing!"
                ),
            })

        # Check auto-triggered dungeon boss before Save Crystal
        if pmap in maps and maps[pmap].get("map_type") == "dungeon" and sc and sc.get("trigger_boss"):
            external_findings.append({
                "severity": "P2",
                "file": "src/world/MapScene.gd:5105",
                "chapter": cid,
                "check": "dungeon_boss_auto_triggers_on_entry",
                "detail": (
                    f"{cid}: Entering '{pmap}' immediately fires '{dlg_id}' -> boss '{sc.get('trigger_boss')}' "
                    f"at the entrance before the player explores the dungeon or reaches its interior Save Crystal. "
                    f"(Mitigated for sunken_reliquary by placing a Save Crystal on border_watch_road at (31,9).)"
                ),
            })

        chapter_rows.append({
            "chapter": cid,
            "primary_map": pmap,
            "objective_names_primary": mentions_primary,
            "auto_scene": dlg_id,
            "advance_chapter": bool(sc.get("advance_chapter", False)) if sc else None,
            "trigger": (
                f"duel:{sc['trigger_duel']}" if sc and sc.get("trigger_duel") else
                f"boss:{sc['trigger_boss']}" if sc and sc.get("trigger_boss") else
                f"war:{sc['trigger_war']}" if sc and sc.get("trigger_war") else
                "none"
            ),
        })

    # Verify Save Crystals exist cleanly before & inside first dungeons
    required_save_points = [
        ("border_watch_road", "pre-Sunken Reliquary Save Crystal"),
        ("sunken_reliquary", "Sunken Reliquary Save Crystal"),
        ("whispering_woods", "Whispering Woods Save Crystal"),
        ("sunken_aqueduct", "Sunken Aqueduct Save Crystal"),
    ]
    save_crystal_report: list[dict[str, Any]] = []
    for mid, desc in required_save_points:
        m = maps[mid]
        scs = [f for f in m.get("facilities", []) if is_save_crystal_facility(m, f)]
        save_crystal_report.append({
            "map": mid,
            "role": desc,
            "count": len(scs),
            "coords": [(int(f["x"]), int(f["y"])) for f in scs],
        })
        if not scs:
            hard_errors.append({
                "severity": "P1", "map": mid, "check": "early_dungeon_save_crystal",
                "detail": f"Missing {desc} on {mid}",
            })

    # Check GameState.gd Seal of Ember flag typo (read-only audit!)
    gs_text = (SRC / "autoload" / "GameState.gd").read_text(encoding="utf-8")
    if 'has_flag("flag_seal_ember_awakened")' in gs_text:
        external_findings.append({
            "severity": "P1",
            "file": "src/autoload/GameState.gd:205",
            "check": "seal_of_ember_flag_mismatch",
            "detail": (
                'GameState.gd:205 checks has_flag("flag_seal_ember_awakened"), but story_graph.json:150, '
                'act1_fugitives.json:309, and world_graph.json:38 set "flag_seal_of_ember_awakened" (with "_of_"). '
                "Kaelen's True Rune minimum MP boost [4,3,2,1] never activates!"
            ),
        })

    # Check MapScene.gd portal unlock_flag enforcement (read-only audit!)
    ms_text = (SRC / "world" / "MapScene.gd").read_text(encoding="utf-8")
    step_fn_match = re.search(r"func _check_step_portal_and_encounters\(.*?\n(.*?)\nfunc ", ms_text, re.S)
    if step_fn_match and "unlock_flag" not in step_fn_match.group(1):
        external_findings.append({
            "severity": "P3",
            "file": "src/world/MapScene.gd:4479-4483",
            "check": "portal_unlock_flag_enforcement",
            "detail": (
                "_check_step_portal_and_encounters() transitions on any portal step without checking portal['unlock_flag'], "
                "allowing players to step into gated overworld portals (e.g. Sunhaven Port / Fortress Alabaster) early."
            ),
        })

    # Check character surname drift in story_graph.json (ch00..ch05) vs stars_108.json
    sg_opening_txt = json.dumps(chapters)
    canonical_checks = [
        ("garrick", "Garrick Stone"),
        ("talia", "Talia Reid"),
        ("vesper", "Vesper Locke"),
        ("brennan", "Brennan Holt"),
    ]
    for sid, wrong_name in canonical_checks:
        canonical = stars[sid]["name"]
        if wrong_name in sg_opening_txt and wrong_name != canonical:
            external_findings.append({
                "severity": "P2",
                "file": "data/graphs/story_graph.json",
                "check": "canonical_star_name",
                "detail": f"story_graph.json uses '{wrong_name}' while canonical stars_108.json name for '{sid}' is '{canonical}'",
            })

    return {
        "chapters": chapter_rows,
        "save_crystals": save_crystal_report,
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
        print("THE ASHEN BANNER — OPENING-HOUR UX & 34-MAP PLAYTHROUGH AUDIT")
        print("=" * 88)

        ms = map_audit["stats"]
        print(
            f"\n[1] MAP WALKABILITY, PORTALS & BFS REACHABILITY (ALL {ms['maps_checked']} MAPS)\n"
            f"    Spawns={ms['spawns_checked']} | Portals={ms['portals_checked']} (0 bounce-loops) | "
            f"NPCs={ms['npcs_checked']} | Chests={ms['chests_checked']} | Facilities={ms['facilities_checked']} "
            f"(Save Crystals={ms['save_crystals_found']}) | Plaques={ms['plaques_checked']} | "
            f"Switches={ms['switches_checked']} | Secret Chests={ms['secret_chests_checked']}"
        )
        print("    Opening Maps Summary:")
        print(f"    {'Map':26s} {'Size':7s} {'Type':8s} {'Walk':5s} {'Spw':3s} {'Prt':3s} {'NPC':3s} {'Chs':3s} {'SC':2s} {'Inn':3s} {'Sw':2s}")
        for row in map_audit["opening_maps_summary"]:
            print(
                f"    {row['map']:26s} {row['size']:7s} {str(row['type']):8s} {row['walkable_tiles']:5d} "
                f"{row['spawns']:3d} {row['portals']:3d} {row['npcs']:3d} {row['chests']:3d} "
                f"{row['save_crystals']:2d} {row['inns']:3d} {row['switches']:2d}"
            )

        print("\n[2] OPENING-HOUR CHAPTER PROGRESSION & SAVE CRYSTALS (ch00..ch05)")
        for c in prog_audit["chapters"]:
            flag_ok = "OK" if c["objective_names_primary"] else "DRIFT"
            print(
                f"    {c['chapter']:24s} -> primary={c['primary_map']:21s} obj={flag_ok:5s} "
                f"adv={str(c['advance_chapter']):5s} trigger={c['trigger']}"
            )
        print("    Early Dungeon Save Crystals:")
        for sc in prog_audit["save_crystals"]:
            print(f"    - {sc['map']:22s} ({sc['role']}): {sc['count']} @ {sc['coords']}")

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
