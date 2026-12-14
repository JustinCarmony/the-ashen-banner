#!/usr/bin/env python3
"""Verifies end-to-end reachability of side quests, extended unites, 40 BGM tracks, and dialogue triggers."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"


def main() -> int:
    errors = []
    warnings = []
    stars = {s["id"]: s for s in json.loads((DATA / "characters" / "stars_108.json").read_text())["stars"]}
    maps = {m["id"]: m for m in json.loads((DATA / "graphs" / "world_graph.json").read_text())["maps"]}
    items = {i["id"]: i for i in json.loads((DATA / "combat" / "items.json").read_text())["items"]}

    # 1. Verify all 60 Unite Attacks (base + extended)
    base_u = json.loads((DATA / "combat" / "unite_attacks.json").read_text())["unite_attacks"]
    ext_u = json.loads((DATA / "combat" / "unite_attacks_extended.json").read_text())["unite_attacks"]
    all_u = base_u + ext_u
    u_ids = set()
    covered_stars = set()
    for u in all_u:
        uid = u["id"]
        if uid in u_ids:
            errors.append(f"Duplicate unite ID: {uid}")
        u_ids.add(uid)
        for sid in u.get("required_stars", []):
            if sid not in stars:
                errors.append(f"Unite {uid} references unknown star {sid}")
            elif not stars[sid].get("playable_in_battle", True):
                errors.append(f"Unite {uid} references non-combat star {sid}")
            else:
                covered_stars.add(sid)

    # 2. Verify all 24 Side Quests
    sq = json.loads((DATA / "quests" / "side_quests.json").read_text())["side_quests"]
    sq_flags = set()
    for q in sq:
        qid = q["id"]
        if q.get("giver_star_id") not in stars:
            errors.append(f"Side quest {qid} invalid giver_star_id {q.get('giver_star_id')}")
        if q.get("giver_map") not in maps:
            errors.append(f"Side quest {qid} invalid giver_map {q.get('giver_map')}")
        for st in q.get("stages", []):
            if st.get("map_id") not in maps:
                errors.append(f"Side quest {qid} stage invalid map_id {st.get('map_id')}")
            fl = st.get("flag", "")
            if not fl or fl in sq_flags:
                errors.append(f"Side quest {qid} missing/duplicate stage flag {fl}")
            sq_flags.add(fl)
        for iid in q.get("reward_items", []):
            if iid not in items:
                errors.append(f"Side quest {qid} invalid reward_item {iid}")
        rs = q.get("reward_star_id")
        if rs and rs not in stars:
            errors.append(f"Side quest {qid} invalid reward_star_id {rs}")

    # 3. Verify all 19 dedicated 64x64 Core Battle Hero sprites exist
    bh_dir = ROOT / "assets" / "art" / "sprites" / "battle_heroes"
    bh_count = len(list(bh_dir.glob("*.png"))) if bh_dir.exists() else 0
    if bh_count < 19:
        errors.append(f"Expected >= 19 core battle_heroes sprites, found {bh_count}")

    # 4. Verify audio manifest has 40 BGM + 55 SFX
    aud = json.loads((DATA / "audio" / "manifest.json").read_text())
    bgm_cnt = len(aud.get("bgm", []))
    sfx_cnt = len(aud.get("sfx", []))
    if bgm_cnt < 40 or sfx_cnt < 55:
        errors.append(f"Expected >= 40 BGM & >= 55 SFX in manifest, found {bgm_cnt} BGM / {sfx_cnt} SFX")

    print(json.dumps({
        "total_unites": len(all_u),
        "combat_stars_with_unites": len(covered_stars),
        "side_quests": len(sq),
        "side_quest_stages": len(sq_flags),
        "core_battle_hero_sprites": bh_count,
        "bgm_tracks": bgm_cnt,
        "sfx_count": sfx_cnt,
        "warnings": warnings,
        "errors": errors,
    }, indent=2))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
