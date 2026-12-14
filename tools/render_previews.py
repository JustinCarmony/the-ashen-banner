#!/usr/bin/env python3
"""Pixel-accurate Visual Preview & Contact-Sheet Renderer for The Ashen Banner Visual Critic Loop.

Renders:
1. Map renders from real data/world/maps/*.json + real assets/art/tilesets/tileset_*.png + hero sprites
2. Battle scene composite (Nano Banana 3 backdrop + 6 RD heroes + RD boss/enemies)
3. Full 108-Star Nano Banana Portrait Contact Sheet (12x9)
4. Full 108-Star Retro Diffusion Sprite Contact Sheet (12x9)
5. All 20 Bosses Contact Sheet (5x4)
6. 1v1 Duel staging preview (duel_soren_preview.png, 1280x720)
7. Tactical Army War Battle war_08 grid preview (war_battle_preview.png, 1280x720)
8. 10 Bespoke Dungeons 5x2 showcase contact sheet (showcase_10_dungeons.png)
"""
import argparse
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ART = ROOT / "assets" / "art"
OUT = ROOT / "harness" / "screenshots"

# Shared studio palette (obsidian, antique gold, crimson, silver-crown)
COL_OBSIDIAN = (14, 13, 22, 255)
COL_OBSIDIAN_GLASS = (14, 13, 22, 224)
COL_GOLD = (218, 182, 104, 255)
COL_GOLD_DIM = (140, 110, 58, 255)
COL_CRIMSON = (182, 46, 56, 255)
COL_CRIMSON_BRIGHT = (232, 82, 74, 255)
COL_SILVER = (176, 206, 232, 255)
COL_TEXT = (244, 238, 224, 255)
COL_MUTED = (176, 170, 160, 255)

BESPOKE_10_DUNGEONS: list[tuple[str, str, str]] = [
    ("sunken_reliquary", "01. Sunken Reliquary", "Ruins • Flooded Moat Ring"),
    ("sunken_aqueduct", "02. Sunken Aqueduct", "Ruins • Twin Aqueduct Canals"),
    ("whispering_woods", "03. Whispering Woods", "Forest • Organic Forest Brook"),
    ("senate_undercroft", "04. Senate Undercroft", "Ruins • Marble Cloister"),
    ("mist_marsh_ruins", "05. Mist Marsh Ruins", "Marsh • Boardwalk Archipelago"),
    ("plague_catacombs", "06. Plague Catacombs", "Ruins • Catacomb Crypt"),
    ("cinderpeak_mines", "07. Cinderpeak Mines", "Mountain • Molten Mines"),
    ("ember_foundry_depths", "08. Ember Foundry Depths", "Mountain • Lava Foundry Caldera"),
    ("wolf_ridge_trail", "09. Wolf Ridge Trail", "Snow • Alpine Snow Gorge"),
    ("glacier_sanctum", "10. Glacier Sanctum", "Snow • Sapphire Ice Cathedral"),
]


def _load_font(size: int, bold: bool = False, serif: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = []
    if serif and bold:
        candidates += [
            "/usr/share/fonts/truetype/noto/NotoSerif-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
        ]
    elif serif:
        candidates += [
            "/usr/share/fonts/truetype/noto/NotoSerif-Regular.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf",
        ]
    elif bold:
        candidates += [
            "/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        ]
    else:
        candidates += [
            "/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        ]
    for path in candidates:
        if Path(path).exists():
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                pass
    return ImageFont.load_default()


def _draw_panel(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    fill: tuple[int, int, int, int] = COL_OBSIDIAN_GLASS,
    outline: tuple[int, int, int, int] = COL_GOLD,
    inner_outline: tuple[int, int, int, int] | None = COL_GOLD_DIM,
    radius: int = 6,
) -> None:
    x0, y0, x1, y1 = box
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=fill, outline=outline, width=2)
    if inner_outline:
        draw.rounded_rectangle([x0 + 4, y0 + 4, x1 - 4, y1 - 4], radius=max(2, radius - 2), outline=inner_outline, width=1)


def _build_map_image(map_id: str, tile_px: int = 48, include_entities: bool = True) -> Image.Image:
    wg = {m["id"]: m for m in json.loads((DATA / "graphs" / "world_graph.json").read_text())["maps"]}
    bp = json.loads((DATA / "world" / "maps" / f"{map_id}.json").read_text())
    biome = wg.get(map_id, {}).get("biome", bp.get("biome", "meadow"))
    ts = Image.open(ART / "tilesets" / f"tileset_{biome}.png").convert("RGBA")
    cell = ts.width // 8
    w, h = int(bp["width"]), int(bp["height"])
    canvas = Image.new("RGBA", (w * tile_px, h * tile_px), (15, 15, 22, 255))

    ground = bp.get("ground", [])
    props = bp.get("props", [])
    tile_cache: dict[int, Image.Image] = {}

    def get_tile(idx: int) -> Image.Image:
        if idx not in tile_cache:
            gx, gy = (idx % 8) * cell, (idx // 8) * cell
            tile_cache[idx] = ts.crop((gx, gy, gx + cell, gy + cell)).resize(
                (tile_px, tile_px), Image.Resampling.NEAREST
            )
        return tile_cache[idx]

    for y in range(h):
        for x in range(w):
            gi = int(ground[y][x])
            canvas.paste(get_tile(gi), (x * tile_px, y * tile_px))
            pi = int(props[y][x])
            if pi >= 0:
                canvas.alpha_composite(get_tile(pi), (x * tile_px, y * tile_px))

    if include_entities:
        spawns = bp.get("spawns", {}).get("default", [w // 2, h // 2])
        _paste_hero(canvas, "kaelen", int(spawns[0]) * tile_px, int(spawns[1]) * tile_px, tile_px)
        for npc in bp.get("npcs", []) + bp.get("facilities", []):
            sid = npc.get("sprite_id") or npc.get("npc_id") or ""
            if sid:
                _paste_hero(canvas, sid, int(npc["x"]) * tile_px, int(npc["y"]) * tile_px, tile_px)

    return canvas


def render_map_preview(map_id: str) -> Path:
    canvas = _build_map_image(map_id, tile_px=48, include_entities=True)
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
        fr = sh.crop((0, 0, 32, 32))
    if fr.size != (tile_px, tile_px):
        fr = fr.resize((tile_px, tile_px), Image.Resampling.NEAREST)
    canvas.alpha_composite(fr, (px, max(0, py - max(2, tile_px // 12))))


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


def render_duel_preview() -> Path:
    """Render 1280x720 1v1 Duel staging preview (Kaelen vs. Soren at Willow Shrine)."""
    W, H = 1280, 720
    bg = Image.open(ART / "backdrops" / "bg_willow_shrine.png").convert("RGBA")
    bg = ImageOps.fit(bg, (W, H), method=Image.Resampling.LANCZOS)
    # Slight cinematic contrast & warm dusk grade
    bg = ImageEnhance.Contrast(bg).enhance(1.06)

    # Atmospheric Twin Seals aura glow + subtle edge vignette
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fxd = ImageDraw.Draw(fx)
    # Ember aura behind Kaelen (left)
    fxd.ellipse([240, 210, 560, 500], fill=(240, 120, 38, 42))
    fxd.ellipse([300, 260, 500, 460], fill=(255, 178, 72, 46))
    # Silver Crown aura behind Soren (right)
    fxd.ellipse([720, 200, 1040, 500], fill=(120, 172, 232, 42))
    fxd.ellipse([780, 250, 980, 450], fill=(195, 224, 255, 44))
    fx = fx.filter(ImageFilter.GaussianBlur(radius=34))
    bg.alpha_composite(fx)

    # Drifting golden mercy embers & willow sparks
    embers = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(embers)
    rng = random.Random(108)
    for _ in range(52):
        ex = rng.randint(120, W - 120)
        ey = rng.randint(100, 515)
        r = rng.uniform(1.5, 4.0)
        col = (255, 214, 118, rng.randint(110, 215)) if ex < W // 2 + 120 else (188, 220, 255, rng.randint(95, 190))
        ed.ellipse([ex - r, ey - r, ex + r, ey + r], fill=col)
    bg.alpha_composite(embers.filter(ImageFilter.GaussianBlur(radius=1.0)))

    # Ground shadows under duelists
    shadows = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadows)
    sd.ellipse([315, 452, 495, 492], fill=(10, 10, 16, 150))
    sd.ellipse([785, 452, 965, 492], fill=(10, 10, 16, 150))
    shadows = shadows.filter(ImageFilter.GaussianBlur(radius=8))
    bg.alpha_composite(shadows)

    # Load 64x64 Retro Diffusion battle sprites (scaled crisp 3x = 192x192)
    kaelen_sp = Image.open(ART / "sprites" / "battle_heroes" / "kaelen.png").convert("RGBA")
    kaelen_sp = ImageOps.mirror(kaelen_sp).resize((192, 192), Image.Resampling.NEAREST)
    soren_sp = Image.open(ART / "sprites" / "battle_heroes" / "soren.png").convert("RGBA")
    soren_sp = ImageOps.mirror(soren_sp).resize((192, 192), Image.Resampling.NEAREST)

    bg.alpha_composite(kaelen_sp, (310, 282))
    bg.alpha_composite(soren_sp, (778, 280))

    # Subtle golden clash sparks between the two fighters
    clash = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    cd = ImageDraw.Draw(clash)
    cx, cy = W // 2, 358
    cd.ellipse([cx - 38, cy - 38, cx + 38, cy + 38], fill=(255, 224, 140, 32))
    for ang_deg, length in [(-32, 54), (28, 46), (148, 50), (-150, 42)]:
        rad = math.radians(ang_deg)
        cd.line(
            [cx, cy, cx + math.cos(rad) * length, cy + math.sin(rad) * length],
            fill=(255, 232, 156, 145),
            width=2,
        )
    bg.alpha_composite(clash.filter(ImageFilter.GaussianBlur(radius=1.2)))

    # Overlay UI Layer (obsidian/gold cinematic letterbox bars & Duel HUD)
    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    # Top letterbox bar (0..92) & bottom letterbox bar (536..720)
    draw.rectangle([0, 0, W, 92], fill=(12, 11, 19, 242))
    draw.line([0, 92, W, 92], fill=COL_GOLD, width=2)
    draw.line([0, 88, W, 88], fill=COL_GOLD_DIM, width=1)

    draw.rectangle([0, 536, W, H], fill=(12, 11, 19, 244))
    draw.line([0, 536, W, 536], fill=COL_GOLD, width=2)
    draw.line([0, 540, W, 540], fill=COL_GOLD_DIM, width=1)

    f_title = _load_font(20, bold=True, serif=True)
    f_sub = _load_font(12, bold=True)
    f_name = _load_font(16, bold=True, serif=True)
    f_small = _load_font(13, bold=False)
    f_small_b = _load_font(13, bold=True)
    f_dlg = _load_font(18, bold=False, serif=True)
    f_btn = _load_font(15, bold=True)

    # Center title badge in top letterbox
    title_txt = "FINAL DUEL  •  UNDER THE WEEPING WILLOW"
    tb = draw.textbbox((0, 0), title_txt, font=f_title)
    draw.text(((W - (tb[2] - tb[0])) // 2, 16), title_txt, font=f_title, fill=COL_GOLD)

    sub_txt = "TURN 3   |   ATTACK > WILD   •   WILD > DEFEND   •   DEFEND > ATTACK"
    sb = draw.textbbox((0, 0), sub_txt, font=f_sub)
    draw.text(((W - (sb[2] - sb[0])) // 2, 46), sub_txt, font=f_sub, fill=COL_MUTED)

    mercy_txt = "TWIN SEALS RESONANCE: 2 / 3 MERCY DEFENDS"
    mb = draw.textbbox((0, 0), mercy_txt, font=f_sub)
    draw.text(((W - (mb[2] - mb[0])) // 2, 66), mercy_txt, font=f_sub, fill=(255, 206, 108, 255))

    # Left HUD — Kaelen portrait + HP bar + Ember pips
    kp_path = ART / "portraits" / "portrait_kaelen.png"
    if kp_path.exists():
        kp = ImageOps.fit(Image.open(kp_path).convert("RGBA"), (68, 68), method=Image.Resampling.LANCZOS)
        ui.paste(kp, (22, 11))
        draw.rectangle([20, 9, 92, 81], outline=COL_GOLD, width=2)
    draw.text((104, 12), "KAELEN VANCE", font=f_name, fill=COL_TEXT)
    draw.text((104, 32), "Bearer of the Seal of Ember", font=f_small, fill=(242, 168, 92, 255))
    # HP Bar Kaelen
    draw.rounded_rectangle([104, 52, 360, 68], radius=4, fill=(32, 26, 36, 255), outline=COL_GOLD_DIM, width=1)
    draw.rounded_rectangle([106, 54, 336, 66], radius=3, fill=(208, 64, 58, 255))
    draw.text((104, 70), "HP 1,520 / 1,680", font=f_sub, fill=COL_TEXT)
    # 3 Mercy Ember pips
    for idx in range(3):
        px = 290 + idx * 22
        lit = idx < 2
        draw.ellipse([px, 70, px + 13, 83], fill=(255, 198, 76, 255) if lit else (48, 44, 56, 255), outline=COL_GOLD, width=1)

    # Right HUD — Soren portrait + HP bar
    sp_path = ART / "portraits" / "portrait_soren.png"
    if sp_path.exists():
        sp = ImageOps.fit(Image.open(sp_path).convert("RGBA"), (68, 68), method=Image.Resampling.LANCZOS)
        ui.paste(sp, (W - 90, 11))
        draw.rectangle([W - 92, 9, W - 20, 81], outline=COL_SILVER, width=2)
    s_name = "SOREN HALSTEAD"
    snb = draw.textbbox((0, 0), s_name, font=f_name)
    draw.text((W - 104 - (snb[2] - snb[0]), 12), s_name, font=f_name, fill=COL_TEXT)
    s_sub = "Bearer of the Seal of Crown"
    ssb = draw.textbbox((0, 0), s_sub, font=f_small)
    draw.text((W - 104 - (ssb[2] - ssb[0]), 32), s_sub, font=f_small, fill=COL_SILVER)
    # HP Bar Soren
    draw.rounded_rectangle([W - 360, 52, W - 104, 68], radius=4, fill=(32, 26, 36, 255), outline=COL_SILVER, width=1)
    draw.rounded_rectangle([W - 358, 54, W - 106, 66], radius=3, fill=(96, 152, 214, 255))
    hp_s = "HP 1,850 / 1,850"
    hsb = draw.textbbox((0, 0), hp_s, font=f_sub)
    draw.text((W - 104 - (hsb[2] - hsb[0]), 70), hp_s, font=f_sub, fill=COL_TEXT)

    # Bottom Left: Dialogue Tell Panel
    _draw_panel(draw, (24, 554, 836, 700), fill=(18, 17, 28, 245), outline=COL_GOLD, inner_outline=COL_GOLD_DIM, radius=8)
    draw.text((44, 566), "SOREN HALSTEAD", font=f_name, fill=COL_SILVER)
    # Tell pill on right of speaker header
    draw.rounded_rectangle([540, 564, 816, 588], radius=4, fill=(68, 26, 30, 240), outline=(235, 116, 82, 255), width=1)
    draw.text((552, 569), "STANCE TELL: SURGING WILD STRIKE", font=f_sub, fill=(255, 198, 134, 255))

    draw.text((44, 602), '"THE COVENANT WON\'T LET US BOTH WALK AWAY —', font=f_dlg, fill=COL_TEXT)
    draw.text((44, 630), ' FIGHT ME, KAELEN! END THIS CURSED CROWN FOREVER!"', font=f_dlg, fill=COL_TEXT)
    draw.text(
        (44, 668),
        "108 Stars resonate within the Seal of Ember... Hold fast to break the blood-curse.",
        font=f_small,
        fill=COL_GOLD,
    )

    # Bottom Right: 3 Duel Stance Command Buttons
    buttons = [
        ("1  •  ATTACK", "Strike swiftly — counters Wild Attack", (36, 24, 34, 255), COL_GOLD_DIM, COL_TEXT, False),
        ("2  •  DEFEND  [MERCY 3/3]", "Lower your tonfas — shatter the Twin Seals", (56, 42, 22, 255), (252, 212, 112, 255), (255, 236, 168, 255), True),
        ("3  •  WILD ATTACK", "All-out blow — shatters Guard", (42, 22, 24, 255), (192, 88, 66, 255), (248, 210, 198, 255), False),
    ]
    for i, (label, desc, bfill, bout, tcol, highlight) in enumerate(buttons):
        by0 = 554 + i * 50
        by1 = by0 + 44
        draw.rounded_rectangle([858, by0, 1256, by1], radius=6, fill=bfill, outline=bout, width=2 if highlight else 1)
        if highlight:
            # Cursor triangle
            draw.polygon([(844, by0 + 14), (844, by0 + 30), (854, by0 + 22)], fill=(255, 224, 128, 255))
        draw.text((874, by0 + 6), label, font=f_btn, fill=tcol)
        draw.text((874, by0 + 24), desc, font=f_sub, fill=COL_GOLD if highlight else COL_MUTED)

    bg.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "duel_soren_preview.png"
    bg.save(out, optimize=True)
    return out


def render_war_battle_preview() -> Path:
    """Render 1280x720 Tactical Army War Battle war_08 (Grand Siege of Ironcrown) preview."""
    W, H = 1280, 720
    wb = json.loads((DATA / "army" / "war_battles.json").read_text())
    wars = wb.get("war_battles", wb) if isinstance(wb, dict) else wb
    w8 = [w for w in wars if w.get("id") == "war_08"][0]

    gw, gh = int(w8["grid_width"]), int(w8["grid_height"])  # 16 x 10
    terrain = w8["terrain"]

    canvas = Image.new("RGBA", (W, H), (11, 12, 20, 255))

    # Load real biome tilesets for crisp terrain rendering
    ts_snow = Image.open(ART / "tilesets" / "tileset_snow.png").convert("RGBA")
    ts_castle = Image.open(ART / "tilesets" / "tileset_castle.png").convert("RGBA")
    ts_palace = Image.open(ART / "tilesets" / "tileset_palace.png").convert("RGBA")
    ts_mtn = Image.open(ART / "tilesets" / "tileset_mountain.png").convert("RGBA")

    cell_px = 56
    grid_x0, grid_y0 = 20, 74

    def crop_tile(ts: Image.Image, idx: int) -> Image.Image:
        c = ts.width // 8
        gx, gy = (idx % 8) * c, (idx // 8) * c
        return ts.crop((gx, gy, gx + c, gy + c)).resize((cell_px, cell_px), Image.Resampling.NEAREST)

    tile_imgs = {
        "plain0": crop_tile(ts_snow, 0),
        "plain1": crop_tile(ts_snow, 1),
        "hill": crop_tile(ts_mtn, 1),
        "mountain": crop_tile(ts_snow, 14),
        "river": crop_tile(ts_snow, 4),
        "bridge": crop_tile(ts_snow, 5),
        "wall": crop_tile(ts_palace, 8),
        "fort": crop_tile(ts_castle, 3),
    }

    # Subtle terrain tinting for instant tactical readability
    tints = {
        "plain": (210, 224, 238, 22),
        "hill": (196, 152, 92, 72),
        "mountain": (48, 52, 68, 72),
        "river": (28, 92, 168, 56),
        "bridge": (176, 122, 64, 48),
        "wall": (34, 28, 48, 92),
        "fort": (214, 196, 154, 54),
    }

    draw = ImageDraw.Draw(canvas)
    # Render 16x10 terrain grid
    for y in range(gh):
        for x in range(gw):
            t = terrain[y][x]
            if t == "plain":
                base = tile_imgs["plain0" if (x + y) % 2 == 0 else "plain1"].copy()
            else:
                base = tile_imgs.get(t, tile_imgs["plain0"]).copy()
            tx, ty = grid_x0 + x * cell_px, grid_y0 + y * cell_px
            canvas.paste(base, (tx, ty))
            if t in tints:
                ov = Image.new("RGBA", (cell_px, cell_px), tints[t])
                canvas.alpha_composite(ov, (tx, ty))

    # Draw tactical overlays (movement/flank range + grid lines + terrain labels)
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)

    # Crisp tactical gridlines
    for x in range(gw + 1):
        lx = grid_x0 + x * cell_px
        od.line([lx, grid_y0, lx, grid_y0 + gh * cell_px], fill=(12, 16, 26, 130), width=1)
    for y in range(gh + 1):
        ly = grid_y0 + y * cell_px
        od.line([grid_x0, ly, grid_x0 + gw * cell_px, ly], fill=(12, 16, 26, 130), width=1)

    # Highlight capture objective tile (14, 4)
    cap_x, cap_y = w8["victory_condition"]["capture_tile"]
    cx0, cy0 = grid_x0 + cap_x * cell_px, grid_y0 + cap_y * cell_px
    od.rectangle([cx0 + 2, cy0 + 2, cx0 + cell_px - 2, cy0 + cell_px - 2], fill=(240, 186, 68, 65), outline=(255, 224, 112, 255), width=3)

    # Stage an active flanking engagement around Northern Bridge / Royal Sky-Dragoons (9, 2):
    # Move Torin (Northern Lance) to (8, 2) and Garrick (Vanguard) to (9, 3) to showcase real 2-sided flanking!
    p_units = [dict(u) for u in w8["player_units"]]
    e_units = [dict(u) for u in w8["enemy_units"]]
    for u in p_units:
        if u["id"] == "p_w8_torin":
            u["x"], u["y"] = 8, 2
        elif u["id"] == "p_w8_garrick":
            u["x"], u["y"] = 9, 3
        elif u["id"] == "p_w8_kaelen":
            u["x"], u["y"] = 5, 4

    # Highlight tactical assault zone around (8,2), (9,3), and flanked target (9,2)
    for fx_t, fy_t, fcol, bcol in [
        (8, 2, (58, 152, 240, 74), (120, 204, 255, 235)),
        (9, 3, (58, 152, 240, 74), (120, 204, 255, 235)),
        (9, 2, (236, 72, 62, 92), (255, 212, 92, 255)),
        (7, 2, (58, 152, 240, 42), (108, 186, 245, 130)),
        (8, 3, (58, 152, 240, 42), (108, 186, 245, 130)),
    ]:
        rx0, ry0 = grid_x0 + fx_t * cell_px, grid_y0 + fy_t * cell_px
        od.rectangle([rx0 + 2, ry0 + 2, rx0 + cell_px - 2, ry0 + cell_px - 2], fill=fcol, outline=bcol, width=2)

    # Terrain labels on clean unoccupied landmark tiles
    f_tiny = _load_font(10, bold=True)
    f_tag = _load_font(11, bold=True)
    landmark_labels = [
        (0, 0, "MTN"),
        (2, 1, None),  # occupied
        (2, 3, "HILL +15%"),
        (1, 4, "FORT"),
        (6, 0, "RIVER"),
        (6, 2, "BRIDGE"),
        (6, 4, "BRIDGE"),
        (10, 0, "HILL"),
        (12, 0, "WALL"),
        (13, 2, "GATE"),
        (15, 4, "FORT"),
    ]
    for lx, ly, lbl in landmark_labels:
        if not lbl:
            continue
        tx, ty = grid_x0 + lx * cell_px, grid_y0 + ly * cell_px
        bb = od.textbbox((0, 0), lbl, font=f_tiny)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
        px = tx + (cell_px - tw) // 2
        py = ty + cell_px - th - 5
        od.rounded_rectangle([px - 3, py - 1, px + tw + 3, py + th + 2], radius=2, fill=(12, 14, 22, 195))
        od.text((px, py), lbl, font=f_tiny, fill=(236, 226, 200, 235))

    canvas.alpha_composite(overlay)

    # Load Retro Diffusion war unit badges
    badge_cache: dict[str, Image.Image] = {}
    for utype in ("infantry", "cavalry", "archer", "mage", "navy", "support"):
        bp = ART / "ui" / f"war_unit_{utype}.png"
        if bp.exists():
            badge_cache[utype] = Image.open(bp).convert("RGBA")

    def draw_unit(u: dict, is_player: bool) -> None:
        ux = grid_x0 + int(u["x"]) * cell_px
        uy = grid_y0 + int(u["y"]) * cell_px
        u_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ud = ImageDraw.Draw(u_layer)

        # Faction base shield/medallion
        if is_player:
            fill_c = (158, 34, 46, 232)
            ring_c = (244, 204, 108, 255)
            hp_c = (94, 224, 128, 255)
        else:
            fill_c = (32, 42, 68, 236)
            ring_c = (168, 196, 234, 255)
            hp_c = (236, 86, 78, 255)

        ud.ellipse([ux + 5, uy + 5, ux + cell_px - 5, uy + cell_px - 9], fill=fill_c, outline=ring_c, width=2)
        canvas.alpha_composite(u_layer)

        utype = u.get("unit_type", "infantry")
        if utype in badge_cache:
            icon = badge_cache[utype]
            if not is_player:
                icon = ImageOps.mirror(icon)
            icon = icon.resize((36, 36), Image.Resampling.NEAREST)
            canvas.alpha_composite(icon, (ux + 10, uy + 6))

        # HP Bar + Short Commander Label
        ud2 = ImageDraw.Draw(canvas)
        hp_ratio = max(0.0, min(1.0, float(u["hp"]) / max(1.0, float(u["max_hp"]))))
        ud2.rectangle([ux + 6, uy + cell_px - 10, ux + cell_px - 6, uy + cell_px - 4], fill=(16, 16, 24, 240), outline=(80, 80, 96, 255))
        bar_w = int((cell_px - 14) * hp_ratio)
        if bar_w > 0:
            ud2.rectangle([ux + 7, uy + cell_px - 9, ux + 7 + bar_w, uy + cell_px - 5], fill=hp_c)

        cmd_map = {
            "royal_drag_1": "Dragoons",
            "royal_drag_2": "Lancers",
            "palace_art_1": "Bombard",
            "palace_art_2": "Bombard",
            "vaelor_ironclad": "Ironclad",
            "aegis_north": "Aegis",
            "aegis_center": "Aegis",
            "aegis_south": "Aegis",
        }
        cid = str(u.get("commander_id", ""))
        cmd = cmd_map.get(cid, cid.split("_")[0].capitalize())
        bb = ud2.textbbox((0, 0), cmd, font=f_tiny)
        tw = bb[2] - bb[0]
        tx = ux + (cell_px - tw) // 2
        ud2.rectangle([tx - 2, uy - 1, tx + tw + 2, uy + 10], fill=(10, 11, 18, 205))
        ud2.text((tx, uy - 1), cmd, font=f_tiny, fill=COL_GOLD if is_player else COL_SILVER)

    for u in p_units:
        draw_unit(u, True)
    for u in e_units:
        draw_unit(u, False)

    # Draw Crisp Flanking Arrows & Callout Pill on Grid
    flank_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flank_layer)
    # Arrow from Torin (8,2) -> Sky-Dragoons (9,2)
    ax0, ay0 = grid_x0 + 8 * cell_px + 44, grid_y0 + 2 * cell_px + 28
    ax1, ay1 = grid_x0 + 9 * cell_px + 12, grid_y0 + 2 * cell_px + 28
    fd.line([ax0, ay0, ax1, ay1], fill=(255, 220, 96, 255), width=4)
    fd.polygon([(ax1 + 6, ay1), (ax1 - 4, ay1 - 7), (ax1 - 4, ay1 + 7)], fill=(255, 220, 96, 255))
    # Arrow from Garrick (9,3) -> Sky-Dragoons (9,2)
    bx0, by0 = grid_x0 + 9 * cell_px + 28, grid_y0 + 3 * cell_px + 12
    bx1, by1 = grid_x0 + 9 * cell_px + 28, grid_y0 + 2 * cell_px + 46
    fd.line([bx0, by0, bx1, by1], fill=(255, 220, 96, 255), width=4)
    fd.polygon([(bx1, by1 - 6), (bx1 - 7, by1 + 4), (bx1 + 7, by1 + 4)], fill=(255, 220, 96, 255))

    # Callout badge above (9,2)
    f_badge = _load_font(12, bold=True)
    flank_txt = "FLANKING +25% ATK"
    fb = fd.textbbox((0, 0), flank_txt, font=f_badge)
    fw, fh = fb[2] - fb[0], fb[3] - fb[1]
    fx_box = grid_x0 + 8 * cell_px + 6
    fy_box = grid_y0 + 1 * cell_px + 24
    fd.rounded_rectangle([fx_box, fy_box, fx_box + fw + 28, fy_box + fh + 10], radius=5, fill=(44, 24, 14, 242), outline=(255, 214, 92, 255), width=2)
    # Drawn diamond emblem icon
    dx, dy = fx_box + 12, fy_box + (fh + 10) // 2
    fd.polygon([(dx, dy - 5), (dx + 5, dy), (dx, dy + 5), (dx - 5, dy)], fill=(255, 224, 96, 255))
    fd.text((fx_box + 22, fy_box + 4), flank_txt, font=f_badge, fill=(255, 232, 136, 255))

    # Objective marker pill above Soren (14,4)
    obj_txt = "OBJ: CAPTURE / SOREN"
    ob = fd.textbbox((0, 0), obj_txt, font=f_tiny)
    ow, oh = ob[2] - ob[0], ob[3] - ob[1]
    ox_box = grid_x0 + 13 * cell_px - 2
    oy_box = grid_y0 + 3 * cell_px + 34
    fd.rounded_rectangle([ox_box, oy_box, ox_box + ow + 14, oy_box + oh + 7], radius=4, fill=(46, 16, 22, 242), outline=COL_GOLD, width=1)
    fd.text((ox_box + 7, oy_box + 3), obj_txt, font=f_tiny, fill=COL_GOLD)

    canvas.alpha_composite(flank_layer)

    # Frame around tactical grid
    draw.rectangle([grid_x0 - 2, grid_y0 - 2, grid_x0 + gw * cell_px + 2, grid_y0 + gh * cell_px + 2], outline=COL_GOLD, width=2)

    # Top Header Bar
    f_hdr = _load_font(22, bold=True, serif=True)
    f_hdr_sub = _load_font(13, bold=True)
    f_sec = _load_font(14, bold=True, serif=True)
    f_body = _load_font(13, bold=False)
    f_body_b = _load_font(13, bold=True)

    draw.rectangle([0, 0, W, 62], fill=(16, 15, 24, 255))
    draw.line([0, 62, W, 62], fill=COL_GOLD, width=2)
    draw.text((22, 10), "WAR BATTLE VIII  —  GRAND SIEGE OF IRONCROWN", font=f_hdr, fill=COL_GOLD)
    draw.text((22, 39), "Act IV  •  Turn 4 / 15  •  Victory: Defeat Emperor Soren or Capture Obsidian Gate (14, 4)", font=f_hdr_sub, fill=COL_MUTED)

    # Strategist pill on top right
    draw.rounded_rectangle([940, 14, 1260, 48], radius=5, fill=(38, 22, 28, 255), outline=COL_GOLD, width=1)
    draw.text((956, 22), "STRATEGIST: ELENA MARIS  •  WAR RUNE READY", font=f_tag, fill=(255, 224, 138, 255))

    # Right Tactical Intel Sidebar (x=932..1260, y=74..634)
    sx0, sx1 = 932, 1260

    # Card 1: Selected Commander
    _draw_panel(draw, (sx0, 74, sx1, 244), fill=(18, 18, 28, 248), outline=COL_GOLD, inner_outline=COL_GOLD_DIM)
    draw.text((sx0 + 14, 84), "ACTIVE BATTALION", font=f_sec, fill=COL_GOLD)
    tp_path = ART / "portraits" / "portrait_torin.png"
    if tp_path.exists():
        tp = ImageOps.fit(Image.open(tp_path).convert("RGBA"), (74, 74), method=Image.Resampling.LANCZOS)
        canvas.paste(tp, (sx0 + 14, 110))
        draw.rectangle([sx0 + 13, 109, sx0 + 89, 185], outline=COL_GOLD, width=2)
    draw.text((sx0 + 98, 110), "Northern Lance Div.", font=f_body_b, fill=COL_TEXT)
    draw.text((sx0 + 98, 130), "Cmdr: Torin Ironbrow", font=f_body, fill=COL_MUTED)
    draw.text((sx0 + 98, 148), "Sub: Dante Sterling", font=f_body, fill=COL_MUTED)
    draw.text((sx0 + 98, 168), "Cavalry  •  MOV 5  •  RNG 1", font=f_tag, fill=(246, 198, 112, 255))
    draw.text((sx0 + 14, 196), "HP 18/18   ATK 20   DEF 14", font=f_body_b, fill=COL_TEXT)
    draw.text((sx0 + 14, 216), "War Rune: Cavalry Charge (+50% Strike)", font=f_tag, fill=(138, 214, 255, 255))

    # Card 2: Flanking Combat Forecast
    _draw_panel(draw, (sx0, 258, sx1, 446), fill=(26, 18, 22, 248), outline=(255, 206, 98, 255), inner_outline=COL_GOLD_DIM)
    draw.text((sx0 + 14, 268), "COMBAT FORECAST  •  FLANK", font=f_sec, fill=(255, 218, 112, 255))
    draw.text((sx0 + 14, 294), "Northern Lance  vs.  Royal Dragoons", font=f_body_b, fill=COL_TEXT)
    draw.rounded_rectangle([sx0 + 14, 318, sx1 - 14, 344], radius=4, fill=(64, 36, 18, 255), outline=(255, 204, 88, 255), width=1)
    draw.text((sx0 + 24, 324), "FLANKING BONUS: +25% ATK (2 Allies)", font=f_tag, fill=(255, 232, 138, 255))
    draw.text((sx0 + 14, 356), "Projected Damage:   9 HP  (Crit 22%)", font=f_body_b, fill=(116, 236, 146, 255))
    draw.text((sx0 + 14, 378), "Enemy Counter:       3 HP  (Plain +0%)", font=f_body, fill=(244, 146, 134, 255))
    draw.text((sx0 + 14, 404), "Support Link: Garrick's Vanguard Adjacent", font=f_tag, fill=COL_MUTED)
    draw.text((sx0 + 14, 422), "Terrain: Snow Plain (+0% DEF)", font=f_tag, fill=COL_MUTED)

    # Card 3: Terrain & Unit Key
    _draw_panel(draw, (sx0, 460, sx1, 634), fill=(18, 18, 28, 248), outline=COL_GOLD, inner_outline=COL_GOLD_DIM)
    draw.text((sx0 + 14, 470), "TERRAIN & TACTICAL KEY", font=f_sec, fill=COL_GOLD)
    legend = [
        ((186, 204, 224), "Plain (+0% DEF)"),
        ((182, 138, 86), "Hill (+15% DEF)"),
        ((204, 186, 142), "Fort (+25% DEF)"),
        ((64, 58, 86), "Wall (Impassable)"),
        ((164, 114, 62), "Bridge (Choke)"),
        ((46, 112, 184), "River (Navy Only)"),
    ]
    for i, (sw, txt) in enumerate(legend):
        col = i % 2
        row = i // 2
        lx = sx0 + 14 + col * 156
        ly = 498 + row * 28
        draw.rectangle([lx, ly + 2, lx + 14, ly + 16], fill=sw + (255,), outline=COL_GOLD_DIM)
        draw.text((lx + 20, ly + 1), txt, font=f_tag, fill=COL_TEXT)
    draw.line([sx0 + 14, 588, sx1 - 14, 588], fill=COL_GOLD_DIM, width=1)
    draw.ellipse([sx0 + 14, 600, sx0 + 28, 614], fill=(158, 34, 46, 255), outline=COL_GOLD, width=2)
    draw.text((sx0 + 34, 600), "Ashen Banner (9)", font=f_tag, fill=COL_TEXT)
    draw.ellipse([sx0 + 166, 600, sx0 + 180, 614], fill=(32, 42, 68, 255), outline=COL_SILVER, width=2)
    draw.text((sx0 + 186, 600), "Vaelor Empire (9)", font=f_tag, fill=COL_SILVER)

    # Bottom Bar
    draw.rectangle([0, 648, W, H], fill=(16, 15, 24, 255))
    draw.line([0, 648, W, 648], fill=COL_GOLD, width=2)
    draw.text(
        (22, 666),
        "ASHEN BANNER FORCES: 9/9 BATTALIONS ACTIVE   |   VAELORIAN GARRISON: 9/9 LEGIONS   |   SILVER-WEIR ARMADA HOLDING RIVER",
        font=f_hdr_sub,
        fill=COL_TEXT,
    )
    draw.text((22, 688), "Hover any tile for terrain defense & flanking forecast  •  Left-click unit to move/attack  •  Toggle War Rune for +50% burst", font=f_tag, fill=COL_MUTED)

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "war_battle_preview.png"
    canvas.save(out, optimize=True)
    return out


def render_10_dungeons_showcase() -> Path:
    """Render a crisp 5x2 contact sheet showcasing all 10 bespoke dungeon architectures."""
    cols, rows = 5, 2
    cell_w, cell_h = 432, 348
    img_w, img_h = 408, 272
    pad = 16
    hdr_h = 78

    total_w = cols * cell_w + (cols + 1) * pad
    total_h = hdr_h + rows * cell_h + (rows + 1) * pad
    sheet = Image.new("RGBA", (total_w, total_h), (13, 13, 21, 255))
    draw = ImageDraw.Draw(sheet)

    f_hdr = _load_font(28, bold=True, serif=True)
    f_sub = _load_font(14, bold=False)
    f_card = _load_font(16, bold=True, serif=True)
    f_card_sub = _load_font(12, bold=True)

    # Header bar
    draw.rectangle([0, 0, total_w, hdr_h], fill=(18, 16, 26, 255))
    draw.line([0, hdr_h - 2, total_w, hdr_h - 2], fill=COL_GOLD, width=2)
    hdr_txt = "THE ASHEN BANNER  —  10 BESPOKE DUNGEON ARCHITECTURES"
    hb = draw.textbbox((0, 0), hdr_txt, font=f_hdr)
    draw.text(((total_w - (hb[2] - hb[0])) // 2, 14), hdr_txt, font=f_hdr, fill=COL_GOLD)
    sub_txt = "Hand-crafted layouts with unique biomes, rune-switch vaults, and 100% verified BFS reachability"
    sb = draw.textbbox((0, 0), sub_txt, font=f_sub)
    draw.text(((total_w - (sb[2] - sb[0])) // 2, 50), sub_txt, font=f_sub, fill=COL_MUTED)

    for idx, (mid, title, subtitle) in enumerate(BESPOKE_10_DUNGEONS):
        c = idx % cols
        r = idx // cols
        x0 = pad + c * (cell_w + pad)
        y0 = hdr_h + pad + r * (cell_h + pad)
        x1 = x0 + cell_w
        y1 = y0 + cell_h

        _draw_panel(draw, (x0, y0, x1, y1), fill=(20, 19, 30, 255), outline=COL_GOLD, inner_outline=COL_GOLD_DIM, radius=8)

        # Render full dungeon map at 24px/tile and letterbox cleanly inside viewport
        raw = _build_map_image(mid, tile_px=24, include_entities=True)
        fitted = ImageOps.contain(raw, (img_w, img_h), method=Image.Resampling.LANCZOS)
        vx = x0 + (cell_w - fitted.width) // 2
        vy = y0 + 12 + (img_h - fitted.height) // 2
        draw.rectangle([x0 + 12, y0 + 12, x0 + 12 + img_w, y0 + 12 + img_h], fill=(10, 10, 16, 255), outline=COL_GOLD_DIM, width=1)
        sheet.paste(fitted, (vx, vy))

        # Label strip below dungeon map
        draw.text((x0 + 16, y0 + 292), title, font=f_card, fill=COL_TEXT)
        draw.text((x0 + 16, y0 + 316), subtitle, font=f_card_sub, fill=COL_GOLD)

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "showcase_10_dungeons.png"
    sheet.save(out, optimize=True)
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
    ap.add_argument("--duel", action="store_true")
    ap.add_argument("--war", action="store_true")
    ap.add_argument("--dungeons", action="store_true")
    args = ap.parse_args()
    if args.map:
        print("Rendered:", render_map_preview(args.map))
        return 0
    if args.duel or args.war or args.dungeons:
        if args.duel:
            print("Rendered duel:", render_duel_preview())
        if args.war:
            print("Rendered war:", render_war_battle_preview())
        if args.dungeons:
            print("Rendered dungeons:", render_10_dungeons_showcase())
        return 0
    for mid in ["fortress_courtyard", "red_lantern_camp", "sunhaven_port", "world_overworld", "frostwatch_village"]:
        print("Rendered map:", render_map_preview(mid))
    print("Rendered battle:", render_battle_preview("bg_red_lantern_night", "boss_malakor_vanguard"))
    print("Rendered battle:", render_battle_preview("bg_vault_of_covenants", "boss_covenant_shade"))
    print("Rendered duel:", render_duel_preview())
    print("Rendered war:", render_war_battle_preview())
    print("Rendered dungeons:", render_10_dungeons_showcase())
    for p in render_contact_sheets():
        print("Rendered sheet:", p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
