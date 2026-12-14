#!/usr/bin/env python3
"""Dialogue Wiring Auditor for The Ashen Banner.

Scans all dialogue JSON files under data/dialogue/ and audits every scene_id
against all runtime and data trigger sources across the repository:
  - data/graphs/story_graph.json
  - data/characters/stars_108.json & data/graphs/star_recruitment_graph.json
  - data/quests/side_quests.json
  - data/dialogue/**/*.json (next_scene / next_dialogue chain links)
  - src/**/*.gd (exact string literals and dynamic templates/prefix matchers)
  - data/world/maps/*.json (dialogue_id on NPCs, events, facilities, interactables)

Classifies every scene_id into one of:
  - wired_main_story
  - wired_recruitment
  - wired_bond
  - wired_world_npc
  - wired_castle_banter
  - wired_side_quest
  - ORPHANED

Usage:
  python3 harness/verify_dialogue_wiring.py --report   # Prints full report, exits 0
  python3 harness/verify_dialogue_wiring.py --strict   # Prints full report, exits 1 if any ORPHANED
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict, deque
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
DIALOGUE_DIR = DATA_DIR / "dialogue"
MAPS_DIR = DATA_DIR / "world" / "maps"
SRC_DIR = ROOT / "src"

FORTRESS_WINGS = {
    "fortress_courtyard",
    "fortress_great_hall",
    "fortress_market_wing",
    "fortress_docks_garden",
}

CATEGORIES = [
    "wired_main_story",
    "wired_recruitment",
    "wired_bond",
    "wired_world_npc",
    "wired_castle_banter",
    "wired_side_quest",
    "ORPHANED",
]

CHAIN_KEYS = ("next_scene", "next_dialogue", "next_scene_id", "chain_scene", "jump_scene")
MAP_DLG_KEYS = ("dialogue_id", "dialogue_scene_id", "scene_id")
QUEST_DLG_KEYS = (
    "dialogue_id",
    "dialogue_scene_id",
    "scene_id",
    "intro_dialogue",
    "complete_dialogue",
    "start_dialogue",
    "end_dialogue",
)


def load_json(path: Path) -> Any:
    if not path.exists():
        return {}
    return json.loads(path.read_text(encoding="utf-8"))


def strip_gd_comments(text: str) -> str:
    """Strip GDScript single-line comments while preserving string contents."""
    out_lines: list[str] = []
    for line in text.splitlines():
        in_single = False
        in_double = False
        escaped = False
        cut = len(line)
        for idx, ch in enumerate(line):
            if escaped:
                escaped = False
                continue
            if ch == "\\":
                escaped = True
                continue
            if ch == '"' and not in_single:
                in_double = not in_double
            elif ch == "'" and not in_double:
                in_single = not in_single
            elif ch == "#" and not in_single and not in_double:
                cut = idx
                break
        out_lines.append(line[:cut])
    return "\n".join(out_lines)


def first_speaker_of(scene: dict[str, Any]) -> str:
    lines = scene.get("lines", scene.get("dialogue", []))
    if not isinstance(lines, list) or not lines:
        return "(no lines)"
    # Prefer the first non-narrator speaker; fall back to line 0 speaker.
    fallback = ""
    for ln in lines:
        if not isinstance(ln, dict):
            continue
        sp = str(ln.get("speaker") or ln.get("speaker_id") or "").strip()
        if not sp:
            continue
        if not fallback:
            fallback = sp
        if sp.lower() != "narrator" and str(ln.get("speaker_id", "")).lower() != "narrator":
            return sp
    return fallback or "(narrator)"


def collect_dialogue_scenes() -> tuple[dict[str, dict[str, Any]], dict[str, list[str]], list[str]]:
    """Collect every scene_id across data/dialogue/**/*.json and any internal chain links."""
    scenes: dict[str, dict[str, Any]] = {}
    chain_links: dict[str, list[str]] = defaultdict(list)
    duplicates: list[str] = []

    for path in sorted(DIALOGUE_DIR.rglob("*.json")):
        rel = path.relative_to(ROOT).as_posix()
        doc = load_json(path)
        if not isinstance(doc, dict):
            continue
        raw = doc.get("scenes", doc.get("dialogues", []))
        entries: list[tuple[str, dict[str, Any]]] = []
        if isinstance(raw, list):
            for sc in raw:
                if isinstance(sc, dict) and sc.get("id"):
                    entries.append((str(sc["id"]), sc))
        elif isinstance(raw, dict):
            for sid, sc in raw.items():
                if isinstance(sc, dict):
                    entries.append((str(sid), sc))

        for sid, sc in entries:
            if sid in scenes:
                duplicates.append(f"{sid} ({scenes[sid]['file']} vs {rel})")
            scenes[sid] = {
                "id": sid,
                "file": rel,
                "title": str(sc.get("title", "")),
                "first_speaker": first_speaker_of(sc),
                "line_count": len(sc.get("lines", [])) if isinstance(sc.get("lines"), list) else 0,
                "data": sc,
            }
            # Extract next_scene / next_dialogue chain links
            targets: list[str] = []
            for k in CHAIN_KEYS:
                val = sc.get(k)
                if isinstance(val, str) and val.strip():
                    targets.append(val.strip())
                elif isinstance(val, list):
                    for item in val:
                        if isinstance(item, str) and item.strip():
                            targets.append(item.strip())
            for ln in sc.get("lines", []):
                if not isinstance(ln, dict):
                    continue
                for k in CHAIN_KEYS:
                    val = ln.get(k)
                    if isinstance(val, str) and val.strip():
                        targets.append(val.strip())
                for ch in ln.get("choices", []):
                    if not isinstance(ch, dict):
                        continue
                    for k in CHAIN_KEYS:
                        val = ch.get(k)
                        if isinstance(val, str) and val.strip():
                            targets.append(val.strip())
            if targets:
                chain_links[sid].extend(targets)

    return scenes, chain_links, duplicates


def scan_gd_scripts(known_ids: set[str]) -> dict[str, Any]:
    """Scan all src/**/*.gd files for exact scene_id literals and dynamic trigger templates."""
    gd_files: dict[str, str] = {}
    literal_refs: dict[str, list[str]] = defaultdict(list)

    for path in sorted(SRC_DIR.rglob("*.gd")):
        rel = path.relative_to(ROOT).as_posix()
        clean = strip_gd_comments(path.read_text(encoding="utf-8"))
        gd_files[rel] = clean
        # Match quoted string literals
        for lit in set(re.findall(r'"([^"\n]+)"', clean)):
            if lit in known_ids:
                literal_refs[lit].append(rel)

    all_src = "\n".join(gd_files.values())
    map_src = gd_files.get("src/world/MapScene.gd", "")
    castle_ui_src = gd_files.get("src/castle/CastleFacilityUI.gd", "")
    epilogue_src = gd_files.get("src/ui/EpilogueScene.gd", "")
    dialogue_engine_src = gd_files.get("src/core/DialogueEngine.gd", "")
    gamestate_src = gd_files.get("src/autoload/GameState.gd", "")
    sidequest_src = gd_files.get("src/core/SideQuestEngine.gd", "")

    # Detect pre-recruited starter stars in GameState.new_game()
    pre_recruited: set[str] = set()
    m_ng = re.search(r"func\s+new_game\s*\([^)]*\).*?(?=\nfunc\s+|\Z)", gamestate_src, re.DOTALL)
    if m_ng:
        for sid in re.findall(r'recruit_star\s*\(\s*"([^"]+)"', m_ng.group(0)):
            pre_recruited.add(sid)

    # Detect bathhouse dynamic range: "banter_bathhouse_%02d" % i
    bathhouse_wired: set[str] = set()
    if "banter_bathhouse_%02d" in castle_ui_src:
        m_range = re.search(r"for\s+\w+\s+in\s+range\s*\(\s*(\d+)\s*,\s*(\d+)\s*\).*?banter_bathhouse_%02d", castle_ui_src, re.DOTALL)
        if m_range:
            lo, hi = int(m_range.group(1)), int(m_range.group(2))
            for i in range(lo, hi):
                bathhouse_wired.add(f"banter_bathhouse_{i:02d}")

    # Detect ending dialogue hooks in MapScene.gd or EpilogueScene.gd or any script
    has_dynamic_ending_hook = bool(
        re.search(r'"dlg_"\s*\+\s*(?:_?ending_id|str\([^)]*ending)', all_src)
        or re.search(r'"dlg_ending_%s"', all_src)
        or re.search(r'\.get\(\s*"dialogue_scene_id"', epilogue_src)
        or re.search(r'DataRegistry\.endings[^\n]*dialogue_scene_id', all_src)
        or ("_resolve_ending_scene_id" in epilogue_src and "_dialogue_box.play_scene" in epilogue_src)
    )

    # Detect explicit CHAPTER_CAMPFIRE_SCENES mappings in MapScene.gd / CastleFacilityUI.gd
    campfire_scenes_wired: dict[str, list[str]] = defaultdict(list)
    for rel_path, src_txt in (("src/world/MapScene.gd", map_src), ("src/castle/CastleFacilityUI.gd", castle_ui_src)):
        m_cf = re.search(r"const\s+CHAPTER_CAMPFIRE_SCENES\s*:\s*Dictionary\s*=\s*\{(.*?)\}", src_txt, re.DOTALL)
        if m_cf:
            for ch_k, dlg_v in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', m_cf.group(1)):
                if dlg_v in known_ids:
                    campfire_scenes_wired[dlg_v].append(f"{rel_path}:CHAPTER_CAMPFIRE_SCENES[{ch_k}]")

    # Detect dynamic campfire / secondary chapter hooks in MapScene.gd or CastleFacilityUI.gd
    has_dynamic_campfire_hook = bool(
        campfire_scenes_wired
        or re.search(r'_campfire', all_src)
        or re.search(r'campfire_scene', all_src)
        or re.search(r'secondary_scenes|extra_scenes', all_src)
    )

    # Detect explicit FOUNDING_MEMORY_IDS in CastleFacilityUI.gd
    founding_memories_wired: set[str] = set()
    m_fm = re.search(r"const\s+FOUNDING_MEMORY_IDS\s*:\s*Array\[String\]\s*=\s*\[(.*?)\]", castle_ui_src, re.DOTALL)
    if m_fm:
        for fid in re.findall(r'"([^"]+)"', m_fm.group(1)):
            if fid in known_ids:
                founding_memories_wired.add(fid)

    # Detect dynamic recruit replay hook (e.g. Stone Tablet / Library archive allowing replay of recruit_<sid>)
    has_recruit_archive_hook = bool(
        re.search(r'"recruit_"\s*\+', castle_ui_src)
        or re.search(r'begins_with\(\s*"recruit_"\s*\)', all_src)
    )

    # Detect dynamic world NPC prefix hook (if MapScene ever loads npc_<map_id> dynamically without map JSON)
    has_dynamic_npc_hook = bool(
        re.search(r'"npc_"\s*\+', map_src)
        or re.search(r'begins_with\(\s*"npc_"\s*\)', map_src)
    )

    # Detect next_scene / next_dialogue chain execution support in DialogueEngine / MapScene
    has_chain_support = bool(
        any(k in dialogue_engine_src or k in map_src for k in CHAIN_KEYS)
    )

    # Detect dynamic dlg_tier_* / dlg_bond_* templates
    has_dlg_tier_hook = bool(
        re.search(r'"dlg_tier_', all_src) or re.search(r'begins_with\(\s*"dlg_tier_"\s*\)', all_src)
    )
    has_dlg_bond_hook = bool(
        re.search(r'"dlg_bond_', all_src) or re.search(r'begins_with\(\s*"dlg_bond_"\s*\)', all_src)
    )

    return {
        "literal_refs": dict(literal_refs),
        "pre_recruited_stars": pre_recruited,
        "has_chapter_auto_scene": bool(
            'ch.get("dialogue_scene_id", "dlg_"' in map_src
            or ('_check_chapter_auto_scene' in map_src and 'play_scene' in map_src)
        ),
        "has_dynamic_ending_hook": has_dynamic_ending_hook,
        "has_dynamic_campfire_hook": has_dynamic_campfire_hook,
        "campfire_scenes_wired": dict(campfire_scenes_wired),
        "founding_memories_wired": founding_memories_wired,
        "has_recruit_map_hook": bool(
            '"recruit_" +' in map_src and "get_recruitable_stars_on_map" in map_src
        ),
        "has_recruit_archive_hook": has_recruit_archive_hook,
        "has_bond_archive_hook": bool(
            (
                "data/dialogue/bonds" in castle_ui_src
                or "BOND_DATA_PATHS" in castle_ui_src
                or bool(re.search(r'bonds/[^"\s]+\.json', castle_ui_src))
            )
            and ('begins_with("bond_")' in castle_ui_src or "_load_companion_bond_scenes" in castle_ui_src)
        ),
        "has_banter_star_hook": bool(
            'begins_with("banter_")' in map_src and "_find_unplayed_banter_for_star" in map_src
        ),
        "bathhouse_wired": bathhouse_wired,
        "has_map_npc_dialogue_hook": bool(
            'npc.get("dialogue_id"' in map_src and "_dialogue_box.play_scene" in map_src
        ),
        "has_dynamic_npc_hook": has_dynamic_npc_hook,
        "has_side_quest_dialogue_hook": bool(
            any(k in sidequest_src or k in map_src for k in ("quest_dialogue", "stage_dialogue"))
            or re.search(r'stage\.get\(\s*"dialogue_id"', sidequest_src + map_src)
        ),
        "has_chain_support": has_chain_support,
        "has_dlg_tier_hook": has_dlg_tier_hook,
        "has_dlg_bond_hook": has_dlg_bond_hook,
    }


def scan_map_dialogue_refs() -> dict[str, list[str]]:
    """Scan data/world/maps/*.json for dialogue_id references on NPCs, events, and facilities."""
    refs: dict[str, list[str]] = defaultdict(list)
    if not MAPS_DIR.exists():
        return refs

    for path in sorted(MAPS_DIR.glob("*.json")):
        doc = load_json(path)
        if not isinstance(doc, dict):
            continue
        mid = str(doc.get("id", path.stem))
        for bucket in ("npcs", "events", "triggers", "interactables", "facilities"):
            items = doc.get(bucket, [])
            if not isinstance(items, list):
                continue
            for item in items:
                if not isinstance(item, dict):
                    continue
                for k in MAP_DLG_KEYS:
                    val = item.get(k)
                    if isinstance(val, str) and val.strip():
                        label = str(item.get("name") or item.get("label") or item.get("id") or bucket)
                        refs[val.strip()].append(f"{mid}:{bucket}({label})")
    return dict(refs)


def scan_side_quest_refs() -> dict[str, list[str]]:
    """Scan data/quests/side_quests.json for dialogue references."""
    refs: dict[str, list[str]] = defaultdict(list)
    sq_doc = load_json(DATA_DIR / "quests" / "side_quests.json")
    for q in sq_doc.get("side_quests", []):
        if not isinstance(q, dict):
            continue
        qid = str(q.get("id", ""))
        for k in QUEST_DLG_KEYS:
            val = q.get(k)
            if isinstance(val, str) and val.strip():
                refs[val.strip()].append(f"side_quest:{qid}.{k}")
        for idx, st in enumerate(q.get("stages", [])):
            if not isinstance(st, dict):
                continue
            for k in QUEST_DLG_KEYS:
                val = st.get(k)
                if isinstance(val, str) and val.strip():
                    refs[val.strip()].append(f"side_quest:{qid}.stage[{idx}].{k}")
    return dict(refs)


def audit_dialogue_wiring() -> dict[str, Any]:
    scenes, chain_links, duplicates = collect_dialogue_scenes()
    known_ids = set(scenes.keys())

    story_doc = load_json(DATA_DIR / "graphs" / "story_graph.json")
    stars_doc = load_json(DATA_DIR / "characters" / "stars_108.json")
    srg_doc = load_json(DATA_DIR / "graphs" / "star_recruitment_graph.json")

    stars_by_id = {str(s["id"]): s for s in stars_doc.get("stars", []) if isinstance(s, dict) and s.get("id")}
    srg_by_id = {str(n["star_id"]): n for n in srg_doc.get("nodes", []) if isinstance(n, dict) and n.get("star_id")}

    gd = scan_gd_scripts(known_ids)
    map_refs = scan_map_dialogue_refs()
    quest_refs = scan_side_quest_refs()

    # Track wiring sources per scene_id: category -> list of source descriptions
    wiring: dict[str, list[tuple[str, str]]] = defaultdict(list)

    # 1. Main story chapters & endings (story_graph.json)
    if gd["has_chapter_auto_scene"]:
        for ch in story_doc.get("chapters", []):
            if not isinstance(ch, dict):
                continue
            cid = str(ch.get("id", ""))
            did = str(ch.get("dialogue_scene_id") or f"dlg_{cid}")
            if did in known_ids:
                wiring[did].append(("wired_main_story", f"story_graph:{cid} (MapScene._check_chapter_auto_scene)"))
            for extra_key in ("campfire_scene_id", "secondary_scenes", "extra_scenes", "pre_scenes", "post_scenes"):
                val = ch.get(extra_key)
                if isinstance(val, str) and val in known_ids:
                    wiring[val].append(("wired_main_story", f"story_graph:{cid}.{extra_key}"))
                elif isinstance(val, list):
                    for item in val:
                        if isinstance(item, str) and item in known_ids:
                            wiring[item].append(("wired_main_story", f"story_graph:{cid}.{extra_key}"))

    if gd["has_dynamic_ending_hook"]:
        for ed in story_doc.get("endings", []):
            if not isinstance(ed, dict):
                continue
            eid = str(ed.get("id", ""))
            did = str(ed.get("dialogue_scene_id") or f"dlg_{eid}")
            if did in known_ids:
                wiring[did].append(("wired_main_story", f"EpilogueScene.gd ending cutscene ({eid})"))

    for cf_sid, cf_sources in gd.get("campfire_scenes_wired", {}).items():
        if cf_sid in known_ids:
            wiring[cf_sid].append(("wired_main_story", ", ".join(cf_sources)))

    # 2. Recruitment scenes (stars_108.json + star_recruitment_graph.json + MapScene.gd)
    for sid, sdef in stars_by_id.items():
        rid = str(sdef.get("recruitment_dialogue_id") or sdef.get("dialogue_id") or f"recruit_{sid}")
        if rid not in known_ids:
            continue
        if rid in gd.get("founding_memories_wired", set()):
            wiring[rid].append(("wired_recruitment", f"CastleFacilityUI.gd Library Founding Memories ({sid})"))
        if gd["has_recruit_archive_hook"]:
            wiring[rid].append(("wired_recruitment", f"CastleFacilityUI recruit archive ({sid})"))
        if gd["has_recruit_map_hook"] and sid in srg_by_id:
            if sid not in gd["pre_recruited_stars"]:
                map_id = str(srg_by_id[sid].get("map_id", ""))
                wiring[rid].append(("wired_recruitment", f"star_recruitment_graph:{sid}@{map_id} (MapScene)"))

    # 3. Companion bond scenes (CastleFacilityUI.gd Library Bonds Archive)
    bond_dir = DIALOGUE_DIR / "bonds"
    bond_files = (
        {p.relative_to(ROOT).as_posix() for p in sorted(bond_dir.glob("*.json"))}
        if bond_dir.exists()
        else set()
    )
    if gd["has_bond_archive_hook"]:
        for sid, meta in scenes.items():
            sc = meta["data"]
            cat = str(sc.get("category", "")).lower()
            is_bond = (
                meta["file"] in bond_files
                or meta["file"].startswith("data/dialogue/bonds/")
                or sid.startswith("bond_")
                or sid.startswith("h2h_")
                or cat in {"bond", "bonds", "heart_to_heart", "companion_bond"}
            )
            if is_bond:
                req_stars = [str(r) for r in sc.get("required_stars", [])]
                if all(r in stars_by_id for r in req_stars):
                    wiring[sid].append(("wired_bond", "CastleFacilityUI._load_companion_bond_scenes (Library Bonds)"))

    if gd["has_dlg_bond_hook"]:
        for sid in known_ids:
            if sid.startswith("dlg_bond_"):
                wiring[sid].append(("wired_bond", "GDScript dynamic dlg_bond_* template"))

    # 4. Castle banter (fortress_banter.json via MapScene._find_unplayed_banter_for_star + Bathhouse UI)
    for sid in gd["bathhouse_wired"]:
        if sid in known_ids:
            wiring[sid].append(("wired_castle_banter", "CastleFacilityUI._open_bathhouse"))

    if gd["has_banter_star_hook"]:
        for sid, meta in scenes.items():
            if not sid.startswith("banter_"):
                continue
            sc = meta["data"]
            req_stars = [str(r) for r in sc.get("required_stars", [])]
            spawnable = [
                r for r in req_stars
                if r != "kaelen" and stars_by_id.get(r, {}).get("castle_wing") in FORTRESS_WINGS
            ]
            if spawnable:
                wiring[sid].append((
                    "wired_castle_banter",
                    f"MapScene._find_unplayed_banter_for_star ({', '.join(spawnable[:3])})",
                ))

    if gd["has_dlg_tier_hook"]:
        for sid in known_ids:
            if sid.startswith("dlg_tier_"):
                wiring[sid].append(("wired_castle_banter", "GDScript dynamic dlg_tier_* template"))

    # 5. World NPC scenes (data/world/maps/*.json dialogue_id + MapScene.gd)
    if gd["has_map_npc_dialogue_hook"]:
        for sid, sources in map_refs.items():
            if sid in known_ids:
                wiring[sid].append(("wired_world_npc", f"map:{', '.join(sources)}"))

    if gd["has_dynamic_npc_hook"]:
        for sid, meta in scenes.items():
            if sid.startswith("npc_") and meta["data"].get("map_id"):
                wiring[sid].append(("wired_world_npc", f"MapScene dynamic npc_* ({meta['data']['map_id']})"))

    # 6. Side quests (data/quests/side_quests.json)
    for sid, sources in quest_refs.items():
        if sid in known_ids:
            wiring[sid].append(("wired_side_quest", ", ".join(sources)))

    # 7. Exact GDScript string literal references in src/**/*.gd
    for sid, files in gd["literal_refs"].items():
        cat = _infer_category_from_scene(sid, scenes[sid])
        wiring[sid].append((cat, f"GDScript literal in {', '.join(files)}"))

    # 8. Chained scenes via next_scene / next_dialogue (only if DialogueEngine/MapScene supports chaining)
    if gd["has_chain_support"]:
        queue: deque[str] = deque(wiring.keys())
        while queue:
            parent = queue.popleft()
            parent_cat = wiring[parent][0][0]
            for child in chain_links.get(parent, []):
                if child in known_ids and child not in wiring:
                    wiring[child].append((parent_cat, f"chained from {parent}"))
                    queue.append(child)

    # 9. Final classification (single primary category per scene_id)
    priority = [
        "wired_main_story",
        "wired_recruitment",
        "wired_bond",
        "wired_side_quest",
        "wired_world_npc",
        "wired_castle_banter",
    ]
    by_category: dict[str, list[dict[str, Any]]] = {c: [] for c in CATEGORIES}
    dangling_map_refs = sorted(sid for sid in map_refs if sid not in known_ids)
    dangling_quest_refs = sorted(sid for sid in quest_refs if sid not in known_ids)
    unhandled_chain_links = (
        {k: v for k, v in chain_links.items()} if (chain_links and not gd["has_chain_support"]) else {}
    )

    for sid in sorted(scenes.keys()):
        meta = scenes[sid]
        entries = wiring.get(sid, [])
        if not entries:
            reason = _explain_orphan(sid, meta, gd, srg_by_id)
            by_category["ORPHANED"].append({
                "id": sid,
                "file": meta["file"],
                "title": meta["title"],
                "first_speaker": meta["first_speaker"],
                "line_count": meta["line_count"],
                "reason": reason,
            })
        else:
            cats_present = {c for c, _ in entries}
            chosen = next((c for c in priority if c in cats_present), entries[0][0])
            by_category[chosen].append({
                "id": sid,
                "file": meta["file"],
                "title": meta["title"],
                "first_speaker": meta["first_speaker"],
                "line_count": meta["line_count"],
                "sources": [src for _, src in entries],
            })

    return {
        "total_scenes": len(scenes),
        "duplicate_ids": duplicates,
        "by_category": by_category,
        "dangling_map_refs": dangling_map_refs,
        "dangling_quest_refs": dangling_quest_refs,
        "unhandled_chain_links": unhandled_chain_links,
        "pre_recruited_stars": sorted(gd["pre_recruited_stars"]),
    }


def _infer_category_from_scene(sid: str, meta: dict[str, Any]) -> str:
    f = meta["file"]
    if "main_story/" in f or sid.startswith("dlg_ch") or sid.startswith("dlg_ending"):
        return "wired_main_story"
    if "recruits/" in f or sid.startswith("recruit_"):
        return "wired_recruitment"
    if "bonds/" in f or sid.startswith("bond_") or sid.startswith("dlg_bond"):
        return "wired_bond"
    if "world_npcs" in f or sid.startswith("npc_"):
        return "wired_world_npc"
    if "banter" in f or sid.startswith("banter_") or sid.startswith("dlg_tier"):
        return "wired_castle_banter"
    return "wired_main_story"


def _explain_orphan(
    sid: str,
    meta: dict[str, Any],
    gd: dict[str, Any],
    srg_by_id: dict[str, dict[str, Any]],
) -> str:
    sc = meta["data"]
    if sid.startswith("npc_"):
        mid = sc.get("map_id", "?")
        return f"World NPC dialogue for map '{mid}', but no NPC/event in data/world/maps/{mid}.json sets dialogue_id='{sid}'"
    if sid.startswith("dlg_ending_"):
        eid = sc.get("ending_id", sid.removeprefix("dlg_"))
        return f"Ending cutscene for '{eid}', but EpilogueScene.gd / MapScene.gd never plays dlg_ending_* before the epilogue roll"
    if sid.startswith("recruit_"):
        star_id = sc.get("star_id", sid.removeprefix("recruit_"))
        if star_id in gd["pre_recruited_stars"]:
            return (
                f"Star '{star_id}' is pre-recruited in GameState.new_game(), so MapScene "
                f"get_recruitable_stars_on_map() never spawns it (and no archive replay hook exists)"
            )
        if star_id not in srg_by_id:
            return f"Star '{star_id}' missing from data/graphs/star_recruitment_graph.json"
        return "No active recruitment trigger found in src/**/*.gd"
    if sid.startswith("dlg_ch"):
        ch_id = sc.get("chapter_id", "?")
        return f"Secondary main-story scene for chapter '{ch_id}'; MapScene only auto-plays 'dlg_{ch_id}' and no script/NPC/campfire triggers '{sid}'"
    return "Unreachable from any GDScript trigger, story graph, map NPC/event, quest, or dialogue chain"


def print_report(result: dict[str, Any]) -> None:
    total = result["total_scenes"]
    by_cat = result["by_category"]
    orphans = by_cat["ORPHANED"]
    wired_total = total - len(orphans)

    print("=" * 78)
    print("THE ASHEN BANNER — DIALOGUE WIRING AUDIT REPORT")
    print("=" * 78)
    print(f"Total dialogue scenes scanned : {total}")
    print(f"Total wired & reachable       : {wired_total} ({wired_total / total * 100:.1f}%)" if total else "Total wired: 0")
    print(f"Total ORPHANED (unreachable)  : {len(orphans)} ({len(orphans) / total * 100:.1f}%)" if total else "Total ORPHANED: 0")
    print()
    print("Summary by Category:")
    print("-" * 78)
    for cat in CATEGORIES:
        count = len(by_cat[cat])
        marker = "  <-- NEEDS WIRING" if (cat == "ORPHANED" and count > 0) else ""
        print(f"  {cat:<24s} : {count:>4d}{marker}")
    print("-" * 78)

    if result["duplicate_ids"]:
        print("\nWARNING — Duplicate scene_ids detected:")
        for d in result["duplicate_ids"]:
            print(f"  - {d}")

    if result["dangling_map_refs"]:
        print("\nWARNING — Map NPC dialogue_ids not found in data/dialogue/:")
        for r in result["dangling_map_refs"]:
            print(f"  - {r}")

    if result["dangling_quest_refs"]:
        print("\nWARNING — Side quest dialogue refs not found in data/dialogue/:")
        for r in result["dangling_quest_refs"]:
            print(f"  - {r}")

    if not orphans:
        print("\n[PASS] 100% of dialogue scenes are wired and reachable!")
        return

    print(f"\nORPHANED SCENES ({len(orphans)} total) — Grouped by Source File:")
    print("=" * 78)
    grouped: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for item in orphans:
        grouped[item["file"]].append(item)

    for rel_file in sorted(grouped.keys()):
        items = grouped[rel_file]
        print(f"\n[{rel_file}] ({len(items)} orphaned)")
        for item in items:
            print(
                f"  - {item['id']:<36s} | Title: {item['title']} "
                f"| First Speaker: {item['first_speaker']} ({item['line_count']} lines)"
            )
            print(f"      Reason: {item['reason']}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit dialogue scene reachability for The Ashen Banner.")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--report", action="store_true", help="Print full audit report and exit 0.")
    mode.add_argument("--strict", action="store_true", help="Print full audit report and exit 1 if any orphan exists.")
    parser.add_argument("--json", action="store_true", help="Output audit result as JSON.")
    args = parser.parse_args()

    result = audit_dialogue_wiring()
    if args.json:
        print(json.dumps(result, indent=2))
    else:
        print_report(result)

    if args.strict and (
        len(result["by_category"]["ORPHANED"]) > 0
        or len(result["dangling_map_refs"]) > 0
        or len(result["duplicate_ids"]) > 0
    ):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
