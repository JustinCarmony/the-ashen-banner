#!/usr/bin/env python3
"""Formal graph, schema, reachability, and 20-hour pacing verifier for The Ashen Banner."""
import argparse
import json
import sys
from collections import Counter, defaultdict, deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def load_json(rel: str):
    p = DATA / rel
    if not p.exists():
        raise FileNotFoundError(f"Missing required data file: {p}")
    return json.loads(p.read_text())


def check_stars(errors: list[str], warnings: list[str], stats: dict) -> None:
    stars_doc = load_json("characters/stars_108.json")
    stars = stars_doc.get("stars", stars_doc if isinstance(stars_doc, list) else [])
    stats["stars_count"] = len(stars)
    if len(stars) != 108:
        errors.append(f"Expected exactly 108 Stars of Destiny, found {len(stars)}")
    ids = set()
    constellations = set()
    star_nums = set()
    combat_playable = 0
    castle_roles = Counter()
    for i, s in enumerate(stars):
        sid = s.get("id")
        if not sid or sid in ids:
            errors.append(f"Duplicate or missing star id at index {i}: {sid}")
        ids.add(sid)
        num = s.get("star_number")
        if num in star_nums or not isinstance(num, int) or not (1 <= num <= 108):
            errors.append(f"Invalid/duplicate star_number for {sid}: {num}")
        star_nums.add(num)
        cname = s.get("constellation")
        if not cname or cname in constellations:
            errors.append(f"Invalid/duplicate constellation for {sid}: {cname}")
        constellations.add(cname)
        for req in ("name", "title", "role", "weapon_range", "stats", "castle_role", "army_role", "epilogue", "portrait_prompt"):
            if req not in s:
                errors.append(f"Star {sid} missing field '{req}'")
        if s.get("weapon_range") not in ("S", "M", "L", "NONE"):
            errors.append(f"Star {sid} invalid weapon_range: {s.get('weapon_range')}")
        if s.get("playable_in_battle", True):
            combat_playable += 1
        castle_roles[s.get("castle_role", "resident")] += 1
    stats["combat_playable_stars"] = combat_playable
    if combat_playable < 60:
        errors.append(f"Expected >= 60 battle-playable stars, found {combat_playable}")

    # Recruitment graph reachability
    rec_doc = load_json("graphs/star_recruitment_graph.json")
    nodes = {n["star_id"]: n for n in rec_doc.get("nodes", [])}
    if len(nodes) != 108:
        errors.append(f"star_recruitment_graph must have 108 nodes, found {len(nodes)}")
    missing = ids - set(nodes.keys())
    if missing:
        errors.append(f"Stars missing from recruitment graph: {sorted(list(missing))[:10]}")
    # Check acyclicity & no impossible point-of-no-return deps
    indeg = {k: 0 for k in nodes}
    adj = defaultdict(list)
    for sid, n in nodes.items():
        if n.get("available_act", 1) not in (0, 1, 2, 3, 4):
            errors.append(f"Star {sid} invalid available_act: {n.get('available_act')}")
        for dep in n.get("requires_stars", []):
            if dep not in nodes:
                errors.append(f"Star {sid} requires unknown star {dep}")
            else:
                adj[dep].append(sid)
                indeg[sid] += 1
    q = deque([k for k, d in indeg.items() if d == 0])
    visited = 0
    while q:
        cur = q.popleft()
        visited += 1
        for nxt in adj[cur]:
            indeg[nxt] -= 1
            if indeg[nxt] == 0:
                q.append(nxt)
    if visited != len(nodes):
        errors.append(f"Cycle in star_recruitment_graph! Reachable {visited}/{len(nodes)}")
    stats["recruitment_dag_reachable"] = visited


def check_story(errors: list[str], warnings: list[str], stats: dict) -> None:
    sg = load_json("graphs/story_graph.json")
    chapters = sg.get("chapters", [])
    stats["chapters_count"] = len(chapters)
    if len(chapters) < 16:
        errors.append(f"Expected >= 16 story chapters for 20h scope, found {len(chapters)}")
    cids = {c["id"]: c for c in chapters}
    start = sg.get("start_chapter")
    if start not in cids:
        errors.append(f"start_chapter '{start}' not in chapters")
    endings = sg.get("endings", [])
    if len(endings) < 3:
        errors.append(f"Expected >= 3 distinct endings (Normal, Bad, True 108-Star), found {len(endings)}")
    # BFS reachability from start_chapter
    seen = set()
    if start in cids:
        q = deque([start])
        while q:
            cur = q.popleft()
            if cur in seen:
                continue
            seen.add(cur)
            for nxt in cids[cur].get("next_chapters", []):
                if nxt not in cids:
                    errors.append(f"Chapter {cur} points to missing next_chapter {nxt}")
                else:
                    q.append(nxt)
    unreachable = set(cids.keys()) - seen
    if unreachable:
        errors.append(f"Unreachable chapters in story_graph: {sorted(unreachable)}")
    # Check ending triggers exist
    for e in endings:
        if e.get("trigger_chapter") not in cids:
            errors.append(f"Ending {e.get('id')} references unknown chapter {e.get('trigger_chapter')}")
    stats["reachable_chapters"] = len(seen)
    stats["endings_count"] = len(endings)


def check_world(errors: list[str], warnings: list[str], stats: dict) -> None:
    wg = load_json("graphs/world_graph.json")
    maps = {m["id"]: m for m in wg.get("maps", [])}
    stats["maps_count"] = len(maps)
    if len(maps) < 28:
        errors.append(f"Expected >= 28 world maps, found {len(maps)}")
    start_map = wg.get("start_map")
    if start_map not in maps:
        errors.append(f"start_map '{start_map}' not found in world_graph")
    adj = defaultdict(set)
    for mid, m in maps.items():
        for conn in m.get("connections", []):
            tgt = conn.get("target_map")
            if tgt not in maps:
                errors.append(f"Map {mid} connects to unknown map {tgt}")
            else:
                adj[mid].add(tgt)
    # BFS from start_map
    seen = set()
    if start_map in maps:
        q = deque([start_map])
        while q:
            cur = q.popleft()
            if cur in seen:
                continue
            seen.add(cur)
            for nxt in adj[cur]:
                if nxt not in seen:
                    q.append(nxt)
    unreachable = set(maps.keys()) - seen
    if unreachable:
        errors.append(f"Unreachable maps from {start_map}: {sorted(unreachable)}")
    stats["reachable_maps"] = len(seen)


def check_combat(errors: list[str], warnings: list[str], stats: dict) -> None:
    runes = load_json("combat/runes.json").get("runes", [])
    unites = load_json("combat/unite_attacks.json").get("unite_attacks", [])
    items = load_json("combat/items.json").get("items", [])
    enemies = load_json("combat/enemies.json").get("enemies", [])
    encounters = load_json("combat/encounters.json").get("encounters", {})
    stars = {s["id"] for s in load_json("characters/stars_108.json").get("stars", [])}

    stats["runes_count"] = len(runes)
    stats["unites_count"] = len(unites)
    stats["items_count"] = len(items)
    stats["enemies_count"] = len(enemies)

    if len(runes) < 35:
        errors.append(f"Expected >= 35 runes, found {len(runes)}")
    if len(unites) < 24:
        errors.append(f"Expected >= 24 unite attacks, found {len(unites)}")
    if len(items) < 80:
        errors.append(f"Expected >= 80 items/equipment, found {len(items)}")
    if len(enemies) < 60:
        errors.append(f"Expected >= 60 enemies/bosses, found {len(enemies)}")

    bosses = [e for e in enemies if e.get("is_boss")]
    stats["bosses_count"] = len(bosses)
    if len(bosses) < 15:
        errors.append(f"Expected >= 15 bosses, found {len(bosses)}")

    for u in unites:
        for req_star in u.get("required_stars", []):
            if req_star not in stars:
                errors.append(f"Unite attack {u.get('id')} references unknown star {req_star}")

    enemy_ids = {e["id"] for e in enemies}
    for zone, table in encounters.items():
        for group in table.get("groups", []):
            for eid in group.get("enemies", []):
                if eid not in enemy_ids:
                    errors.append(f"Encounter zone {zone} references unknown enemy {eid}")


def check_duels(errors: list[str], warnings: list[str], stats: dict) -> None:
    duels = load_json("duels/duels.json").get("duels", [])
    stats["duels_count"] = len(duels)
    if len(duels) < 7:
        errors.append(f"Expected >= 7 scripted 1v1 duels, found {len(duels)}")
    for d in duels:
        tells = d.get("tells", {})
        for stance in ("attack", "defend", "wild"):
            if len(tells.get(stance, [])) < 3:
                errors.append(f"Duel {d.get('id')} needs >= 3 tells for stance '{stance}'")


def check_army(errors: list[str], warnings: list[str], stats: dict) -> None:
    wars = load_json("army/war_battles.json").get("war_battles", [])
    stats["war_battles_count"] = len(wars)
    if len(wars) < 8:
        errors.append(f"Expected >= 8 tactical army battles, found {len(wars)}")
    for w in wars:
        if w.get("grid_width", 0) < 8 or w.get("grid_height", 0) < 6:
            errors.append(f"War battle {w.get('id')} grid too small")
        if not w.get("player_units") or not w.get("enemy_units"):
            errors.append(f"War battle {w.get('id')} missing player or enemy units")


def check_castle(errors: list[str], warnings: list[str], stats: dict) -> None:
    tiers = load_json("castle/castle_tiers.json").get("tiers", [])
    recipes = load_json("castle/cooking_recipes.json").get("recipes", [])
    shops = load_json("castle/shops.json").get("shops", [])
    stats["castle_tiers"] = len(tiers)
    stats["cooking_recipes"] = len(recipes)
    stats["shops_count"] = len(shops)
    if len(tiers) != 4:
        errors.append(f"Expected 4 castle tiers, found {len(tiers)}")
    if len(recipes) < 20:
        errors.append(f"Expected >= 20 cooking recipes, found {len(recipes)}")
    if len(shops) < 12:
        errors.append(f"Expected >= 12 shops, found {len(shops)}")


def check_dialogue_and_pacing(errors: list[str], warnings: list[str], stats: dict) -> None:
    dlg_dir = DATA / "dialogue"
    if not dlg_dir.exists():
        errors.append("Missing data/dialogue directory")
        return
    total_lines = 0
    total_words = 0
    files = list(dlg_dir.rglob("*.json"))
    stats["dialogue_files"] = len(files)
    for f in files:
        doc = json.loads(f.read_text())
        scenes = doc.get("scenes", doc.get("dialogues", []))
        if isinstance(scenes, dict):
            scenes = list(scenes.values())
        for sc in scenes:
            lines = sc.get("lines", []) if isinstance(sc, dict) else []
            total_lines += len(lines)
            for ln in lines:
                txt = ln.get("text", "") if isinstance(ln, dict) else str(ln)
                total_words += len(txt.split())
    stats["dialogue_lines"] = total_lines
    stats["dialogue_words"] = total_words

    # Estimate playtime hours from content volume (reading @ 150 wpm + exploration + battles + army + duels + castle + 108-star quests)
    reading_hrs = total_words / (150.0 * 60.0)
    maps_cnt = len(load_json("graphs/world_graph.json").get("maps", []))
    wars_cnt = len(load_json("army/war_battles.json").get("war_battles", []))
    duels_cnt = len(load_json("duels/duels.json").get("duels", []))
    est_hours = (
        reading_hrs
        + maps_cnt * 0.22        # exploration & puzzles (~13 min/map)
        + 18 * 0.18              # major boss encounters & prep
        + wars_cnt * 0.25        # 8 tactical army battles (~15 min each)
        + duels_cnt * 0.12       # 7 duels
        + 108 * 0.045            # 108 Star recruitment side-quests & castle interaction
        + 1.5                    # castle minigames, smithing, rune/party optimization
    )
    stats["estimated_playtime_hours"] = round(est_hours, 2)
    if total_words < 25000:
        warnings.append(f"Dialogue word count is {total_words}; target >= 35,000+ words for rich 20h narrative")
    if est_hours < 18.0:
        errors.append(f"Estimated playtime {est_hours:.2f}h is below 18h floor for 20h target")


CHECKS = {
    "stars": check_stars,
    "story": check_story,
    "world": check_world,
    "combat": check_combat,
    "duels": check_duels,
    "army": check_army,
    "castle": check_castle,
    "dialogue": check_dialogue_and_pacing,
    "pacing": check_dialogue_and_pacing,
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", default="all", help="Comma-separated checks or 'all'")
    args = ap.parse_args()
    selected = list(CHECKS.keys()) if args.check == "all" else [c.strip() for c in args.check.split(",")]
    # deduplicate preserving order
    seen_fn = set()
    errors, warnings, stats = [], [], {}
    for name in selected:
        fn = CHECKS.get(name)
        if not fn:
            print(f"Unknown check: {name}")
            return 1
        if fn in seen_fn:
            continue
        seen_fn.add(fn)
        try:
            fn(errors, warnings, stats)
        except Exception as exc:
            errors.append(f"[{name}] {exc}")
    print(json.dumps({"stats": stats, "warnings": warnings, "errors": errors}, indent=2))
    if errors:
        print(f"\nFAIL: {len(errors)} error(s) found.")
        return 1
    print("\nPASS: All requested game graph checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
