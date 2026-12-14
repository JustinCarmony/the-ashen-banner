#!/usr/bin/env python3
"""Master Cross-Database Integrity Gate (L1e) for The Ashen Banner.

Cross-validates every JSON database under data/ against every other database
and against real art/audio assets on disk (assets/art/, assets/audio/).
Exits 0 if and only if total errors == 0.
"""
from __future__ import annotations

import json
import re
import struct
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
ASSETS_DIR = ROOT / "assets"

PNG_SIG = b"\x89PNG\r\n\x1a\n"

# Legacy duel/war BGM keys that currently fall back safely in AudioManager until aliased.
KNOWN_LEGACY_BGM_KEYS = {
    "bgm_duel_rivals",
    "bgm_boss_malakor",
    "bgm_duel_honor",
    "bgm_final_duel",
    "bgm_war_final",
}


@dataclass
class DbReport:
    name: str
    records: int = 0
    checks: int = 0
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)
    optional_missing: bool = False

    def check(self, cond: bool, err_msg: str) -> None:
        self.checks += 1
        if not cond:
            self.errors.append(err_msg)

    def warn(self, msg: str) -> None:
        self.warnings.append(msg)


def load_json(rel_path: str) -> Any:
    path = ROOT / rel_path
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def read_png_size(path: Path) -> tuple[int, int] | None:
    if not path.is_file():
        return None
    try:
        with path.open("rb") as f:
            hdr = f.read(24)
        if len(hdr) < 24 or hdr[:8] != PNG_SIG or hdr[12:16] != b"IHDR":
            return None
        w, h = struct.unpack(">II", hdr[16:24])
        return (w, h)
    except OSError:
        return None


def parse_bgm_aliases() -> dict[str, str]:
    """Parse BGM_ALIASES dictionary from src/autoload/AudioManager.gd."""
    aliases: dict[str, str] = {}
    am_path = ROOT / "src" / "autoload" / "AudioManager.gd"
    if not am_path.is_file():
        return aliases
    txt = am_path.read_text(encoding="utf-8")
    m = re.search(r"const\s+BGM_ALIASES\s*:\s*Dictionary\s*=\s*\{(.*?)\}", txt, re.S)
    if not m:
        return aliases
    for k, v in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', m.group(1)):
        aliases[k] = v
    return aliases


def collect_strings(obj: Any) -> list[str]:
    out: list[str] = []
    if isinstance(obj, str):
        out.append(obj)
    elif isinstance(obj, list):
        for item in obj:
            out.extend(collect_strings(item))
    elif isinstance(obj, dict):
        for val in obj.values():
            out.extend(collect_strings(val))
    return out


def has_balanced_italics(text: str) -> bool:
    depth = 0
    for token in re.findall(r"\[/?i\]", text):
        if token == "[i]":
            depth += 1
        else:
            depth -= 1
            if depth < 0:
                return False
    return depth == 0


def main() -> int:
    reports: list[DbReport] = []

    # Pre-load core registries & asset indices
    bgm_aliases = parse_bgm_aliases()
    bgm_dir = ASSETS_DIR / "audio" / "bgm"
    backdrop_dir = ASSETS_DIR / "art" / "backdrops"
    portrait_dir = ASSETS_DIR / "art" / "portraits"
    hero_walk_dir = ASSETS_DIR / "art" / "sprites" / "heroes"
    battle_hero_dir = ASSETS_DIR / "art" / "sprites" / "battle_heroes"
    enemy_sprite_dir = ASSETS_DIR / "art" / "sprites" / "enemies"

    bgm_on_disk = {p.stem for p in bgm_dir.glob("*.ogg")} if bgm_dir.is_dir() else set()
    backdrops_on_disk = {p.stem for p in backdrop_dir.glob("*.png")} if backdrop_dir.is_dir() else set()

    def resolve_bgm(bgm_id: str) -> str:
        return bgm_aliases.get(bgm_id, bgm_id)

    def bgm_exists(bgm_id: str) -> bool:
        return bool(bgm_id) and resolve_bgm(bgm_id) in bgm_on_disk

    # Core lookup databases
    items_data = load_json("data/combat/items.json").get("items", [])
    item_ids: set[str] = {str(x["id"]) for x in items_data if isinstance(x, dict) and "id" in x}

    runes_data = load_json("data/combat/runes.json").get("runes", [])
    rune_ids: set[str] = {str(x["id"]) for x in runes_data if isinstance(x, dict) and "id" in x}

    world_maps = load_json("data/graphs/world_graph.json").get("maps", [])
    map_ids: set[str] = {str(m["id"]) for m in world_maps if isinstance(m, dict) and "id" in m}

    story_chapters = load_json("data/graphs/story_graph.json").get("chapters", [])
    chapter_ids: set[str] = {str(c["id"]) for c in story_chapters if isinstance(c, dict) and "id" in c}

    # 1. data/characters/stars_108.json
    rep_stars = DbReport("characters/stars_108.json")
    stars_list = load_json("data/characters/stars_108.json").get("stars", [])
    rep_stars.records = len(stars_list)
    rep_stars.check(len(stars_list) == 108, f"Expected 108 stars, found {len(stars_list)}")
    star_ids: set[str] = set()
    star_by_id: dict[str, dict[str, Any]] = {}
    star_numbers: set[int] = set()
    star_roles: set[str] = set()
    heaven_star_ids: set[str] = set()
    playable_count = 0

    for s in stars_list:
        sid = str(s.get("id", ""))
        snum = int(s.get("star_number", 0))
        rep_stars.check(bool(sid), "Star missing id")
        rep_stars.check(sid not in star_ids, f"Duplicate star id: {sid}")
        star_ids.add(sid)
        star_by_id[sid] = s
        rep_stars.check(1 <= snum <= 108 and snum not in star_numbers, f"Invalid/duplicate star_number {snum} on {sid}")
        star_numbers.add(snum)
        role = str(s.get("role", ""))
        rep_stars.check(bool(role), f"Star {sid} missing role")
        if role:
            star_roles.add(role)
        if str(s.get("tier", "")) == "heaven":
            heaven_star_ids.add(sid)

        portrait_path = portrait_dir / f"portrait_{sid}.png"
        rep_stars.check(read_png_size(portrait_path) is not None, f"Star {sid} missing/invalid portrait PNG: {portrait_path.relative_to(ROOT)}")

        walk_path = hero_walk_dir / f"{sid}.png"
        rep_stars.check(read_png_size(walk_path) is not None, f"Star {sid} missing/invalid hero walk sprite PNG: {walk_path.relative_to(ROOT)}")

        if bool(s.get("playable_in_battle", False)):
            playable_count += 1
            bh_path = battle_hero_dir / f"{sid}.png"
            bh_size = read_png_size(bh_path)
            rep_stars.check(bh_size == (64, 64), f"Playable Star {sid} battle_heroes PNG must be 64x64 (got {bh_size} at {bh_path.relative_to(ROOT)})")

    rep_stars.check(star_numbers == set(range(1, 109)), f"star_number set does not cover 1..108 exactly (count={len(star_numbers)})")
    rep_stars.check(playable_count == 81, f"Expected 81 playable_in_battle Stars, got {playable_count}")
    reports.append(rep_stars)

    # 2. data/combat/enemies.json
    rep_enemies = DbReport("combat/enemies.json")
    enemies_list = load_json("data/combat/enemies.json").get("enemies", [])
    rep_enemies.records = len(enemies_list)
    rep_enemies.check(len(enemies_list) == 78, f"Expected 78 enemies, found {len(enemies_list)}")
    enemy_ids: set[str] = set()
    for e in enemies_list:
        eid = str(e.get("id", ""))
        rep_enemies.check(bool(eid) and eid not in enemy_ids, f"Invalid/duplicate enemy id: {eid}")
        enemy_ids.add(eid)
        sp_path = enemy_sprite_dir / f"{eid}.png"
        rep_enemies.check(read_png_size(sp_path) is not None, f"Enemy {eid} missing/invalid sprite PNG: {sp_path.relative_to(ROOT)}")
        for dr in e.get("drops", []):
            iid = str(dr.get("item_id", "")) if isinstance(dr, dict) else str(dr)
            if iid:
                rep_enemies.check(iid in item_ids, f"Enemy {eid} drop '{iid}' not in items.json")
    reports.append(rep_enemies)

    # 3. data/combat/encounters.json
    rep_enc = DbReport("combat/encounters.json")
    enc_dict = load_json("data/combat/encounters.json").get("encounters", {})
    rep_enc.records = len(enc_dict)
    rep_enc.check(len(enc_dict) > 0, "encounters.json has no zones")
    for zid, z in enc_dict.items():
        bg = str(z.get("backdrop", ""))
        bgm = str(z.get("bgm", ""))
        if bg:
            rep_enc.check(bg in backdrops_on_disk, f"Encounter zone {zid} backdrop '{bg}' missing PNG")
        if bgm:
            rep_enc.check(bgm_exists(bgm), f"Encounter zone {zid} bgm '{bgm}' missing OGG")
        groups = z.get("groups", [])
        rep_enc.check(len(groups) > 0, f"Encounter zone {zid} has no enemy groups")
        for gi, g in enumerate(groups):
            for eid in g.get("enemies", []):
                rep_enc.check(str(eid) in enemy_ids, f"Encounter zone {zid} group #{gi} enemy '{eid}' not in enemies.json")
    reports.append(rep_enc)

    # 4. data/combat/unite_attacks.json & unite_attacks_extended.json
    rep_unites = DbReport("combat/unite_attacks(+ext).json")
    u_base = load_json("data/combat/unite_attacks.json").get("unite_attacks", [])
    u_ext = load_json("data/combat/unite_attacks_extended.json").get("unite_attacks", [])
    all_unites = list(u_base) + list(u_ext)
    rep_unites.records = len(all_unites)
    rep_unites.check(len(u_base) == 30, f"Expected 30 base unites, got {len(u_base)}")
    rep_unites.check(len(u_ext) == 30, f"Expected 30 extended unites, got {len(u_ext)}")
    rep_unites.check(len(all_unites) == 60, f"Expected 60 total unites, got {len(all_unites)}")
    unite_ids: set[str] = set()
    for u in all_unites:
        uid = str(u.get("id", ""))
        rep_unites.check(bool(uid) and uid not in unite_ids, f"Invalid/duplicate unite id: {uid}")
        unite_ids.add(uid)
        reqs = u.get("required_stars", [])
        rep_unites.check(2 <= len(reqs) <= 6, f"Unite {uid} required_stars size out of [2..6]: {len(reqs)}")
        rep_unites.check(len(reqs) == len(set(reqs)), f"Unite {uid} has duplicate required_stars")
        for sid in reqs:
            sid_s = str(sid)
            rep_unites.check(sid_s in star_ids, f"Unite {uid} required_star '{sid_s}' not in stars_108.json")
            if sid_s in star_by_id:
                rep_unites.check(bool(star_by_id[sid_s].get("playable_in_battle", False)), f"Unite {uid} required_star '{sid_s}' is not playable_in_battle")
    reports.append(rep_unites)

    # 5. data/castle/shops.json
    rep_shops = DbReport("castle/shops.json")
    shops_doc = load_json("data/castle/shops.json")
    shops_list = shops_doc.get("shops", [])
    trade_routes = shops_doc.get("trade_routes", [])
    rep_shops.records = len(shops_list) + len(trade_routes)
    rep_shops.check(len(shops_list) == 18, f"Expected 18 shops, got {len(shops_list)}")
    rep_shops.check(len(trade_routes) == 10, f"Expected 10 trade_routes, got {len(trade_routes)}")
    shop_ids: set[str] = set()
    for sh in shops_list:
        shid = str(sh.get("id", ""))
        rep_shops.check(bool(shid) and shid not in shop_ids, f"Invalid/duplicate shop id: {shid}")
        shop_ids.add(shid)
        loc = str(sh.get("location", ""))
        rep_shops.check(loc in map_ids, f"Shop {shid} location '{loc}' not in world_graph.json")
        for inv in sh.get("inventory", []):
            has_ref = False
            if "item_id" in inv:
                has_ref = True
                iid = str(inv["item_id"])
                rep_shops.check(iid in item_ids, f"Shop {shid} item_id '{iid}' not in items.json")
            if "rune_id" in inv:
                has_ref = True
                rid = str(inv["rune_id"])
                rep_shops.check(rid in rune_ids, f"Shop {shid} rune_id '{rid}' not in runes.json")
            rep_shops.check(has_ref, f"Shop {shid} inventory entry missing item_id/rune_id: {inv}")
    for ti, tr in enumerate(trade_routes):
        gid = str(tr.get("good_id", ""))
        buy_at = str(tr.get("buy_low_at", ""))
        sell_at = str(tr.get("sell_high_at", ""))
        rep_shops.check(gid in item_ids, f"Trade route #{ti} good_id '{gid}' not in items.json")
        rep_shops.check(buy_at in map_ids, f"Trade route #{ti} buy_low_at '{buy_at}' not in world_graph.json")
        rep_shops.check(sell_at in map_ids, f"Trade route #{ti} sell_high_at '{sell_at}' not in world_graph.json")
        rep_shops.check(buy_at != sell_at, f"Trade route #{ti} buy_low_at == sell_high_at ({buy_at})")
    reports.append(rep_shops)

    # 6. data/castle/cooking_recipes.json & cooking_rivals.json
    rep_cook = DbReport("castle/cooking_recipes+rivals.json")
    cook_doc = load_json("data/castle/cooking_recipes.json")
    cook_recipes = cook_doc.get("recipes", [])
    cook_judges = cook_doc.get("judges", [])
    cook_rivals = load_json("data/castle/cooking_rivals.json").get("rivals", [])
    rep_cook.records = len(cook_recipes) + len(cook_judges) + len(cook_rivals)
    rep_cook.check(len(cook_recipes) == 30, f"Expected 30 cooking recipes, got {len(cook_recipes)}")
    rep_cook.check(len(cook_judges) >= 12, f"Expected >= 12 cooking judges, got {len(cook_judges)}")
    rep_cook.check(len(cook_rivals) == 6, f"Expected 6 cooking rivals, got {len(cook_rivals)}")
    for r in cook_recipes:
        rid = str(r.get("id", ""))
        rep_cook.check(bool(rid), "Cooking recipe missing id")
        for ing in r.get("ingredients", []):
            ing_s = str(ing)
            rep_cook.check(ing_s in item_ids, f"Cooking recipe {rid} ingredient '{ing_s}' not in items.json")
    for jg in cook_judges:
        jsid = str(jg.get("star_id", ""))
        rep_cook.check(jsid in star_ids, f"Cooking judge star_id '{jsid}' not in stars_108.json")
    rival_ranks: set[int] = set()
    for rv in cook_rivals:
        rvid = str(rv.get("id", ""))
        rank = int(rv.get("rank", 0))
        rep_cook.check(bool(rvid), "Cooking rival missing id")
        rep_cook.check(1 <= rank <= 6 and rank not in rival_ranks, f"Invalid/duplicate rival rank {rank} on {rvid}")
        rival_ranks.add(rank)
        for s_txt in collect_strings(rv):
            rep_cook.check("*" not in s_txt, f"Cooking rival {rvid} contains raw '*': {s_txt[:60]}")
    reports.append(rep_cook)

    # 7. data/castle/suggestion_box.json (48 letters)
    rep_sugg = DbReport("castle/suggestion_box.json")
    sugg_letters = load_json("data/castle/suggestion_box.json").get("letters", [])
    rep_sugg.records = len(sugg_letters)
    rep_sugg.check(len(sugg_letters) == 48, f"Expected 48 suggestion box letters, got {len(sugg_letters)}")
    letter_ids: set[str] = set()
    for l in sugg_letters:
        lid = str(l.get("id", ""))
        rep_sugg.check(bool(lid) and lid not in letter_ids, f"Invalid/duplicate letter id: {lid}")
        letter_ids.add(lid)
        sender_id = str(l.get("sender_id", ""))
        if sender_id:
            rep_sugg.check(sender_id in star_ids, f"Letter {lid} sender_id '{sender_id}' not in stars_108.json")
        for rsid in l.get("required_stars", []):
            rep_sugg.check(str(rsid) in star_ids, f"Letter {lid} required_star '{rsid}' not in stars_108.json")
        mc = l.get("min_chapter", "")
        if isinstance(mc, str) and mc:
            rep_sugg.check(mc in chapter_ids, f"Letter {lid} min_chapter '{mc}' not in story_graph.json")
        for field_name in ("title", "body", "kaelen_reply_note"):
            txt = str(l.get(field_name, ""))
            rep_sugg.check("*" not in txt, f"Letter {lid}.{field_name} contains raw '*'")
            rep_sugg.check(has_balanced_italics(txt), f"Letter {lid}.{field_name} has unbalanced [i]...[/i]")
    reports.append(rep_sugg)

    # 8. data/castle/fishing_species.json (16 species)
    rep_fish = DbReport("castle/fishing_species.json")
    fish_doc = load_json("data/castle/fishing_species.json")
    fish_spots = fish_doc.get("spots", {})
    fish_species = fish_doc.get("species", [])
    rep_fish.records = len(fish_species)
    rep_fish.check(len(fish_species) == 16, f"Expected 16 fishing species, got {len(fish_species)}")
    for spot_map in fish_spots.keys():
        rep_fish.check(spot_map in map_ids, f"Fishing spot '{spot_map}' not in world_graph.json")
    fish_ids: set[str] = set()
    for sp in fish_species:
        fid = str(sp.get("id", ""))
        rep_fish.check(bool(fid) and fid not in fish_ids, f"Invalid/duplicate fish species id: {fid}")
        fish_ids.add(fid)
        sp_spots = sp.get("spots", [])
        rep_fish.check(len(sp_spots) > 0, f"Fish species {fid} has no spots")
        for sm in sp_spots:
            rep_fish.check(str(sm) in map_ids, f"Fish species {fid} spot '{sm}' not in world_graph.json")
            rep_fish.check(str(sm) in fish_spots, f"Fish species {fid} spot '{sm}' not declared in fishing_species.spots")
        drop = str(sp.get("item_drop", ""))
        if drop:
            rep_fish.check(drop in item_ids, f"Fish species {fid} item_drop '{drop}' not in items.json")
    reports.append(rep_fish)

    # 9. data/castle/theater_plays.json (4 plays)
    rep_theater = DbReport("castle/theater_plays.json")
    th_doc = load_json("data/castle/theater_plays.json")
    th_plays = th_doc.get("plays", [])
    rep_theater.records = len(th_plays)
    rep_theater.check(len(th_plays) == 4, f"Expected 4 theater plays, got {len(th_plays)}")
    for d_sid in th_doc.get("directors", []):
        rep_theater.check(str(d_sid) in star_ids, f"Theater director '{d_sid}' not in stars_108.json")
    play_ids: set[str] = set()
    expected_styles = {"heroic", "deadpan", "boisterous", "gentle"}
    for p in th_plays:
        pid = str(p.get("id", ""))
        rep_theater.check(bool(pid) and pid not in play_ids, f"Invalid/duplicate play id: {pid}")
        play_ids.add(pid)
        bgm = str(p.get("bgm", ""))
        if bgm:
            rep_theater.check(bgm_exists(bgm), f"Play {pid} bgm '{bgm}' missing OGG")
        roles = p.get("roles", [])
        rep_theater.check(len(roles) >= 3, f"Play {pid} has too few roles ({len(roles)})")
        role_ids: set[str] = set()
        for r in roles:
            rid = str(r.get("role_id", ""))
            rep_theater.check(bool(rid) and rid not in role_ids, f"Play {pid} invalid/duplicate role_id: {rid}")
            role_ids.add(rid)
            for ir in r.get("ideal_roles", []):
                rep_theater.check(str(ir) in star_roles, f"Play {pid} role {rid} ideal_role '{ir}' not in stars_108 roles")
        beats = p.get("script_beats", [])
        rep_theater.check(len(beats) > 0, f"Play {pid} has no script_beats")
        for bi, beat in enumerate(beats):
            b_role = str(beat.get("role_id", ""))
            rep_theater.check(b_role in role_ids, f"Play {pid} beat #{bi} role_id '{b_role}' not in play roles")
            variants = beat.get("variants", {})
            rep_theater.check(len(variants) == 4, f"Play {pid} beat #{bi} expected 4 variants, got {len(variants)}")
            rep_theater.check(set(variants.keys()) == expected_styles, f"Play {pid} beat #{bi} variant keys {set(variants.keys())} != {expected_styles}")
            for vk, vtxt in variants.items():
                vtxt_s = str(vtxt)
                rep_theater.check("{ACTOR}" in vtxt_s, f"Play {pid} beat #{bi} ({vk}) missing '{{ACTOR}}' placeholder")
                rep_theater.check("*" not in vtxt_s, f"Play {pid} beat #{bi} ({vk}) contains raw '*'")
                rep_theater.check(has_balanced_italics(vtxt_s), f"Play {pid} beat #{bi} ({vk}) unbalanced [i]...[/i]")
    reports.append(rep_theater)

    # 10. data/castle/crafting_recipes.json (18 recipes)
    rep_craft = DbReport("castle/crafting_recipes.json")
    craft_recipes = load_json("data/castle/crafting_recipes.json").get("recipes", [])
    rep_craft.records = len(craft_recipes)
    rep_craft.check(len(craft_recipes) == 18, f"Expected 18 crafting recipes, got {len(craft_recipes)}")
    craft_ids: set[str] = set()
    for r in craft_recipes:
        rid = str(r.get("id", ""))
        rep_craft.check(bool(rid) and rid not in craft_ids, f"Invalid/duplicate crafting recipe id: {rid}")
        craft_ids.add(rid)
        artisan = str(r.get("artisan_star_id", ""))
        rep_craft.check(artisan in star_ids, f"Crafting recipe {rid} artisan_star_id '{artisan}' not in stars_108.json")
        ings = r.get("ingredients", [])
        rep_craft.check(len(ings) > 0, f"Crafting recipe {rid} has no ingredients")
        for ing in ings:
            iid = str(ing.get("item_id", ""))
            qty = int(ing.get("qty", 0))
            rep_craft.check(iid in item_ids, f"Crafting recipe {rid} ingredient '{iid}' not in items.json")
            rep_craft.check(qty > 0, f"Crafting recipe {rid} ingredient '{iid}' qty <= 0 ({qty})")
        out_type = str(r.get("output_type", ""))
        out_id = str(r.get("output_id", ""))
        out_qty = int(r.get("output_qty", 0))
        rep_craft.check(out_qty > 0, f"Crafting recipe {rid} output_qty <= 0 ({out_qty})")
        if out_type == "item":
            rep_craft.check(out_id in item_ids, f"Crafting recipe {rid} output item '{out_id}' not in items.json")
        elif out_type == "rune":
            rep_craft.check(out_id in rune_ids, f"Crafting recipe {rid} output rune '{out_id}' not in runes.json")
        else:
            rep_craft.check(False, f"Crafting recipe {rid} unknown output_type '{out_type}'")
    reports.append(rep_craft)

    # 11. data/castle/caravan_missions.json (optional if file exists)
    rep_caravan = DbReport("castle/caravan_missions.json")
    caravan_path = DATA_DIR / "castle" / "caravan_missions.json"
    if caravan_path.is_file():
        cm_doc = load_json("data/castle/caravan_missions.json")
        cm_list = cm_doc.get("missions", []) if isinstance(cm_doc, dict) else (cm_doc if isinstance(cm_doc, list) else [])
        rep_caravan.records = len(cm_list)
        rep_caravan.check(len(cm_list) > 0, "caravan_missions.json has 0 missions")
        cm_ids: set[str] = set()
        for m in cm_list:
            mid = str(m.get("id", ""))
            rep_caravan.check(bool(mid) and mid not in cm_ids, f"Invalid/duplicate caravan mission id: {mid}")
            cm_ids.add(mid)
            # Validate optional host_star_id
            host_sid = str(m.get("host_star_id", ""))
            if host_sid:
                rep_caravan.check(host_sid in star_ids, f"Caravan mission {mid} host_star_id '{host_sid}' not in stars_108.json")
            # Validate reward_items (list of item_id strings or dicts with item_id)
            rew_items = m.get("reward_items", [])
            for ri in rew_items:
                if isinstance(ri, dict):
                    iid = str(ri.get("item_id", ri.get("id", "")))
                    qty = int(ri.get("qty", 1))
                    rep_caravan.check(qty > 0, f"Caravan mission {mid} reward item '{iid}' qty <= 0 ({qty})")
                else:
                    iid = str(ri)
                if iid:
                    rep_caravan.check(iid in item_ids or iid in rune_ids, f"Caravan mission {mid} reward item '{iid}' not in items.json/runes.json")
            # Validate roles (preferred_roles / roles / required_roles / bonus_roles)
            for rkey in ("preferred_roles", "roles", "required_roles", "bonus_roles"):
                if rkey in m and isinstance(m[rkey], list):
                    for role_val in m[rkey]:
                        rep_caravan.check(str(role_val) in star_roles, f"Caravan mission {mid} {rkey} '{role_val}' not in valid star roles")
            # Validate optional map_id / region_map_id / destination_map
            for mkey in ("map_id", "destination_map"):
                mval = str(m.get(mkey, ""))
                if mval:
                    rep_caravan.check(mval in map_ids, f"Caravan mission {mid} {mkey} '{mval}' not in world_graph.json")
            # Check raw '*' in text fields
            for s_txt in collect_strings(m):
                rep_caravan.check("*" not in s_txt, f"Caravan mission {mid} contains raw '*'")
    else:
        rep_caravan.optional_missing = True
    reports.append(rep_caravan)

    # 12. data/quests/monster_hunts.json (12 hunts)
    rep_hunts = DbReport("quests/monster_hunts.json")
    hunts_list = load_json("data/quests/monster_hunts.json").get("hunts", [])
    rep_hunts.records = len(hunts_list)
    rep_hunts.check(len(hunts_list) == 12, f"Expected 12 monster hunts, got {len(hunts_list)}")
    hunt_ids: set[str] = set()
    for h in hunts_list:
        hid = str(h.get("id", ""))
        rep_hunts.check(bool(hid) and hid not in hunt_ids, f"Invalid/duplicate hunt id: {hid}")
        hunt_ids.add(hid)
        rep_hunts.check(str(h.get("poster_star_id", "")) in star_ids, f"Hunt {hid} poster_star_id '{h.get('poster_star_id')}' not in stars_108.json")
        rep_hunts.check(str(h.get("map_id", "")) in map_ids, f"Hunt {hid} map_id '{h.get('map_id')}' not in world_graph.json")
        rep_hunts.check(str(h.get("min_chapter", "")) in chapter_ids, f"Hunt {hid} min_chapter '{h.get('min_chapter')}' not in story_graph.json")
        h_enemies = h.get("enemies", [])
        rep_hunts.check(len(h_enemies) > 0, f"Hunt {hid} has no enemies")
        for eid in h_enemies:
            rep_hunts.check(str(eid) in enemy_ids, f"Hunt {hid} enemy '{eid}' not in enemies.json")
        rew_id = str(h.get("reward_item_id", ""))
        rep_hunts.check(rew_id in item_ids or rew_id in rune_ids, f"Hunt {hid} reward_item_id '{rew_id}' not in items.json or runes.json")
        bg = str(h.get("backdrop", ""))
        rep_hunts.check(bg in backdrops_on_disk, f"Hunt {hid} backdrop '{bg}' missing PNG")
        bgm = str(h.get("bgm", ""))
        rep_hunts.check(bgm_exists(bgm), f"Hunt {hid} bgm '{bgm}' missing OGG")
        for fld in ("title", "briefing", "victory_note"):
            txt = str(h.get(fld, ""))
            rep_hunts.check("*" not in txt, f"Hunt {hid}.{fld} contains raw '*'")
            rep_hunts.check(has_balanced_italics(txt), f"Hunt {hid}.{fld} has unbalanced [i]...[/i]")
    reports.append(rep_hunts)

    # 13. data/lore/world_codex.json (12 scrolls) & data/lore/old_books.json (12 books)
    rep_lore = DbReport("lore/world_codex+old_books.json")
    codex_entries = load_json("data/lore/world_codex.json").get("entries", [])
    old_books = load_json("data/lore/old_books.json").get("books", [])
    rep_lore.records = len(codex_entries) + len(old_books)
    rep_lore.check(len(codex_entries) == 12, f"Expected 12 world_codex entries, got {len(codex_entries)}")
    rep_lore.check(len(old_books) == 12, f"Expected 12 old_books, got {len(old_books)}")
    codex_ids: set[str] = set()
    for ce in codex_entries:
        cid = str(ce.get("id", ""))
        rep_lore.check(bool(cid) and cid not in codex_ids, f"Invalid/duplicate codex id: {cid}")
        codex_ids.add(cid)
        aid = str(ce.get("author_id", ""))
        if aid:
            rep_lore.check(aid in star_ids, f"Codex {cid} author_id '{aid}' not in stars_108.json")
        for s_txt in collect_strings(ce):
            rep_lore.check("*" not in s_txt, f"Codex {cid} contains raw '*'")
            rep_lore.check(has_balanced_italics(s_txt), f"Codex {cid} has unbalanced [i]...[/i]")
    book_ids: set[str] = set()
    for bk in old_books:
        bid = str(bk.get("id", ""))
        rep_lore.check(bool(bid) and bid not in book_ids, f"Invalid/duplicate old_book id: {bid}")
        book_ids.add(bid)
        pages = bk.get("pages", [])
        rep_lore.check(len(pages) > 0, f"Old book {bid} has no pages")
        for s_txt in collect_strings(bk):
            rep_lore.check("*" not in s_txt, f"Old book {bid} contains raw '*'")
            rep_lore.check(has_balanced_italics(s_txt), f"Old book {bid} has unbalanced [i]...[/i]")
    reports.append(rep_lore)

    # 14. data/combat/battle_barks.json
    rep_barks = DbReport("combat/battle_barks.json")
    barks_doc = load_json("data/combat/battle_barks.json")
    star_barks = barks_doc.get("star_barks", {})
    role_barks = barks_doc.get("role_barks", {})
    rep_barks.records = len(star_barks) + len(role_barks)
    rep_barks.check(len(heaven_star_ids) == 36, f"Expected 36 Heaven Stars in stars_108.json, got {len(heaven_star_ids)}")
    rep_barks.check(len(star_barks) >= 36, f"Expected >= 36 star_barks, got {len(star_barks)}")
    for hsid in sorted(heaven_star_ids):
        rep_barks.check(hsid in star_barks, f"Heaven Star '{hsid}' missing from battle_barks.star_barks")
    def validate_bark_entry(label: str, bdict: dict[str, Any]) -> None:
        vqs = bdict.get("victory_quips", [])
        rep_barks.check(isinstance(vqs, list) and len(vqs) > 0, f"{label}.victory_quips empty or not a list")
        if isinstance(vqs, list):
            for ln in vqs:
                ln_s = str(ln)
                rep_barks.check(bool(ln_s.strip()), f"{label}.victory_quips contains empty string")
                rep_barks.check("*" not in ln_s, f"{label}.victory_quips contains raw '*'")
        for bcat in ("boss_intro", "low_hp"):
            val = bdict.get(bcat)
            if isinstance(val, list):
                rep_barks.check(len(val) > 0, f"{label}.{bcat} empty")
                for ln in val:
                    rep_barks.check(bool(str(ln).strip()), f"{label}.{bcat} contains empty string")
                    rep_barks.check("*" not in str(ln), f"{label}.{bcat} contains raw '*'")
            elif isinstance(val, str):
                rep_barks.check(bool(val.strip()), f"{label}.{bcat} empty string")
                rep_barks.check("*" not in val, f"{label}.{bcat} contains raw '*'")
            else:
                rep_barks.check(False, f"{label}.{bcat} missing or invalid type")

    for sid, bdict in star_barks.items():
        rep_barks.check(sid in star_ids, f"battle_barks.star_barks key '{sid}' not in stars_108.json")
        validate_bark_entry(f"star_barks[{sid}]", bdict)
    rep_barks.check(set(role_barks.keys()) == star_roles and len(role_barks) == 10, f"role_barks keys ({len(role_barks)}) do not match all 10 star roles")
    for role_k, bdict in role_barks.items():
        validate_bark_entry(f"role_barks[{role_k}]", bdict)
    reports.append(rep_barks)

    # 15. data/duels/duels.json (7 duels) & data/army/war_battles.json (8 wars)
    rep_dw = DbReport("duels+army/war_battles.json")
    duels_list = load_json("data/duels/duels.json").get("duels", [])
    wars_list = load_json("data/army/war_battles.json").get("war_battles", [])
    rep_dw.records = len(duels_list) + len(wars_list)
    rep_dw.check(len(duels_list) == 7, f"Expected 7 duels, got {len(duels_list)}")
    rep_dw.check(len(wars_list) == 8, f"Expected 8 war_battles, got {len(wars_list)}")
    duel_ids: set[str] = set()
    for d in duels_list:
        did = str(d.get("id", ""))
        rep_dw.check(bool(did) and did not in duel_ids, f"Invalid/duplicate duel id: {did}")
        duel_ids.add(did)
        rep_dw.check(str(d.get("chapter_id", "")) in chapter_ids, f"Duel {did} chapter_id '{d.get('chapter_id')}' not in story_graph.json")
        bg = str(d.get("backdrop", ""))
        rep_dw.check(bg in backdrops_on_disk, f"Duel {did} backdrop '{bg}' missing PNG")
        port = str(d.get("portrait", ""))
        rep_dw.check(bool(port) and read_png_size(portrait_dir / port) is not None, f"Duel {did} portrait '{port}' missing/invalid PNG")
        bgm = str(d.get("bgm", ""))
        rep_dw.check(bgm.startswith("bgm_"), f"Duel {did} invalid bgm key '{bgm}'")
        if bgm and not bgm_exists(bgm):
            if bgm in KNOWN_LEGACY_BGM_KEYS:
                rep_dw.warn(f"Duel {did} bgm '{bgm}' not on disk or in AudioManager.BGM_ALIASES (legacy key)")
            else:
                rep_dw.check(False, f"Duel {did} bgm '{bgm}' missing OGG and unaliased")
    war_ids: set[str] = set()
    for w in wars_list:
        wid = str(w.get("id", ""))
        rep_dw.check(bool(wid) and wid not in war_ids, f"Invalid/duplicate war id: {wid}")
        war_ids.add(wid)
        rep_dw.check(str(w.get("chapter_id", "")) in chapter_ids, f"War {wid} chapter_id '{w.get('chapter_id')}' not in story_graph.json")
        bg = str(w.get("backdrop", ""))
        rep_dw.check(bg in backdrops_on_disk, f"War {wid} backdrop '{bg}' missing PNG")
        bgm = str(w.get("bgm", ""))
        rep_dw.check(bgm.startswith("bgm_"), f"War {wid} invalid bgm key '{bgm}'")
        if bgm and not bgm_exists(bgm):
            if bgm in KNOWN_LEGACY_BGM_KEYS:
                rep_dw.warn(f"War {wid} bgm '{bgm}' not on disk or in AudioManager.BGM_ALIASES (legacy key)")
            else:
                rep_dw.check(False, f"War {wid} bgm '{bgm}' missing OGG and unaliased")
    reports.append(rep_dw)

    # 16. data/castle/achievements.json (24 Hall of Embers Medals)
    rep_ach = DbReport("castle/achievements.json")
    ach_list = load_json("data/castle/achievements.json").get("achievements", [])
    rep_ach.records = len(ach_list)
    rep_ach.check(len(ach_list) == 24, f"Expected 24 Hall of Embers achievements, got {len(ach_list)}")
    ach_ids: set[str] = set()
    valid_tiers = {"bronze", "silver", "gold", "starlight"}
    tier_counts: dict[str, int] = {"bronze": 0, "silver": 0, "gold": 0, "starlight": 0}
    for ach in ach_list:
        aid = str(ach.get("id", "")).strip()
        rep_ach.check(bool(aid) and aid not in ach_ids, f"Invalid/duplicate achievement id: '{aid}'")
        ach_ids.add(aid)
        tier = str(ach.get("tier", "")).strip().lower()
        rep_ach.check(tier in valid_tiers, f"Achievement {aid} invalid tier '{tier}' (expected one of {sorted(valid_tiers)})")
        if tier in tier_counts:
            tier_counts[tier] += 1
        for req_field in ("title", "category", "icon", "description", "hint"):
            val = str(ach.get(req_field, "")).strip()
            rep_ach.check(bool(val), f"Achievement {aid} missing/empty field '{req_field}'")
        for s_txt in collect_strings(ach):
            rep_ach.check("*" not in s_txt, f"Achievement {aid} contains raw '*': {s_txt[:60]}")
        for bb_field in ("title", "description", "hint"):
            bb_txt = str(ach.get(bb_field, ""))
            rep_ach.check(has_balanced_italics(bb_txt), f"Achievement {aid}.{bb_field} has unbalanced [i]...[/i]")
    expected_tier_counts = {"bronze": 6, "silver": 7, "gold": 7, "starlight": 4}
    for tk, exp_n in expected_tier_counts.items():
        rep_ach.check(tier_counts[tk] == exp_n, f"Achievements tier '{tk}' count expected {exp_n}, got {tier_counts[tk]}")
    reports.append(rep_ach)

    # 17. data/castle/card_game.json (24 Banner & Crown Cards + 6 Tavern Rivals)
    rep_card = DbReport("castle/card_game.json")
    cg_doc = load_json("data/castle/card_game.json")
    cg_cards = cg_doc.get("cards", [])
    cg_rivals = cg_doc.get("rivals", [])
    rep_card.records = len(cg_cards) + len(cg_rivals)
    rep_card.check(len(cg_cards) == 24, f"Expected 24 Banner & Crown cards, got {len(cg_cards)}")
    rep_card.check(len(cg_rivals) == 6, f"Expected 6 Tavern Card Rivals, got {len(cg_rivals)}")

    for hdr_k in ("title", "subtitle"):
        hdr_s = str(cg_doc.get(hdr_k, "")).strip()
        rep_card.check(bool(hdr_s), f"card_game.{hdr_k} missing/empty")
        rep_card.check("*" not in hdr_s, f"card_game.{hdr_k} contains raw '*'")

    valid_card_rarities = {"common", "uncommon", "rare", "epic", "starlight"}
    valid_card_factions = {"ashen", "vaelor", "relic"}
    card_ids: set[str] = set()
    starter_count = 0

    for c in cg_cards:
        cid = str(c.get("id", "")).strip()
        rep_card.check(bool(cid) and cid not in card_ids, f"Invalid/duplicate card id: '{cid}'")
        card_ids.add(cid)
        cname = str(c.get("name", "")).strip()
        cflavor = str(c.get("flavor", "")).strip()
        rep_card.check(bool(cname), f"Card {cid} missing/empty name")
        rep_card.check(bool(cflavor), f"Card {cid} missing/empty flavor")
        rarity = str(c.get("rarity", "")).strip().lower()
        rep_card.check(rarity in valid_card_rarities, f"Card {cid} invalid rarity '{rarity}'")
        faction = str(c.get("faction", "")).strip().lower()
        rep_card.check(faction in valid_card_factions, f"Card {cid} invalid faction '{faction}'")

        ranks = c.get("ranks", {})
        rep_card.check(isinstance(ranks, dict), f"Card {cid} ranks must be a dict")
        if isinstance(ranks, dict):
            for dkey in ("n", "e", "s", "w"):
                rval = ranks.get(dkey)
                is_valid_rank = isinstance(rval, int) and not isinstance(rval, bool) and 1 <= rval <= 9
                rep_card.check(is_valid_rank, f"Card {cid} rank '{dkey}' must be int in 1..9 (got {rval!r})")

        is_starter = c.get("starter")
        rep_card.check(isinstance(is_starter, bool), f"Card {cid} starter must be bool (got {is_starter!r})")
        if is_starter is True:
            starter_count += 1

        pid = str(c.get("portrait_id", "")).strip()
        if pid:
            p_path = portrait_dir / f"portrait_{pid}.png"
            rep_card.check(read_png_size(p_path) is not None, f"Card {cid} portrait_id '{pid}' missing/invalid PNG: {p_path.relative_to(ROOT)}")

        for s_txt in collect_strings(c):
            rep_card.check("*" not in s_txt, f"Card {cid} contains raw '*': {s_txt[:60]}")
            rep_card.check(has_balanced_italics(s_txt), f"Card {cid} has unbalanced [i]...[/i]")

    rep_card.check(starter_count >= 8, f"Expected >= 8 starter cards, got {starter_count}")

    cg_rival_ids: set[str] = set()
    cg_rival_ranks: set[int] = set()
    for rv in cg_rivals:
        rvid = str(rv.get("id", "")).strip()
        rep_card.check(bool(rvid) and rvid not in cg_rival_ids, f"Invalid/duplicate card rival id: '{rvid}'")
        cg_rival_ids.add(rvid)
        for req_f in ("name", "title", "intro_quote", "win_quote", "lose_quote"):
            rv_txt = str(rv.get(req_f, "")).strip()
            rep_card.check(bool(rv_txt), f"Card rival {rvid} missing/empty '{req_f}'")
        rk = rv.get("rank")
        is_valid_rk = isinstance(rk, int) and not isinstance(rk, bool) and 1 <= rk <= 6 and rk not in cg_rival_ranks
        rep_card.check(is_valid_rk, f"Card rival {rvid} invalid/duplicate rank {rk!r}")
        if isinstance(rk, int) and not isinstance(rk, bool):
            cg_rival_ranks.add(rk)

        r_star_id = str(rv.get("star_id", "")).strip()
        if r_star_id:
            rp_path = portrait_dir / f"portrait_{r_star_id}.png"
            rep_card.check(read_png_size(rp_path) is not None, f"Card rival {rvid} star_id '{r_star_id}' missing/invalid portrait PNG: {rp_path.relative_to(ROOT)}")

        deck = rv.get("deck", [])
        rep_card.check(isinstance(deck, list) and len(deck) == 5, f"Card rival {rvid} deck must have exact 5 cards (got {len(deck) if isinstance(deck, list) else type(deck).__name__})")
        if isinstance(deck, list):
            for dcid in deck:
                dcid_s = str(dcid)
                rep_card.check(dcid_s in card_ids, f"Card rival {rvid} deck card '{dcid_s}' not in cards")

        rew_cid = str(rv.get("reward_card_id", "")).strip()
        rep_card.check(rew_cid in card_ids, f"Card rival {rvid} reward_card_id '{rew_cid}' not in cards")

        potch_r = rv.get("potch_reward")
        rep_card.check(isinstance(potch_r, int) and not isinstance(potch_r, bool) and potch_r > 0, f"Card rival {rvid} potch_reward must be > 0 (got {potch_r!r})")

        ai_lv = rv.get("ai_level")
        rep_card.check(isinstance(ai_lv, int) and not isinstance(ai_lv, bool) and 1 <= ai_lv <= 3, f"Card rival {rvid} ai_level must be in 1..3 (got {ai_lv!r})")

        for s_txt in collect_strings(rv):
            rep_card.check("*" not in s_txt, f"Card rival {rvid} contains raw '*': {s_txt[:60]}")
            rep_card.check(has_balanced_italics(s_txt), f"Card rival {rvid} has unbalanced [i]...[/i]")

    rep_card.check(cg_rival_ranks == set(range(1, 7)), f"Card rival ranks do not cover 1..6 exactly (got {sorted(cg_rival_ranks)})")
    reports.append(rep_card)

    # 18. data/lore/region_atlas.json (Clara Meridian's 7-Region Political Atlas) & 8 New 64x64 UI Pixel Emblems
    rep_atlas = DbReport("lore/region_atlas.json")
    atlas_doc = load_json("data/lore/region_atlas.json")
    atlas_regions = atlas_doc.get("regions", [])
    rep_atlas.records = len(atlas_regions)
    rep_atlas.check(len(atlas_regions) == 7, f"Expected 7 regions in region_atlas.json, got {len(atlas_regions)}")

    atlas_title = str(atlas_doc.get("title", "")).strip()
    atlas_author = str(atlas_doc.get("author", "")).strip()
    atlas_author_id = str(atlas_doc.get("author_id", "")).strip()
    atlas_author_num = atlas_doc.get("author_star_number")
    rep_atlas.check(bool(atlas_title), "region_atlas.title missing/empty")
    rep_atlas.check(bool(atlas_author), "region_atlas.author missing/empty")
    rep_atlas.check(atlas_author_id in star_ids, f"region_atlas.author_id '{atlas_author_id}' not in stars_108.json")
    if atlas_author_id in star_by_id:
        exp_num = int(star_by_id[atlas_author_id].get("star_number", 0))
        rep_atlas.check(atlas_author_num == exp_num, f"region_atlas.author_star_number {atlas_author_num!r} != {exp_num}")
        rep_atlas.check(read_png_size(portrait_dir / f"portrait_{atlas_author_id}.png") is not None, f"region_atlas author portrait missing for '{atlas_author_id}'")
    for top_s in (atlas_title, atlas_author):
        rep_atlas.check("*" not in top_s, f"region_atlas header contains raw '*': {top_s[:60]}")
        rep_atlas.check(has_balanced_italics(top_s), f"region_atlas header has unbalanced [i]...[/i]")

    world_map_by_id: dict[str, dict[str, Any]] = {
        str(m["id"]): m for m in world_maps if isinstance(m, dict) and "id" in m
    }
    region_ids: set[str] = set()
    map_to_region: dict[str, str] = {}
    atlas_map_list: list[str] = []

    for reg in atlas_regions:
        rid = str(reg.get("id", "")).strip()
        rep_atlas.check(bool(rid) and rid not in region_ids, f"Invalid/duplicate region id: '{rid}'")
        region_ids.add(rid)

        for req_f in ("name", "faction_control", "climate", "trade_specialty", "strategic_summary", "traveler_note"):
            fval = str(reg.get(req_f, "")).strip()
            rep_atlas.check(bool(fval), f"Region {rid} missing/empty field '{req_f}'")

        # Explicit narrative prose hygiene on traveler_note (Clara's margin note) & strategic_summary
        for prose_f in ("traveler_note", "strategic_summary"):
            ptxt = str(reg.get(prose_f, ""))
            rep_atlas.check("*" not in ptxt, f"Region {rid}.{prose_f} contains raw '*'")
            rep_atlas.check(has_balanced_italics(ptxt), f"Region {rid}.{prose_f} has unbalanced [i]...[/i]")

        landmarks = reg.get("notable_landmarks", [])
        rep_atlas.check(isinstance(landmarks, list) and len(landmarks) > 0, f"Region {rid} notable_landmarks empty or invalid")
        if isinstance(landmarks, list):
            for lm in landmarks:
                rep_atlas.check(bool(str(lm).strip()), f"Region {rid} contains empty landmark")

        reg_maps = reg.get("map_ids", [])
        rep_atlas.check(isinstance(reg_maps, list) and len(reg_maps) > 0, f"Region {rid} map_ids empty or invalid")
        reg_hub_count = 0
        if isinstance(reg_maps, list):
            for mid_raw in reg_maps:
                mid = str(mid_raw).strip()
                rep_atlas.check(mid in map_ids, f"Region {rid} map_id '{mid}' not in world_graph.json")
                rep_atlas.check(mid not in map_to_region, f"Region {rid} duplicates map_id '{mid}' (already in '{map_to_region.get(mid, '')}')")
                atlas_map_list.append(mid)
                if mid not in map_to_region:
                    map_to_region[mid] = rid
                if mid in world_map_by_id and bool(world_map_by_id[mid].get("fast_travel", False)):
                    reg_hub_count += 1
        rep_atlas.check(reg_hub_count >= 1, f"Region {rid} must include >= 1 fast_travel hub map from world_graph.json (got {reg_hub_count})")

        # Prose hygiene across all strings in region record
        for s_txt in collect_strings(reg):
            rep_atlas.check("*" not in s_txt, f"Region {rid} contains raw '*': {s_txt[:60]}")
            rep_atlas.check(has_balanced_italics(s_txt), f"Region {rid} has unbalanced [i]...[/i]")

    # Exact 34/34 map partition of world_graph.json
    atlas_map_set = set(atlas_map_list)
    rep_atlas.check(len(map_ids) == 34, f"Expected 34 maps in world_graph.json, got {len(map_ids)}")
    rep_atlas.check(len(atlas_map_list) == 34 and len(atlas_map_set) == 34, f"Expected exact 34 unique maps across 7 regions (total={len(atlas_map_list)}, unique={len(atlas_map_set)})")
    rep_atlas.check(atlas_map_set == map_ids, f"Region atlas map partition mismatch vs world_graph.json (missing={sorted(map_ids - atlas_map_set)}, unknown={sorted(atlas_map_set - map_ids)})")

    # Exact 108/108 Star partition across the 7 regions (via star_recruitment_graph.json)
    srg_nodes = load_json("data/graphs/star_recruitment_graph.json").get("nodes", [])
    rep_atlas.check(len(srg_nodes) == 108, f"Expected 108 nodes in star_recruitment_graph.json, got {len(srg_nodes)}")
    srg_seen_stars: set[str] = set()
    region_star_counts: dict[str, int] = {rid: 0 for rid in region_ids}
    for snode in srg_nodes:
        sid = str(snode.get("star_id", "")).strip()
        smap = str(snode.get("map_id", "")).strip()
        rep_atlas.check(sid in star_ids and sid not in srg_seen_stars, f"Star recruitment node invalid/duplicate star_id '{sid}'")
        srg_seen_stars.add(sid)
        rep_atlas.check(smap in map_to_region, f"Star '{sid}' map_id '{smap}' does not resolve to any region in region_atlas.json")
        if smap in map_to_region:
            region_star_counts[map_to_region[smap]] += 1
    rep_atlas.check(srg_seen_stars == star_ids, f"Star partition mismatch vs stars_108.json (missing={sorted(star_ids - srg_seen_stars)}, unknown={sorted(srg_seen_stars - star_ids)})")
    rep_atlas.check(sum(region_star_counts.values()) == 108, f"Expected 108/108 Stars partitioned across 7 regions, got {sum(region_star_counts.values())}")

    # Exact 24/24 Side Quest partition across the 7 regions (via side_quests.json)
    sq_doc = load_json("data/quests/side_quests.json")
    sq_list = sq_doc.get("side_quests", sq_doc.get("quests", []))
    rep_atlas.check(len(sq_list) == 24, f"Expected 24 side quests in side_quests.json, got {len(sq_list)}")
    sq_seen_ids: set[str] = set()
    region_quest_counts: dict[str, int] = {rid: 0 for rid in region_ids}
    for sq in sq_list:
        qid = str(sq.get("id", "")).strip()
        rep_atlas.check(bool(qid) and qid not in sq_seen_ids, f"Invalid/duplicate side quest id: '{qid}'")
        sq_seen_ids.add(qid)
        qmap = str(sq.get("giver_map", "")).strip()
        stages = sq.get("stages", [])
        if isinstance(stages, list) and stages and isinstance(stages[0], dict):
            s0_map = str(stages[0].get("map_id", "")).strip()
            if s0_map:
                qmap = s0_map
        rep_atlas.check(qmap in map_to_region, f"Side quest '{qid}' map '{qmap}' does not resolve to any region in region_atlas.json")
        if qmap in map_to_region:
            region_quest_counts[map_to_region[qmap]] += 1
    rep_atlas.check(sum(region_quest_counts.values()) == 24, f"Expected 24/24 Side Quests partitioned across 7 regions, got {sum(region_quest_counts.values())}")

    # Exact 11/11 Dungeon Puzzle partition across the 7 regions (via data/world/maps/*.json)
    maps_bp_dir = DATA_DIR / "world" / "maps"
    puzzle_ids: set[str] = set()
    puzzle_maps: set[str] = set()
    region_puzzle_counts: dict[str, int] = {rid: 0 for rid in region_ids}
    for bp_path in sorted(maps_bp_dir.glob("*.json")):
        bp_doc = json.loads(bp_path.read_text(encoding="utf-8"))
        bp_mid = str(bp_doc.get("id", "")).strip()
        for pz in bp_doc.get("puzzles", []):
            if not isinstance(pz, dict):
                continue
            pzid = str(pz.get("id", f"puzzle_{bp_mid}")).strip()
            rep_atlas.check(bool(pzid) and pzid not in puzzle_ids, f"Duplicate/invalid dungeon puzzle id '{pzid}' on map '{bp_mid}'")
            puzzle_ids.add(pzid)
            rep_atlas.check(bp_mid in map_ids and bp_mid in map_to_region, f"Dungeon puzzle '{pzid}' map '{bp_mid}' not in world_graph/region_atlas")
            puzzle_maps.add(bp_mid)
            if bp_mid in map_to_region:
                region_puzzle_counts[map_to_region[bp_mid]] += 1
    rep_atlas.check(len(puzzle_ids) == 11 and len(puzzle_maps) == 11, f"Expected 11 unique dungeon puzzles across 11 maps (puzzles={len(puzzle_ids)}, maps={len(puzzle_maps)})")
    rep_atlas.check(sum(region_puzzle_counts.values()) == 11, f"Expected 11/11 dungeon puzzles partitioned across 7 regions, got {sum(region_puzzle_counts.values())}")

    # Validate all 8 new 64x64 PS1 UI pixel emblems under assets/art/ui/
    ui_dir = ASSETS_DIR / "art" / "ui"
    required_ui_emblems = [
        "icon_card_banner.png",
        "icon_fishing_koi.png",
        "icon_suggestion_letter.png",
        "icon_theater_masks.png",
        "icon_forge_hammer.png",
        "icon_bounty_skull.png",
        "icon_alchemy_flask.png",
        "icon_medal_starlight.png",
    ]
    for emblem_name in required_ui_emblems:
        epath = ui_dir / emblem_name
        exists_nonempty = epath.is_file() and epath.stat().st_size > 0
        rep_atlas.check(exists_nonempty, f"UI pixel emblem missing or empty: assets/art/ui/{emblem_name}")
        esize = read_png_size(epath)
        rep_atlas.check(esize == (64, 64), f"UI pixel emblem assets/art/ui/{emblem_name} must be valid 64x64 PNG (got {esize})")

    reports.append(rep_atlas)

    # 19. data/castle/ambient_barks.json (228 Fortress Alabaster Living Whispers) & 8 Bespoke 64x64 Elemental Seal Icons
    rep_ambient = DbReport("castle/ambient_barks.json")
    amb_doc = load_json("data/castle/ambient_barks.json")
    amb_heralds = amb_doc.get("act_heralds", {})
    amb_stars = amb_doc.get("star_barks", {})
    rep_ambient.records = (
        (len(amb_stars) if isinstance(amb_stars, dict) else 0)
        + (len(amb_heralds) if isinstance(amb_heralds, dict) else 0)
    )

    rep_ambient.check(isinstance(amb_heralds, dict), "ambient_barks.act_heralds must be a JSON object")
    rep_ambient.check(isinstance(amb_stars, dict), "ambient_barks.star_barks must be a JSON object")

    seen_whispers: dict[str, str] = {}
    total_whisper_count = 0

    def check_whisper_plain_text(label: str, raw_val: Any) -> str:
        nonlocal total_whisper_count
        is_str = isinstance(raw_val, str)
        rep_ambient.check(is_str, f"{label} must be a string")
        txt = raw_val if is_str else str(raw_val)
        stripped = txt.strip()
        rep_ambient.check(bool(stripped), f"{label} is empty/whitespace")
        rep_ambient.check(len(stripped) <= 120, f"{label} exceeds 120 chars (len={len(stripped)})")
        rep_ambient.check("*" not in txt, f"{label} contains raw '*': {txt[:60]}")
        rep_ambient.check(
            "[i]" not in txt and "[/i]" not in txt and "[" not in txt and "]" not in txt,
            f"{label} contains BBCode/brackets: {txt[:60]}",
        )
        total_whisper_count += 1
        if stripped:
            rep_ambient.check(
                stripped not in seen_whispers,
                f"{label} duplicates whisper from {seen_whispers.get(stripped, '?')}: {stripped[:60]}",
            )
            if stripped not in seen_whispers:
                seen_whispers[stripped] = label
        return stripped

    expected_act_keys = {"1", "2", "3", "4"}
    if isinstance(amb_heralds, dict):
        rep_ambient.check(
            set(amb_heralds.keys()) == expected_act_keys,
            f"ambient_barks.act_heralds keys {sorted(amb_heralds.keys())} != {sorted(expected_act_keys)}",
        )
        for act_k in ("1", "2", "3", "4"):
            h_lines = amb_heralds.get(act_k)
            rep_ambient.check(
                isinstance(h_lines, list) and len(h_lines) >= 3,
                f"ambient_barks.act_heralds['{act_k}'] must have >= 3 whispers (got {len(h_lines) if isinstance(h_lines, list) else type(h_lines).__name__})",
            )
            if isinstance(h_lines, list):
                for idx, line in enumerate(h_lines):
                    check_whisper_plain_text(f"act_heralds[{act_k}][{idx}]", line)

    if isinstance(amb_stars, dict):
        amb_star_keys = set(amb_stars.keys())
        missing_amb_stars = sorted(star_ids - amb_star_keys)
        extra_amb_stars = sorted(amb_star_keys - star_ids)
        rep_ambient.check(
            len(amb_stars) == 108,
            f"Expected exact 108 entries in ambient_barks.star_barks, got {len(amb_stars)}",
        )
        rep_ambient.check(
            len(missing_amb_stars) == 0,
            f"ambient_barks.star_barks missing Stars from stars_108.json: {missing_amb_stars[:10]} (total {len(missing_amb_stars)})",
        )
        rep_ambient.check(
            len(extra_amb_stars) == 0,
            f"ambient_barks.star_barks has unknown Stars not in stars_108.json: {extra_amb_stars[:10]} (total {len(extra_amb_stars)})",
        )
        for sid in sorted(amb_star_keys):
            entry = amb_stars[sid]
            rep_ambient.check(isinstance(entry, dict), f"star_barks['{sid}'] must be a JSON object")
            if isinstance(entry, dict):
                def_txt = check_whisper_plain_text(f"star_barks[{sid}].default", entry.get("default"))
                lw_txt = check_whisper_plain_text(f"star_barks[{sid}].late_war", entry.get("late_war"))
                rep_ambient.check(
                    def_txt != lw_txt,
                    f"star_barks['{sid}'] default and late_war whispers must be distinct",
                )

    rep_ambient.check(
        total_whisper_count == 228,
        f"Expected 228 total whispers in ambient_barks.json (12 heralds + 216 star whispers), got {total_whisper_count}",
    )
    rep_ambient.check(
        len(seen_whispers) == total_whisper_count,
        f"Duplicate whispers detected in ambient_barks.json (unique={len(seen_whispers)} vs total={total_whisper_count})",
    )

    # Validate all 8 new 64x64 Elemental Seal pixel icons under assets/art/ui/
    required_elemental_seals = [
        "icon_elem_fire.png",
        "icon_elem_ice.png",
        "icon_elem_lightning.png",
        "icon_elem_wind.png",
        "icon_elem_earth.png",
        "icon_elem_water.png",
        "icon_elem_radiant.png",
        "icon_elem_shadow.png",
    ]
    for seal_name in required_elemental_seals:
        spath = ui_dir / seal_name
        exists_nonempty = spath.is_file() and spath.stat().st_size > 0
        rep_ambient.check(exists_nonempty, f"Elemental Seal pixel icon missing or empty: assets/art/ui/{seal_name}")
        ssize = read_png_size(spath)
        rep_ambient.check(ssize == (64, 64), f"Elemental Seal pixel icon assets/art/ui/{seal_name} must be valid 64x64 PNG (got {ssize})")

    # Validate all 8 new 64x64 Status Effect pixel badges under assets/art/ui/
    required_status_badges = [
        "icon_status_poison.png",
        "icon_status_burn.png",
        "icon_status_freeze.png",
        "icon_status_stun.png",
        "icon_status_regen.png",
        "icon_status_shield.png",
        "icon_status_atk_up.png",
        "icon_status_def_up.png",
    ]
    for badge_name in required_status_badges:
        bpath = ui_dir / badge_name
        exists_nonempty = bpath.is_file() and bpath.stat().st_size > 0
        rep_ambient.check(exists_nonempty, f"Status Effect pixel badge missing or empty: assets/art/ui/{badge_name}")
        bsize = read_png_size(bpath)
        rep_ambient.check(bsize == (64, 64), f"Status Effect pixel badge assets/art/ui/{badge_name} must be valid 64x64 PNG (got {bsize})")

    reports.append(rep_ambient)

    # 20. data/world/maps/*.json (All 34 Maps — Chest Loot Integrity & Spawn Overlap Guard)
    rep_maps = DbReport("world/maps/*.json (chests)")
    map_files = sorted(maps_bp_dir.glob("*.json"))
    rep_maps.check(len(map_files) == 34, f"Expected 34 map JSON files under data/world/maps/, got {len(map_files)}")
    valid_chest_loot_ids = item_ids | rune_ids | book_ids
    total_regular_chests = 0
    total_puzzle_chests = 0
    seen_map_bp_ids: set[str] = set()

    def validate_chest_record(
        map_id: str,
        label: str,
        chest: Any,
        map_w: int,
        map_h: int,
    ) -> None:
        rep_maps.check(isinstance(chest, dict), f"{map_id}:{label} must be a JSON object")
        if not isinstance(chest, dict):
            return
        cx = chest.get("x")
        cy = chest.get("y")
        valid_coords = (
            isinstance(cx, int) and not isinstance(cx, bool)
            and isinstance(cy, int) and not isinstance(cy, bool)
            and 0 <= cx < map_w and 0 <= cy < map_h
        )
        rep_maps.check(valid_coords, f"{map_id}:{label} coordinates ({cx!r},{cy!r}) out of map bounds ({map_w}x{map_h})")

        has_valid_reward = False
        raw_item_id = chest.get("item_id")
        if raw_item_id is not None and str(raw_item_id).strip() != "":
            iid = str(raw_item_id).strip()
            rep_maps.check(
                iid in valid_chest_loot_ids,
                f"{map_id}:{label} item_id '{iid}' not found in items.json, runes.json, or old_books.json",
            )
            qty = chest.get("qty", 1)
            rep_maps.check(
                isinstance(qty, int) and not isinstance(qty, bool) and qty > 0,
                f"{map_id}:{label} item_id '{iid}' has invalid qty {qty!r} (must be int > 0)",
            )
            if iid in valid_chest_loot_ids:
                has_valid_reward = True

        raw_rune_id = chest.get("rune_id")
        if raw_rune_id is not None and str(raw_rune_id).strip() != "":
            rid = str(raw_rune_id).strip()
            rep_maps.check(rid in rune_ids, f"{map_id}:{label} rune_id '{rid}' not found in runes.json")
            if rid in rune_ids:
                has_valid_reward = True

        raw_book_id = chest.get("book_id")
        if raw_book_id is not None and str(raw_book_id).strip() != "":
            bid = str(raw_book_id).strip()
            rep_maps.check(bid in book_ids, f"{map_id}:{label} book_id '{bid}' not found in old_books.json")
            if bid in book_ids:
                has_valid_reward = True

        raw_potch = chest.get("potch")
        if raw_potch is not None:
            is_valid_potch = isinstance(raw_potch, int) and not isinstance(raw_potch, bool) and raw_potch >= 0
            rep_maps.check(is_valid_potch, f"{map_id}:{label} potch must be int >= 0 (got {raw_potch!r})")
            if is_valid_potch and raw_potch > 0:
                has_valid_reward = True

        rep_maps.check(
            has_valid_reward,
            f"{map_id}:{label} grants no valid item/rune/book or positive potch",
        )

    for bp_path in map_files:
        bp_doc = json.loads(bp_path.read_text(encoding="utf-8"))
        bp_mid = str(bp_doc.get("id", "")).strip()
        rep_maps.check(bool(bp_mid) and bp_mid in map_ids and bp_mid not in seen_map_bp_ids, f"Map file {bp_path.name} invalid/duplicate id '{bp_mid}'")
        seen_map_bp_ids.add(bp_mid)
        mw = int(bp_doc.get("width", 0))
        mh = int(bp_doc.get("height", 0))

        # Validate all regular chests[]
        seen_cids: set[str] = set()
        for ci, ch in enumerate(bp_doc.get("chests", [])):
            total_regular_chests += 1
            cid = str(ch.get("id", "")).strip() if isinstance(ch, dict) else ""
            rep_maps.check(bool(cid) and cid not in seen_cids, f"{bp_mid} chest #{ci} missing or duplicate id '{cid}'")
            if cid:
                seen_cids.add(cid)
            validate_chest_record(bp_mid, f"chest[{cid or ci}]", ch, mw, mh)

        # Validate all secret vault / puzzle reward_chest entries
        for pi, pz in enumerate(bp_doc.get("puzzles", [])):
            if not isinstance(pz, dict):
                continue
            rc = pz.get("reward_chest")
            if rc is not None:
                total_puzzle_chests += 1
                pzid = str(pz.get("id", f"puzzle_{pi}")).strip()
                validate_chest_record(bp_mid, f"puzzle_reward_chest[{pzid}]", rc, mw, mh)

        # Guard against spawn-on-NPC, spawn-on-chest, spawn-on-portal, and spawn-on-entity overlaps
        occupied: dict[tuple[int, int], list[str]] = {}
        for kind, key in (("npc", "npcs"), ("chest", "chests"), ("portal", "portals"), ("facility", "facilities"), ("plaque", "plaques")):
            for ent in bp_doc.get(key, []):
                if isinstance(ent, dict) and "x" in ent and "y" in ent:
                    ename = str(ent.get("name", ent.get("target_map", ent.get("label", ent.get("id", kind)))))
                    occupied.setdefault((int(ent["x"]), int(ent["y"])), []).append(f"{kind}:{ename}")
        for pz in bp_doc.get("puzzles", []):
            if not isinstance(pz, dict):
                continue
            for sw in pz.get("switches", []):
                if isinstance(sw, dict) and "x" in sw and "y" in sw:
                    occupied.setdefault((int(sw["x"]), int(sw["y"])), []).append(f"switch:{sw.get('label', 'switch')}")
            rc = pz.get("reward_chest")
            if isinstance(rc, dict) and "x" in rc and "y" in rc:
                occupied.setdefault((int(rc["x"]), int(rc["y"])), []).append(f"vault:{pz.get('id', 'vault')}")

        for sname, scoord in bp_doc.get("spawns", {}).items():
            if isinstance(scoord, list) and len(scoord) >= 2:
                spos = (int(scoord[0]), int(scoord[1]))
                rep_maps.check(
                    spos not in occupied,
                    f"{bp_mid} spawn '{sname}' at {spos} overlaps {occupied.get(spos, [])}",
                )

    rep_maps.records = total_regular_chests + total_puzzle_chests
    rep_maps.check(seen_map_bp_ids == map_ids, f"Map blueprint set mismatch vs world_graph.json (missing={sorted(map_ids - seen_map_bp_ids)})")
    rep_maps.check(total_regular_chests >= 109, f"Expected >= 109 regular chests across 34 maps, got {total_regular_chests}")
    rep_maps.check(total_puzzle_chests >= 11, f"Expected >= 11 puzzle reward chests across 34 maps, got {total_puzzle_chests}")
    reports.append(rep_maps)

    # Print clean summary table
    print("=" * 86)
    print("THE ASHEN BANNER — CROSS-DATABASE INTEGRITY REPORT (L1e)")
    print("=" * 86)
    print(f"{'Database':<36} {'Records':>7} {'Checks':>7} {'Warn':>5} {'Err':>5}  {'Status'}")
    print("-" * 86)
    total_records = 0
    total_checks = 0
    total_warnings = 0
    total_errors = 0
    for r in reports:
        total_records += r.records
        total_checks += r.checks
        total_warnings += len(r.warnings)
        total_errors += len(r.errors)
        if r.optional_missing:
            status = "OPTIONAL (absent)"
        elif r.errors:
            status = "FAIL"
        else:
            status = "PASS"
        print(f"{r.name:<36} {r.records:>7} {r.checks:>7} {len(r.warnings):>5} {len(r.errors):>5}  {status}")
    print("-" * 86)
    print(f"{'TOTAL':<36} {total_records:>7} {total_checks:>7} {total_warnings:>5} {total_errors:>5}  {'PASS' if total_errors == 0 else 'FAIL'}")
    print("=" * 86)

    if total_warnings > 0:
        print(f"\nWarnings ({total_warnings}):")
        for r in reports:
            for w in r.warnings:
                print(f"  [WARN] {r.name}: {w}")

    if total_errors > 0:
        print(f"\nErrors ({total_errors}):")
        for r in reports:
            for e in r.errors:
                print(f"  [FAIL] {r.name}: {e}")
        return 1

    print(f"\n[OK] All cross-database & disk-asset integrity checks passed ({len(reports)} databases, {total_checks} checks, 0 errors, {total_warnings} warnings).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
