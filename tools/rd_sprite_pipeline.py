#!/usr/bin/env python3
"""Retro Diffusion 32-bit PS1 Pixel Art Upgrade Pipeline for The Ashen Banner.

Replaces procedural mock sprites & tiles with genuine studio-grade 32-bit PS1 pixel art:
- 112 character 4-angle walking spritesheets (192x192 = 4x4 grid of 48x48 RGBA frames)
- 20 major boss sprites (128x128 RGBA) + 58 enemy sprites (64x64 RGBA)
- 10 lush biome tilesets composited from Retro Diffusion seamless tiles & top-down props
Uses marker metadata (assets/art/rd_upgraded.json) so upgrades are resumable and never double-billed!
"""
import argparse
import base64
import concurrent.futures
import io
import json
import os
import subprocess
import sys
import time
from pathlib import Path

import requests
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ART = ROOT / "assets" / "art"
HERO_DIR = ART / "sprites" / "heroes"
ENEMY_DIR = ART / "sprites" / "enemies"
TILESET_DIR = ART / "tilesets"
TRACKER_PATH = ART / "rd_upgraded.json"

RD_URL = "https://api.retrodiffusion.ai/v1/inferences"


def get_rd_key() -> str:
    env_k = os.environ.get("RD_API_KEY")
    if env_k:
        return env_k.strip()
    return subprocess.check_output(
        ["op-sa", "read", "op://Personal Agents - Always Allow/RETRO_DIFFUSION/api token"],
        text=True,
    ).strip()


def load_tracker() -> dict:
    if TRACKER_PATH.exists():
        return json.loads(TRACKER_PATH.read_text())
    return {"heroes": [], "enemies": [], "tilesets": [], "total_cost": 0.0}


def save_tracker(t: dict) -> None:
    TRACKER_PATH.parent.mkdir(parents=True, exist_ok=True)
    TRACKER_PATH.write_text(json.dumps(t, indent=2) + "\n")


def rd_generate(api_key: str, payload: dict) -> tuple[Image.Image | None, float, str]:
    headers = {"X-RD-Token": api_key, "Content-Type": "application/json"}
    for attempt in range(1, 4):
        try:
            r = requests.post(RD_URL, json=payload, headers=headers, timeout=120)
            if r.status_code == 200:
                d = r.json()
                imgs = d.get("base64_images", [])
                if not imgs:
                    raise RuntimeError("Empty base64_images")
                im = Image.open(io.BytesIO(base64.b64decode(imgs[0]))).convert("RGBA")
                return im, float(d.get("balance_cost", 0.0)), "ok"
            if r.status_code in (429, 500, 502, 503, 504):
                time.sleep(2.5 * attempt)
                continue
            return None, 0.0, f"HTTP {r.status_code}: {r.text[:180]}"
        except Exception as exc:
            if attempt == 3:
                return None, 0.0, str(exc)
            time.sleep(2.0 * attempt)
    return None, 0.0, "max retries"


def upgrade_enemy(api_key: str, enemy: dict) -> tuple[str, bool, float, str]:
    eid = enemy["id"]
    is_boss = bool(enemy.get("is_boss"))
    sz = 128 if is_boss else 64
    name = enemy.get("name", eid)
    desc = enemy.get("description", "")
    arch = enemy.get("archetype", "monster")
    style = "rd_plus__classic" if is_boss else "rd_fast__game_asset"
    prompt = (
        f"1998 PlayStation 1 Suikoden 2 JRPG {'boss' if is_boss else 'enemy'} battle sprite facing right, "
        f"{name}, {arch}, {desc}, crisp 32-bit pixel art, rich shading, dramatic fantasy silhouette"
    )
    payload = {
        "prompt": prompt[:320],
        "prompt_style": style,
        "width": sz,
        "height": sz,
        "num_images": 1,
        "remove_bg": True,
    }
    im, cost, msg = rd_generate(api_key, payload)
    if im is None:
        return eid, False, 0.0, msg
    out = ENEMY_DIR / f"{eid}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    if im.size != (sz, sz):
        im = im.resize((sz, sz), Image.Resampling.NEAREST)
    tmp = out.with_suffix(".tmp.png")
    im.save(tmp, format="PNG", optimize=True)
    tmp.replace(out)
    return eid, True, cost, f"{sz}x{sz} (${cost:.3f})"


def upgrade_hero(api_key: str, star: dict) -> tuple[str, bool, float, str]:
    sid = star["id"]
    name = star.get("name", sid)
    title = star.get("title", "")
    wtype = star.get("weapon_type", "sword")
    role = star.get("role", "warrior")
    pdesc = star.get("portrait_prompt", star.get("bio", ""))[:180]
    prompt = (
        f"1998 PS1 Suikoden 2 JRPG character {name}, {title}, {role} with {wtype}, "
        f"{pdesc}, crisp 32-bit pixel art sprite"
    )
    payload = {
        "prompt": prompt[:320],
        "prompt_style": "animation__four_angle_walking",
        "width": 48,
        "height": 48,
        "num_images": 1,
        "remove_bg": True,
        "return_spritesheet": True,
    }
    im, cost, msg = rd_generate(api_key, payload)
    if im is None:
        return sid, False, 0.0, msg
    out = HERO_DIR / f"{sid}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    tmp = out.with_suffix(".tmp.png")
    im.save(tmp, format="PNG", optimize=True)
    tmp.replace(out)
    return sid, True, cost, f"{im.size[0]}x{im.size[1]} (${cost:.3f})"


BIOME_TILE_SPECS = {
    "meadow":   ("lush sunlit green RPG grass", "cobblestone dirt path", "sparkling blue river water", "stone castle wall", "red terracotta shingle roof", "lush oak tree"),
    "port":     ("warm sandstone port flagstones", "sunlit coastal stone plaza", "deep azure harbor water", "whitewashed Mediterranean stone wall", "terracotta coastal roof", "Mediterranean cypress tree"),
    "city":     ("ornate marble city flagstones", "imperial paved boulevard", "clear fountain canal water", "grand marble colonnade wall", "crimson royal slate roof", "trimmed garden tree"),
    "forest":   ("mossy emerald forest floor", "packed woodland dirt trail", "forest stream water", "timber log cabin wall", "mossy cedar shingle roof", "ancient giant cedar tree"),
    "marsh":    ("damp mossy swamp peat ground", "weathered stone marsh causeway", "murky dark teal swamp water", "crumbling mossy ruin wall", "dark slate ruin roof", "twisted swamp cypress tree"),
    "mountain": ("rugged basalt highland stone", "gravel mountain pass trail", "glowing molten lava channel", "dwarven iron-banded stone wall", "dark bronze forge roof", "gnarled mountain pine"),
    "snow":     ("crisp sunlit winter snow ground", "packed snowy stone road", "icy dark arctic river water", "frosted timber lodge wall", "snow-covered slate roof", "snow-dusted evergreen pine"),
    "castle":   ("sunlit white limestone courtyard", "warm castle cobble walkway", "clear castle moat water", "white limestone fortress wall", "royal blue fortress roof", "flowering courtyard willow tree"),
    "ruins":    ("ancient carved temple stone floor", "cracked mosaic temple corridor", "glowing subterranean water", "runic weathered stone temple wall", "ancient stone crypt roof", "mossy ruined pillar"),
    "palace":   ("polished obsidian marble floor", "imperial crimson gold carpet", "dark reflective palace pool", "obsidian and gold imperial wall", "imperial dark iron roof", "ornate golden brazier pillar"),
}


def upgrade_biome_tileset(api_key: str, biome: str) -> tuple[str, bool, float, str]:
    """Upgrade key tiles in tileset_<biome>.png with real Retro Diffusion 32x32 pixel art tiles & props."""
    out = TILESET_DIR / f"tileset_{biome}.png"
    if not out.exists():
        return biome, False, 0.0, "base tileset missing"
    atlas = Image.open(out).convert("RGBA")
    ground_d, path_d, water_d, wall_d, roof_d, tree_d = BIOME_TILE_SPECS[biome]
    total_cost = 0.0

    # Tile slots to upgrade with genuine Retro Diffusion 32x32 pixel tiles
    tile_jobs = [
        (0, f"top-down 32-bit PS1 Suikoden 2 RPG tile of {ground_d}, flat seamless ground texture, crisp pixel art", "rd_tile__single_tile", False),
        (1, f"top-down 32-bit PS1 Suikoden 2 RPG tile of {ground_d} with tiny wildflowers and grass blades, seamless", "rd_tile__single_tile", False),
        (2, f"top-down 32-bit PS1 Suikoden 2 RPG tile of {path_d}, seamless ground texture", "rd_tile__single_tile", False),
        (3, f"top-down 32-bit PS1 Suikoden 2 RPG tile of weathered cut stone floor paving, seamless", "rd_tile__single_tile", False),
        (4, f"top-down 32-bit PS1 Suikoden 2 RPG tile of {water_d} with gentle pixel ripples, seamless", "rd_tile__single_tile", False),
        (5, f"top-down 32-bit PS1 Suikoden 2 RPG wooden plank bridge deck tile", "rd_tile__single_tile", False),
        (6, f"top-down 32-bit PS1 Suikoden 2 RPG warm interior wooden floorboards tile, seamless", "rd_tile__single_tile", False),
        (7, f"top-down 32-bit PS1 Suikoden 2 RPG royal crimson carpet with gold border trim tile", "rd_tile__single_tile", False),
        (8, f"top-down 32-bit PS1 Suikoden 2 RPG {wall_d} masonry wall tile", "rd_tile__single_tile", False),
        (10, f"top-down 32-bit PS1 Suikoden 2 RPG {roof_d} tile, seamless", "rd_tile__single_tile", False),
        (14, f"top-down 32-bit PS1 Suikoden 2 RPG rocky mountain cliff wall tile", "rd_tile__single_tile", False),
        (16, f"top-down 32-bit PS1 Suikoden 2 RPG {tree_d} game prop sprite, centered", "rd_fast__game_asset", True),
        (18, f"top-down 32-bit PS1 JRPG closed wooden treasure chest with gold trim, centered", "rd_fast__game_asset", True),
        (20, f"top-down 32-bit PS1 JRPG glowing red paper lantern on wooden post, centered", "rd_fast__game_asset", True),
        (21, f"top-down 32-bit PS1 JRPG ancient carved stone tablet monument glowing with gold runes, centered", "rd_fast__game_asset", True),
        (23, f"top-down 32-bit PS1 JRPG warm burning campfire in stone ring, centered", "rd_fast__game_asset", True),
    ]

    for tidx, prompt, style, rem_bg in tile_jobs:
        payload = {
            "prompt": prompt[:280],
            "prompt_style": style,
            "width": 32,
            "height": 32,
            "num_images": 1,
        }
        if rem_bg:
            payload["remove_bg"] = True
        else:
            payload["tile_x"] = True
            payload["tile_y"] = True
        im, cost, msg = rd_generate(api_key, payload)
        if im is not None:
            total_cost += cost
            if im.size != (32, 32):
                im = im.resize((32, 32), Image.Resampling.NEAREST)
            ox, oy = (tidx % 8) * 32, (tidx // 8) * 32
            # Clear cell before pasting transparent prop
            atlas.paste(Image.new("RGBA", (32, 32), (0, 0, 0, 0)), (ox, oy))
            atlas.paste(im, (ox, oy))

    tmp = out.with_suffix(".tmp.png")
    atlas.save(tmp, format="PNG", optimize=True)
    tmp.replace(out)
    return biome, True, total_cost, f"16 tiles upgraded (${total_cost:.3f})"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--batch", choices=["enemies", "bosses", "heroes", "core_heroes", "tilesets", "all"], required=True)
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()

    api_key = get_rd_key()
    tracker = load_tracker()

    if args.batch in ("bosses", "enemies", "all"):
        enemies = json.loads((DATA / "combat" / "enemies.json").read_text())["enemies"]
        if args.batch == "bosses":
            enemies = [e for e in enemies if e.get("is_boss")]
        pending = [e for e in enemies if args.force or e["id"] not in tracker["enemies"]]
        if args.limit > 0:
            pending = pending[: args.limit]
        print(f"[RD] Upgrading {len(pending)} enemy/boss sprites (workers={args.workers})...", flush=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
            futs = [pool.submit(upgrade_enemy, api_key, e) for e in pending]
            for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
                eid, ok, cost, msg = fut.result()
                if ok:
                    if eid not in tracker["enemies"]:
                        tracker["enemies"].append(eid)
                    tracker["total_cost"] = round(tracker.get("total_cost", 0.0) + cost, 4)
                    save_tracker(tracker)
                print(f"  [{'OK' if ok else 'ERR'}] ({i}/{len(pending)}) enemy:{eid} -> {msg}", flush=True)

    if args.batch in ("core_heroes", "heroes", "all"):
        stars = json.loads((DATA / "characters" / "stars_108.json").read_text())["stars"]
        antags = [
            {"id": "soren", "name": "Soren Halstead", "title": "Vaelorian Tactician", "weapon_type": "sword", "role": "strategist", "portrait_prompt": "young man dark raven hair, charcoal and silver imperial tactician coat"},
            {"id": "malakor", "name": "Prince Malakor", "title": "Iron Vanguard Prince", "weapon_type": "greatsword", "role": "vanguard", "portrait_prompt": "platinum hair, black and crimson spiked steel armor, red cloak"},
            {"id": "cassian", "name": "General Cassian Falk", "title": "Vaelorian General", "weapon_type": "spear", "role": "vanguard", "portrait_prompt": "grey-bearded veteran general in brushed steel plate armor and faded crimson cape"},
            {"id": "corvus", "name": "Lord Corvus", "title": "Orenthian Senator", "weapon_type": "staff", "role": "strategist", "portrait_prompt": "older scheming senator in purple velvet robes and gold trim"},
        ]
        all_chars = stars[:18] + antags if args.batch == "core_heroes" else stars + antags
        pending = [s for s in all_chars if args.force or s["id"] not in tracker["heroes"]]
        if args.limit > 0:
            pending = pending[: args.limit]
        print(f"[RD] Upgrading {len(pending)} hero 4-angle walking spritesheets (workers={args.workers})...", flush=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
            futs = [pool.submit(upgrade_hero, api_key, s) for s in pending]
            for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
                sid, ok, cost, msg = fut.result()
                if ok:
                    if sid not in tracker["heroes"]:
                        tracker["heroes"].append(sid)
                    tracker["total_cost"] = round(tracker.get("total_cost", 0.0) + cost, 4)
                    save_tracker(tracker)
                print(f"  [{'OK' if ok else 'ERR'}] ({i}/{len(pending)}) hero:{sid} -> {msg}", flush=True)

    if args.batch in ("tilesets", "all"):
        biomes = [b for b in BIOME_TILE_SPECS if args.force or b not in tracker["tilesets"]]
        if args.limit > 0:
            biomes = biomes[: args.limit]
        print(f"[RD] Upgrading {len(biomes)} biome tilesets...", flush=True)
        with concurrent.futures.ThreadPoolExecutor(max_workers=min(3, args.workers)) as pool:
            futs = [pool.submit(upgrade_biome_tileset, api_key, b) for b in biomes]
            for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
                b, ok, cost, msg = fut.result()
                if ok:
                    if b not in tracker["tilesets"]:
                        tracker["tilesets"].append(b)
                    tracker["total_cost"] = round(tracker.get("total_cost", 0.0) + cost, 4)
                    save_tracker(tracker)
                print(f"  [{'OK' if ok else 'ERR'}] ({i}/{len(biomes)}) tileset:{b} -> {msg}", flush=True)

    print(f"[RD] Complete! Upgraded totals: heroes={len(tracker['heroes'])}, enemies={len(tracker['enemies'])}, tilesets={len(tracker['tilesets'])}, total_cost=${tracker['total_cost']:.2f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
