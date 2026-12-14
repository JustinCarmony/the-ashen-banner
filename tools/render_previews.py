#!/usr/bin/env python3
"""Pixel-accurate Visual Preview & Contact-Sheet Renderer for The Ashen Banner Visual Critic Loop.

Renders:
1. Map renders from real data/world/maps/*.json + real assets/art/tilesets/tileset_*.png + hero sprites
2. Battle scene composite (Nano Banana 3 backdrop + 6 RD heroes + RD boss/enemies)
3. Full 108-Star Nano Banana Portrait Contact Sheet (12x9)
4. Full 108-Star Retro Diffusion Sprite Contact Sheet (12x9)
5. All 20 Bosses Contact Sheet (5x4)
"""
import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ART = ROOT / "assets" / "art"
OUT = ROOT / "harness" / "screenshots"


def render_map_preview(map_id: str) -> Path:
    wg = {m["id"]: m for m in json.loads((DATA / "graphs" / "world_graph.json").read_text())["maps"]}
    bp = json.loads((DATA / "world" / "maps" / f"{map_id}.json").read_text())
    biome = wg.get(map_id, {}).get("biome", bp.get("biome", "meadow"))
    ts = Image.open(ART / "tilesets" / f"tileset_{biome}.png").convert("RGBA")
    cell = ts.width // 8
    w, h = int(bp["width"]), int(bp["height"])
    tile_px = 48
    canvas = Image.new("RGBA", (w * tile_px, h * tile_px), (15, 15, 22, 255))

    ground = bp.get("ground", [])
    props = bp.get("props", [])
    for y in range(h):
        for x in range(w):
            gi = int(ground[y][x])
            gx, gy = (gi % 8) * cell, (gi // 8) * cell
            gt = ts.crop((gx, gy, gx + cell, gy + cell)).resize((tile_px, tile_px), Image.Resampling.NEAREST)
            canvas.paste(gt, (x * tile_px, y * tile_px))
            pi = int(props[y][x])
            if pi >= 0:
                px0, py0 = (pi % 8) * cell, (pi // 8) * cell
                pt = ts.crop((px0, py0, px0 + cell, py0 + cell)).resize((tile_px, tile_px), Image.Resampling.NEAREST)
                canvas.alpha_composite(pt, (x * tile_px, y * tile_px))

    # Draw Kaelen at default spawn + NPCs
    spawns = bp.get("spawns", {}).get("default", [w // 2, h // 2])
    _paste_hero(canvas, "kaelen", int(spawns[0]) * tile_px, int(spawns[1]) * tile_px, tile_px)
    for npc in bp.get("npcs", []) + bp.get("facilities", []):
        sid = npc.get("sprite_id") or npc.get("npc_id") or ""
        if sid:
            _paste_hero(canvas, sid, int(npc["x"]) * tile_px, int(npc["y"]) * tile_px, tile_px)

    OUT.mkdir(parents=True, exist_ok=True)
    out_path = OUT / f"map_{map_id}.png"
    canvas.save(out_path, optimize=True)
    return out_path


def _paste_hero(canvas: Image.Image, sid: str, px: int, py: int, tile_px: int) -> None:
    hp = ART / "sprites" / "heroes" / f"{sid}.png"
    if not hp.exists():
        return
    sh = Image.open(hp).convert("RGBA")
    if sh.height == 192:
        fr = sh.crop((0, 96, 48, 144))
    else:
        fr = sh.crop((0, 0, 32, 32)).resize((48, 48), Image.Resampling.NEAREST)
    canvas.alpha_composite(fr, (px, max(0, py - 4)))


def render_battle_preview(backdrop: str = "bg_red_lantern_night", boss_id: str = "boss_malakor_vanguard") -> Path:
    bg = Image.open(ART / "backdrops" / f"{backdrop}.png").convert("RGBA").resize((1280, 720))
    boss_p = ART / "sprites" / "enemies" / f"{boss_id}.png"
    if boss_p.exists():
        b_im = Image.open(boss_p).convert("RGBA").resize((220, 220), Image.Resampling.NEAREST)
        bg.alpha_composite(b_im, (210, 275))
    party = ["kaelen", "garrick", "brennan", "liora", "talia", "mireille"]
    for i, sid in enumerate(party):
        bh = ART / "sprites" / "battle_heroes" / f"{sid}.png"
        hp = ART / "sprites" / "heroes" / f"{sid}.png"
        if bh.exists():
            fr = Image.open(bh).convert("RGBA").resize((104, 104), Image.Resampling.NEAREST)
        elif hp.exists():
            sh = Image.open(hp).convert("RGBA")
            fr = sh.crop((0, 144, 48, 192)) if sh.height == 192 else sh.crop((0, 128, 32, 160))
            fr = fr.resize((96, 96), Image.Resampling.NEAREST)
        else:
            continue
        col = 0 if i < 3 else 1
        row = i % 3
        bg.alpha_composite(fr, (780 + col * 165, 290 + row * 92))
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / f"battle_{boss_id}.png"
    bg.save(out, optimize=True)
    return out


def render_contact_sheets() -> list[Path]:
    OUT.mkdir(parents=True, exist_ok=True)
    created = []
    stars = json.loads((DATA / "characters" / "stars_108.json").read_text())["stars"]

    # 108 Portraits (12x9 @ 96x96)
    p_sheet = Image.new("RGBA", (12 * 96, 9 * 96), (20, 18, 28, 255))
    for i, s in enumerate(stars[:108]):
        pp = ART / "portraits" / f"portrait_{s['id']}.png"
        if pp.exists():
            im = Image.open(pp).convert("RGBA").resize((92, 92), Image.Resampling.LANCZOS)
            p_sheet.paste(im, ((i % 12) * 96 + 2, (i // 12) * 96 + 2))
    p_out = OUT / "sheet_108_portraits.png"
    p_sheet.save(p_out, optimize=True)
    created.append(p_out)

    # 108 Hero Sprites (12x9 @ 64x64)
    s_sheet = Image.new("RGBA", (12 * 64, 9 * 64), (36, 44, 52, 255))
    for i, s in enumerate(stars[:108]):
        hp = ART / "sprites" / "heroes" / f"{s['id']}.png"
        if hp.exists():
            sh = Image.open(hp).convert("RGBA")
            fr = sh.crop((0, 96, 48, 144)) if sh.height == 192 else sh.crop((0, 0, 32, 32))
            fr = fr.resize((56, 56), Image.Resampling.NEAREST)
            s_sheet.alpha_composite(fr, ((i % 12) * 64 + 4, (i // 12) * 64 + 4))
    s_out = OUT / "sheet_108_sprites.png"
    s_sheet.save(s_out, optimize=True)
    created.append(s_out)

    # 20 Bosses (5x4 @ 128x128)
    enemies = [e for e in json.loads((DATA / "combat" / "enemies.json").read_text())["enemies"] if e.get("is_boss")]
    b_sheet = Image.new("RGBA", (5 * 136, 4 * 136), (26, 22, 34, 255))
    for i, e in enumerate(enemies[:20]):
        ep = ART / "sprites" / "enemies" / f"{e['id']}.png"
        if ep.exists():
            im = Image.open(ep).convert("RGBA").resize((128, 128), Image.Resampling.NEAREST)
            b_sheet.alpha_composite(im, ((i % 5) * 136 + 4, (i // 5) * 136 + 4))
    b_out = OUT / "sheet_20_bosses.png"
    b_sheet.save(b_out, optimize=True)
    created.append(b_out)
    return created


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--map", default="")
    args = ap.parse_args()
    if args.map:
        print("Rendered:", render_map_preview(args.map))
        return 0
    for mid in ["fortress_courtyard", "red_lantern_camp", "sunhaven_port", "world_overworld", "frostwatch_village"]:
        print("Rendered map:", render_map_preview(mid))
    print("Rendered battle:", render_battle_preview("bg_red_lantern_night", "boss_malakor_vanguard"))
    print("Rendered battle:", render_battle_preview("bg_vault_of_covenants", "boss_covenant_shade"))
    for p in render_contact_sheets():
        print("Rendered sheet:", p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
