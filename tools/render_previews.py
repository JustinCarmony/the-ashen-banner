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
from collections import deque
import hashlib
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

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


TALL_GROUND_TILES = frozenset({8, 9, 10, 11, 12, 13, 14})
TALL_PROP_TILES = frozenset({12, 13})
SHADOW_RECEIVER_TILES = frozenset({0, 1, 2, 3, 5, 6, 7, 15})
ROOF_OVERHANG_TARGETS = frozenset({8, 9, 11, 13})


def _rgba(r: float, g: float, b: float, a: float) -> tuple[int, int, int, int]:
    return (
        max(0, min(255, int(round(r * 255)))),
        max(0, min(255, int(round(g * 255)))),
        max(0, min(255, int(round(b * 255)))),
        max(0, min(255, int(round(a * 255)))),
    )


def _apply_map_depth_overlay(
    canvas: Image.Image,
    ground: list[list[int]],
    props: list[list[int]],
    w: int,
    h: int,
    tile_px: int,
    biome: str,
) -> None:
    """Mirror MapScene.MapDepthOverlay 1:1 for HD-2D architectural depth, shorelines,
    drop shadows, roof eaves/ridges, bridge timber railings, carpet gold trim, and path/plaza bevels."""
    cw, ch = canvas.size
    sc = tile_px / 48.0

    def sz(v: float) -> int:
        return max(1, int(round(v * sc)))

    def g_at(x: int, y: int, fallback: int) -> int:
        if x < 0 or x >= w or y < 0 or y >= h:
            return fallback
        if y >= len(ground) or x >= len(ground[y]):
            return fallback
        return int(ground[y][x])

    def p_at(x: int, y: int, fallback: int = -1) -> int:
        if x < 0 or x >= w or y < 0 or y >= h:
            return fallback
        if y >= len(props) or x >= len(props[y]):
            return fallback
        return int(props[y][x])

    def is_tall_caster(x: int, y: int) -> bool:
        if x < 0 or x >= w or y < 0 or y >= h:
            return False
        return (g_at(x, y, -1) in TALL_GROUND_TILES) or (p_at(x, y, -1) in TALL_PROP_TILES)

    def is_shadow_receiver(x: int, y: int) -> bool:
        if x < 0 or x >= w or y < 0 or y >= h:
            return False
        return (g_at(x, y, -1) in SHADOW_RECEIVER_TILES) and (p_at(x, y, -1) not in TALL_PROP_TILES)

    def fill_rect(draw: ImageDraw.ImageDraw, x: int, y: int, rw: int, rh: int, col: tuple[int, int, int, int]) -> None:
        if rw <= 0 or rh <= 0:
            return
        draw.rectangle([x, y, x + rw - 1, y + rh - 1], fill=col)

    is_lava = biome == "mountain"
    s = tile_px

    # Exact palette matching MapScene.MapDepthOverlay
    bank_south_col = _rgba(0.08, 0.03, 0.04, 0.64) if is_lava else _rgba(0.06, 0.08, 0.14, 0.55)
    bank_lip_edge = _rgba(0.04, 0.02, 0.02, 0.42) if is_lava else _rgba(0.03, 0.04, 0.09, 0.36)
    bank_side_w = _rgba(0.08, 0.03, 0.04, 0.52) if is_lava else _rgba(0.06, 0.08, 0.14, 0.44)
    bank_side_e = _rgba(0.08, 0.03, 0.04, 0.42) if is_lava else _rgba(0.06, 0.08, 0.14, 0.36)
    bank_bottom_col = _rgba(0.08, 0.03, 0.04, 0.44) if is_lava else _rgba(0.06, 0.08, 0.14, 0.38)
    bank_depth_fade = _rgba(0.18, 0.05, 0.03, 0.22) if is_lava else _rgba(0.04, 0.08, 0.16, 0.18)
    foam_main_col = _rgba(1.0, 0.64, 0.22, 0.46) if is_lava else _rgba(0.84, 0.95, 1.0, 0.38)
    foam_side_col = _rgba(1.0, 0.58, 0.18, 0.40) if is_lava else _rgba(0.84, 0.95, 1.0, 0.34)
    bridge_water_sh = _rgba(0.04, 0.05, 0.11, 0.44)
    bridge_water_side = _rgba(0.04, 0.05, 0.11, 0.28)

    amb_shadow_s = _rgba(0.04, 0.03, 0.09, 0.28)
    core_shadow_s = _rgba(0.04, 0.03, 0.09, 0.22)
    contact_shadow_s = _rgba(0.02, 0.02, 0.06, 0.20)
    amb_shadow_w = _rgba(0.04, 0.03, 0.09, 0.24)
    core_shadow_w = _rgba(0.04, 0.03, 0.09, 0.18)
    corner_shadow_out = _rgba(0.04, 0.03, 0.09, 0.16)
    corner_shadow_in = _rgba(0.04, 0.03, 0.09, 0.14)

    roof_ridge_col = _rgba(1.0, 0.96, 0.86, 0.24)
    roof_crest_col = _rgba(1.0, 0.98, 0.90, 0.20)
    roof_gable_l = _rgba(1.0, 0.96, 0.86, 0.16)
    roof_gable_r = _rgba(0.04, 0.03, 0.09, 0.24)
    roof_eave_lip = _rgba(0.05, 0.04, 0.10, 0.44)
    roof_eave_shadow = _rgba(0.04, 0.03, 0.09, 0.50)
    roof_eave_soft = _rgba(0.04, 0.03, 0.09, 0.20)
    wall_top_bevel = _rgba(1.0, 0.97, 0.90, 0.18)

    rail_timber = _rgba(0.20, 0.12, 0.06, 0.95)
    rail_highlight = _rgba(0.68, 0.49, 0.26, 0.90)
    rail_post_cap = _rgba(0.82, 0.64, 0.36, 0.95)

    carpet_hem = _rgba(0.24, 0.06, 0.08, 0.56)
    carpet_gold = _rgba(0.86, 0.70, 0.28, 0.72)
    carpet_thread = _rgba(0.92, 0.78, 0.38, 0.38)
    carpet_corner = _rgba(0.98, 0.86, 0.44, 0.88)

    path_bevel_n = _rgba(0.06, 0.05, 0.08, 0.24)
    path_bevel_s = _rgba(0.08, 0.07, 0.10, 0.20)
    path_bevel_w = _rgba(0.06, 0.05, 0.08, 0.22)
    path_bevel_e = _rgba(0.06, 0.05, 0.08, 0.18)
    path_seam_out = _rgba(0.05, 0.06, 0.05, 0.14)
    plaza_lip_hi = _rgba(1.0, 0.96, 0.86, 0.14)
    curb_dark = _rgba(0.08, 0.07, 0.10, 0.18)

    px1, px2, px3, px4 = sz(1), sz(2), sz(3), sz(4)
    px5, px6, px7, px9 = sz(5), sz(6), sz(7), sz(9)
    px10, px11, px14 = sz(10), sz(11), sz(14)

    # Pass 1: Path & Plaza recessed border bevels
    l_bevel = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_bevel = ImageDraw.Draw(l_bevel)
    l_bevel_hi = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_bevel_hi = ImageDraw.Draw(l_bevel_hi)
    for y in range(h):
        py = y * s
        for x in range(w):
            gi = g_at(x, y, 0)
            if gi not in (2, 3) or p_at(x, y, -1) in TALL_PROP_TILES:
                continue
            px = x * s
            gn, gs_t, gw, ge = g_at(x, y - 1, -1), g_at(x, y + 1, -1), g_at(x - 1, y, -1), g_at(x + 1, y, -1)
            if gn in (0, 1):
                fill_rect(d_bevel, px, py, s, px4, path_bevel_n)
                fill_rect(d_bevel_hi, px, py - px2, s, px2, path_seam_out)
            elif gi == 3 and gn == 2:
                fill_rect(d_bevel, px, py, s, px2, curb_dark)
                fill_rect(d_bevel_hi, px, py + px2, s, px1, plaza_lip_hi)
            if gs_t in (0, 1):
                fill_rect(d_bevel, px, py + s - px4, s, px4, path_bevel_s)
                if gi == 3:
                    fill_rect(d_bevel_hi, px, py + s - px5, s, px2, plaza_lip_hi)
                fill_rect(d_bevel_hi, px, py + s, s, px2, path_seam_out)
            elif gi == 3 and gs_t == 2:
                fill_rect(d_bevel, px, py + s - px2, s, px2, curb_dark)
            if gw in (0, 1):
                fill_rect(d_bevel, px, py, px4, s, path_bevel_w)
                fill_rect(d_bevel_hi, px - px2, py, px2, s, path_seam_out)
            elif gi == 3 and gw == 2:
                fill_rect(d_bevel, px, py, px2, s, curb_dark)
            if ge in (0, 1):
                fill_rect(d_bevel, px + s - px4, py, px4, s, path_bevel_e)
                fill_rect(d_bevel_hi, px + s, py, px2, s, path_seam_out)
            elif gi == 3 and ge == 2:
                fill_rect(d_bevel, px + s - px2, py, px2, s, curb_dark)
    canvas.alpha_composite(l_bevel)
    canvas.alpha_composite(l_bevel_hi)

    # Pass 2: Water Shorelines, Bank Depth & Shimmering Foam
    l_bank = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_bank = ImageDraw.Draw(l_bank)
    l_bank_edge = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_bank_edge = ImageDraw.Draw(l_bank_edge)
    l_foam = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_foam = ImageDraw.Draw(l_foam)
    for y in range(h):
        py = y * s
        for x in range(w):
            if g_at(x, y, 0) != 4:
                continue
            px = x * s
            gn, gs_t, gw, ge = g_at(x, y - 1, 4), g_at(x, y + 1, 4), g_at(x - 1, y, 4), g_at(x + 1, y, 4)
            if gn not in (4, 5):
                fill_rect(d_bank, px, py, s, px6, bank_south_col)
                fill_rect(d_bank_edge, px, py, s, px2, bank_lip_edge)
                fill_rect(d_bank_edge, px, py + px9, s, px4, bank_depth_fade)
                fill_rect(d_foam, px, py + px6, s, px3, foam_main_col)
            elif gn == 5:
                fill_rect(d_bank, px, py, s, px7, bridge_water_sh)
            if gs_t not in (4, 5):
                fill_rect(d_bank, px, py + s - px3, s, px3, bank_bottom_col)
                fill_rect(d_foam, px, py + s - px6, s, px3, foam_side_col)
            if gw not in (4, 5):
                fill_rect(d_bank, px, py, px4, s, bank_side_w)
                fill_rect(d_foam, px + px4, py, px3, s, foam_side_col)
            elif gw == 5:
                fill_rect(d_bank, px, py, px5, s, bridge_water_side)
            if ge not in (4, 5):
                fill_rect(d_bank, px + s - px3, py, px3, s, bank_side_e)
                fill_rect(d_foam, px + s - px6, py, px3, s, foam_side_col)
    canvas.alpha_composite(l_bank)
    canvas.alpha_composite(l_bank_edge)
    canvas.alpha_composite(l_foam)

    # Pass 3: Crimson Carpet Antique-Gold Woven Border
    l_carpet = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_carpet = ImageDraw.Draw(l_carpet)
    l_carpet_c = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_carpet_c = ImageDraw.Draw(l_carpet_c)
    for y in range(h):
        py = y * s
        for x in range(w):
            if g_at(x, y, 0) != 7:
                continue
            px = x * s
            en = g_at(x, y - 1, 7) != 7
            es = g_at(x, y + 1, 7) != 7
            ew = g_at(x - 1, y, 7) != 7
            ee = g_at(x + 1, y, 7) != 7
            if en:
                fill_rect(d_carpet, px, py, s, px1, carpet_hem)
                fill_rect(d_carpet, px, py + px1, s, px3, carpet_gold)
                fill_rect(d_carpet, px, py + px5, s, px1, carpet_thread)
            if es:
                fill_rect(d_carpet, px, py + s - px1, s, px1, carpet_hem)
                fill_rect(d_carpet, px, py + s - px4, s, px3, carpet_gold)
                fill_rect(d_carpet, px, py + s - px6, s, px1, carpet_thread)
            if ew:
                fill_rect(d_carpet, px, py, px1, s, carpet_hem)
                fill_rect(d_carpet, px + px1, py, px3, s, carpet_gold)
                fill_rect(d_carpet, px + px5, py, px1, s, carpet_thread)
            if ee:
                fill_rect(d_carpet, px + s - px1, py, px1, s, carpet_hem)
                fill_rect(d_carpet, px + s - px4, py, px3, s, carpet_gold)
                fill_rect(d_carpet, px + s - px6, py, px1, s, carpet_thread)
            if en and ew:
                fill_rect(d_carpet_c, px + px1, py + px1, px4, px4, carpet_corner)
            if en and ee:
                fill_rect(d_carpet_c, px + s - px5, py + px1, px4, px4, carpet_corner)
            if es and ew:
                fill_rect(d_carpet_c, px + px1, py + s - px5, px4, px4, carpet_corner)
            if es and ee:
                fill_rect(d_carpet_c, px + s - px5, py + s - px5, px4, px4, carpet_corner)
    canvas.alpha_composite(l_carpet)
    canvas.alpha_composite(l_carpet_c)

    # Pass 4: Architectural Drop Shadows (Ambient 14px + Core 6px + Contact 2px)
    l_amb = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_amb = ImageDraw.Draw(l_amb)
    l_core = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_core = ImageDraw.Draw(l_core)
    l_contact = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_contact = ImageDraw.Draw(l_contact)
    for y in range(h):
        py = y * s
        for x in range(w):
            if not is_shadow_receiver(x, y):
                continue
            px = x * s
            tall_n = is_tall_caster(x, y - 1)
            tall_w = is_tall_caster(x - 1, y)
            if tall_n:
                fill_rect(d_amb, px, py, s, px14, amb_shadow_s)
                fill_rect(d_core, px, py, s, px6, core_shadow_s)
                fill_rect(d_contact, px, py, s, px2, contact_shadow_s)
            if tall_w:
                y_amb = px14 if tall_n else 0
                y_core = px6 if tall_n else 0
                if s - y_amb > 0:
                    fill_rect(d_amb, px, py + y_amb, px14, s - y_amb, amb_shadow_w)
                if s - y_core > 0:
                    fill_rect(d_core, px, py + y_core, px6, s - y_core, core_shadow_w)
            if not tall_n and not tall_w and is_tall_caster(x - 1, y - 1):
                fill_rect(d_amb, px, py, px10, px10, corner_shadow_out)
                fill_rect(d_core, px, py, px5, px5, corner_shadow_in)
    canvas.alpha_composite(l_amb)
    canvas.alpha_composite(l_core)
    canvas.alpha_composite(l_contact)

    # Pass 5: Roof Sunlit Ridge Bevel, Gable Trim, Roof Eave Shadows & Exposed Wall Top Bevel
    l_roof1 = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_roof1 = ImageDraw.Draw(l_roof1)
    l_roof2 = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_roof2 = ImageDraw.Draw(l_roof2)
    for y in range(h):
        py = y * s
        for x in range(w):
            gi = g_at(x, y, 0)
            px = x * s
            if gi == 10:
                gn, gs_t, gw, ge = g_at(x, y - 1, -1), g_at(x, y + 1, -1), g_at(x - 1, y, -1), g_at(x + 1, y, -1)
                if gn != 10:
                    fill_rect(d_roof1, px, py, s, px3, roof_ridge_col)
                    fill_rect(d_roof2, px, py, s, px1, roof_crest_col)
                if gw != 10:
                    fill_rect(d_roof1, px, py, px2, s, roof_gable_l)
                if ge != 10:
                    fill_rect(d_roof1, px + s - px3, py, px3, s, roof_gable_r)
                if gs_t in ROOF_OVERHANG_TARGETS:
                    fill_rect(d_roof1, px, py + s - px2, s, px2, roof_eave_lip)
                    fill_rect(d_roof1, px, py + s, s, px4, roof_eave_shadow)
                    fill_rect(d_roof2, px, py + s + px4, s, px3, roof_eave_soft)
            elif gi in (8, 14):
                if g_at(x, y - 1, gi) not in TALL_GROUND_TILES:
                    fill_rect(d_roof1, px, py, s, px2, wall_top_bevel)
    canvas.alpha_composite(l_roof1)
    canvas.alpha_composite(l_roof2)

    # Pass 6: Bridge Timber Guardrails along 5=bridge edges bordering 4=water
    l_rail = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_rail = ImageDraw.Draw(l_rail)
    l_rail_hi = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    d_rail_hi = ImageDraw.Draw(l_rail_hi)
    for y in range(h):
        py = y * s
        for x in range(w):
            if g_at(x, y, 0) != 5:
                continue
            px = x * s
            if g_at(x - 1, y, 5) == 4:
                fill_rect(d_rail, px, py, px4, s, rail_timber)
                fill_rect(d_rail_hi, px + px1, py, px2, s, rail_highlight)
                fill_rect(d_rail, px, py + px6, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + px1, py + px7, px3, px3, rail_post_cap)
                fill_rect(d_rail, px, py + s - px11, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + px1, py + s - px10, px3, px3, rail_post_cap)
            if g_at(x + 1, y, 5) == 4:
                fill_rect(d_rail, px + s - px4, py, px4, s, rail_timber)
                fill_rect(d_rail_hi, px + s - px3, py, px2, s, rail_highlight)
                fill_rect(d_rail, px + s - px5, py + px6, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + s - px4, py + px7, px3, px3, rail_post_cap)
                fill_rect(d_rail, px + s - px5, py + s - px11, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + s - px4, py + s - px10, px3, px3, rail_post_cap)
            if g_at(x, y - 1, 5) == 4:
                fill_rect(d_rail, px, py, s, px4, rail_timber)
                fill_rect(d_rail_hi, px, py + px1, s, px2, rail_highlight)
                fill_rect(d_rail, px + px6, py, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + px7, py + px1, px3, px3, rail_post_cap)
                fill_rect(d_rail, px + s - px11, py, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + s - px10, py + px1, px3, px3, rail_post_cap)
            if g_at(x, y + 1, 5) == 4:
                fill_rect(d_rail, px, py + s - px4, s, px4, rail_timber)
                fill_rect(d_rail_hi, px, py + s - px3, s, px2, rail_highlight)
                fill_rect(d_rail, px + px6, py + s - px5, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + px7, py + s - px4, px3, px3, rail_post_cap)
                fill_rect(d_rail, px + s - px11, py + s - px5, px5, px5, rail_timber)
                fill_rect(d_rail_hi, px + s - px10, py + s - px4, px3, px3, rail_post_cap)
    canvas.alpha_composite(l_rail)
    canvas.alpha_composite(l_rail_hi)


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

    _apply_map_depth_overlay(canvas, ground, props, w, h, tile_px, biome)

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

    # Grounded elliptical contact shadow beneath character feet
    sc = tile_px / 48.0
    cx = px + tile_px // 2
    cy = py + int(round(40.0 * sc))
    rx_out = max(4, int(round(16.5 * sc)))
    ry_out = max(2, int(round(6.6 * sc)))
    rx_in = max(3, int(round(12.5 * sc)))
    ry_in = max(2, int(round(5.0 * sc)))
    pad = rx_out + 2
    patch_w = pad * 2
    patch_h = ry_out * 2 + 4
    ox = cx - pad
    oy = cy - ry_out - 2

    sh_out = Image.new("RGBA", (patch_w, patch_h), (0, 0, 0, 0))
    ImageDraw.Draw(sh_out).ellipse(
        [pad - rx_out, 2, pad + rx_out, 2 + ry_out * 2],
        fill=_rgba(0.03, 0.02, 0.07, 0.16),
    )
    sh_in = Image.new("RGBA", (patch_w, patch_h), (0, 0, 0, 0))
    ImageDraw.Draw(sh_in).ellipse(
        [pad - rx_in, 2 + (ry_out - ry_in), pad + rx_in, 2 + (ry_out + ry_in)],
        fill=_rgba(0.03, 0.02, 0.07, 0.34),
    )
    sh_out.alpha_composite(sh_in)
    # Clip cleanly if near canvas edges
    src_x0 = max(0, -ox)
    src_y0 = max(0, -oy)
    dst_x0 = max(0, ox)
    dst_y0 = max(0, oy)
    src_x1 = min(patch_w, canvas.width - ox)
    src_y1 = min(patch_h, canvas.height - oy)
    if src_x1 > src_x0 and src_y1 > src_y0:
        canvas.alpha_composite(sh_out.crop((src_x0, src_y0, src_x1, src_y1)), (dst_x0, dst_y0))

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


# Fortress Alabaster Tier 4 Courtyard decorations (mirrors MapScene._rebuild_fortress_tier_decorations)
FORTRESS_COURTYARD_T4_BANNERS: list[tuple[int, int]] = [
    (15, 5), (18, 5),
    (10, 4), (23, 4), (6, 2), (27, 2),
    (4, 2), (29, 2), (8, 4), (25, 4),
    (12, 4), (21, 4), (15, 4), (18, 4),
]
FORTRESS_COURTYARD_T4_LANTERNS: list[tuple[int, int]] = [
    (15, 19), (18, 19),
    (14, 12), (19, 12), (14, 15), (19, 15),
    (14, 8), (19, 8), (14, 17), (19, 17), (9, 12), (24, 15),
    (5, 12), (28, 12), (5, 15), (28, 15), (15, 20), (18, 20),
]


def _multiply_rgb(img: Image.Image, r_mul: float, g_mul: float, b_mul: float, lift: tuple[int, int, int] = (0, 0, 0)) -> Image.Image:
    """Apply per-channel multiplicative color grading + subtle warm lift, preserving alpha."""
    r, g, b, a = img.split()
    lr, lg, lb = lift
    r = r.point(lambda v: max(0, min(255, int(round(v * r_mul)) + lr)))
    g = g.point(lambda v: max(0, min(255, int(round(v * g_mul)) + lg)))
    b = b.point(lambda v: max(0, min(255, int(round(v * b_mul)) + lb)))
    return Image.merge("RGBA", (r, g, b, a))


def _additive_blend(base: Image.Image, glow_rgba: Image.Image) -> Image.Image:
    """Premultiply glow_rgba by its alpha and add onto base RGB (mirrors CanvasItemMaterial.BLEND_MODE_ADD)."""
    gr, gg, gb, ga = glow_rgba.split()
    # Scale RGB by alpha channel
    gr = ImageChops.multiply(gr, ga)
    gg = ImageChops.multiply(gg, ga)
    gb = ImageChops.multiply(gb, ga)
    br, bg, bb, ba = base.split()
    out_r = ImageChops.add(br, gr)
    out_g = ImageChops.add(bg, gg)
    out_b = ImageChops.add(bb, gb)
    return Image.merge("RGBA", (out_r, out_g, out_b, ba))


def _apply_vignette(img: Image.Image, col: tuple[int, int, int], strength: float) -> Image.Image:
    """Apply a smooth radial edge vignette matching warm_atmosphere.gdshader."""
    w, h = img.size
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    # Draw concentric darkened border bands then blur heavily for silky falloff
    steps = 12
    for i in range(steps):
        frac = float(i + 1) / float(steps)
        pad_x = int(w * 0.20 * (1.0 - frac))
        pad_y = int(h * 0.22 * (1.0 - frac))
        alpha_v = int(round(255.0 * strength * (frac * frac) * 0.35))
        if alpha_v <= 0:
            continue
        band = Image.new("L", (w, h), 255)
        bd = ImageDraw.Draw(band)
        bd.ellipse([pad_x, pad_y, w - pad_x, h - pad_y], fill=0)
        band = band.point(lambda v, av=alpha_v: (v * av) // 255)
        mask = ImageChops.lighter(mask, band)
    mask = mask.filter(ImageFilter.GaussianBlur(radius=max(18, min(w, h) // 10)))
    vig_layer = Image.new("RGBA", (w, h), col + (255,))
    vig_layer.putalpha(mask)
    out = img.copy()
    out.alpha_composite(vig_layer)
    return out


def _build_fortress_courtyard_base(tile_px: int = 26) -> tuple[Image.Image, dict]:
    """Render Fortress Alabaster Courtyard with MapDepthOverlay, Tier 4 banners/lanterns, and entities."""
    bp = json.loads((DATA / "world" / "maps" / "fortress_courtyard.json").read_text())
    w, h = int(bp["width"]), int(bp["height"])
    ground = bp.get("ground", [])
    props = bp.get("props", [])
    ts = Image.open(ART / "tilesets" / "tileset_castle.png").convert("RGBA")
    cell = ts.width // 8
    canvas = Image.new("RGBA", (w * tile_px, h * tile_px), (15, 15, 22, 255))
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
            canvas.paste(get_tile(int(ground[y][x])), (x * tile_px, y * tile_px))
            pi = int(props[y][x])
            if pi >= 0:
                canvas.alpha_composite(get_tile(pi), (x * tile_px, y * tile_px))

    _apply_map_depth_overlay(canvas, ground, props, w, h, tile_px, "castle")

    # Overlay Tier 4 Ashen Banner standards (tile 13) & festival lanterns (tile 20)
    for bx, by in FORTRESS_COURTYARD_T4_BANNERS:
        if 0 <= bx < w and 0 <= by < h:
            canvas.alpha_composite(get_tile(13), (bx * tile_px, by * tile_px))
    for lx, ly in FORTRESS_COURTYARD_T4_LANTERNS:
        if 0 <= lx < w and 0 <= ly < h:
            canvas.alpha_composite(get_tile(20), (lx * tile_px, ly * tile_px))

    # Entities (Kaelen + courtyard NPCs/facilities)
    spawns = bp.get("spawns", {}).get("default", [w // 2, h // 2])
    _paste_hero(canvas, "kaelen", int(spawns[0]) * tile_px, int(spawns[1]) * tile_px, tile_px)
    for npc in bp.get("npcs", []) + bp.get("facilities", []):
        sid = npc.get("sprite_id") or npc.get("npc_id") or ""
        if sid:
            _paste_hero(canvas, sid, int(npc["x"]) * tile_px, int(npc["y"]) * tile_px, tile_px)

    return canvas, bp


def _render_fortress_golden_dawn(base: Image.Image) -> Image.Image:
    """Apply Wave 28 FortressAtmosphereOverlay Mode 0 (Golden Dawn): apricot-gold light + diagonal sunbeams."""
    w, h = base.size
    # Exact tint from MapScene.get_fortress_atmosphere_tint(FORTRESS_ATMO_DAWN) + warm lift
    graded = _multiply_rgb(base, 1.09, 0.99, 0.87, lift=(12, 6, 0))
    graded = ImageEnhance.Contrast(graded).enhance(1.04)

    # Soft apricot-gold morning shimmer + 6 diagonal sunbeam washes (mirrors FortressAtmosphereOverlay._draw)
    beams = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(beams)
    bd.rectangle([0, 0, w, h], fill=(255, 224, 168, 22))

    beam_count = 6
    span_x = float(w) + 180.0
    step_x = span_x / float(beam_count)
    slant = float(h) * 0.42
    for i in range(beam_count):
        bx = -120.0 + float(i) * step_x
        bw = 52.0 + float(i % 3) * 18.0
        alpha = 64 if (i % 2 == 0) else 46
        poly = [
            (bx, 0.0),
            (bx + bw, 0.0),
            (bx + bw + slant, float(h)),
            (bx + slant, float(h)),
        ]
        bd.polygon(poly, fill=(255, 224, 142, alpha))
        # Brighter core ribbon inside each sunbeam
        inner_pad = bw * 0.28
        poly_in = [
            (bx + inner_pad, 0.0),
            (bx + bw - inner_pad, 0.0),
            (bx + bw - inner_pad + slant, float(h)),
            (bx + inner_pad + slant, float(h)),
        ]
        bd.polygon(poly_in, fill=(255, 238, 178, int(alpha * 0.6)))

    # Warm sunrise horizon bloom from top-left
    bd.ellipse([-w * 0.22, -h * 0.30, w * 0.56, h * 0.46], fill=(255, 210, 126, 62))
    beams = beams.filter(ImageFilter.GaussianBlur(radius=10))
    out = _additive_blend(graded, beams)

    # Subtle sunlit golden motes drifting in the dawn rays
    motes = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    md = ImageDraw.Draw(motes)
    rng = random.Random(2801)
    for _ in range(36):
        mx = rng.randint(24, w - 24)
        my = rng.randint(24, h - 24)
        mr = rng.uniform(1.1, 2.2)
        md.ellipse([mx - mr * 2.2, my - mr * 2.2, mx + mr * 2.2, my + mr * 2.2], fill=(255, 224, 134, 64))
        md.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=(255, 244, 194, 175))
    out = _additive_blend(out, motes.filter(ImageFilter.GaussianBlur(radius=0.7)))
    out = _apply_vignette(out, (56, 36, 20), 0.22)
    return out


def _render_fortress_lantern_dusk(base: Image.Image, bp: dict, tile_px: int = 26) -> Image.Image:
    """Apply Wave 28 FortressAtmosphereOverlay Mode 2 (Lantern Dusk): twilight indigo-amber mood,
    additive radial lantern/brazier/window/save-crystal light pools, and 46 golden fireflies."""
    w, h = base.size
    mw, mh = int(bp["width"]), int(bp["height"])
    ground = bp.get("ground", [])
    props = bp.get("props", [])
    sc = tile_px / 48.0

    # Deep twilight indigo-violet grade (stronger shadow contrast so warm amber lantern pools glow vividly)
    graded = _multiply_rgb(base, 0.52, 0.56, 0.78, lift=(0, 2, 14))
    graded = ImageEnhance.Contrast(graded).enhance(1.08)

    # Subtle top-to-bottom twilight sky gradient wash
    sky_grad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sky_grad)
    for y in range(h):
        t = float(y) / float(max(1, h - 1))
        # Cooler indigo upper dusk -> warm amber-plum lower horizon
        r_c = int(18 + 26 * t)
        g_c = int(16 + 14 * t)
        b_c = int(58 - 18 * t)
        a_c = int(42 * (1.0 - 0.35 * t))
        sd.line([0, y, w, y], fill=(r_c, g_c, b_c, a_c))
    graded.alpha_composite(sky_grad)

    # Gather every light emitter identically to FortressAtmosphereOverlay.configure()
    seen: set[tuple[int, int]] = set()
    lights: list[tuple[float, float, str]] = []
    for y in range(mh):
        for x in range(mw):
            pi = int(props[y][x])
            kind = ""
            if pi == 20:
                kind = "lantern"
            elif pi == 23:
                kind = "brazier"
            elif pi in (27, 29):
                kind = "crystal"
            elif pi == 30:
                kind = "seal"
            if kind:
                seen.add((x, y))
                lights.append((x * tile_px + tile_px * 0.5, y * tile_px + tile_px * 0.5, kind))

    for lx, ly in FORTRESS_COURTYARD_T4_LANTERNS:
        if (lx, ly) not in seen and 0 <= lx < mw and 0 <= ly < mh:
            seen.add((lx, ly))
            lights.append((lx * tile_px + tile_px * 0.5, ly * tile_px + tile_px * 0.5, "lantern"))

    for y in range(mh):
        for x in range(mw):
            gi = int(ground[y][x])
            if gi in (9, 11) and (x, y) not in seen:
                seen.add((x, y))
                lights.append((x * tile_px + tile_px * 0.5, y * tile_px + tile_px * 0.5, "window"))

    # Soft wide ambient pools layer + crisp bright core layer
    pool_soft = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ps = ImageDraw.Draw(pool_soft)
    pool_core = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    pc = ImageDraw.Draw(pool_core)

    def circle(draw_obj: ImageDraw.ImageDraw, cx: float, cy: float, rad: float, fill: tuple[int, int, int, int]) -> None:
        draw_obj.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=fill)

    for cx, cy, kind in lights:
        if kind == "brazier":
            circle(ps, cx, cy, 98.0 * sc, (255, 132, 28, 96))
            circle(ps, cx, cy, 58.0 * sc, (255, 174, 52, 126))
            circle(pc, cx, cy, 22.0 * sc, (255, 216, 108, 160))
        elif kind == "crystal":
            circle(ps, cx, cy, 80.0 * sc, (108, 218, 255, 88))
            circle(ps, cx, cy, 46.0 * sc, (245, 208, 102, 86))
            circle(pc, cx, cy, 20.0 * sc, (158, 244, 255, 172))
        elif kind == "window":
            circle(ps, cx, cy + 4.0 * sc, 56.0 * sc, (255, 162, 44, 74))
            circle(ps, cx, cy + 2.0 * sc, 28.0 * sc, (255, 202, 82, 104))
            rw, rh = 8.0 * sc, 10.0 * sc
            pc.rectangle([cx - rw, cy - rh, cx + rw, cy + rh], fill=(255, 218, 106, 152))
        elif kind == "seal":
            circle(ps, cx, cy, 52.0 * sc, (255, 192, 76, 56))
            circle(pc, cx, cy, 18.0 * sc, (255, 224, 124, 96))
        else:  # lantern
            ly = cy - 3.0 * sc
            circle(ps, cx, ly, 78.0 * sc, (255, 148, 34, 86))
            circle(ps, cx, ly, 46.0 * sc, (255, 188, 64, 114))
            circle(pc, cx, ly, 16.0 * sc, (255, 224, 118, 154))

    pool_soft = pool_soft.filter(ImageFilter.GaussianBlur(radius=14))
    pool_core = pool_core.filter(ImageFilter.GaussianBlur(radius=4))
    out = _additive_blend(graded, pool_soft)
    out = _additive_blend(out, pool_core)

    # 46 Golden Fireflies (mirrors MapScene.gd:3850 p.amount = 46 if is_fortress_dusk)
    ff_halo = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fh = ImageDraw.Draw(ff_halo)
    ff_core = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fc = ImageDraw.Draw(ff_core)
    rng = random.Random(2802)
    for _ in range(46):
        fx = rng.randint(18, w - 18)
        fy = rng.randint(18, h - 18)
        rad = rng.uniform(1.2, 2.2)
        circle(fh, fx, fy, rad * 3.6, (255, 196, 54, rng.randint(84, 142)))
        circle(fc, fx, fy, rad, (255, 236, 134, rng.randint(205, 255)))
    out = _additive_blend(out, ff_halo.filter(ImageFilter.GaussianBlur(radius=2.2)))
    out = _additive_blend(out, ff_core.filter(ImageFilter.GaussianBlur(radius=0.5)))
    out = _apply_vignette(out, (12, 10, 32), 0.44)
    return out


def _draw_sun_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 11) -> None:
    """Crisp vector Golden Dawn sun emblem (zero emoji font fallback risk)."""
    col_hi = (255, 224, 116, 255)
    col_core = (255, 244, 186, 255)
    for deg in range(0, 360, 45):
        rad = math.radians(deg)
        x0 = cx + math.cos(rad) * (r + 3)
        y0 = cy + math.sin(rad) * (r + 3)
        x1 = cx + math.cos(rad) * (r + 8)
        y1 = cy + math.sin(rad) * (r + 8)
        draw.line([x0, y0, x1, y1], fill=col_hi, width=2)
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col_hi, outline=col_core, width=2)


def _draw_lantern_icon(draw: ImageDraw.ImageDraw, cx: int, cy: int) -> None:
    """Crisp vector Lantern Dusk warm paper-lantern emblem (zero emoji font fallback risk)."""
    draw.rectangle([cx - 5, cy - 13, cx + 5, cy - 10], fill=COL_GOLD)
    draw.rounded_rectangle([cx - 9, cy - 10, cx + 9, cy + 9], radius=5, fill=(224, 114, 42, 255), outline=(255, 226, 136, 255), width=2)
    draw.ellipse([cx - 4, cy - 5, cx + 4, cy + 4], fill=(255, 242, 182, 255))
    draw.rectangle([cx - 5, cy + 9, cx + 5, cy + 12], fill=COL_GOLD)
    draw.line([cx, cy + 12, cx, cy + 16], fill=COL_GOLD, width=2)


def render_fortress_day_dusk_showcase() -> Path:
    """Render a sleek 16:9 (1920x1080) side-by-side comparison of Fortress Alabaster Courtyard
    in Golden Dawn (left) vs. Lantern Dusk (right), mirroring Wave 28's FortressAtmosphereOverlay."""
    W, H = 1920, 1080
    tile_px = 26  # 34*26 = 884px wide x 24*26 = 624px tall per panel

    base_map, bp = _build_fortress_courtyard_base(tile_px=tile_px)
    dawn_map = _render_fortress_golden_dawn(base_map)
    dusk_map = _render_fortress_lantern_dusk(base_map, bp, tile_px=tile_px)

    sheet = Image.new("RGBA", (W, H), (12, 12, 20, 255))
    draw = ImageDraw.Draw(sheet)

    f_hdr = _load_font(30, bold=True, serif=True)
    f_hdr_sub = _load_font(15, bold=False)
    f_mode = _load_font(22, bold=True, serif=True)
    f_pill = _load_font(13, bold=True)
    f_body = _load_font(14, bold=False)
    f_body_b = _load_font(14, bold=True)
    f_foot = _load_font(14, bold=True)

    # Top Header Bar
    draw.rectangle([0, 0, W, 98], fill=(17, 16, 26, 255))
    draw.line([0, 98, W, 98], fill=COL_GOLD, width=2)
    draw.line([0, 94, W, 94], fill=COL_GOLD_DIM, width=1)

    hdr_txt = "THE ASHEN BANNER  —  FORTRESS ALABASTER COURTYARD  •  DAWN VS. DUSK"
    hb = draw.textbbox((0, 0), hdr_txt, font=f_hdr)
    draw.text(((W - (hb[2] - hb[0])) // 2, 16), hdr_txt, font=f_hdr, fill=COL_GOLD)

    sub_txt = "Wave 28 FortressAtmosphereOverlay  •  Tier 4 Fortress Courtyard  •  Live 32-Bit Tile Lighting & Additive Atmosphere Comparison"
    sb = draw.textbbox((0, 0), sub_txt, font=f_hdr_sub)
    draw.text(((W - (sb[2] - sb[0])) // 2, 58), sub_txt, font=f_hdr_sub, fill=COL_MUTED)

    # Side-by-Side Panel Geometry (916px wide each, 28px outer margin, 32px center gap)
    panels = [
        {
            "x0": 28,
            "x1": 944,
            "img": dawn_map,
            "icon": "sun",
            "title": "GOLDEN DAWN",
            "mode_pill": "MODE 0  •  APRICOT-GOLD MORNING",
            "pill_fill": (62, 42, 20, 255),
            "pill_border": (255, 206, 108, 255),
            "pill_txt": (255, 234, 168, 255),
            "accent": (255, 212, 118, 255),
            "bullets": [
                ((255, 216, 134), "Warm Apricot-Gold Grade", "Tint (1.06, 0.96, 0.88) + sunlit warm lift across alabaster stone & banners"),
                ((255, 232, 166), "6 Diagonal Sunbeam Washes", "Slanted additive morning light rays & drifting golden dust motes"),
                ((134, 198, 224), "Silver-Weir Morning Shimmer", "Crisp water banks, sunlit roof ridges, and gentle warm edge vignette"),
            ],
        },
        {
            "x0": 976,
            "x1": 1892,
            "img": dusk_map,
            "icon": "lantern",
            "title": "LANTERN DUSK",
            "mode_pill": "MODE 2  •  TWILIGHT INDIGO-AMBER",
            "pill_fill": (28, 26, 56, 255),
            "pill_border": (166, 184, 248, 255),
            "pill_txt": (214, 224, 255, 255),
            "accent": (255, 190, 86, 255),
            "bullets": [
                ((116, 128, 196), "Twilight Indigo-Amber Mood", "Cool indigo shadows (0.76, 0.78, 0.94) + moonlit vignette contrast"),
                ((255, 180, 62), "39+ Additive Light Halos", "Warm pools over 24 lanterns, courtyard brazier, 14 windows & Save Crystal"),
                ((255, 236, 140), "46 Golden Dusk Fireflies", "Elevated twilight firefly swarm drifting over courtyard gardens & moat"),
            ],
        },
    ]

    py0, py1 = 116, 994
    for p in panels:
        x0, x1 = int(p["x0"]), int(p["x1"])
        _draw_panel(draw, (x0, py0, x1, py1), fill=(19, 18, 29, 255), outline=COL_GOLD, inner_outline=COL_GOLD_DIM, radius=10)

        # Panel Header Strip
        if p["icon"] == "sun":
            _draw_sun_icon(draw, x0 + 36, py0 + 38, r=10)
        else:
            _draw_lantern_icon(draw, x0 + 36, py0 + 38)
        draw.text((x0 + 62, py0 + 23), str(p["title"]), font=f_mode, fill=p["accent"])

        pill_txt = str(p["mode_pill"])
        pb = draw.textbbox((0, 0), pill_txt, font=f_pill)
        pw = pb[2] - pb[0]
        px_end = x1 - 18
        px_start = px_end - pw - 24
        draw.rounded_rectangle([px_start, py0 + 22, px_end, py0 + 54], radius=6, fill=p["pill_fill"], outline=p["pill_border"], width=1)
        draw.text((px_start + 12, py0 + 30), pill_txt, font=f_pill, fill=p["pill_txt"])

        # Crisp Framed Map Viewport (884x624)
        map_im: Image.Image = p["img"]
        mx = x0 + (x1 - x0 - map_im.width) // 2
        my = py0 + 70
        draw.rectangle([mx - 2, my - 2, mx + map_im.width + 1, my + map_im.height + 1], outline=p["accent"], width=2)
        sheet.paste(map_im, (mx, my))

        # Bottom Lighting Breakdown Cards inside Panel
        by = my + map_im.height + 18
        for idx, (swatch_rgb, heading, detail) in enumerate(p["bullets"]):
            ry = by + idx * 44
            draw.rounded_rectangle([x0 + 18, ry, x1 - 18, ry + 36], radius=5, fill=(26, 25, 38, 255), outline=(66, 58, 44, 255), width=1)
            draw.ellipse([x0 + 30, ry + 11, x0 + 44, ry + 25], fill=swatch_rgb + (255,), outline=COL_GOLD, width=1)
            draw.text((x0 + 54, ry + 9), heading, font=f_body_b, fill=COL_TEXT)
            hb_w = draw.textbbox((0, 0), heading, font=f_body_b)
            sep_x = x0 + 54 + (hb_w[2] - hb_w[0]) + 12
            draw.text((sep_x, ry + 9), "•  " + detail, font=f_body, fill=COL_MUTED)

    # Center VS / Transition Medallion between Dawn & Dusk panels
    cx_mid, cy_mid = W // 2, py0 + 70 + (24 * tile_px) // 2
    draw.line([cx_mid, py0 + 14, cx_mid, py1 - 14], fill=COL_GOLD_DIM, width=2)
    draw.ellipse([cx_mid - 26, cy_mid - 26, cx_mid + 26, cy_mid + 26], fill=(22, 20, 32, 255), outline=COL_GOLD, width=2)
    vs_txt = "[V]"
    vb = draw.textbbox((0, 0), vs_txt, font=f_foot)
    draw.text((cx_mid - (vb[2] - vb[0]) // 2, cy_mid - (vb[3] - vb[1]) // 2 - 2), vs_txt, font=f_foot, fill=COL_GOLD)

    # Bottom Studio Footer Bar
    draw.rectangle([0, 1014, W, H], fill=(17, 16, 26, 255))
    draw.line([0, 1014, W, 1014], fill=COL_GOLD, width=2)
    foot_l = "FORTRESS ALABASTER COURTYARD (34x24 TILES, CASTLE BIOME)  •  MAPDEPTHOVERLAY + TIER 4 BANNERS & LANTERNS + FORTRESSATMOSPHEREOVERLAY"
    draw.text((28, 1038), foot_l, font=f_foot, fill=COL_MUTED)

    badge_r = "PRESS [V] IN FORTRESS ALABASTER TO CYCLE DAWN / NOON / DUSK"
    rb = draw.textbbox((0, 0), badge_r, font=f_pill)
    rw = rb[2] - rb[0]
    draw.rounded_rectangle([W - 28 - rw - 24, 1029, W - 28, 1063], radius=6, fill=(44, 30, 20, 255), outline=COL_GOLD, width=1)
    draw.text((W - 28 - rw - 12, 1038), badge_r, font=f_pill, fill=(255, 228, 138, 255))

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "showcase_fortress_day_dusk.png"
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

    created.append(render_sheet_12_cgs())
    created.append(render_sheet_15_backdrops())
    return created


def render_sheet_12_cgs() -> Path:
    """Render a crisp 4x3 labeled gallery of all 12 Nano Banana 3 Story CGs (assets/art/cgs/*.png)."""
    OUT.mkdir(parents=True, exist_ok=True)
    cg_files = sorted((ART / "cgs").glob("*.png"))
    cols, rows = 4, 3
    cell_w, cell_h = 480, 270
    label_h = 38
    gap_x, gap_y = 16, 16
    pad_x, pad_y = 24, 20
    hdr_h = 74

    W = pad_x * 2 + cols * cell_w + (cols - 1) * gap_x
    H = hdr_h + pad_y + rows * (cell_h + label_h) + (rows - 1) * gap_y + pad_y

    sheet = Image.new("RGBA", (W, H), (12, 11, 20, 255))
    draw = ImageDraw.Draw(sheet)
    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_lbl = _load_font(13, bold=True)
    f_meta = _load_font(11, bold=False)

    draw.rectangle([0, 0, W, hdr_h], fill=(18, 16, 28, 255))
    draw.line([(0, hdr_h), (W, hdr_h)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, hdr_h - 4), (W, hdr_h - 4)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(
        draw,
        (0, 8, W, 42),
        f"THE ASHEN BANNER  —  STORY CG VISUAL AUDIT GALLERY ({len(cg_files)} / 12)",
        f_hdr,
        UI_TEXT_GOLD,
    )
    _draw_centered_text(
        draw,
        (0, 44, W, 66),
        "4×3 Labeled Contact Sheet of All Nano Banana 3 Story CGs  •  Source: assets/art/cgs/*.png (1280×720 RGBA)",
        f_sub,
        UI_TEXT_MUTED,
    )

    for idx, cg_path in enumerate(cg_files[: cols * rows]):
        r, c = divmod(idx, cols)
        x0 = pad_x + c * (cell_w + gap_x)
        y0 = hdr_h + pad_y + r * (cell_h + label_h + gap_y)
        x1 = x0 + cell_w
        y1 = y0 + cell_h + label_h

        _draw_ui_panel(draw, (x0 - 2, y0 - 2, x1 + 2, y1 + 2), bg=(20, 18, 30, 255), border=UI_BORDER_GOLD, radius=6, border_w=2)
        im = Image.open(cg_path).convert("RGBA")
        orig_w, orig_h = im.size
        thumb = ImageOps.fit(im, (cell_w, cell_h), method=Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x0, y0))
        draw.line([(x0, y0 + cell_h), (x1, y0 + cell_h)], fill=(138, 108, 56, 220), width=1)

        title = cg_path.stem.replace("cg_", "").replace("_", " ").title()
        _draw_text_safe(draw, (x0 + 10, y0 + cell_h + 4), f"{idx + 1:02d}. {cg_path.name}", f_lbl, UI_TEXT_GOLD)
        _draw_text_safe(draw, (x0 + 10, y0 + cell_h + 21), f"{title}  •  {orig_w}×{orig_h}", f_meta, UI_TEXT_MUTED)

    out_path = OUT / "sheet_12_cgs.png"
    sheet.save(out_path, optimize=True)
    return out_path


def render_sheet_15_backdrops() -> Path:
    """Render a crisp 5x3 labeled gallery of all 15 Nano Banana 3 Battle & Duel Backdrops (assets/art/backdrops/*.png)."""
    OUT.mkdir(parents=True, exist_ok=True)
    bg_files = sorted((ART / "backdrops").glob("*.png"))
    cols, rows = 5, 3
    cell_w, cell_h = 416, 234
    label_h = 38
    gap_x, gap_y = 14, 16
    pad_x, pad_y = 24, 20
    hdr_h = 74

    W = pad_x * 2 + cols * cell_w + (cols - 1) * gap_x
    H = hdr_h + pad_y + rows * (cell_h + label_h) + (rows - 1) * gap_y + pad_y

    sheet = Image.new("RGBA", (W, H), (12, 11, 20, 255))
    draw = ImageDraw.Draw(sheet)
    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_lbl = _load_font(12, bold=True)
    f_meta = _load_font(11, bold=False)

    draw.rectangle([0, 0, W, hdr_h], fill=(18, 16, 28, 255))
    draw.line([(0, hdr_h), (W, hdr_h)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, hdr_h - 4), (W, hdr_h - 4)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(
        draw,
        (0, 8, W, 42),
        f"THE ASHEN BANNER  —  BATTLE & DUEL BACKDROP VISUAL AUDIT GALLERY ({len(bg_files)} / 15)",
        f_hdr,
        UI_TEXT_GOLD,
    )
    _draw_centered_text(
        draw,
        (0, 44, W, 66),
        "5×3 Labeled Contact Sheet of All Nano Banana 3 Battle & Duel Backdrops  •  Source: assets/art/backdrops/*.png (1280×720 RGBA)",
        f_sub,
        UI_TEXT_MUTED,
    )

    for idx, bg_path in enumerate(bg_files[: cols * rows]):
        r, c = divmod(idx, cols)
        x0 = pad_x + c * (cell_w + gap_x)
        y0 = hdr_h + pad_y + r * (cell_h + label_h + gap_y)
        x1 = x0 + cell_w
        y1 = y0 + cell_h + label_h

        _draw_ui_panel(draw, (x0 - 2, y0 - 2, x1 + 2, y1 + 2), bg=(20, 18, 30, 255), border=UI_BORDER_GOLD, radius=6, border_w=2)
        im = Image.open(bg_path).convert("RGBA")
        orig_w, orig_h = im.size
        thumb = ImageOps.fit(im, (cell_w, cell_h), method=Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x0, y0))
        draw.line([(x0, y0 + cell_h), (x1, y0 + cell_h)], fill=(138, 108, 56, 220), width=1)

        title = bg_path.stem.replace("bg_", "").replace("_", " ").title()
        _draw_text_safe(draw, (x0 + 9, y0 + cell_h + 4), f"{idx + 1:02d}. {bg_path.name}", f_lbl, UI_TEXT_GOLD)
        _draw_text_safe(draw, (x0 + 9, y0 + cell_h + 21), f"{title}  •  {orig_w}×{orig_h}", f_meta, UI_TEXT_MUTED)

    out_path = OUT / "sheet_15_backdrops.png"
    sheet.save(out_path, optimize=True)
    return out_path


ANTAGONIST_PORTRAITS: list[tuple[str, str]] = [
    ("portrait_soren.png", "Emperor Soren Halstead"),
    ("portrait_malakor.png", "Prince Malakor"),
    ("portrait_cassian.png", "General Cassian Falk"),
    ("portrait_corvus.png", "Senator Lord Corvus"),
    ("portrait_covenant_shade.png", "The Covenant Shade"),
]


def _make_checkerboard(width: int, height: int, cell: int = 8) -> Image.Image:
    """Create a dark slate checkerboard for crisp sprite alpha & stray-pixel inspection."""
    bg = Image.new("RGBA", (width, height), (28, 32, 44, 255))
    draw = ImageDraw.Draw(bg)
    c_light = (40, 46, 62, 255)
    for y in range(0, height, cell):
        for x in range(0, width, cell):
            if ((x // cell) + (y // cell)) % 2 == 1:
                draw.rectangle([x, y, min(width - 1, x + cell - 1), min(height - 1, y + cell - 1)], fill=c_light)
    return bg


def _analyze_battle_hero_sprite(path: Path) -> dict:
    """Compute exact pixel metrics for a 64x64 Retro Diffusion battle hero sprite."""
    raw_im = Image.open(path)
    orig_size = raw_im.size
    orig_mode = raw_im.mode
    rgba = raw_im.convert("RGBA")
    w, h = rgba.size
    pix = rgba.load()

    opaque = 0
    semi_any = 0      # 0 < a < 255
    semi_low = 0      # 0 < a < 128
    min_x, min_y, max_x, max_y = w, h, -1, -1
    solid = [[False] * w for _ in range(h)]

    for y in range(h):
        for x in range(w):
            _, _, _, a = pix[x, y]
            if 0 < a < 255:
                semi_any += 1
            if a >= 128:
                opaque += 1
                solid[y][x] = True
                if x < min_x:
                    min_x = x
                if x > max_x:
                    max_x = x
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
            elif a > 0:
                semi_low += 1

    # 8-connected components of opaque pixels (detect stray floating specks)
    visited = [[False] * w for _ in range(h)]
    comps: list[int] = []
    for y in range(h):
        for x in range(w):
            if solid[y][x] and not visited[y][x]:
                q = deque([(x, y)])
                visited[y][x] = True
                cnt = 0
                while q:
                    cx, cy = q.popleft()
                    cnt += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            if dx == 0 and dy == 0:
                                continue
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and solid[ny][nx] and not visited[ny][nx]:
                                visited[ny][nx] = True
                                q.append((nx, ny))
                comps.append(cnt)
    comps.sort(reverse=True)
    stray_comps = [c for c in comps[1:] if c <= 8]
    stray_px = sum(stray_comps)

    bot_rows = [sum(1 for x in range(w) if solid[y][x]) for y in range(max(0, h - 4), h)]
    max_bot_row = max(bot_rows) if bot_rows else 0

    clip_edges: list[str] = []
    if min_x == 0:
        clip_edges.append("L")
    if max_x == w - 1:
        clip_edges.append("R")
    if min_y == 0:
        clip_edges.append("T")
    grounded = max_y == h - 1

    cov_pct = (opaque / float(w * h) * 100.0) if (w * h) > 0 else 0.0
    warnings: list[str] = []
    if orig_size != (64, 64) or orig_mode != "RGBA":
        warnings.append(f"FMT:{orig_size[0]}x{orig_size[1]}/{orig_mode}")
    if cov_pct < 5.0:
        warnings.append("BLANK<5%")
    if clip_edges:
        warnings.append("CLIP:" + "".join(clip_edges))
    if not grounded:
        warnings.append(f"FLOAT:y{max_y}")
    if max_bot_row >= 28:
        warnings.append(f"BOT:{max_bot_row}px")
    if stray_comps:
        warnings.append(f"SPECK:{len(stray_comps)}({stray_px}p)")
    if semi_any > 0:
        warnings.append(f"SEMI:{semi_any}")

    return {
        "name": path.name,
        "size": orig_size,
        "mode": orig_mode,
        "cov_pct": cov_pct,
        "opaque_px": opaque,
        "semi_any": semi_any,
        "semi_low": semi_low,
        "num_comps": len(comps),
        "stray_comps": len(stray_comps),
        "stray_px": stray_px,
        "bbox": (min_x, min_y, max_x, max_y),
        "clip_edges": "".join(clip_edges),
        "grounded": grounded,
        "bot_rows": bot_rows,
        "max_bot_row": max_bot_row,
        "warnings": warnings,
    }


def audit_portraits_and_battle_sprites() -> dict:
    """Run programmatic pixel integrity audit across all 82 battle hero sprites and all 113 portraits."""
    bh_files = sorted((ART / "sprites" / "battle_heroes").glob("*.png"))
    bh_hashes: dict[str, list[str]] = {}
    bh_stats: list[dict] = []
    for p in bh_files:
        h = hashlib.sha256(p.read_bytes()).hexdigest()
        bh_hashes.setdefault(h, []).append(p.name)
        bh_stats.append(_analyze_battle_hero_sprite(p))
    bh_dups = {k: v for k, v in bh_hashes.items() if len(v) > 1}

    p_files = sorted((ART / "portraits").glob("*.png"))
    p_hashes: dict[str, list[str]] = {}
    p_dims: dict[tuple[tuple[int, int], str], int] = {}
    p_blank: list[str] = []
    for p in p_files:
        h = hashlib.sha256(p.read_bytes()).hexdigest()
        p_hashes.setdefault(h, []).append(p.name)
        im = Image.open(p)
        key = (im.size, im.mode)
        p_dims[key] = p_dims.get(key, 0) + 1
        rgb = im.convert("RGB")
        extrema = rgb.getextrema()
        if all((hi - lo) < 12 for lo, hi in extrema):
            p_blank.append(p.name)
    p_dups = {k: v for k, v in p_hashes.items() if len(v) > 1}

    return {
        "battle_heroes_count": len(bh_files),
        "battle_heroes_stats": bh_stats,
        "battle_heroes_dups": bh_dups,
        "portraits_count": len(p_files),
        "portraits_dims": p_dims,
        "portraits_blank": p_blank,
        "portraits_dups": p_dups,
    }


def render_sheet_82_battle_heroes() -> Path:
    """Render a crisp 10x9 2x-scale (128x128) gallery of all 82 Retro Diffusion hero battle sprites."""
    OUT.mkdir(parents=True, exist_ok=True)
    bh_files = sorted((ART / "sprites" / "battle_heroes").glob("*.png"))
    cols, rows = 10, 9
    sprite_px = 128  # 64x64 @ 2x NEAREST
    label_h = 46
    cell_w = 152     # 128px viewport + 12px side margin each
    cell_h = sprite_px + 10 + label_h
    gap_x, gap_y = 10, 12
    pad_x, pad_y = 22, 18
    hdr_h = 74

    W = pad_x * 2 + cols * cell_w + (cols - 1) * gap_x
    H = hdr_h + pad_y + rows * cell_h + (rows - 1) * gap_y + pad_y

    sheet = Image.new("RGBA", (W, H), (12, 11, 20, 255))
    draw = ImageDraw.Draw(sheet)
    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_name = _load_font(11, bold=True)
    f_meta = _load_font(10, bold=False)
    f_warn = _load_font(10, bold=True)

    draw.rectangle([0, 0, W, hdr_h], fill=(18, 16, 28, 255))
    draw.line([(0, hdr_h), (W, hdr_h)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, hdr_h - 4), (W, hdr_h - 4)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(
        draw,
        (0, 8, W, 42),
        f"THE ASHEN BANNER  —  82 BATTLE HERO SPRITES VISUAL DEEP-AUDIT ({len(bh_files)} / 82)",
        f_hdr,
        UI_TEXT_GOLD,
    )
    _draw_centered_text(
        draw,
        (0, 44, W, 66),
        "10×9 Grid @ 2× Pixel Scale (128×128 NEAREST) on Dark Slate Checkerboard  •  Heroes Must Face LEFT  •  Amber/Red Flags = Clip/Speck/Wide-Bottom",
        f_sub,
        UI_TEXT_MUTED,
    )

    checker_base = _make_checkerboard(sprite_px, sprite_px, cell=8)

    for idx, sp_path in enumerate(bh_files[: cols * rows]):
        r, c = divmod(idx, cols)
        x0 = pad_x + c * (cell_w + gap_x)
        y0 = hdr_h + pad_y + r * (cell_h + gap_y)
        x1 = x0 + cell_w
        y1 = y0 + cell_h

        st = _analyze_battle_hero_sprite(sp_path)
        has_severe = bool(st["clip_edges"] or st["max_bot_row"] >= 28 or not st["grounded"] or st["cov_pct"] < 5.0)
        has_minor = bool(st["stray_comps"] > 0 or st["semi_any"] > 0)
        border_col = (232, 102, 82, 255) if has_severe else ((238, 186, 72, 255) if has_minor else (126, 106, 68, 230))

        _draw_ui_panel(draw, (x0, y0, x1, y1), bg=(20, 19, 30, 255), border=border_col, radius=5, border_w=2 if has_severe else 1)

        vx0 = x0 + (cell_w - sprite_px) // 2
        vy0 = y0 + 6
        tile = checker_base.copy()
        im = Image.open(sp_path).convert("RGBA").resize((sprite_px, sprite_px), Image.Resampling.NEAREST)
        tile.alpha_composite(im)
        sheet.paste(tile, (vx0, vy0))
        draw.rectangle([vx0 - 1, vy0 - 1, vx0 + sprite_px, vy0 + sprite_px], outline=(76, 84, 104, 220), width=1)

        # Highlight clipped canvas edge directly on viewport border for instant visual spotting
        if "L" in st["clip_edges"]:
            draw.line([(vx0 - 1, vy0), (vx0 - 1, vy0 + sprite_px)], fill=(242, 88, 76, 255), width=2)
        if "R" in st["clip_edges"]:
            draw.line([(vx0 + sprite_px, vy0), (vx0 + sprite_px, vy0 + sprite_px)], fill=(242, 88, 76, 255), width=2)
        if "T" in st["clip_edges"]:
            draw.line([(vx0, vy0 - 1), (vx0 + sprite_px, vy0 - 1)], fill=(242, 168, 68, 255), width=2)

        ly = vy0 + sprite_px + 4
        fn_disp = sp_path.stem
        if len(fn_disp) > 19:
            fn_disp = fn_disp[:18] + "…"
        _draw_text_safe(draw, (x0 + 6, ly), f"{idx + 1:02d}. {fn_disp}", f_name, UI_TEXT_GOLD)
        _draw_text_safe(
            draw,
            (x0 + 6, ly + 14),
            f"cov {st['cov_pct']:.1f}%  bb {st['bbox'][0]}-{st['bbox'][2]},{st['bbox'][1]}-{st['bbox'][3]}",
            f_meta,
            UI_TEXT_MUTED,
        )
        if st["warnings"]:
            warn_txt = " ".join(st["warnings"])
            if len(warn_txt) > 23:
                warn_txt = warn_txt[:22] + "…"
            w_col = (255, 134, 114, 255) if has_severe else (255, 212, 108, 255)
            _draw_text_safe(draw, (x0 + 6, ly + 27), warn_txt, f_warn, w_col)
        else:
            _draw_text_safe(draw, (x0 + 6, ly + 27), "OK (64×64 clean)", f_meta, (124, 218, 148, 235))

    out_path = OUT / "sheet_82_battle_heroes.png"
    sheet.save(out_path, optimize=True)
    return out_path


def _render_portrait_hi_page(
    entries: list[dict],
    cols: int,
    rows: int,
    title: str,
    subtitle: str,
    out_filename: str,
) -> Path:
    """Render one high-resolution portrait contact sheet page (160x160 per tile)."""
    OUT.mkdir(parents=True, exist_ok=True)
    tile_px = 160
    label_h = 44
    cell_w = tile_px + 12
    cell_h = tile_px + 8 + label_h
    gap_x, gap_y = 10, 12
    pad_x, pad_y = 22, 18
    hdr_h = 74

    W = pad_x * 2 + cols * cell_w + (cols - 1) * gap_x
    H = hdr_h + pad_y + rows * cell_h + (rows - 1) * gap_y + pad_y

    sheet = Image.new("RGBA", (W, H), (12, 11, 20, 255))
    draw = ImageDraw.Draw(sheet)
    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_star = _load_font(11, bold=True)
    f_file = _load_font(10, bold=False)

    draw.rectangle([0, 0, W, hdr_h], fill=(18, 16, 28, 255))
    draw.line([(0, hdr_h), (W, hdr_h)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, hdr_h - 4), (W, hdr_h - 4)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(draw, (0, 8, W, 42), title, f_hdr, UI_TEXT_GOLD)
    _draw_centered_text(draw, (0, 44, W, 66), subtitle, f_sub, UI_TEXT_MUTED)

    for idx, item in enumerate(entries[: cols * rows]):
        r, c = divmod(idx, cols)
        x0 = pad_x + c * (cell_w + gap_x)
        y0 = hdr_h + pad_y + r * (cell_h + gap_y)
        x1 = x0 + cell_w
        y1 = y0 + cell_h

        is_antag = bool(item.get("is_antagonist", False))
        border_col = (218, 78, 86, 255) if is_antag else UI_BORDER_GOLD
        bg_col = (34, 16, 24, 255) if is_antag else (20, 18, 30, 255)
        _draw_ui_panel(draw, (x0, y0, x1, y1), bg=bg_col, border=border_col, radius=6, border_w=2 if is_antag else 1)

        px0 = x0 + (cell_w - tile_px) // 2
        py0 = y0 + 6
        p_path: Path = item["path"]
        if p_path.exists():
            im = Image.open(p_path).convert("RGBA").resize((tile_px, tile_px), Image.Resampling.LANCZOS)
            sheet.paste(im, (px0, py0))
        else:
            draw.rectangle([px0, py0, px0 + tile_px, py0 + tile_px], fill=(58, 18, 24, 255))
            _draw_centered_text(draw, (px0, py0, px0 + tile_px, py0 + tile_px), "MISSING", f_star, (255, 120, 120, 255))
        draw.rectangle([px0 - 1, py0 - 1, px0 + tile_px, py0 + tile_px], outline=(138, 108, 56, 210), width=1)

        ly = py0 + tile_px + 4
        tag = item["tag"]
        name = item["name"]
        hdr_line = f"{tag} {name}"
        if len(hdr_line) > 24:
            hdr_line = hdr_line[:23] + "…"
        _draw_text_safe(
            draw,
            (x0 + 6, ly),
            hdr_line,
            f_star,
            (255, 162, 162, 255) if is_antag else UI_TEXT_GOLD,
        )
        fn_txt = p_path.name
        if len(fn_txt) > 27:
            fn_txt = fn_txt[:26] + "…"
        _draw_text_safe(draw, (x0 + 6, ly + 15), fn_txt, f_file, UI_TEXT_CREAM)
        meta_txt = item.get("meta", "")
        if len(meta_txt) > 28:
            meta_txt = meta_txt[:27] + "…"
        _draw_text_safe(draw, (x0 + 6, ly + 28), meta_txt, f_file, UI_TEXT_MUTED)

    out_path = OUT / out_filename
    sheet.save(out_path, optimize=True)
    return out_path


def render_sheet_108_portraits_hi() -> tuple[Path, Path]:
    """Render ALL 113 Nano Banana 3 portraits across two crisp 160x160 high-res contact sheets."""
    stars = json.loads((DATA / "characters" / "stars_108.json").read_text())["stars"]
    stars_sorted = sorted(stars, key=lambda s: int(s["star_number"]))

    entries_a: list[dict] = []
    entries_b: list[dict] = []
    seen_files: set[str] = set()

    for s in stars_sorted:
        num = int(s["star_number"])
        fn = f"portrait_{s['id']}.png"
        seen_files.add(fn)
        entry = {
            "tag": f"#{num:03d}",
            "name": s["name"],
            "path": ART / "portraits" / fn,
            "meta": f"{s.get('role', '')} • age {s.get('age', '?')} • {s.get('weapon_type', '')}",
            "is_antagonist": False,
        }
        if num <= 54:
            entries_a.append(entry)
        else:
            entries_b.append(entry)

    # Append the 5 Antagonist portraits to sheet B (plus any unexpected extra files)
    for fn, cname in ANTAGONIST_PORTRAITS:
        p = ART / "portraits" / fn
        if p.exists():
            seen_files.add(fn)
            entries_b.append({
                "tag": "ANTAG",
                "name": cname,
                "path": p,
                "meta": "Story Antagonist / Boss",
                "is_antagonist": True,
            })
    for extra in sorted((ART / "portraits").glob("*.png")):
        if extra.name not in seen_files:
            entries_b.append({
                "tag": "EXTRA",
                "name": extra.stem.replace("portrait_", "").replace("_", " ").title(),
                "path": extra,
                "meta": "Extra Portrait",
                "is_antagonist": True,
            })

    out_a = _render_portrait_hi_page(
        entries_a,
        cols=9,
        rows=6,
        title=f"THE ASHEN BANNER  —  HIGH-RES PORTRAITS AUDIT SHEET A (STARS #001–#054 • {len(entries_a)} TILES)",
        subtitle="9×6 Grid @ 160×160 LANCZOS  •  Nano Banana 3 Portraits  •  Source: assets/art/portraits/*.png (256×256 RGBA)",
        out_filename="sheet_108_portraits_hi_a.png",
    )
    out_b = _render_portrait_hi_page(
        entries_b,
        cols=10,
        rows=6,
        title=f"THE ASHEN BANNER  —  HIGH-RES PORTRAITS AUDIT SHEET B (STARS #055–#108 + 5 ANTAGONISTS • {len(entries_b)} TILES)",
        subtitle="10×6 Grid @ 160×160 LANCZOS  •  Nano Banana 3 Portraits  •  Crimson Frames = 5 Story Antagonists",
        out_filename="sheet_108_portraits_hi_b.png",
    )
    return (out_a, out_b)


def _analyze_enemy_or_boss_sprite(path: Path, expected_size: tuple[int, int]) -> dict:
    """Compute exact pixel-health telemetry for a 128x128 boss or 64x64 enemy sprite."""
    raw_im = Image.open(path)
    orig_size = raw_im.size
    orig_mode = raw_im.mode
    rgba = raw_im.convert("RGBA")
    w, h = rgba.size
    pix = rgba.load()

    is_boss = expected_size[0] >= 128
    wide_bot_thresh = 56 if is_boss else 28
    dark_bot_thresh = 120 if is_boss else 40

    opaque = 0
    semi_any = 0
    semi_low = 0
    dark_bot_px = 0
    pure_black_bot_px = 0
    min_x, min_y, max_x, max_y = w, h, -1, -1
    solid = [[False] * w for _ in range(h)]

    for y in range(h):
        for x in range(w):
            r, g, b, a = pix[x, y]
            if 0 < a < 255:
                semi_any += 1
            if a >= 128:
                opaque += 1
                solid[y][x] = True
                if x < min_x:
                    min_x = x
                if x > max_x:
                    max_x = x
                if y < min_y:
                    min_y = y
                if y > max_y:
                    max_y = y
                if y >= max(0, h - 8):
                    if r <= 16 and g <= 16 and b <= 20:
                        dark_bot_px += 1
                    if r == 0 and g == 0 and b == 0:
                        pure_black_bot_px += 1
            elif a > 0:
                semi_low += 1

    # 8-connected components of opaque pixels (detect stray floating specks)
    visited = [[False] * w for _ in range(h)]
    comps: list[int] = []
    for y in range(h):
        for x in range(w):
            if solid[y][x] and not visited[y][x]:
                q = deque([(x, y)])
                visited[y][x] = True
                cnt = 0
                while q:
                    cx, cy = q.popleft()
                    cnt += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            if dx == 0 and dy == 0:
                                continue
                            nx, ny = cx + dx, cy + dy
                            if 0 <= nx < w and 0 <= ny < h and solid[ny][nx] and not visited[ny][nx]:
                                visited[ny][nx] = True
                                q.append((nx, ny))
                comps.append(cnt)
    comps.sort(reverse=True)
    stray_comps = [c for c in comps[1:] if c <= 8]
    stray_px = sum(stray_comps)

    bot_rows = [sum(1 for x in range(w) if solid[y][x]) for y in range(max(0, h - 4), h)]
    max_bot_row = max(bot_rows) if bot_rows else 0
    wide_bottom = max_bot_row >= wide_bot_thresh

    clip_edges: list[str] = []
    if min_x == 0:
        clip_edges.append("L")
    if max_x == w - 1:
        clip_edges.append("R")
    if min_y == 0:
        clip_edges.append("T")
    if max_y == h - 1 and wide_bottom:
        clip_edges.append("B")

    cov_pct = (opaque / float(w * h) * 100.0) if (w * h) > 0 else 0.0
    warnings: list[str] = []
    if orig_size != expected_size or orig_mode != "RGBA":
        warnings.append(f"FMT:{orig_size[0]}x{orig_size[1]}/{orig_mode}")
    if cov_pct < 5.0:
        warnings.append("BLANK<5%")
    if clip_edges:
        warnings.append("CLIP:" + "".join(clip_edges))
    if wide_bottom:
        warnings.append(f"WBOT:{max_bot_row}px")
    if dark_bot_px >= dark_bot_thresh:
        warnings.append(f"SHAD:{dark_bot_px}p")
    if stray_comps:
        warnings.append(f"SPECK:{len(stray_comps)}({stray_px}p)")
    if semi_any > 0:
        warnings.append(f"SEMI:{semi_any}")

    return {
        "name": path.name,
        "stem": path.stem,
        "size": orig_size,
        "mode": orig_mode,
        "cov_pct": cov_pct,
        "opaque_px": opaque,
        "semi_any": semi_any,
        "semi_low": semi_low,
        "num_comps": len(comps),
        "stray_comps": len(stray_comps),
        "stray_px": stray_px,
        "bbox": (min_x, min_y, max_x, max_y),
        "clip_edges": "".join(clip_edges),
        "bot_rows": bot_rows,
        "max_bot_row": max_bot_row,
        "wide_bottom": wide_bottom,
        "dark_bot_px": dark_bot_px,
        "pure_black_bot_px": pure_black_bot_px,
        "warnings": warnings,
    }


def _analyze_walksheet(path: Path) -> dict:
    """Audit one 192x192 4x4 (48x48 per cell) hero/antagonist walksheet."""
    raw_im = Image.open(path)
    orig_size = raw_im.size
    orig_mode = raw_im.mode
    rgba = raw_im.convert("RGBA")
    w, h = rgba.size
    pix = rgba.load()

    semi_any = 0
    for y in range(h):
        for x in range(w):
            a = pix[x, y][3]
            if 0 < a < 255:
                semi_any += 1

    cell_w, cell_h = 48, 48
    empty_cells: list[str] = []
    low_cov_cells: list[str] = []
    min_cell_cov = 100.0
    max_cell_cov = 0.0
    max_pure_black_bot = 0
    max_pure_black_run = 0
    max_dark_bot = 0
    max_dark_run = 0
    max_bot_row_w = 0
    total_stray_comps = 0
    cell_clips = 0

    if w == 192 and h == 192:
        for row in range(4):
            for col in range(4):
                ox, oy = col * cell_w, row * cell_h
                op = 0
                pure_black_bot = 0
                dark_bot = 0
                solid = [[False] * cell_w for _ in range(cell_h)]
                c_min_x, c_max_x, c_min_y = cell_w, -1, cell_h
                for cy in range(cell_h):
                    row_op = 0
                    run_pb = 0
                    run_dk = 0
                    for cx in range(cell_w):
                        r, g, b, a = pix[ox + cx, oy + cy]
                        if a >= 128:
                            op += 1
                            row_op += 1
                            solid[cy][cx] = True
                            if cx < c_min_x:
                                c_min_x = cx
                            if cx > c_max_x:
                                c_max_x = cx
                            if cy < c_min_y:
                                c_min_y = cy
                            if cy >= 38:
                                if r == 0 and g == 0 and b == 0:
                                    pure_black_bot += 1
                                    run_pb += 1
                                    if run_pb > max_pure_black_run:
                                        max_pure_black_run = run_pb
                                else:
                                    run_pb = 0
                                if r <= 24 and g <= 24 and b <= 28:
                                    dark_bot += 1
                                    run_dk += 1
                                    if run_dk > max_dark_run:
                                        max_dark_run = run_dk
                                else:
                                    run_dk = 0
                        else:
                            run_pb = 0
                            run_dk = 0
                    if cy >= 44 and row_op > max_bot_row_w:
                        max_bot_row_w = row_op

                cov = (op / float(cell_w * cell_h)) * 100.0
                min_cell_cov = min(min_cell_cov, cov)
                max_cell_cov = max(max_cell_cov, cov)
                if op == 0:
                    empty_cells.append(f"r{row}c{col}")
                elif cov < 5.0:
                    low_cov_cells.append(f"r{row}c{col}({cov:.1f}%)")
                if c_min_x == 0 or c_max_x == cell_w - 1 or c_min_y == 0:
                    cell_clips += 1
                max_pure_black_bot = max(max_pure_black_bot, pure_black_bot)
                max_dark_bot = max(max_dark_bot, dark_bot)

                # Count stray specks (<= 4px disconnected components) inside cell
                vis = [[False] * cell_w for _ in range(cell_h)]
                comps: list[int] = []
                for cy in range(cell_h):
                    for cx in range(cell_w):
                        if solid[cy][cx] and not vis[cy][cx]:
                            q = deque([(cx, cy)])
                            vis[cy][cx] = True
                            cnt = 0
                            while q:
                                qx, qy = q.popleft()
                                cnt += 1
                                for dy in (-1, 0, 1):
                                    for dx in (-1, 0, 1):
                                        if dx == 0 and dy == 0:
                                            continue
                                        nx, ny = qx + dx, qy + dy
                                        if 0 <= nx < cell_w and 0 <= ny < cell_h and solid[ny][nx] and not vis[ny][nx]:
                                            vis[ny][nx] = True
                                            q.append((nx, ny))
                            comps.append(cnt)
                comps.sort(reverse=True)
                total_stray_comps += sum(1 for c in comps[1:] if c <= 4)

    warnings: list[str] = []
    if orig_size != (192, 192) or orig_mode != "RGBA":
        warnings.append(f"FMT:{orig_size[0]}x{orig_size[1]}/{orig_mode}")
    if semi_any > 0:
        warnings.append(f"SEMI:{semi_any}")
    if empty_cells:
        warnings.append(f"EMPTY:{','.join(empty_cells)}")
    if low_cov_cells:
        warnings.append(f"LOWCOV:{','.join(low_cov_cells)}")
    if max_pure_black_bot >= 8 or max_pure_black_run >= 5:
        warnings.append(f"BLK_PUDDLE:{max_pure_black_bot}p(run{max_pure_black_run})")
    elif max_dark_bot >= 40 or max_dark_run >= 12:
        warnings.append(f"DARK_BOT:{max_dark_bot}p(run{max_dark_run})")
    if max_bot_row_w >= 24:
        warnings.append(f"WBOT:{max_bot_row_w}px")

    return {
        "name": path.name,
        "size": orig_size,
        "mode": orig_mode,
        "semi_any": semi_any,
        "empty_cells": empty_cells,
        "low_cov_cells": low_cov_cells,
        "min_cell_cov": min_cell_cov if w == 192 and h == 192 else 0.0,
        "max_cell_cov": max_cell_cov if w == 192 and h == 192 else 0.0,
        "max_pure_black_bot": max_pure_black_bot,
        "max_pure_black_run": max_pure_black_run,
        "max_dark_bot": max_dark_bot,
        "max_dark_run": max_dark_run,
        "max_bot_row_w": max_bot_row_w,
        "stray_comps": total_stray_comps,
        "cell_clips": cell_clips,
        "warnings": warnings,
    }


def audit_enemies_bosses_and_walksheets() -> dict:
    """Run programmatic pixel integrity audit across all 20 bosses, 58 enemies, and 112 walksheets."""
    enemies_dir = ART / "sprites" / "enemies"
    heroes_dir = ART / "sprites" / "heroes"

    boss_files = sorted(enemies_dir.glob("boss_*.png"))
    enemy_files = sorted(p for p in enemies_dir.glob("*.png") if not p.name.startswith("boss_"))
    walk_files = sorted(heroes_dir.glob("*.png"))

    def _run_group(files: list[Path], analyzer, *extra_args):
        hashes: dict[str, list[str]] = {}
        stats: list[dict] = []
        for p in files:
            h = hashlib.sha256(p.read_bytes()).hexdigest()
            hashes.setdefault(h, []).append(p.name)
            stats.append(analyzer(p, *extra_args))
        dups = {k: v for k, v in hashes.items() if len(v) > 1}
        return stats, dups

    boss_stats, boss_dups = _run_group(boss_files, _analyze_enemy_or_boss_sprite, (128, 128))
    enemy_stats, enemy_dups = _run_group(enemy_files, _analyze_enemy_or_boss_sprite, (64, 64))
    walk_stats, walk_dups = _run_group(walk_files, _analyze_walksheet)

    return {
        "boss_count": len(boss_files),
        "boss_stats": boss_stats,
        "boss_dups": boss_dups,
        "enemy_count": len(enemy_files),
        "enemy_stats": enemy_stats,
        "enemy_dups": enemy_dups,
        "walk_count": len(walk_files),
        "walk_stats": walk_stats,
        "walk_dups": walk_dups,
    }


def _render_enemy_boss_audit_sheet(
    files: list[Path],
    expected_size: tuple[int, int],
    sprite_px: int,
    cols: int,
    rows: int,
    title: str,
    subtitle: str,
    out_filename: str,
    checker_cell: int,
) -> Path:
    """Render a labeled high-res dark-slate checkerboard audit gallery for bosses or enemies."""
    OUT.mkdir(parents=True, exist_ok=True)
    label_h = 58
    cell_w = max(sprite_px + 28, 176)
    cell_h = sprite_px + 10 + label_h
    gap_x, gap_y = 10, 12
    pad_x, pad_y = 22, 18
    hdr_h = 74

    W = pad_x * 2 + cols * cell_w + (cols - 1) * gap_x
    H = hdr_h + pad_y + rows * cell_h + (rows - 1) * gap_y + pad_y

    sheet = Image.new("RGBA", (W, H), (12, 11, 20, 255))
    draw = ImageDraw.Draw(sheet)
    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_name = _load_font(11, bold=True)
    f_meta = _load_font(10, bold=False)
    f_warn = _load_font(10, bold=True)

    draw.rectangle([0, 0, W, hdr_h], fill=(18, 16, 28, 255))
    draw.line([(0, hdr_h), (W, hdr_h)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, hdr_h - 4), (W, hdr_h - 4)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(draw, (0, 8, W, 42), title, f_hdr, UI_TEXT_GOLD)
    _draw_centered_text(draw, (0, 44, W, 66), subtitle, f_sub, UI_TEXT_MUTED)

    checker_base = _make_checkerboard(sprite_px, sprite_px, cell=checker_cell)
    max_name_chars = 28 if cell_w >= 210 else 22
    max_warn_chars = 31 if cell_w >= 210 else 25

    for idx, sp_path in enumerate(files[: cols * rows]):
        r, c = divmod(idx, cols)
        x0 = pad_x + c * (cell_w + gap_x)
        y0 = hdr_h + pad_y + r * (cell_h + gap_y)
        x1 = x0 + cell_w
        y1 = y0 + cell_h

        st = _analyze_enemy_or_boss_sprite(sp_path, expected_size)
        has_severe = bool(st["clip_edges"] or st["wide_bottom"] or st["cov_pct"] < 5.0 or any(w.startswith("SHAD:") for w in st["warnings"]))
        has_minor = bool(st["stray_comps"] > 0 or st["semi_any"] > 0)
        border_col = (232, 102, 82, 255) if has_severe else ((238, 186, 72, 255) if has_minor else (126, 106, 68, 230))

        _draw_ui_panel(draw, (x0, y0, x1, y1), bg=(20, 19, 30, 255), border=border_col, radius=5, border_w=2 if has_severe else 1)

        vx0 = x0 + (cell_w - sprite_px) // 2
        vy0 = y0 + 6
        tile = checker_base.copy()
        im = Image.open(sp_path).convert("RGBA").resize((sprite_px, sprite_px), Image.Resampling.NEAREST)
        tile.alpha_composite(im)
        sheet.paste(tile, (vx0, vy0))
        draw.rectangle([vx0 - 1, vy0 - 1, vx0 + sprite_px, vy0 + sprite_px], outline=(76, 84, 104, 220), width=1)

        # Highlight clipped/wide-bottom edges right on the viewport frame
        if "L" in st["clip_edges"]:
            draw.line([(vx0 - 1, vy0), (vx0 - 1, vy0 + sprite_px)], fill=(242, 88, 76, 255), width=2)
        if "R" in st["clip_edges"]:
            draw.line([(vx0 + sprite_px, vy0), (vx0 + sprite_px, vy0 + sprite_px)], fill=(242, 88, 76, 255), width=2)
        if "T" in st["clip_edges"]:
            draw.line([(vx0, vy0 - 1), (vx0 + sprite_px, vy0 - 1)], fill=(242, 168, 68, 255), width=2)
        if st["wide_bottom"]:
            draw.line([(vx0, vy0 + sprite_px), (vx0 + sprite_px, vy0 + sprite_px)], fill=(242, 88, 76, 255), width=2)

        ly = vy0 + sprite_px + 4
        fn_disp = sp_path.stem
        if len(fn_disp) > max_name_chars:
            fn_disp = fn_disp[: max_name_chars - 1] + "…"
        _draw_text_safe(draw, (x0 + 6, ly), f"{idx + 1:02d}. {fn_disp}", f_name, UI_TEXT_GOLD)
        bb = st["bbox"]
        _draw_text_safe(
            draw,
            (x0 + 6, ly + 13),
            f"cov {st['cov_pct']:.1f}%  bb {bb[0]}-{bb[2]},{bb[1]}-{bb[3]}",
            f_meta,
            UI_TEXT_CREAM,
        )
        _draw_text_safe(
            draw,
            (x0 + 6, ly + 26),
            f"semi:{st['semi_any']}  spk:{st['stray_comps']}({st['stray_px']}p)  bot:{st['max_bot_row']}px",
            f_meta,
            UI_TEXT_MUTED,
        )
        if st["warnings"]:
            warn_txt = " ".join(st["warnings"])
            if len(warn_txt) > max_warn_chars:
                warn_txt = warn_txt[: max_warn_chars - 1] + "…"
            w_col = (255, 134, 114, 255) if has_severe else (255, 212, 108, 255)
            _draw_text_safe(draw, (x0 + 6, ly + 39), warn_txt, f_warn, w_col)
        else:
            _draw_text_safe(
                draw,
                (x0 + 6, ly + 39),
                f"OK ({expected_size[0]}×{expected_size[1]} clean)",
                f_meta,
                (124, 218, 148, 235),
            )

    out_path = OUT / out_filename
    sheet.save(out_path, optimize=True)
    return out_path


def render_sheet_20_bosses_hi() -> Path:
    """Render all 20 bosses (128x128) at 1.5x NEAREST (192x192) on dark slate checkerboard in a 5x4 labeled grid."""
    boss_files = sorted((ART / "sprites" / "enemies").glob("boss_*.png"))
    return _render_enemy_boss_audit_sheet(
        files=boss_files,
        expected_size=(128, 128),
        sprite_px=192,
        cols=5,
        rows=4,
        title=f"THE ASHEN BANNER  —  20 BOSS SPRITES HIGH-RES DEEP-AUDIT ({len(boss_files)} / 20)",
        subtitle="5×4 Grid @ 1.5× NEAREST (192×192) on Dark Slate Checkerboard  •  Bosses Stand LEFT (Unflipped) — Must Face RIGHT →  •  Red/Amber = Clip/WBOT/Shad/Speck",
        out_filename="sheet_20_bosses_hi.png",
        checker_cell=12,
    )


def render_sheet_58_enemies_hi() -> Path:
    """Render all 58 enemies (64x64) at 2x NEAREST (128x128) on dark slate checkerboard in a 10x6 labeled grid."""
    enemy_files = sorted(p for p in (ART / "sprites" / "enemies").glob("*.png") if not p.name.startswith("boss_"))
    return _render_enemy_boss_audit_sheet(
        files=enemy_files,
        expected_size=(64, 64),
        sprite_px=128,
        cols=10,
        rows=6,
        title=f"THE ASHEN BANNER  —  58 ENEMY SPRITES HIGH-RES DEEP-AUDIT ({len(enemy_files)} / 58)",
        subtitle="10×6 Grid @ 2× NEAREST (128×128) on Dark Slate Checkerboard  •  Enemies Stand LEFT (Unflipped) — Must Face RIGHT →  •  Red/Amber = Clip/WBOT/Shad/Speck",
        out_filename="sheet_58_enemies_hi.png",
        checker_cell=8,
    )


def print_enemy_boss_walksheet_audit(audit: dict) -> None:
    """Print structured programmatic pixel-health audit for 20 bosses, 58 enemies, and 112 walksheets."""
    for label, stats, dups, wbot_px in [
        ("Bosses (128x128)", audit["boss_stats"], audit["boss_dups"], 56),
        ("Enemies (64x64)", audit["enemy_stats"], audit["enemy_dups"], 28),
    ]:
        covs = [s["cov_pct"] for s in stats] if stats else [0.0]
        flagged = [s for s in stats if s["warnings"]]
        print(
            f"Audit {label}: {len(stats)} files "
            f"| cov={min(covs):.1f}%..{max(covs):.1f}% (avg {sum(covs)/len(covs):.1f}%) "
            f"| <5%_blank={sum(1 for s in stats if s['cov_pct'] < 5.0)} "
            f"| semi_alpha={sum(1 for s in stats if s['semi_any'] > 0)} "
            f"| stray_specks={sum(1 for s in stats if s['stray_comps'] > 0)} "
            f"| wide_bot>={wbot_px}px={sum(1 for s in stats if s['wide_bottom'])} "
            f"| edge_clip={sum(1 for s in stats if s['clip_edges'])} "
            f"| dark_shadow={sum(1 for s in stats if any(w.startswith('SHAD:') for w in s['warnings']))} "
            f"| dup_hashes={len(dups)}"
        )
        for s in flagged:
            bb = s["bbox"]
            print(
                f"  - {s['name']:34s} cov={s['cov_pct']:5.1f}% bb={bb[0]}-{bb[2]},{bb[1]}-{bb[3]} "
                f"semi={s['semi_any']} spk={s['stray_comps']}({s['stray_px']}p) bot={s['max_bot_row']}px "
                f"darkbot={s['dark_bot_px']}p flags={s['warnings']}"
            )

    w_stats = audit["walk_stats"]
    w_dims: dict[tuple[tuple[int, int], str], int] = {}
    for s in w_stats:
        k = (s["size"], s["mode"])
        w_dims[k] = w_dims.get(k, 0) + 1
    min_cov = min((s["min_cell_cov"] for s in w_stats), default=0.0)
    max_cov = max((s["max_cell_cov"] for s in w_stats), default=0.0)
    w_flagged = [s for s in w_stats if s["warnings"]]
    print(
        f"Audit Walksheets (192x192, 4x4 of 48x48): {len(w_stats)} files | dims={w_dims} "
        f"| cell_cov={min_cov:.1f}%..{max_cov:.1f}% "
        f"| semi_alpha={sum(1 for s in w_stats if s['semi_any'] > 0)} "
        f"| empty_cells={sum(len(s['empty_cells']) for s in w_stats)} "
        f"| low_cov_cells(<5%)={sum(len(s['low_cov_cells']) for s in w_stats)} "
        f"| pure_black_puddles={sum(1 for s in w_stats if any(w.startswith('BLK_PUDDLE:') for w in s['warnings']))} "
        f"| dark_bot_puddles={sum(1 for s in w_stats if any(w.startswith('DARK_BOT:') for w in s['warnings']))} "
        f"| wide_bot>=24px={sum(1 for s in w_stats if s['max_bot_row_w'] >= 24)} "
        f"| stray_speck_sheets={sum(1 for s in w_stats if s['stray_comps'] > 0)} "
        f"| cell_clip_sheets={sum(1 for s in w_stats if s['cell_clips'] > 0)} "
        f"| dup_hashes={len(audit['walk_dups'])}"
    )
    for s in w_flagged:
        print(
            f"  - {s['name']:28s} cell_cov={s['min_cell_cov']:.1f}%..{s['max_cell_cov']:.1f}% "
            f"semi={s['semi_any']} pb_bot={s['max_pure_black_bot']}p(run{s['max_pure_black_run']}) "
            f"dk_bot={s['max_dark_bot']}p(run{s['max_dark_run']}) flags={s['warnings']}"
        )
    if any(s["stray_comps"] > 0 or s["cell_clips"] > 0 for s in w_stats):
        extras = [s for s in w_stats if s["stray_comps"] > 0 or s["cell_clips"] > 0]
        print(f"  Walksheet minor telemetry (stray specks / cell edge clips): {len(extras)} sheets")
        for s in extras[:25]:
            print(f"    * {s['name']:28s} stray_comps={s['stray_comps']} cell_clips={s['cell_clips']}/16")



# ==============================================================================
# FULL-SCREEN IN-GAME COMPOSITE SCENE RENDERER (--screens)
# Mirrors exact layout coordinates, colors, and typography from src/
# ==============================================================================

# Exact UITheme.gd (alabaster_classic) palette
UI_BG_DARK = (20, 18, 31, 240)
UI_BG_CARD = (31, 26, 43, 235)
UI_BORDER_GOLD = (217, 179, 87, 255)
UI_BORDER_CRIMSON = (148, 36, 48, 255)
UI_TEXT_CREAM = (245, 237, 217, 255)
UI_TEXT_GOLD = (245, 209, 112, 255)
UI_TEXT_MUTED = (184, 176, 166, 255)
UI_HP_GREEN = (71, 199, 107, 255)
UI_HP_WARN = (230, 163, 51, 255)
UI_HP_DANGER = (219, 61, 66, 255)
UI_BTN_NORMAL = (36, 28, 48, 242)
UI_BTN_HOVER = (82, 31, 43, 250)
UI_BTN_DISABLED = (26, 23, 33, 166)
UI_HOVER_BORDER = (250, 217, 122, 255)
UI_GOLD_GLOW = (255, 219, 112, 255)
UI_BORDER_DIM = (115, 102, 87, 217)

_SYMBOL_CHARS = frozenset("★✦●◆◇▾▼▸→←↑↓↩↻⚔⚡⚠♛✓⚀⚁⚂⚃⚄⚅⚑")
_FONT_CACHE: dict[tuple[str, int], ImageFont.FreeTypeFont | ImageFont.ImageFont] = {}


def _get_dejavu_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    key = ("dejavu_b" if bold else "dejavu", size)
    if key not in _FONT_CACHE:
        path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
        if Path(path).exists():
            _FONT_CACHE[key] = ImageFont.truetype(path, size)
        else:
            _FONT_CACHE[key] = _load_font(size, bold=bold)
    return _FONT_CACHE[key]


def _split_symbol_runs(
    text: str,
    primary_font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    sym_font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
) -> list[tuple[str, ImageFont.FreeTypeFont | ImageFont.ImageFont]]:
    if not text:
        return []
    runs: list[tuple[str, ImageFont.FreeTypeFont | ImageFont.ImageFont]] = []
    buf: list[str] = []
    cur_is_sym = text[0] in _SYMBOL_CHARS
    for ch in text:
        is_sym = ch in _SYMBOL_CHARS
        if is_sym != cur_is_sym and buf:
            runs.append(("".join(buf), sym_font if cur_is_sym else primary_font))
            buf = [ch]
            cur_is_sym = is_sym
        else:
            buf.append(ch)
    if buf:
        runs.append(("".join(buf), sym_font if cur_is_sym else primary_font))
    return runs


def _measure_text_safe(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    bold_sym: bool = True,
) -> tuple[int, int]:
    if not text:
        return (0, 0)
    size = getattr(font, "size", 14)
    sym_font = _get_dejavu_font(size, bold=bold_sym)
    total_w = 0
    max_h = 0
    for chunk, fnt in _split_symbol_runs(text, font, sym_font):
        bb = draw.textbbox((0, 0), chunk, font=fnt)
        adv = int(round(draw.textlength(chunk, font=fnt)))
        total_w += adv
        max_h = max(max_h, bb[3] - bb[1])
    return (total_w, max_h)


def _draw_text_safe(
    draw: ImageDraw.ImageDraw,
    pos: tuple[int, int],
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    fill: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] | None = None,
    outline_w: int = 0,
    shadow: tuple[int, int, int, int] | None = None,
    shadow_offset: tuple[int, int] = (2, 2),
    bold_sym: bool = True,
) -> int:
    if not text:
        return 0
    size = getattr(font, "size", 14)
    sym_font = _get_dejavu_font(size, bold=bold_sym)
    x, y = pos
    cur_x = float(x)
    for chunk, fnt in _split_symbol_runs(text, font, sym_font):
        # Slight vertical optical alignment for DejaVu symbols next to Noto
        y_adj = y if fnt is font else y - max(0, size // 18)
        if shadow is not None:
            draw.text((int(round(cur_x)) + shadow_offset[0], y_adj + shadow_offset[1]), chunk, font=fnt, fill=shadow)
        if outline is not None and outline_w > 0:
            draw.text(
                (int(round(cur_x)), y_adj),
                chunk,
                font=fnt,
                fill=fill,
                stroke_width=outline_w,
                stroke_fill=outline,
            )
        else:
            draw.text((int(round(cur_x)), y_adj), chunk, font=fnt, fill=fill)
        cur_x += draw.textlength(chunk, font=fnt)
    return int(round(cur_x - x))


def _draw_centered_text(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    fill: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] | None = None,
    outline_w: int = 0,
    shadow: tuple[int, int, int, int] | None = None,
    shadow_offset: tuple[int, int] = (2, 2),
    y_nudge: int = -1,
) -> None:
    x0, y0, x1, y1 = box
    tw, th = _measure_text_safe(draw, text, font)
    tx = x0 + (x1 - x0 - tw) // 2
    ty = y0 + (y1 - y0 - th) // 2 + y_nudge
    _draw_text_safe(draw, (tx, ty), text, font, fill, outline=outline, outline_w=outline_w, shadow=shadow, shadow_offset=shadow_offset)


def _truncate_safe(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    max_w: int,
) -> str:
    tw, _ = _measure_text_safe(draw, text, font)
    if tw <= max_w:
        return text
    ell = "..."
    ew, _ = _measure_text_safe(draw, ell, font)
    lo, hi = 0, len(text)
    while lo < hi:
        mid = (lo + hi + 1) // 2
        w, _ = _measure_text_safe(draw, text[:mid].rstrip(), font)
        if w + ew <= max_w:
            lo = mid
        else:
            hi = mid - 1
    return text[:lo].rstrip() + ell


def _wrap_text_safe(
    draw: ImageDraw.ImageDraw,
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    max_w: int,
) -> list[str]:
    words = text.split(" ")
    lines: list[str] = []
    cur = ""
    for w in words:
        cand = w if not cur else f"{cur} {w}"
        cw, _ = _measure_text_safe(draw, cand, font)
        if cw <= max_w or not cur:
            cur = cand
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def _draw_ui_panel(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    bg: tuple[int, int, int, int] = UI_BG_DARK,
    border: tuple[int, int, int, int] = UI_BORDER_GOLD,
    radius: int = 6,
    border_w: int = 2,
    inner_border: tuple[int, int, int, int] | None = None,
) -> None:
    x0, y0, x1, y1 = box
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=bg, outline=border, width=border_w)
    if inner_border is not None:
        draw.rounded_rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], radius=max(2, radius - 2), outline=inner_border, width=1)


def _draw_ui_button(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    label: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    state: str = "normal",
    accent: tuple[int, int, int, int] = UI_BORDER_GOLD,
    radius: int = 5,
    bg_override: tuple[int, int, int, int] | None = None,
    align: str = "center",
    pad_x: int = 12,
) -> None:
    if state == "hover":
        bg = bg_override or UI_BTN_HOVER
        bdr = UI_HOVER_BORDER if accent == UI_BORDER_GOLD else accent
        tcol = UI_TEXT_GOLD
        bw = 2
    elif state == "disabled":
        bg = bg_override or UI_BTN_DISABLED
        bdr = (89, 84, 97, 204)
        tcol = (130, 126, 132, 210)
        bw = 1
    else:
        bg = bg_override or UI_BTN_NORMAL
        bdr = accent
        tcol = UI_TEXT_CREAM
        bw = 2
    x0, y0, x1, y1 = box
    draw.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=bg, outline=bdr, width=bw)
    if align == "left":
        _, th = _measure_text_safe(draw, label, font)
        ty = y0 + (y1 - y0 - th) // 2 - 1
        _draw_text_safe(draw, (x0 + pad_x, ty), label, font, tcol)
    else:
        _draw_centered_text(draw, box, label, font, tcol)


def _draw_hp_bar(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    ratio: float,
    is_boss: bool = False,
    border_col: tuple[int, int, int, int] = (92, 82, 68, 255),
) -> None:
    x0, y0, x1, y1 = box
    ratio = max(0.0, min(1.0, ratio))
    rad = max(2, (y1 - y0) // 4)
    draw.rounded_rectangle([x0, y0, x1, y1], radius=rad, fill=(24, 18, 30, 245), outline=border_col, width=1)
    if is_boss:
        fill_c = (214, 58, 56, 255) if ratio > 0.35 else (244, 108, 42, 255)
        hi_c = (252, 146, 114, 160)
    else:
        fill_c = UI_HP_GREEN if ratio > 0.45 else (UI_HP_WARN if ratio > 0.22 else UI_HP_DANGER)
        hi_c = (195, 255, 212, 110) if ratio > 0.45 else (255, 224, 160, 110)
    inner_w = max(0, int(round((x1 - x0 - 2) * ratio)))
    if inner_w > 1:
        draw.rounded_rectangle([x0 + 1, y0 + 1, x0 + 1 + inner_w, y1 - 1], radius=max(1, rad - 1), fill=fill_c)
        if y1 - y0 >= 8:
            draw.rectangle([x0 + 2, y0 + 2, x0 + inner_w, y0 + 3], fill=hi_c)


def _draw_vector_shield(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 8, col: tuple[int, int, int, int] = (107, 199, 245, 255)) -> None:
    pts = [
        (cx, cy - r),
        (cx + r - 1, cy - r + 3),
        (cx + r - 2, cy + 2),
        (cx, cy + r),
        (cx - r + 2, cy + 2),
        (cx - r + 1, cy - r + 3),
    ]
    draw.polygon(pts, fill=(col[0] // 3, col[1] // 3, col[2] // 3, 255), outline=col)
    draw.line([(cx, cy - r + 2), (cx, cy + r - 2)], fill=col, width=1)


def _draw_vector_flame(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 8, col: tuple[int, int, int, int] = (255, 134, 58, 255)) -> None:
    outer = [
        (cx, cy - r),
        (cx + r - 2, cy - 1),
        (cx + r - 3, cy + r - 2),
        (cx, cy + r),
        (cx - r + 3, cy + r - 2),
        (cx - r + 2, cy - 1),
    ]
    inner = [
        (cx, cy - r // 2),
        (cx + r // 2 - 1, cy + 2),
        (cx, cy + r - 2),
        (cx - r // 2 + 1, cy + 2),
    ]
    draw.polygon(outer, fill=col)
    draw.polygon(inner, fill=(255, 232, 136, 255))


def _draw_vector_target(draw: ImageDraw.ImageDraw, cx: int, cy: int, r: int = 7, col: tuple[int, int, int, int] = UI_TEXT_GOLD) -> None:
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=2)
    draw.ellipse([cx - 2, cy - 2, cx + 2, cy + 2], fill=col)
    draw.line([(cx - r - 2, cy), (cx - r + 2, cy)], fill=col, width=1)
    draw.line([(cx + r - 2, cy), (cx + r + 2, cy)], fill=col, width=1)
    draw.line([(cx, cy - r - 2), (cx, cy - r + 2)], fill=col, width=1)
    draw.line([(cx, cy + r - 2), (cx, cy + r + 2)], fill=col, width=1)


def _draw_ground_ellipse_shadow(canvas: Image.Image, cx: int, cy: int, rw: int, rh: int, alpha: int = 135) -> None:
    layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([cx - rw // 2, cy - rh // 2, cx + rw // 2, cy + rh // 2], fill=(8, 6, 14, alpha))
    layer = layer.filter(ImageFilter.GaussianBlur(radius=4))
    canvas.alpha_composite(layer)


def _load_battle_hero_sprite(star_id: str, size: int, flip_h: bool = False) -> Image.Image | None:
    # Normalize alias seraphina_lore -> seraphina
    resolved = "seraphina" if star_id == "seraphina_lore" else star_id
    bp = ART / "sprites" / "battle_heroes" / f"{resolved}.png"
    if bp.exists():
        im = Image.open(bp).convert("RGBA")
        if flip_h:
            im = ImageOps.mirror(im)
        return im.resize((size, size), Image.Resampling.NEAREST)
    hp = ART / "sprites" / "heroes" / f"{resolved}.png"
    if hp.exists():
        sh = Image.open(hp).convert("RGBA")
        fr = sh.crop((0, 48 if flip_h else 144, 48, 96 if flip_h else 192)) if sh.height == 192 else sh.crop((0, 0, 32, 32))
        return fr.resize((size, size), Image.Resampling.NEAREST)
    return None


def _load_portrait(star_id: str, size: tuple[int, int]) -> Image.Image | None:
    resolved = "seraphina" if star_id == "seraphina_lore" else star_id
    pp = ART / "portraits" / f"portrait_{resolved}.png"
    if not pp.exists():
        return None
    im = Image.open(pp).convert("RGBA")
    return ImageOps.fit(im, size, method=Image.Resampling.LANCZOS)


# ------------------------------------------------------------------------------
# SCREEN 01: TITLE SCREEN (1280x720)
# ------------------------------------------------------------------------------
def render_screen_01_title() -> Path:
    """Full-screen Title Screen matching TitleScene.gd + royal-navy/gold showcase framing."""
    W, H = 1280, 720
    bg = Image.open(ART / "cgs" / "cg_title_banner.png").convert("RGBA")
    bg = ImageOps.fit(bg, (W, H), method=Image.Resampling.LANCZOS)
    bg = _multiply_rgb(bg, 1.03, 1.01, 0.98, lift=(4, 2, 0))

    # Subtle dusk/vignette + top sky readability wash matching TitleScene.gd warm_atmosphere
    tint = Image.new("RGBA", (W, H), (13, 8, 18, 66))
    bg.alpha_composite(tint)
    bg = _apply_vignette(bg, (12, 8, 22), 0.42)

    # Gentle top & bottom gradient scrims so serif title & footer gleam with crisp contrast
    scrim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(scrim)
    for y in range(250):
        a = int(128 * (1.0 - y / 250.0) ** 1.35)
        sd.line([(0, y), (W, y)], fill=(11, 10, 22, a))
    for y in range(H - 60, H):
        a = int(185 * ((y - (H - 60)) / 60.0))
        sd.line([(0, y), (W, y)], fill=(10, 9, 18, a))
    bg.alpha_composite(scrim)

    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    # Crest Emblem Medallion (real app_icon.png framed in antique gold)
    crest_path = ART / "ui" / "app_icon.png"
    cx = W // 2
    if crest_path.exists():
        raw_crest = Image.open(crest_path).convert("RGBA")
        # Crop slightly tighter around the central banner crest
        cw, ch = raw_crest.size
        crop_pad = int(cw * 0.11)
        crest_im = raw_crest.crop((crop_pad, crop_pad, cw - crop_pad, ch - crop_pad))
        med_sz = 78
        crest_im = crest_im.resize((med_sz, med_sz), Image.Resampling.LANCZOS)
        # Circular medallion mask
        mask = Image.new("L", (med_sz, med_sz), 0)
        ImageDraw.Draw(mask).ellipse([0, 0, med_sz - 1, med_sz - 1], fill=255)
        crest_im.putalpha(mask)
        # Warm gold halo behind crest
        halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(halo).ellipse([cx - 50, 12, cx + 50, 112], fill=(245, 194, 82, 86))
        bg.alpha_composite(halo.filter(ImageFilter.GaussianBlur(radius=10)))
        ui.alpha_composite(crest_im, (cx - med_sz // 2, 22))
        draw.ellipse([cx - med_sz // 2 - 2, 20, cx + med_sz // 2 + 2, 22 + med_sz + 2], outline=UI_GOLD_GLOW, width=3)
        draw.ellipse([cx - med_sz // 2 - 6, 16, cx + med_sz // 2 + 6, 22 + med_sz + 6], outline=(168, 132, 62, 180), width=1)

    # Title Stack
    f_sup = _load_font(14, bold=True)
    f_title = _load_font(58, bold=True, serif=True)
    f_sub = _load_font(17, bold=False, serif=True)
    f_btn = _load_font(17, bold=True)
    f_diff = _load_font(13, bold=True)
    f_foot = _load_font(12, bold=False)

    sup_txt = "✦   THE 108 OATHS OF ORENTHIA & VAELOR   ✦"
    _draw_centered_text(draw, (0, 108, W, 128), sup_txt, f_sup, UI_TEXT_GOLD, outline=(18, 10, 16, 235), outline_w=2)

    # Crimson-gold serif main title THE ASHEN BANNER with deep sculpted crimson/obsidian shadow
    title_txt = "THE ASHEN BANNER"
    tw, th = _measure_text_safe(draw, title_txt, f_title)
    tx = (W - tw) // 2
    ty = 132
    # Sculpted crimson glow shadow + antique gold outline + luminous warm ivory-gold face
    _draw_text_safe(draw, (tx + 3, ty + 4), title_txt, f_title, (42, 8, 14, 240))
    _draw_text_safe(draw, (tx, ty), title_txt, f_title, (252, 226, 152, 255), outline=(112, 22, 30, 255), outline_w=3)
    # Ornamental gold divider line with center diamond (cleanly below baseline)
    title_bb = draw.textbbox((tx, ty), title_txt, font=f_title)
    rule_y = title_bb[3] + 14
    draw.line([(cx - 260, rule_y), (cx - 16, rule_y)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(cx + 16, rule_y), (cx + 260, rule_y)], fill=UI_BORDER_GOLD, width=2)
    draw.polygon([(cx, rule_y - 6), (cx + 7, rule_y), (cx, rule_y + 6), (cx - 7, rule_y)], fill=UI_GOLD_GLOW, outline=(98, 22, 30, 255))

    sub_txt = "A Political Fantasy RPG of 108 Stars, Twin Seals, and Divided Brothers"
    _draw_centered_text(draw, (0, rule_y + 12, W, rule_y + 36), sub_txt, f_sub, (248, 234, 200, 250), outline=(14, 10, 18, 230), outline_w=2)

    # Centered Royal-Navy / Gold-Trimmed Menu Card (TitleScene.gd x=410..870, y=352..674)
    card_box = (412, 344, 868, 672)
    _draw_ui_panel(
        draw,
        card_box,
        bg=(15, 19, 36, 236),
        border=UI_BORDER_GOLD,
        radius=8,
        border_w=2,
        inner_border=(150, 120, 58, 165),
    )

    menu_items = [
        ("▸  Continue", "hover", UI_BORDER_GOLD, (86, 28, 42, 250)),
        ("New Game", "normal", UI_BORDER_GOLD, (24, 32, 58, 242)),
        ("★  Archives & Gallery", "normal", UI_BORDER_GOLD, (24, 32, 58, 242)),
        ("Controls & Guide [F1]", "normal", UI_BORDER_GOLD, (24, 32, 58, 242)),
        ("Quit", "normal", UI_BORDER_CRIMSON, (36, 18, 28, 242)),
    ]
    bx0, bx1 = card_box[0] + 22, card_box[2] - 22
    by = card_box[1] + 18
    btn_h = 46
    btn_gap = 10
    for label, st, acc, bg_c in menu_items:
        _draw_ui_button(draw, (bx0, by, bx1, by + btn_h), label, f_btn, state=st, accent=acc, radius=6, bg_override=bg_c)
        by += btn_h + btn_gap

    # Difficulty strip cleanly inside menu card bottom
    diff_txt = "Difficulty: Classic  •  1.0× Intended Suikoden Challenge"
    _draw_centered_text(draw, (bx0, by + 2, bx1, card_box[3] - 8), diff_txt, f_diff, UI_TEXT_GOLD)

    # Edition Footer
    foot_txt = "v1.0.0 Complete Edition  •  Godot 4.7.2  •  108 Stars of Destiny  •  WASD/Arrows Move  •  Space/Enter Confirm  •  Esc Menu  •  [M] Map  •  [F1] Guide"
    _draw_centered_text(draw, (12, H - 30, W - 12, H - 6), foot_txt, f_foot, (238, 226, 200, 240), outline=(8, 8, 14, 220), outline_w=1)

    bg.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_01_title_1280x720.png"
    bg.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 02: GREENHOLLOW VILLAGE + TOP HUD + MINIMAP + DUAL-SPEAKER DIALOGUE
# ------------------------------------------------------------------------------
def _render_minimap_canvas(bp: dict, map_w: int, map_h: int, player_tile: tuple[int, int]) -> Image.Image:
    """Mirror MapScene.MinimapCanvas._draw 1:1."""
    mw, mh = int(bp["width"]), int(bp["height"])
    ground = bp.get("ground", [])
    props = bp.get("props", [])
    solid_tiles = {4, 8, 9, 10, 12, 13, 14}
    im = Image.new("RGBA", (map_w, map_h), (15, 13, 23, 224))
    d = ImageDraw.Draw(im)
    cw = map_w / float(mw)
    ch = map_h / float(mh)

    for y in range(mh):
        for x in range(mw):
            gi = int(ground[y][x])
            pi = int(props[y][x])
            blocked = (gi in solid_tiles) or (pi in {12, 13})
            if gi == 4:
                col = _rgba(0.16, 0.42, 0.72, 0.92)
            elif blocked:
                col = _rgba(0.13, 0.12, 0.18, 0.92)
            elif gi in (2, 3, 5, 6, 7, 11, 15):
                col = _rgba(0.56, 0.50, 0.39, 0.88)
            else:
                col = _rgba(0.28, 0.36, 0.30, 0.85)
            d.rectangle(
                [int(x * cw), int(y * ch), int(math.ceil((x + 1) * cw)), int(math.ceil((y + 1) * ch))],
                fill=col,
            )

    dot_r = max(2.4, min(4.0, min(cw, ch) * 0.62))
    # Facilities (cyan squares)
    for fac in bp.get("facilities", []):
        fx = (int(fac["x"]) + 0.5) * cw
        fy = (int(fac["y"]) + 0.5) * ch
        d.rectangle([fx - dot_r * 0.8, fy - dot_r * 0.8, fx + dot_r * 0.8, fy + dot_r * 0.8], fill=_rgba(0.42, 0.86, 1.0, 0.96))

    # Portals (gold dots)
    for p in bp.get("portals", []):
        px = (int(p["x"]) + 0.5) * cw
        py = (int(p["y"]) + 0.5) * ch
        d.ellipse([px - dot_r, py - dot_r, px + dot_r, py + dot_r], fill=_rgba(1.0, 0.82, 0.22, 0.98))

    # Unopened chests (amber dots)
    for c in bp.get("chests", []):
        cx = (int(c["x"]) + 0.5) * cw
        cy = (int(c["y"]) + 0.5) * ch
        d.ellipse([cx - dot_r * 0.85, cy - dot_r * 0.85, cx + dot_r * 0.85, cy + dot_r * 0.85], fill=_rgba(0.98, 0.58, 0.14, 0.98))

    # NPCs (warm soft dots)
    for npc in bp.get("npcs", []):
        nx = (int(npc["x"]) + 0.5) * cw
        ny = (int(npc["y"]) + 0.5) * ch
        d.ellipse([nx - 2, ny - 2, nx + 2, ny + 2], fill=(255, 240, 152, 230))

    # Player blip (bright white-gold ring)
    plx = (player_tile[0] + 0.5) * cw
    ply = (player_tile[1] + 0.5) * ch
    d.ellipse([plx - dot_r * 1.4, ply - dot_r * 1.4, plx + dot_r * 1.4, ply + dot_r * 1.4], fill=(255, 232, 128, 95))
    d.ellipse([plx - dot_r, ply - dot_r, plx + dot_r, ply + dot_r], fill=(255, 255, 255, 255), outline=(42, 20, 32, 255))
    return im


def render_screen_02_greenhollow_dialogue() -> Path:
    """Opening town greenhollow_village with MapDepthOverlay, 1252x57 Top HUD, auto-hidden minimap, and Dual-Speaker DialogueBox."""
    W, H = 1280, 720
    bp = json.loads((DATA / "world" / "maps" / "greenhollow_village.json").read_text())
    tile_px = 48
    world_im = _build_map_image("greenhollow_village", tile_px=tile_px, include_entities=False)

    # Place Kaelen, Liora (conversation partner!), Garrick & town villagers on the village plaza
    kaelen_tx, kaelen_ty = 17, 11
    _paste_hero(world_im, "kaelen", kaelen_tx * tile_px, kaelen_ty * tile_px, tile_px)
    _paste_hero(world_im, "liora", 18 * tile_px, 11 * tile_px, tile_px)
    _paste_hero(world_im, "garrick", 16 * tile_px, 12 * tile_px, tile_px)
    _paste_hero(world_im, "talia", 15 * tile_px, 12 * tile_px, tile_px)
    # Place villagers using townsfolk sprites
    npc_sprites = ["cedric", "cassia_loom", "balthazar_appraise"]
    for idx, npc in enumerate(bp.get("npcs", [])):
        sid = npc.get("sprite_id") or npc_sprites[idx % len(npc_sprites)]
        _paste_hero(world_im, sid, int(npc["x"]) * tile_px, int(npc["y"]) * tile_px, tile_px)

    # Camera crop (1280x720) framing Kaelen & Liora cleanly in upper-center above DialogueBox
    cam_cx = int((kaelen_tx + 0.5) * tile_px)
    cam_cy = int((kaelen_ty + 2.6) * tile_px)
    crop_x0 = max(0, min(world_im.width - W, cam_cx - W // 2))
    crop_y0 = max(0, min(world_im.height - H, cam_cy - H // 2))
    frame = world_im.crop((crop_x0, crop_y0, crop_x0 + W, crop_y0 + H)).copy()

    # Warm sunlit Greenhollow meadow grade + gentle drifting golden leaves
    frame = _multiply_rgb(frame, 1.03, 1.01, 0.96, lift=(4, 2, 0))
    leaves = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(leaves)
    rng = random.Random(202)
    for _ in range(20):
        lx = rng.randint(60, W - 60)
        ly = rng.randint(85, 450)
        ld.ellipse([lx, ly, lx + 7, ly + 4], fill=(238, 198, 92, 165))
    frame.alpha_composite(leaves)
    frame = _apply_vignette(frame, (18, 22, 16), 0.24)

    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    f_loc = _load_font(17, bold=True)
    f_obj = _load_font(13, bold=False)
    f_stat = _load_font(14, bold=True)
    f_hud_btn = _load_font(13, bold=True)
    f_plate = _load_font(13, bold=True)
    f_spk = _load_font(19, bold=True, serif=True)
    f_pill = _load_font(13, bold=True)
    f_dlg = _load_font(18, bold=False)
    f_choice = _load_font(15, bold=True)
    f_hint = _load_font(12, bold=False)

    # 1. Top HUD Bar — EXACT 1252x57 (MapScene.gd Wave 30 fix: x=14..1266, y=10..67)
    _draw_ui_panel(draw, (14, 10, 1266, 67), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)

    # Right-side HUD buttons + stats (measured from right so left objective never collides!)
    rx = 1254
    hud_btns = [("Menu [Esc]", 94), ("? [F1]", 62), ("Map [M]", 78)]
    for btxt, bw in hud_btns:
        bx0 = rx - bw
        _draw_ui_button(draw, (bx0, 21, rx, 55), btxt, f_hud_btn, state="normal", accent=UI_BORDER_GOLD, radius=5)
        rx = bx0 - 6

    stats_txt = "Stars: 4/108  •  Castle T0  •  600 Potch"
    stw, _ = _measure_text_safe(draw, stats_txt, f_stat)
    stats_x = rx - stw - 10
    _draw_text_safe(draw, (stats_x, 30), stats_txt, f_stat, UI_TEXT_GOLD)

    # Left-side Location & Chapter Objective (clamped cleanly before stats_x)
    left_max_w = stats_x - 36
    _draw_text_safe(draw, (28, 17), "Greenhollow Village", f_loc, UI_TEXT_GOLD)
    raw_obj = "Chapter: Oath Beneath the Willow — Reunite with Liora & Soren, then break through Border Watch Road"
    _draw_text_safe(draw, (28, 41), _truncate_safe(draw, raw_obj, f_obj, left_max_w), f_obj, UI_TEXT_CREAM)

    # Note: Top-right Minimap is automatically hidden while DialogueBox is active (Wave 41 MapScene.gd fix),
    # giving Liora's active right portrait frame clean sunlit village breathing room.

    # 2. Dual-Speaker Portrait Stage (DialogueBox.gd:332-417)
    # Left Portrait Card: Kaelen Vance (dimmed listener)
    l_box = (56, 262, 264, 492)
    _draw_ui_panel(draw, l_box, bg=(20, 18, 31, 230), border=UI_BORDER_DIM, radius=8, border_w=2)
    kp = _load_portrait("kaelen", (188, 184))
    if kp is not None:
        kp_dim = _multiply_rgb(kp, 0.58, 0.58, 0.64)
        ui.alpha_composite(kp_dim, (l_box[0] + 10, l_box[1] + 9))
        draw.rectangle([l_box[0] + 10, l_box[1] + 9, l_box[0] + 198, l_box[1] + 193], outline=(78, 70, 62, 210), width=1)
    _draw_ui_panel(draw, (l_box[0] + 10, l_box[1] + 198, l_box[2] - 10, l_box[3] - 8), bg=(26, 23, 36, 236), border=UI_BORDER_DIM, radius=4, border_w=1)
    _draw_centered_text(draw, (l_box[0] + 10, l_box[1] + 198, l_box[2] - 10, l_box[3] - 8), "Kaelen Vance", f_plate, UI_TEXT_MUTED)

    # Right Portrait Card: Liora Vance (ACTIVE glowing speaker, lifted cleanly below minimap y=240!)
    r_box = (1002, 252, 1214, 486)
    # Subtle warm gold halo around active speaker card
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).rounded_rectangle([r_box[0] - 5, r_box[1] - 5, r_box[2] + 5, r_box[3] + 5], radius=12, fill=(245, 200, 76, 86))
    frame.alpha_composite(glow.filter(ImageFilter.GaussianBlur(radius=7)))
    _draw_ui_panel(draw, r_box, bg=(28, 23, 41, 246), border=UI_GOLD_GLOW, radius=8, border_w=3)
    lp = _load_portrait("liora", (192, 186))
    if lp is not None:
        ui.alpha_composite(lp, (r_box[0] + 10, r_box[1] + 9))
        draw.rectangle([r_box[0] + 10, r_box[1] + 9, r_box[0] + 202, r_box[1] + 195], outline=UI_BORDER_GOLD, width=1)
    _draw_ui_panel(draw, (r_box[0] + 10, r_box[1] + 200, r_box[2] - 10, r_box[3] - 8), bg=(46, 31, 41, 250), border=UI_GOLD_GLOW, radius=4, border_w=2)
    _draw_centered_text(draw, (r_box[0] + 10, r_box[1] + 200, r_box[2] - 10, r_box[3] - 8), "Liora Vance", f_plate, UI_TEXT_GOLD)

    # 4. Bottom Dialogue Panel (DialogueBox.gd:420-530: x=48..1232, y=490..702)
    p_box = (48, 490, 1232, 702)
    _draw_ui_panel(draw, p_box, bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2, inner_border=(112, 92, 48, 120))

    # Header bar: Speaker badge left + Speed / Auto / Log [L] pills right
    _draw_ui_panel(draw, (64, 501, 238, 533), bg=(44, 28, 41, 246), border=UI_GOLD_GLOW, radius=5, border_w=2)
    _draw_centered_text(draw, (64, 501, 238, 533), "Liora Vance", f_spk, UI_TEXT_GOLD)

    px = 1216
    for p_txt, pw in [("Log [L]", 86), ("Auto: OFF", 92), ("Speed: Classic", 124)]:
        px0 = px - pw
        _draw_ui_panel(draw, (px0, 502, px, 532), bg=(31, 26, 43, 224), border=(173, 143, 77, 204), radius=12, border_w=1)
        _draw_centered_text(draw, (px0, 502, px, 532), p_txt, f_pill, UI_TEXT_MUTED)
        px = px0 - 8

    # Real polished Act I dialogue text from data/dialogue/main_story/act1_fugitives.json (dlg_ch01_willow_pact)
    dlg_text = (
        "Soren climbed up here an hour ago, soaked to the knees and muttering about Senate seals. "
        "He wouldn't even take a dry cloak until he saw you vault the orchard fence. "
        "Go on — tell him he looks like a drowned barn cat so he stops staring down the northern road."
    )
    dlg_lines = _wrap_text_safe(draw, dlg_text, f_dlg, 1148)
    dy = 541
    for line in dlg_lines[:2]:
        _draw_text_safe(draw, (66, dy), line, f_dlg, UI_TEXT_CREAM)
        dy += 25

    # 2 Real Act I Choice Buttons (dlg_ch01_willow_pact)
    choices = [
        ("▸  Under the Willow Tree. Neither of us leaves the other behind.", "hover"),
        ("   Are you hurt? You've been staring at the road like you saw a ghost.", "normal"),
    ]
    cy = 602
    for c_txt, c_st in choices:
        _draw_ui_button(draw, (66, cy, 1214, cy + 34), c_txt, f_choice, state=c_st, accent=UI_BORDER_GOLD, radius=5, align="left", pad_x=14)
        cy += 40

    # Bottom footer prompt + continue caret
    _draw_text_safe(draw, (914, 681), "Select a choice  •  [↑/↓] Move  •  [Enter] Confirm  ▾", f_hint, UI_TEXT_MUTED)

    frame.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_02_greenhollow_dialogue_1280x720.png"
    frame.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 03: 6-HERO BATTLE VS ASHEN SKY DRAGON (boss_covenant_dragon)
# ------------------------------------------------------------------------------
def render_screen_03_battle_6hero_boss() -> Path:
    """Full-screen 6-Hero Battle vs boss_covenant_dragon on bg_vault_of_covenants.png."""
    W, H = 1280, 720
    bg = Image.open(ART / "backdrops" / "bg_vault_of_covenants.png").convert("RGBA")
    bg = ImageOps.fit(bg, (W, H), method=Image.Resampling.LANCZOS)
    bg.alpha_composite(Image.new("RGBA", (W, H), (10, 8, 18, 56)))

    # Molten Solar Dominion atmospheric aura behind boss_covenant_dragon
    aura = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ad = ImageDraw.Draw(aura)
    ad.ellipse([80, 150, 480, 440], fill=(235, 92, 28, 58))
    ad.ellipse([145, 195, 415, 395], fill=(255, 198, 72, 68))
    bg.alpha_composite(aura.filter(ImageFilter.GaussianBlur(radius=30)))

    # Subtle drifting golden embers across the Vault of Covenants
    embers = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ed = ImageDraw.Draw(embers)
    rng = random.Random(303)
    for _ in range(38):
        ex = rng.randint(40, W - 40)
        ey = rng.randint(100, 425)
        r = rng.uniform(1.4, 3.4)
        ed.ellipse([ex - r, ey - r, ex + r, ey + r], fill=(255, 212, 104, rng.randint(105, 210)))
    bg.alpha_composite(embers.filter(ImageFilter.GaussianBlur(radius=0.8)))

    # Fonts
    f_log = _load_font(14, bold=False)
    f_log_b = _load_font(14, bold=True)
    f_turn_hdr = _load_font(12, bold=True)
    f_mini_btn = _load_font(11, bold=True)
    f_chip = _load_font(11, bold=True)
    f_chip_s = _load_font(10, bold=False)
    f_phase_t = _load_font(18, bold=True, serif=True)
    f_phase_s = _load_font(13, bold=True)
    f_name_sp = _load_font(13, bold=True)
    f_intel_n = _load_font(14, bold=True)
    f_intel = _load_font(13, bold=True)
    f_badge = _load_font(10, bold=True)
    f_cmd_t = _load_font(16, bold=True)
    f_cmd_b = _load_font(14, bold=True)
    f_hint = _load_font(11, bold=False)
    f_card_n = _load_font(13, bold=True)
    f_card_hp = _load_font(12, bold=True)
    f_card_mp = _load_font(11, bold=False)

    # Helper to draw a status badge pill with real 16x16 pixel icon
    def draw_status_pill(
        target_img: Image.Image,
        d_obj: ImageDraw.ImageDraw,
        px: int,
        py: int,
        status_key: str,
        pill_text: str,
        accent_col: tuple[int, int, int, int],
        icon_px: int = 16,
    ) -> int:
        tw, _ = _measure_text_safe(d_obj, pill_text, f_badge)
        pw = 6 + icon_px + 4 + tw + 6
        ph = max(20, icon_px + 4)
        dark_bg = (accent_col[0] // 4, accent_col[1] // 4, accent_col[2] // 4, 240)
        d_obj.rounded_rectangle([px, py, px + pw, py + ph], radius=5, fill=dark_bg, outline=accent_col, width=1)
        ic_p = ART / "ui" / f"icon_status_{status_key}.png"
        if ic_p.exists():
            ic = Image.open(ic_p).convert("RGBA").resize((icon_px, icon_px), Image.Resampling.NEAREST)
            target_img.alpha_composite(ic, (px + 4, py + (ph - icon_px) // 2))
        light_txt = (min(255, accent_col[0] + 65), min(255, accent_col[1] + 65), min(255, accent_col[2] + 65), 255)
        _draw_text_safe(d_obj, (px + 4 + icon_px + 3, py + (ph - 11) // 2 - 1), pill_text, f_badge, light_txt, outline=(10, 8, 16, 220), outline_w=1)
        return pw

    # --- ARENA SPRITES (Boss on left, 6 bespoke 64x64 Heroes on right) ---
    # Boss: boss_covenant_dragon (128x128 -> 200x200 crisp NEAREST)
    boss_x, boss_y, boss_sz = 176, 178, 200
    _draw_ground_ellipse_shadow(bg, boss_x + boss_sz // 2, boss_y + boss_sz - 12, 178, 26, alpha=165)
    boss_p = ART / "sprites" / "enemies" / "boss_covenant_dragon.png"
    if boss_p.exists():
        b_im = Image.open(boss_p).convert("RGBA").resize((boss_sz, boss_sz), Image.Resampling.NEAREST)
        bg.alpha_composite(b_im, (boss_x, boss_y))

    arena_draw = ImageDraw.Draw(bg)
    # Boss HP bar & nameplate cleanly below boss sprite (y=382..420, generous margin above Intel Strip y=436)
    _draw_hp_bar(arena_draw, (boss_x - 4, 382, boss_x + boss_sz + 4, 394), 32140 / 52500.0, is_boss=True, border_col=UI_BORDER_GOLD)
    _draw_centered_text(
        arena_draw,
        (boss_x - 40, 398, boss_x + boss_sz + 40, 418),
        "Ashen Sky Dragon (32,140 / 52,500)",
        f_name_sp,
        (255, 236, 224, 255),
        outline=(14, 8, 16, 245),
        outline_w=2,
    )

    # 6 Bespoke 64x64 Heroes in staggered Suikoden II perspective formation (zero head/nameplate overlap!)
    party_defs = [
        {"id": "kaelen", "name": "Kaelen Vance", "short": "Kaelen", "row": "F", "rng": "S", "col": 0, "slot": 0, "hp": 1480, "max_hp": 1680, "mp": "9/7/5/3", "spd": 84, "active": True, "status": [("regen", "REG:3", (92, 226, 138, 255))]},
        {"id": "garrick", "name": "Garrick Thorne", "short": "Garrick", "row": "F", "rng": "S", "col": 0, "slot": 1, "hp": 1820, "max_hp": 1950, "mp": "6/4/2/0", "spd": 62, "active": False, "status": [("def_up", "DEF+:2", (102, 188, 252, 255))]},
        {"id": "torin", "name": "Torin Ironbrow", "short": "Torin", "row": "F", "rng": "S", "col": 0, "slot": 2, "hp": 1590, "max_hp": 1760, "mp": "7/5/3/1", "spd": 54, "active": False, "status": []},
        {"id": "liora", "name": "Liora Vance", "short": "Liora", "row": "B", "rng": "M", "col": 1, "slot": 0, "hp": 1310, "max_hp": 1440, "mp": "9/8/5/3", "spd": 76, "active": False, "status": [("atk_up", "ATK+:2", (255, 162, 68, 255))]},
        {"id": "elena", "name": "Elena Maris", "short": "Elena", "row": "B", "rng": "L", "col": 1, "slot": 1, "hp": 1180, "max_hp": 1280, "mp": "9/9/7/5", "spd": 70, "active": False, "status": []},
        {"id": "seraphina_lore", "name": "Seraphina Dusk", "short": "Seraphina", "row": "B", "rng": "L", "col": 1, "slot": 2, "hp": 1120, "max_hp": 1240, "mp": "9/9/8/6", "spd": 74, "active": False, "status": [("shield", "SHLD:2", (132, 224, 255, 255))]},
    ]
    ally_sz = 68
    hero_placements: list[tuple[dict, int, int]] = []
    for h in party_defs:
        # Stagger each row diagonally (+34px X per row) so sprites & nameplates never stack on top of each other
        base_col_x = 768 if h["col"] == 0 else 978
        hx = base_col_x + h["slot"] * 36 - (18 if h["active"] else 0)
        hy = 190 + h["slot"] * 78
        hero_placements.append((h, hx, hy))
        _draw_ground_ellipse_shadow(bg, hx + ally_sz // 2, hy + ally_sz - 6, 56, 12, alpha=145)
        sp = _load_battle_hero_sprite(h["id"], ally_sz, flip_h=False)
        if sp is not None:
            bg.alpha_composite(sp, (hx, hy))
    # Pass 2: draw acting indicator & crisp outlined nameplates cleanly above/below each hero
    for h, hx, hy in hero_placements:
        if h["active"]:
            _draw_centered_text(arena_draw, (hx - 14, hy - 16, hx + ally_sz + 14, hy - 1), "▼ ACTING", f_badge, UI_GOLD_GLOW, outline=(14, 10, 18, 245), outline_w=2)
        _draw_centered_text(arena_draw, (hx - 24, hy + ally_sz - 1, hx + ally_sz + 24, hy + ally_sz + 15), h["short"], f_name_sp, UI_TEXT_GOLD, outline=(12, 8, 16, 245), outline_w=2)

    # --- UI OVERLAY LAYER ---
    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    # 1. Top-Left Battle Log Panel (BattleScene.gd: x=20..748, y=12..92)
    _draw_ui_panel(draw, (20, 12, 748, 92), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)
    _draw_text_safe(draw, (34, 24), "Ashen Sky Dragon enters Phase II — Solar Dominion! Molten flame sweeps the Vault!", f_log_b, (255, 212, 118, 255))
    _draw_text_safe(draw, (34, 47), "Kaelen Vance's Seal of Ember burns steady! Select commands for your 6-hero formation.", f_log, UI_TEXT_CREAM)
    _draw_text_safe(draw, (34, 67), "Unite Ready: Twin Hearth Strike (Kaelen + Liora)  •  Vanguard Cleave (Kaelen + Garrick)", f_hint, UI_TEXT_MUTED)

    # 2. Top-Right Turn Order Preview Bar (BattleScene.gd: x=760..1260, y=12..92)
    _draw_ui_panel(draw, (760, 12, 1260, 92), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)
    _draw_text_safe(draw, (772, 22), "TURN ORDER  •  ROUND 4", f_turn_hdr, UI_TEXT_GOLD)
    # Tactic: Balanced + Speed: 1× buttons
    _draw_ui_button(draw, (1012, 18, 1158, 41), "Tactic: Balanced", f_mini_btn, state="normal", accent=UI_BORDER_GOLD, radius=5, bg_override=(30, 26, 46, 242))
    _draw_ui_button(draw, (1164, 18, 1248, 41), "Speed: 1×", f_mini_btn, state="normal", accent=UI_BORDER_GOLD, radius=5, bg_override=(30, 26, 46, 242))

    # 7 Turn Order Chips (sorted by SPD)
    turn_chips = [
        ("Kaelen", 84, True, True),
        ("Dragon", 78, False, False),
        ("Liora", 76, True, False),
        ("Serap.", 74, True, False),
        ("Elena", 70, True, False),
        ("Garrick", 62, True, False),
        ("Torin", 54, True, False),
    ]
    cx_chip = 772
    chip_w = 64
    for cname, spd, is_ally, is_sel in turn_chips:
        cbg = (61, 46, 20, 242) if is_sel else ((28, 38, 56, 236) if is_ally else (64, 20, 28, 236))
        cbdr = (255, 235, 115, 255) if is_sel else (UI_BORDER_GOLD if is_ally else UI_BORDER_CRIMSON)
        draw.rounded_rectangle([cx_chip, 47, cx_chip + chip_w, 84], radius=4, fill=cbg, outline=cbdr, width=2 if is_sel else 1)
        _draw_centered_text(draw, (cx_chip, 49, cx_chip + chip_w, 66), cname, f_chip, UI_TEXT_GOLD if is_ally else (255, 184, 184, 255))
        _draw_centered_text(draw, (cx_chip, 66, cx_chip + chip_w, 82), f"S{spd}", f_chip_s, UI_TEXT_MUTED)
        cx_chip += chip_w + 5

    # 3. Boss Phase II Molten Gold Proclamation Banner (x=250..1030, y=104..172)
    b_box = (250, 104, 1030, 172)
    # Warm molten glow behind banner
    bglow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(bglow).rounded_rectangle([b_box[0] - 8, b_box[1] - 6, b_box[2] + 8, b_box[3] + 6], radius=12, fill=(255, 168, 42, 74))
    bg.alpha_composite(bglow.filter(ImageFilter.GaussianBlur(radius=8)))
    _draw_ui_panel(draw, b_box, bg=(44, 12, 10, 246), border=(255, 198, 66, 255), radius=8, border_w=3, inner_border=(220, 96, 42, 180))
    _draw_centered_text(draw, (b_box[0], b_box[1] + 7, b_box[2], b_box[1] + 35), "★  BOSS PHASE II  —  SOLAR DOMINION  ★", f_phase_t, (255, 228, 118, 255), outline=(28, 8, 8, 255), outline_w=2)
    _draw_centered_text(draw, (b_box[0], b_box[1] + 38, b_box[2], b_box[3] - 8), '"YOUR STEEL BITES DEEP! NOW ENDURE THE ASHEN SUPERNOVA!"', f_phase_s, UI_TEXT_CREAM, outline=(18, 8, 12, 240), outline_w=1)

    # 4. Enemy Tactical Intel Strip (BattleScene.gd: x=20..1260, y=436..476)
    i_box = (20, 436, 1260, 476)
    _draw_ui_panel(draw, i_box, bg=(20, 15, 33, 246), border=UI_BORDER_GOLD, radius=6, border_w=2)
    ix = 36
    _draw_vector_target(draw, ix + 6, 456, r=7, col=UI_TEXT_GOLD)
    ix += 20
    ix += _draw_text_safe(draw, (ix, 447), "Ashen Sky Dragon  Lv.60", f_intel_n, UI_TEXT_GOLD, outline=(10, 8, 16, 230), outline_w=1) + 22
    ix += _draw_text_safe(draw, (ix, 448), "HP 32,140 / 52,500", f_intel, UI_HP_GREEN, outline=(10, 8, 16, 230), outline_w=1) + 24

    # Weak group with real 18x18 icon_elem_water.png
    w_ic = ART / "ui" / "icon_elem_water.png"
    if w_ic.exists():
        ui.alpha_composite(Image.open(w_ic).convert("RGBA").resize((18, 18), Image.Resampling.NEAREST), (ix, 447))
        ix += 22
    ix += _draw_text_safe(draw, (ix, 448), "WEAK: Water", f_intel, (255, 162, 74, 255), outline=(10, 8, 16, 230), outline_w=1) + 24

    # Resist group with real 18x18 elemental seals (fire, wind, radiant)
    for ekey in ("fire", "wind", "radiant"):
        e_ic = ART / "ui" / f"icon_elem_{ekey}.png"
        if e_ic.exists():
            ui.alpha_composite(Image.open(e_ic).convert("RGBA").resize((18, 18), Image.Resampling.NEAREST), (ix, 447))
            ix += 20
    ix += 4
    ix += _draw_text_safe(draw, (ix, 448), "RES: Fire, Wind, Light", f_intel, (138, 214, 255, 255), outline=(10, 8, 16, 230), outline_w=1) + 24

    # Real 16x16 Status Pixel Badges on the right of Intel Strip
    for skey, stxt, scol in [
        ("atk_up", "ATK+:3", (255, 152, 62, 255)),
        ("burn", "BRN:2", (245, 92, 64, 255)),
        ("shield", "WARD:2", (112, 216, 255, 255)),
    ]:
        pw = draw_status_pill(ui, draw, ix, 446, skey, stxt, scol, icon_px=16)
        ix += pw + 6

    # 5. Bottom HUD: Left Command Panel (x=20..462, y=482..706) + Right 6-Hero Party Grid (x=474..1260, y=482..706)
    _draw_ui_panel(draw, (20, 482, 462, 706), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)
    _draw_text_safe(draw, (34, 493), "Order for Kaelen Vance (Front Row, S-Range)", f_cmd_t, UI_TEXT_GOLD)

    cmd_rows = [
        [("[1] Attack", "hover", UI_BORDER_GOLD), ("[2] Rune", "normal", UI_BORDER_GOLD), ("[3] Unite (2)", "normal", UI_BORDER_CRIMSON)],
        [("[4] Item", "normal", UI_BORDER_GOLD), ("[5] Defend", "normal", UI_BORDER_GOLD), ("Flee", "disabled", UI_BORDER_GOLD)],
        [("[6] Auto [A]", "normal", UI_BORDER_GOLD), ("↻ Repeat [R]", "normal", (117, 219, 255, 255))],
    ]
    ry = 524
    for row_btns in cmd_rows:
        n = len(row_btns)
        gap = 8
        total_w = 414
        bw = (total_w - gap * (n - 1)) // n
        bx = 34
        for lbl, st, acc in row_btns:
            _draw_ui_button(draw, (bx, ry, bx + bw, ry + 42), lbl, f_cmd_b, state=st, accent=acc, radius=5)
            bx += bw + gap
        ry += 50

    _draw_centered_text(draw, (24, 682, 458, 700), "[1-6/A]: Cmd  •  [R]: Repeat  •  [T]: Tactic  •  [Tab]: Speed  •  Esc: Back", f_hint, UI_TEXT_MUTED)

    # Right 6-Hero Status Grid (3 cols x 2 rows inside x=474..1260, y=482..706)
    _draw_ui_panel(draw, (474, 482, 1260, 706), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)
    gx0, gy0 = 486, 494
    card_w, card_h = 248, 96
    hgap, vgap = 9, 8
    for idx, h in enumerate(party_defs):
        col = idx % 3
        row = idx // 3
        cx0 = gx0 + col * (card_w + hgap)
        cy0 = gy0 + row * (card_h + vgap)
        cx1, cy1 = cx0 + card_w, cy0 + card_h
        is_act = bool(h["active"])
        c_bg = (46, 36, 61, 245) if is_act else UI_BG_CARD
        c_bdr = (255, 235, 115, 255) if is_act else UI_BORDER_GOLD
        _draw_ui_panel(draw, (cx0, cy0, cx1, cy1), bg=c_bg, border=c_bdr, radius=6, border_w=3 if is_act else 2)

        pt = _load_portrait(h["id"], (48, 48))
        if pt is not None:
            ui.alpha_composite(pt, (cx0 + 8, cy0 + 10))
            draw.rectangle([cx0 + 8, cy0 + 10, cx0 + 56, cy0 + 58], outline=c_bdr, width=1)

        tx = cx0 + 64
        ntxt = _truncate_safe(draw, f"{h['short']} [{h['row']}/{h['rng']}]", f_card_n, card_w - 72)
        _draw_text_safe(draw, (tx, cy0 + 8), ntxt, f_card_n, UI_TEXT_GOLD)
        hp_ratio = h["hp"] / float(h["max_hp"])
        _draw_hp_bar(draw, (tx, cy0 + 27, cx1 - 10, cy0 + 35), hp_ratio, is_boss=False)
        hp_col = UI_HP_GREEN if hp_ratio > 0.45 else UI_HP_WARN
        _draw_text_safe(draw, (tx, cy0 + 38), f"HP {h['hp']}/{h['max_hp']}", f_card_hp, hp_col)
        _draw_text_safe(draw, (tx, cy0 + 55), f"MP {h['mp']}", f_card_mp, (173, 217, 255, 255))

        # Optional real 16x16 status pill inside bottom of hero card
        if h["status"]:
            skey, stxt, scol = h["status"][0]
            draw_status_pill(ui, draw, cx0 + 8, cy0 + 68, skey, stxt, scol, icon_px=14)

    bg.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_03_battle_6hero_boss_1280x720.png"
    bg.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 04: FINAL 1v1 DUEL UNDER THE WEEPING WILLOW (duel_07)
# ------------------------------------------------------------------------------
def render_screen_04_duel_willow() -> Path:
    """Faithful 1280x720 DuelScene.gd render of duel_07 (Kaelen vs. Soren under the Weeping Willow)."""
    W, H = 1280, 720
    bg = Image.open(ART / "backdrops" / "bg_willow_shrine.png").convert("RGBA")
    bg = ImageOps.fit(bg, (W, H), method=Image.Resampling.LANCZOS)
    bg.alpha_composite(Image.new("RGBA", (W, H), (13, 8, 20, 86)))

    # Twin Seals atmospheric ember/crown glow + subtle willow embers
    fx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fxd = ImageDraw.Draw(fx)
    fxd.ellipse([175, 240, 445, 480], fill=(245, 134, 42, 54))
    fxd.ellipse([835, 240, 1105, 480], fill=(116, 174, 242, 54))
    fxd.ellipse([545, 275, 735, 430], fill=(255, 224, 118, 42))
    bg.alpha_composite(fx.filter(ImageFilter.GaussianBlur(radius=30)))

    # Fighter Sprites (DuelScene.gd: Kaelen on left flip_h=True facing right; Soren on right flip_h=False facing left!)
    p_x, p_y, sp_sz = 218, 286, 168
    e_x, e_y = 894, 286
    _draw_ground_ellipse_shadow(bg, p_x + sp_sz // 2, p_y + sp_sz - 6, 136, 24, alpha=160)
    _draw_ground_ellipse_shadow(bg, e_x + sp_sz // 2, e_y + sp_sz - 6, 140, 24, alpha=160)

    kaelen_sp = _load_battle_hero_sprite("kaelen", sp_sz, flip_h=True)
    soren_sp = _load_battle_hero_sprite("soren", sp_sz, flip_h=False)
    if kaelen_sp is not None:
        bg.alpha_composite(kaelen_sp, (p_x, p_y))
    if soren_sp is not None:
        bg.alpha_composite(soren_sp, (e_x, e_y))

    # Procedural DuelVFXLayer Steel Counter tapered slash ribbons & golden-cyan sparks at stage center
    vfx = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vfx)
    ccx, ccy = W // 2, 330

    def draw_tapered_slash(angle_deg: float, half_len: float, half_w: float, glow_col: tuple[int, int, int, int], core_col: tuple[int, int, int, int]) -> None:
        rad = math.radians(angle_deg)
        dx, dy = math.cos(rad), math.sin(rad)
        nx, ny = -dy, dx
        poly_out = [
            (ccx - dx * half_len, ccy - dy * half_len),
            (ccx + nx * half_w, ccy + ny * half_w),
            (ccx + dx * half_len, ccy + dy * half_len),
            (ccx - nx * half_w, ccy - ny * half_w),
        ]
        poly_in = [
            (ccx - dx * (half_len * 0.88), ccy - dy * (half_len * 0.88)),
            (ccx + nx * (half_w * 0.36), ccy + ny * (half_w * 0.36)),
            (ccx + dx * (half_len * 0.88), ccy + dy * (half_len * 0.88)),
            (ccx - nx * (half_w * 0.36), ccy - ny * (half_w * 0.36)),
        ]
        vd.polygon(poly_out, fill=glow_col)
        vd.polygon(poly_in, fill=core_col)

    draw_tapered_slash(-30.0, 96.0, 10.0, (116, 230, 255, 138), (255, 252, 232, 235))
    draw_tapered_slash(28.0, 84.0, 8.0, (255, 206, 84, 132), (255, 248, 212, 230))
    vd.ellipse([ccx - 16, ccy - 16, ccx + 16, ccy + 16], fill=(255, 248, 212, 165))
    rng = random.Random(407)
    for _ in range(32):
        ang = rng.uniform(0.0, math.tau)
        dist = rng.uniform(18.0, 128.0)
        sx = ccx + math.cos(ang) * dist
        sy = ccy + math.sin(ang) * dist * 0.68
        tx = sx - math.cos(ang) * 14.0
        ty = sy - math.sin(ang) * 10.0
        scol = (255, 224, 112, 225) if rng.random() < 0.6 else (150, 240, 255, 225)
        vd.line([(tx, ty), (sx, sy)], fill=scol, width=2)
        vd.ellipse([sx - 2, sy - 2, sx + 2, sy + 2], fill=(255, 255, 240, 240))
    bg.alpha_composite(vfx.filter(ImageFilter.GaussianBlur(radius=0.8)))

    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    f_dname = _load_font(20, bold=True, serif=True)
    f_dsub = _load_font(12, bold=False)
    f_hp = _load_font(13, bold=True)
    f_crest_t = _load_font(13, bold=True)
    f_round = _load_font(19, bold=True, serif=True)
    f_cue = _load_font(13, bold=False)
    f_tell = _load_font(19, bold=True, serif=True)
    f_tag = _load_font(14, bold=True)
    f_callout = _load_font(22, bold=True)
    f_clash = _load_font(16, bold=False)
    f_tri = _load_font(13, bold=True)
    f_btn = _load_font(16, bold=True)

    # Fighter Name Tags beneath sprites (DuelScene.gd:700-735)
    _draw_centered_text(draw, (p_x - 10, p_y + sp_sz + 4, p_x + sp_sz + 10, p_y + sp_sz + 24), "KAELEN", f_tag, UI_TEXT_GOLD, outline=(10, 6, 16, 245), outline_w=2)
    _draw_centered_text(draw, (e_x - 30, e_y + sp_sz + 4, e_x + sp_sz + 30, e_y + sp_sz + 24), "SOREN HALSTEAD", f_tag, (255, 184, 178, 255), outline=(10, 6, 16, 245), outline_w=2)

    # 1. Top Duelist HUD (DuelScene.gd:473-518: x=28..1252, y=34..136)
    # Left Card: Kaelen Vance
    _draw_ui_panel(draw, (28, 34, 518, 136), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)
    kp = _load_portrait("kaelen", (82, 82))
    if kp is not None:
        draw.rounded_rectangle([38, 42, 124, 128], radius=5, fill=(15, 13, 26, 255), outline=UI_BORDER_GOLD, width=2)
        ui.alpha_composite(kp, (40, 44))
    _draw_text_safe(draw, (136, 42), "Kaelen Vance", f_dname, UI_TEXT_GOLD)
    _draw_text_safe(draw, (136, 68), "Bearer of the Seal of Ember", f_dsub, UI_TEXT_MUTED)
    _draw_hp_bar(draw, (136, 88, 502, 106), 1490 / 1680.0, is_boss=False, border_col=UI_BORDER_GOLD)
    _draw_text_safe(draw, (136, 111), "HP 1,490 / 1,680", f_hp, UI_TEXT_CREAM)

    # Center Duel Crest (x=534..746, y=34..136)
    _draw_ui_panel(draw, (534, 34, 746, 136), bg=(28, 18, 36, 242), border=UI_BORDER_GOLD, radius=6, border_w=2)
    _draw_centered_text(draw, (542, 46, 738, 68), "Under the Weeping", f_crest_t, UI_TEXT_GOLD)
    _draw_centered_text(draw, (542, 63, 738, 84), "Willow", f_crest_t, UI_TEXT_GOLD)
    _draw_centered_text(draw, (542, 92, 738, 124), "ROUND 3", f_round, UI_TEXT_CREAM, outline=(12, 8, 18, 245), outline_w=2)

    # Right Card: Soren Halstead
    _draw_ui_panel(draw, (762, 34, 1252, 136), bg=UI_BG_DARK, border=UI_BORDER_CRIMSON, radius=6, border_w=2)
    sp_pt = _load_portrait("soren", (82, 82))
    if sp_pt is not None:
        draw.rounded_rectangle([1156, 42, 1242, 128], radius=5, fill=(15, 13, 26, 255), outline=UI_BORDER_CRIMSON, width=2)
        ui.alpha_composite(sp_pt, (1158, 44))
    sn = "Soren Halstead"
    snw, _ = _measure_text_safe(draw, sn, f_dname)
    _draw_text_safe(draw, (1144 - snw, 42), sn, f_dname, (255, 199, 184, 255))
    ss = "Childhood Friend & Bearer of the Crown"
    ssw, _ = _measure_text_safe(draw, ss, f_dsub)
    _draw_text_safe(draw, (1144 - ssw, 68), ss, f_dsub, UI_TEXT_MUTED)
    _draw_hp_bar(draw, (778, 88, 1144, 106), 1340 / 1850.0, is_boss=True, border_col=UI_BORDER_CRIMSON)
    sh = "HP 1,340 / 1,850"
    shw, _ = _measure_text_safe(draw, sh, f_hp)
    _draw_text_safe(draw, (1144 - shw, 111), sh, f_hp, UI_TEXT_CREAM)

    # 2. Upper-Center Spoken Tell Box (DuelScene.gd:521-543: x=190..1090, y=144..242)
    _draw_ui_panel(draw, (190, 144, 1090, 242), bg=UI_BG_DARK, border=UI_BORDER_CRIMSON, radius=6, border_w=2)
    _draw_centered_text(draw, (206, 152, 1074, 174), "Soren Halstead speaks before striking:", f_cue, UI_TEXT_MUTED)
    tell_str = '"FORGIVE ME, KAELEN — I\'M POURING EVERY LAST OUNCE OF THE CROWN INTO THIS BLOW!"'
    t_lines = _wrap_text_safe(draw, tell_str, f_tell, 848)
    ty = 178 if len(t_lines) >= 2 else 192
    for tl in t_lines[:2]:
        _draw_centered_text(draw, (206, ty, 1074, ty + 28), tl, f_tell, UI_TEXT_GOLD, outline=(16, 8, 16, 245), outline_w=2)
        ty += 27

    # 3. Bounded Floating Round Clash Callout Banner ("⚡ STEEL COUNTER! ⚡", DuelScene.gd:574-591)
    c_box = (390, 392, 890, 446)
    cglow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(cglow).rounded_rectangle([c_box[0] - 6, c_box[1] - 6, c_box[2] + 6, c_box[3] + 6], radius=16, fill=(255, 220, 86, 78))
    bg.alpha_composite(cglow.filter(ImageFilter.GaussianBlur(radius=7)))
    _draw_ui_panel(draw, c_box, bg=(46, 33, 13, 244), border=(255, 224, 87, 255), radius=12, border_w=2)
    _draw_centered_text(draw, c_box, "⚡ STEEL COUNTER! ⚡", f_callout, (255, 232, 112, 255), outline=(22, 12, 6, 255), outline_w=2)

    # 4. Bottom Command + Stance Triangle + Clash Result Panel (DuelScene.gd:609-640: x=48..1232, y=506..686)
    bot_box = (48, 506, 1232, 686)
    _draw_ui_panel(draw, bot_box, bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)

    _draw_centered_text(
        draw,
        (68, 518, 1212, 544),
        "Kaelen's crisp tonfa strike slips inside Soren's wild charge — Steel Counter deals 285 damage!",
        f_clash,
        UI_TEXT_CREAM,
    )

    # Stance-Triangle Reminder Strip (y=552..584) with crisp drawn icons (zero emoji tofu!)
    tri_box = (68, 552, 1212, 584)
    _draw_ui_panel(draw, tri_box, bg=(26, 20, 38, 232), border=(140, 115, 64, 205), radius=4, border_w=1)
    # Build centered multi-segment stance reminder with vector flame + shield
    seg1 = "⚔ ATTACK beats WILD     •     "
    seg2 = "WILD breaks DEFEND     •     "
    seg3 = "DEFEND counters ATTACK"
    w1, _ = _measure_text_safe(draw, seg1, f_tri)
    w2, _ = _measure_text_safe(draw, seg2, f_tri)
    w3, _ = _measure_text_safe(draw, seg3, f_tri)
    tot_tri_w = w1 + 20 + w2 + 20 + w3
    trx = (W - tot_tri_w) // 2
    try_y = 561
    trx += _draw_text_safe(draw, (trx, try_y), seg1, f_tri, UI_TEXT_GOLD)
    _draw_vector_flame(draw, trx + 7, 568, r=7)
    trx += 20
    trx += _draw_text_safe(draw, (trx, try_y), seg2, f_tri, (255, 168, 112, 255))
    _draw_vector_shield(draw, trx + 7, 568, r=7)
    trx += 20
    _draw_text_safe(draw, (trx, try_y), seg3, f_tri, (132, 214, 255, 255))

    # 3 Stance Buttons (y=598..668, 14px gap)
    btn_w = (1144 - 28) // 3
    btn_specs = [
        ("⚔  ATTACK  (Beats Wild)", "hover", UI_BORDER_GOLD, None),
        ("DEFEND  (Counters Attack)", "normal", (107, 199, 245, 255), "shield"),
        ("WILD ATTACK  (Breaks Defend)", "normal", UI_BORDER_CRIMSON, "flame"),
    ]
    bx = 68
    for lbl, st, acc, icon_kind in btn_specs:
        b_rect = (bx, 598, bx + btn_w, 666)
        if icon_kind is None:
            _draw_ui_button(draw, b_rect, lbl, f_btn, state=st, accent=acc, radius=6)
        else:
            _draw_ui_button(draw, b_rect, "", f_btn, state=st, accent=acc, radius=6)
            lw, lh = _measure_text_safe(draw, lbl, f_btn)
            start_x = bx + (btn_w - (lw + 24)) // 2
            ic_cy = 632
            if icon_kind == "shield":
                _draw_vector_shield(draw, start_x + 8, ic_cy, r=8, col=(128, 214, 255, 255))
            else:
                _draw_vector_flame(draw, start_x + 8, ic_cy, r=8, col=(255, 126, 62, 255))
            _draw_text_safe(draw, (start_x + 24, 598 + (68 - lh) // 2 - 1), lbl, f_btn, UI_TEXT_CREAM)
        bx += btn_w + 14

    # 5. Crisp 28px PS1 Cinematic Letterbox Framing (top 0..28, bottom 692..720, DuelScene.gd:643-675)
    draw.rectangle([0, 0, W, 28], fill=(8, 5, 13, 246))
    draw.line([(0, 28), (W, 28)], fill=UI_BORDER_GOLD, width=1)
    draw.rectangle([0, H - 28, W, H], fill=(8, 5, 13, 246))
    draw.line([(0, H - 28), (W, H - 28)], fill=UI_BORDER_GOLD, width=1)

    bg.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_04_duel_willow_1280x720.png"
    bg.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 05: TACTICAL ARMY BATTLE — WAR_01 (SILVER-WEIR CROSSING)
# ------------------------------------------------------------------------------
def render_screen_05_army_war_grid() -> Path:
    """Full-screen ArmyBattleScene.gd render of war_01 (Crossing of Silver-Weir Ferry)."""
    W, H = 1280, 720
    wb = json.loads((DATA / "army" / "war_battles.json").read_text())
    wars = wb.get("war_battles", wb) if isinstance(wb, dict) else wb
    w1 = [w for w in wars if w.get("id") == "war_01"][0]
    gw, gh = int(w1["grid_width"]), int(w1["grid_height"])  # 12 x 9
    terrain = w1["terrain"]

    canvas = Image.new("RGBA", (W, H), (18, 18, 28, 255))
    draw = ImageDraw.Draw(canvas)

    # Exact ArmyBattleScene.gd TERRAIN_COLORS + subtle real meadow/forest/castle tileset texture blend
    terrain_rgb = {
        "plain": (97, 143, 77),
        "forest": (46, 102, 56),
        "hill": (143, 117, 82),
        "bridge": (163, 117, 66),
        "fort": (184, 173, 153),
        "river": (41, 107, 173),
        "mountain": (92, 87, 97),
        "wall": (71, 66, 82),
    }

    ts_meadow = Image.open(ART / "tilesets" / "tileset_meadow.png").convert("RGBA")
    ts_forest = Image.open(ART / "tilesets" / "tileset_forest.png").convert("RGBA")
    ts_castle = Image.open(ART / "tilesets" / "tileset_castle.png").convert("RGBA")

    # ArmyBattleScene.gd:616 tile_sz = clampi(int(min(960/12, 485/9)), 34, 54) = 53
    tile_sz = 53
    gap = 2
    grid_w_px = gw * tile_sz + (gw - 1) * gap
    grid_h_px = gh * tile_sz + (gh - 1) * gap
    gx0 = (W - grid_w_px) // 2
    gy0 = 62

    def crop_ts(ts: Image.Image, idx: int) -> Image.Image:
        c = ts.width // 8
        cx, cy = (idx % 8) * c, (idx // 8) * c
        return ts.crop((cx, cy, cx + c, cy + c)).resize((tile_sz, tile_sz), Image.Resampling.NEAREST)

    # Build lush forest canopy tile from real grass base + prop_forest_tree1.png (not stone battlement!)
    forest_tile = crop_ts(ts_forest, 0).copy()
    tree_p = ART / "tilesets" / "props" / "prop_forest_tree1.png"
    if tree_p.exists():
        t_im = Image.open(tree_p).convert("RGBA").resize((tile_sz - 4, tile_sz - 4), Image.Resampling.NEAREST)
        forest_tile.alpha_composite(t_im, (2, 1))

    tile_tex = {
        "plain": crop_ts(ts_meadow, 0),
        "forest": forest_tile,
        "hill": crop_ts(ts_meadow, 1),
        "bridge": crop_ts(ts_meadow, 5),
        "fort": crop_ts(ts_castle, 3),
        "river": crop_ts(ts_meadow, 4),
    }

    # Subtle decorative tactical war-table frame behind the 12x9 grid
    _draw_ui_panel(draw, (gx0 - 10, gy0 - 8, gx0 + grid_w_px + 10, gy0 + grid_h_px + 8), bg=(13, 14, 23, 255), border=(110, 92, 52, 220), radius=8, border_w=2)

    # Stage Turn 3 mid-battle flanking action on war_01:
    # Ferry Arbalests (enemy archer) holds Forest tile (10, 1) -> Forest (+15% DEF)!
    # Garrick's Mercenaries stands at (9, 1) and Kaelen's Vanguard (SELECTED) advanced from (9, 2) -> (10, 2)
    # creating a textbook 2-ally FLANKING PINCER (+25% DMG) on (10, 1)!
    units = [
        {"uid": "p_w1_kaelen", "name": "Kaelen's Vanguard", "side": "player", "unit_type": "infantry", "x": 10, "y": 2, "hp": 10, "max_hp": 10, "is_commander": True, "acted": False},
        {"uid": "p_w1_garrick", "name": "Garrick's Mercenaries", "side": "player", "unit_type": "infantry", "x": 9, "y": 1, "hp": 9, "max_hp": 10, "is_commander": False, "acted": True},
        {"uid": "p_w1_elena", "name": "Elena's Tacticians", "side": "player", "unit_type": "support", "x": 6, "y": 3, "hp": 8, "max_hp": 8, "is_commander": False, "acted": False},
        {"uid": "p_w1_brennan", "name": "Brennan's River Fleet", "side": "player", "unit_type": "navy", "x": 5, "y": 2, "hp": 9, "max_hp": 10, "is_commander": False, "acted": True},
        {"uid": "e_w1_cmd", "name": "Vaelorian Ferry Captain", "side": "enemy", "unit_type": "cavalry", "x": 10, "y": 4, "hp": 10, "max_hp": 10, "is_commander": True, "acted": False},
        {"uid": "e_w1_pike1", "name": "Blockade Pikemen", "side": "enemy", "unit_type": "infantry", "x": 7, "y": 3, "hp": 6, "max_hp": 8, "is_commander": False, "acted": False},
        {"uid": "e_w1_pike2", "name": "Bridge Guard", "side": "enemy", "unit_type": "infantry", "x": 7, "y": 4, "hp": 8, "max_hp": 8, "is_commander": False, "acted": False},
        {"uid": "e_w1_arch", "name": "Ferry Arbalests", "side": "enemy", "unit_type": "archer", "x": 10, "y": 1, "hp": 7, "max_hp": 7, "is_commander": False, "acted": False, "flanked": True},
        {"uid": "e_w1_boat", "name": "Imperial Gunboat", "side": "enemy", "unit_type": "navy", "x": 5, "y": 6, "hp": 4, "max_hp": 8, "is_commander": False, "acted": False},
    ]
    unit_by_pos = {(u["x"], u["y"]): u for u in units}
    selected_uid = "p_w1_kaelen"
    undo_origin = (9, 2)
    cap_tile = (10, 4)
    reachable = {(10, 3), (11, 2), (11, 1), (8, 2)}

    badge_cache: dict[str, Image.Image] = {}
    for utype in ("infantry", "cavalry", "archer", "mage", "navy", "support"):
        bp = ART / "ui" / f"war_unit_{utype}.png"
        if bp.exists():
            badge_cache[utype] = Image.open(bp).convert("RGBA")

    f_tile = _load_font(12, bold=True)
    f_tiny = _load_font(10, bold=True)
    f_top_info = _load_font(15, bold=True)
    f_top_btn = _load_font(14, bold=True)
    f_unit_hdr = _load_font(14, bold=True)
    f_log = _load_font(13, bold=False)
    f_prev_t = _load_font(14, bold=True)
    f_prev_b = _load_font(12, bold=True)
    f_prev_flank = _load_font(13, bold=True)

    # Render 12x9 grid tiles
    for y in range(gh):
        for x in range(gw):
            t_name = terrain[y][x]
            tx = gx0 + x * (tile_sz + gap)
            ty = gy0 + y * (tile_sz + gap)
            u = unit_by_pos.get((x, y))

            # Textured tile base blended softly with ArmyBattleScene TERRAIN_COLORS
            base_rgb = terrain_rgb.get(t_name, (97, 143, 77))
            cell_im = Image.new("RGBA", (tile_sz, tile_sz), base_rgb + (255,))
            if t_name in tile_tex:
                cell_im = Image.blend(tile_tex[t_name], cell_im, 0.42)

            bdr_col = (38, 38, 46, 255)
            bdr_w = 2
            if (x, y) in reachable and u is None:
                cell_im = Image.blend(cell_im, Image.new("RGBA", (tile_sz, tile_sz), (64, 166, 255, 255)), 0.42)
                bdr_col = (118, 198, 255, 255)
            if (x, y) == undo_origin and u is None:
                cell_im = Image.blend(cell_im, Image.new("RGBA", (tile_sz, tile_sz), (242, 199, 71, 255)), 0.36)
                bdr_col = (255, 224, 97, 255)
            if (x, y) == cap_tile:
                bdr_col = (255, 217, 64, 255)
                bdr_w = 3

            if u is not None:
                if u["side"] == "player":
                    is_sel = u["uid"] == selected_uid
                    tint_c = (41, 92, 173, 255) if not u["acted"] else (56, 71, 102, 255)
                    cell_im = Image.blend(cell_im, Image.new("RGBA", (tile_sz, tile_sz), tint_c), 0.72)
                    bdr_col = (255, 224, 89, 255) if is_sel else (89, 184, 255, 255)
                    bdr_w = 3 if is_sel else 2
                else:
                    is_flk = bool(u.get("flanked", False))
                    tint_c = (194, 61, 46, 255) if is_flk else (168, 41, 56, 255)
                    cell_im = Image.blend(cell_im, Image.new("RGBA", (tile_sz, tile_sz), tint_c), 0.74)
                    bdr_col = (255, 199, 56, 255) if is_flk else ((255, 217, 89, 255) if u["is_commander"] else (242, 77, 77, 255))
                    bdr_w = 3 if (is_flk or u["is_commander"]) else 2

            canvas.paste(cell_im, (tx, ty))
            draw.rounded_rectangle([tx, ty, tx + tile_sz - 1, ty + tile_sz - 1], radius=3, outline=bdr_col, width=bdr_w)

            if u is not None:
                utype = u["unit_type"]
                if utype in badge_cache:
                    ic = badge_cache[utype]
                    if u["side"] == "enemy":
                        ic = ImageOps.mirror(ic)
                    ic = ic.resize((32, 32), Image.Resampling.NEAREST)
                    canvas.alpha_composite(ic, (tx + 10, ty + 3))
                crown = "♛" if u["is_commander"] else ""
                hp_txt = f"{crown}{u['hp']}"
                draw.rounded_rectangle([tx + 5, ty + tile_sz - 16, tx + tile_sz - 5, ty + tile_sz - 3], radius=3, fill=(12, 12, 20, 215))
                _draw_centered_text(draw, (tx + 5, ty + tile_sz - 16, tx + tile_sz - 5, ty + tile_sz - 3), hp_txt, f_tile, UI_TEXT_GOLD if u["side"] == "player" else (255, 224, 218, 255))
            elif (x, y) == undo_origin:
                _draw_centered_text(draw, (tx, ty, tx + tile_sz, ty + tile_sz), "↩", _load_font(20, bold=True), (255, 232, 118, 255), outline=(18, 12, 8, 235), outline_w=1)

    # Crisp flanking pincer arrows pointing from Kaelen (10,2) & Garrick (9,1) into Ferry Arbalests (10,1)
    flk_ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(flk_ov)
    # Arrow Garrick (9,1) -> Arbalests (10,1)
    ax0 = gx0 + 9 * (tile_sz + gap) + tile_sz - 6
    ay0 = gy0 + 1 * (tile_sz + gap) + tile_sz // 2
    ax1 = gx0 + 10 * (tile_sz + gap) + 8
    fd.line([(ax0, ay0), (ax1, ay0)], fill=(255, 222, 76, 255), width=4)
    fd.polygon([(ax1 + 5, ay0), (ax1 - 4, ay0 - 6), (ax1 - 4, ay0 + 6)], fill=(255, 222, 76, 255))
    # Arrow Kaelen (10,2) -> Arbalests (10,1) (stops cleanly at tile edge so '7' HP badge stays 100% readable!)
    bx0 = gx0 + 10 * (tile_sz + gap) + tile_sz // 2
    by0 = gy0 + 2 * (tile_sz + gap) + 4
    by1 = gy0 + 1 * (tile_sz + gap) + tile_sz + 1
    fd.line([(bx0, by0), (bx0, by1 + 2)], fill=(255, 222, 76, 255), width=4)
    fd.polygon([(bx0, by1 - 4), (bx0 - 6, by1 + 4), (bx0 + 6, by1 + 4)], fill=(255, 222, 76, 255))

    # Crisp tactical callout pill just above the flanked forest tile (10, 1) -> placed at (10, 0) top-left cleanly inside grid
    pill_txt = "⚔ FLANK +25%"
    ptw, _ = _measure_text_safe(fd, pill_txt, f_tiny)
    px_p = gx0 + 10 * (tile_sz + gap) - 24
    py_p = gy0 + 0 * (tile_sz + gap) + 26
    fd.rounded_rectangle([px_p, py_p, px_p + ptw + 14, py_p + 20], radius=4, fill=(44, 24, 12, 242), outline=(255, 214, 78, 255), width=2)
    _draw_centered_text(fd, (px_p, py_p, px_p + ptw + 14, py_p + 20), pill_txt, f_tiny, (255, 232, 126, 255))
    canvas.alpha_composite(flk_ov)

    # Side legend rail on left/right of the centered 12x9 grid (cleanly fills empty side margins without crowding the grid!)
    # Left tactical map key card (x=18..286, y=62..328)
    _draw_ui_panel(draw, (18, 62, 286, 332), bg=(20, 18, 31, 228), border=(122, 102, 58, 220), radius=6, border_w=1)
    _draw_text_safe(draw, (32, 74), "BATTLEFIELD KEY", f_prev_t, UI_TEXT_GOLD)
    draw.line([(32, 96), (272, 96)], fill=(96, 80, 48, 180), width=1)
    key_rows = [
        ((46, 102, 56), "Forest", "+15% DEF · Move 2"),
        ((143, 117, 82), "Hill", "+20% DEF · Move 2"),
        ((184, 173, 153), "Fortress", "+30% DEF · Capture ★"),
        ((163, 117, 66), "Bridge", "+5% DEF · Chokepoint"),
        ((41, 107, 173), "River", "Navy Only · Impassable"),
        ((97, 143, 77), "Plains", "+0% DEF · Move 1"),
    ]
    ky = 108
    for sw_rgb, kname, kdesc in key_rows:
        draw.rounded_rectangle([32, ky + 1, 48, ky + 17], radius=3, fill=sw_rgb + (255,), outline=UI_BORDER_GOLD, width=1)
        _draw_text_safe(draw, (56, ky), kname, f_prev_b, UI_TEXT_CREAM)
        _draw_text_safe(draw, (124, ky), kdesc, f_log, UI_TEXT_MUTED)
        ky += 28
    draw.line([(32, 282), (272, 282)], fill=(96, 80, 48, 180), width=1)
    draw.rounded_rectangle([32, 294, 48, 310], radius=3, fill=(41, 92, 173, 255), outline=(89, 184, 255, 255), width=2)
    _draw_text_safe(draw, (56, 294), "Ashen Banner (4)", f_prev_b, UI_TEXT_CREAM)
    draw.rounded_rectangle([168, 294, 184, 310], radius=3, fill=(168, 41, 56, 255), outline=(242, 77, 77, 255), width=2)
    _draw_text_safe(draw, (192, 294), "Vaelor (5)", f_prev_b, (255, 198, 192, 255))

    # Right Forces Status Card (x=994..1262, y=62..332)
    _draw_ui_panel(draw, (994, 62, 1262, 332), bg=(20, 18, 31, 228), border=(122, 102, 58, 220), radius=6, border_w=1)
    _draw_text_safe(draw, (1008, 74), "ALLIED BATTALIONS", f_prev_t, UI_TEXT_GOLD)
    draw.line([(1008, 96), (1248, 96)], fill=(96, 80, 48, 180), width=1)
    ry_f = 106
    for u in units[:4]:
        is_sel = u["uid"] == selected_uid
        _draw_ui_panel(draw, (1006, ry_f, 1250, ry_f + 48), bg=(34, 38, 62, 236) if is_sel else (24, 24, 38, 224), border=UI_HOVER_BORDER if is_sel else (78, 92, 126, 210), radius=5, border_w=2 if is_sel else 1)
        _draw_text_safe(draw, (1016, ry_f + 6), u["name"], f_prev_b, UI_TEXT_GOLD if is_sel else UI_TEXT_CREAM)
        st_lbl = "ACTIVE" if is_sel else ("ACTED" if u["acted"] else "READY")
        st_col = (255, 228, 106, 255) if is_sel else (UI_TEXT_MUTED if u["acted"] else UI_HP_GREEN)
        stw, _ = _measure_text_safe(draw, st_lbl, f_tiny)
        _draw_text_safe(draw, (1242 - stw, ry_f + 7), st_lbl, f_tiny, st_col)
        _draw_hp_bar(draw, (1016, ry_f + 26, 1170, ry_f + 35), u["hp"] / float(u["max_hp"]))
        _draw_text_safe(draw, (1178, ry_f + 24), f"HP {u['hp']}/{u['max_hp']}", f_tiny, UI_TEXT_CREAM)
        ry_f += 54

    # 1. Top Bar (EXACT w=1244: x=18..1262, y=12..50, ArmyBattleScene.gd:149-196)
    top_btns = [
        ("End Turn →", 118, UI_BORDER_CRIMSON, "normal"),
        ("Rally / Heal", 116, UI_BORDER_GOLD, "normal"),
        ("War Rune: OFF", 136, UI_BORDER_GOLD, "normal"),
        ("↩ Undo [Z]", 112, UI_BORDER_GOLD, "normal"),
    ]
    bx_r = 1262
    for btxt, bw, bacc, bst in top_btns:
        bx0 = bx_r - bw
        _draw_ui_button(draw, (bx0, 12, bx_r, 48), btxt, f_top_btn, state=bst, accent=bacc, radius=5)
        bx_r = bx0 - 6

    info_max_w = bx_r - 24
    raw_info = "Crossing of Silver-Weir Ferry  |  Turn 3  |  Defeat Vaelorian Ferry Captain or Capture Fort (10, 4)"
    _draw_text_safe(draw, (18, 21), _truncate_safe(draw, raw_info, f_top_info, info_max_w), f_top_info, UI_TEXT_GOLD)

    # 2. Bottom Unit Readout + Tactical Forecast Panel (x=18..1262, y=574..708, ArmyBattleScene.gd:206-280)
    _draw_ui_panel(draw, (18, 574, 1262, 708), bg=UI_BG_DARK, border=UI_BORDER_GOLD, radius=6, border_w=2)

    # Left: Selected Commander Portrait (92x92)
    kp = _load_portrait("kaelen", (92, 92))
    if kp is not None:
        draw.rounded_rectangle([32, 594, 128, 690], radius=5, fill=(14, 12, 22, 255), outline=UI_BORDER_GOLD, width=2)
        canvas.alpha_composite(kp, (34, 596))

    # Middle: Unit Status & Battle Log (x=142..852)
    unit_line = _truncate_safe(
        draw,
        "Selected: Kaelen's Vanguard (Infantry) [Plains +0% DEF] — HP 10/10 | ATK 9 DEF 8 | Ember Rally (2)",
        f_unit_hdr,
        706,
    )
    _draw_text_safe(draw, (142, 588), unit_line, f_unit_hdr, UI_TEXT_GOLD)
    log_lines = [
        "Turn 3: Kaelen's Vanguard advanced across Silver-Weir Bridge to (10, 2). Press [Z] to Undo Move.",
        "Brennan's River Fleet bombarded Imperial Gunboat for 4 DMG across the northern channel!",
        'Elena Maris: "Pin their archers in the treeline — Garrick and Kaelen can spring a flanking pincer!"',
    ]
    ly = 616
    for ll in log_lines:
        _draw_text_safe(draw, (142, ly), _truncate_safe(draw, ll, f_log, 706), f_log, UI_TEXT_CREAM)
        ly += 24

    # Right: Tactical Forecast Panel (_preview_panel, x=862..1248, y=584..698, golden flanking accent!)
    _draw_ui_panel(draw, (862, 584, 1248, 698), bg=(26, 20, 34, 246), border=(255, 209, 61, 255), radius=6, border_w=2)
    _draw_text_safe(draw, (876, 594), "TARGET: Ferry Arbalests (Archer)", f_prev_t, UI_TEXT_GOLD)
    _draw_text_safe(draw, (876, 618), "Terrain: Forest (+15% DEF)  •  Move 2", f_prev_b, (173, 245, 184, 255))
    _draw_text_safe(draw, (876, 640), "[IN RANGE] Est. 6 DMG / 2 Counter  (HP 7/7)", f_prev_b, (191, 224, 255, 255))
    # Highlighted Flanking Pincer Banner inside forecast box
    draw.rounded_rectangle([874, 663, 1236, 690], radius=4, fill=(58, 34, 14, 244), outline=(255, 214, 68, 255), width=1)
    _draw_centered_text(draw, (874, 663, 1236, 690), "⚔ FLANKING PINCER (+25% DMG)", f_prev_flank, (255, 226, 82, 255))

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_05_army_war_grid_1280x720.png"
    canvas.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 06: FORTRESS ALABASTER EVOLUTION 2x2 QUAD + 8 FACILITY EMBLEMS (1920x1080)
# ------------------------------------------------------------------------------
FORTRESS_COURTYARD_TIER_DECOR: dict[int, dict[str, list[tuple[int, int]]]] = {
    1: {
        "banners": [(15, 5), (18, 5)],
        "lanterns": [(15, 19), (18, 19)],
        "urns": [],
        "boats": [(12, 22)],
    },
    2: {
        "banners": [(10, 4), (23, 4), (6, 2), (27, 2)],
        "lanterns": [(14, 12), (19, 12), (14, 15), (19, 15)],
        "urns": [(15, 6), (18, 6)],
        "boats": [(21, 22)],
    },
    3: {
        "banners": [(4, 2), (29, 2), (8, 4), (25, 4)],
        "lanterns": [(14, 8), (19, 8), (14, 17), (19, 17), (9, 12), (24, 15)],
        "urns": [(15, 9), (18, 9), (15, 16), (18, 16)],
        "boats": [(8, 22), (25, 22), (0, 10), (33, 10)],
    },
    4: {
        "banners": [(12, 4), (21, 4), (15, 4), (18, 4)],
        "lanterns": [(5, 12), (28, 12), (5, 15), (28, 15), (15, 20), (18, 20)],
        "urns": [(12, 6), (21, 6), (12, 19), (21, 19), (15, 12), (18, 12)],
        "boats": [(4, 22), (29, 22), (0, 17), (33, 17), (10, 1), (23, 1)],
    },
}


def _build_fortress_tier_image(tier: int, tile_px: int = 15) -> Image.Image:
    """Render Fortress Alabaster Courtyard at exact progression tier 1..4 with real MapScene decor & atmosphere."""
    bp = json.loads((DATA / "world" / "maps" / "fortress_courtyard.json").read_text())
    w, h = int(bp["width"]), int(bp["height"])
    ground = bp.get("ground", [])
    props = bp.get("props", [])
    ts = Image.open(ART / "tilesets" / "tileset_castle.png").convert("RGBA")
    cell = ts.width // 8
    canvas = Image.new("RGBA", (w * tile_px, h * tile_px), (15, 15, 22, 255))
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
            canvas.paste(get_tile(int(ground[y][x])), (x * tile_px, y * tile_px))
            pi = int(props[y][x])
            if pi >= 0:
                canvas.alpha_composite(get_tile(pi), (x * tile_px, y * tile_px))

    _apply_map_depth_overlay(canvas, ground, props, w, h, tile_px, "castle")

    # Accumulate progressive decorations for tiers 1..tier
    banners: list[tuple[int, int]] = []
    lanterns: list[tuple[int, int]] = []
    urns: list[tuple[int, int]] = []
    boats: list[tuple[int, int]] = []
    for t in range(1, tier + 1):
        td = FORTRESS_COURTYARD_TIER_DECOR[t]
        banners.extend(td["banners"])
        lanterns.extend(td["lanterns"])
        urns.extend(td["urns"])
        boats.extend(td["boats"])

    for bx, by in banners:
        if 0 <= bx < w and 0 <= by < h:
            canvas.alpha_composite(get_tile(13), (bx * tile_px, by * tile_px))
    for lx, ly in lanterns:
        if 0 <= lx < w and 0 <= ly < h:
            canvas.alpha_composite(get_tile(20), (lx * tile_px, ly * tile_px))

    # Crisp golden flower urns (mirrors FortressDecorVisual kind="urn")
    ud = ImageDraw.Draw(canvas)
    for ux, uy in urns:
        cx = ux * tile_px + tile_px // 2
        cy = uy * tile_px + tile_px // 2
        r = max(2, tile_px // 4)
        ud.rectangle([cx - r, cy - 1, cx + r, cy + r], fill=(214, 174, 72, 255), outline=(92, 62, 22, 255))
        ud.ellipse([cx - r - 1, cy - r - 2, cx + r + 1, cy + 1], fill=(226, 62, 74, 255), outline=(255, 226, 134, 255))

    # Docked river boats & allied armada (real prop_river_boat.png on water + Tier 3/4 crimson pennants)
    boat_p = ART / "tilesets" / "props" / "prop_river_boat.png"
    boat_im = Image.open(boat_p).convert("RGBA").resize((tile_px + 5, tile_px + 5), Image.Resampling.NEAREST) if boat_p.exists() else get_tile(28)
    for bx, by in boats:
        if 0 <= bx < w and 0 <= by < h and int(ground[by][bx]) == 4:
            px = max(0, min(canvas.width - boat_im.width, bx * tile_px - 2))
            py = max(0, min(canvas.height - boat_im.height, by * tile_px - 2))
            canvas.alpha_composite(boat_im, (px, py))
            if tier >= 3:
                fx = px + boat_im.width // 2
                fy = max(1, py + 1)
                ud.polygon([(fx, fy), (fx + 6, fy + 2), (fx, fy + 4)], fill=(242, 68, 62, 255))

    # Progressive recruited castle population across Tiers 1..4
    tier_heroes: list[tuple[str, int, int]] = [
        ("kaelen", 16, 13), ("liora", 17, 13), ("elena", 16, 10),
    ]
    if tier >= 2:
        tier_heroes += [("garrick", 13, 14), ("torin", 20, 14), ("brennan", 15, 19)]
    if tier >= 3:
        tier_heroes += [("talia", 11, 13), ("vesper", 22, 13), ("mireille", 18, 17), ("seraphina", 16, 8)]
    if tier >= 4:
        tier_heroes += [("dante", 12, 10), ("fenris", 21, 10), ("cedric", 10, 16), ("aeliana", 23, 16)]
    for sid, hx, hy in tier_heroes:
        _paste_hero(canvas, sid, hx * tile_px, hy * tile_px, tile_px)

    # Distinct tier lighting progression:
    # T1 Ruined Keep (cool overcast weathered stone) -> T2 Rising Bastion (crisp daylight)
    # -> T3 Grand Citadel (Golden Dawn sunbeams) -> T4 White Bastion (Lantern Dusk twilight + 39+ light halos + fireflies!)
    if tier == 1:
        canvas = _multiply_rgb(canvas, 0.88, 0.90, 0.95)
        canvas = _apply_vignette(canvas, (16, 18, 28), 0.34)
    elif tier == 2:
        canvas = _multiply_rgb(canvas, 1.01, 1.00, 0.97, lift=(4, 3, 0))
        canvas = _apply_vignette(canvas, (22, 20, 26), 0.22)
    elif tier == 3:
        canvas = _render_fortress_golden_dawn(canvas)
    else:
        canvas = _render_fortress_lantern_dusk(canvas, bp, tile_px=tile_px)
    return canvas


def render_screen_06_castle_evolution() -> Path:
    """1920x1080 2x2 Quad Composite of Fortress Alabaster Tiers 1->4 + 8 Facility UI Pixel Emblems strip."""
    W, H = 1920, 1080
    sheet = Image.new("RGBA", (W, H), (12, 12, 20, 255))
    draw = ImageDraw.Draw(sheet)

    f_hdr = _load_font(28, bold=True, serif=True)
    f_hdr_sub = _load_font(14, bold=False)
    f_t_title = _load_font(20, bold=True, serif=True)
    f_t_pill = _load_font(12, bold=True)
    f_t_sec = _load_font(12, bold=True)
    f_t_body = _load_font(13, bold=False)
    f_t_stat = _load_font(13, bold=True)
    f_emb_hdr = _load_font(13, bold=True)
    f_emb_t = _load_font(13, bold=True)
    f_emb_s = _load_font(11, bold=False)

    # Top Studio Header (y=0..76)
    draw.rectangle([0, 0, W, 76], fill=(17, 16, 26, 255))
    draw.line([(0, 76), (W, 76)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, 72), (W, 72)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(draw, (0, 10, W, 44), "THE ASHEN BANNER  —  FORTRESS ALABASTER EVOLUTION (TIERS 1 → 4)", f_hdr, UI_TEXT_GOLD)
    _draw_centered_text(draw, (0, 46, W, 68), "Headquarters Progression Across 108 Stars of Destiny  •  Banners, Lanterns, Golden Urns, Allied Armada & Lantern Dusk Atmosphere", f_hdr_sub, UI_TEXT_MUTED)

    # 2x2 Quad Specs (each card: 922 x 418, tile_px=15 -> 510x360 crisp full courtyard map on left + 382px Tier Dossier on right)
    quads = [
        {
            "tier": 1,
            "title": "TIER 1  •  RUINED KEEP",
            "stars": "1 – 24 STARS",
            "atmo": "OVERCAST RECLAMATION",
            "accent": (176, 192, 214, 255),
            "pill_bg": (34, 38, 52, 240),
            "decor": "2 Banners  •  2 Lanterns  •  1 Skiff",
            "wings": "Courtyard, War Tent, Campfire Quarters",
            "facilities": "Inn Rest, 108-Star Tablet, Party Table, Quartermaster",
            "bonus": "Baseline Garrison  •  Free Courtyard Rest",
            "desc": "Weathered limestone island keep reclaimed from drakes as the first volunteers stitch the Ashen Banner.",
        },
        {
            "tier": 2,
            "title": "TIER 2  •  RISING BASTION",
            "stars": "25 – 54 STARS",
            "atmo": "CLEAR RIVER DAYLIGHT",
            "accent": (146, 224, 168, 255),
            "pill_bg": (24, 48, 36, 240),
            "decor": "6 Banners  •  6 Lanterns  •  2 Urns  •  2 Ships",
            "wings": "+ Great Hall, Alabaster Forge, Grand Kitchen, Rune Alcove",
            "facilities": "Forge Lv 1–10, Rune Sanctum, Cooking Showdowns, Library",
            "bonus": "Army +1 ATK / +1 DEF  •  5% Shop Discount  •  +5% XP",
            "desc": "Masons restore the white battlements and Great Hall while smiths, chefs, and merchants open terrace stalls.",
        },
        {
            "tier": 3,
            "title": "TIER 3  •  GRAND CITADEL",
            "stars": "55 – 84 STARS",
            "atmo": "GOLDEN DAWN SUNBEAMS",
            "accent": (255, 214, 112, 255),
            "pill_bg": (58, 40, 18, 240),
            "decor": "10 Banners  •  12 Lanterns  •  6 Urns  •  6 Ships",
            "wings": "+ Market Arcade, Silver-Weir Bathhouse, War Harbor",
            "facilities": "Trade Exchange, Master Forge Lv 1–13, Blinking Mirror, Spies",
            "bonus": "Army +2 ATK / +2 DEF  •  10% Discount  •  +10% XP",
            "desc": "Fortress Alabaster gleams across the Silver-Weir with gilded spires, market arcades, and a docked war fleet.",
        },
        {
            "tier": 4,
            "title": "TIER 4  •  WHITE BASTION — LANTERN DUSK",
            "stars": "85 – 108 STARS",
            "atmo": "TWILIGHT + 39 HALOS & 46 FIREFLIES",
            "accent": (255, 192, 86, 255),
            "pill_bg": (32, 26, 62, 240),
            "decor": "14 Banners  •  18 Lanterns  •  12 Urns  •  10 Ships",
            "wings": "+ Sovereign Docks & Gardens, Willow Terrace, Concert Hall",
            "facilities": "Mythril Apex Forge Lv 1–16, Sovereign Runes, 108-Star Resonance",
            "bonus": "Army +4 ATK / +4 DEF  •  15% Discount  •  +20% XP",
            "desc": "Radiant marble metropolis aglow under twilight lanterns and fireflies, forging the 108-Star miracle.",
        },
    ]

    card_w, card_h = 922, 412
    x_cols = [26, 972]
    y_rows = [90, 516]

    for idx, q in enumerate(quads):
        col = idx % 2
        row = idx // 2
        x0 = x_cols[col]
        y0 = y_rows[row]
        x1 = x0 + card_w
        y1 = y0 + card_h

        _draw_ui_panel(draw, (x0, y0, x1, y1), bg=(19, 18, 30, 255), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(98, 82, 46, 150))

        # Top header bar inside card
        _draw_text_safe(draw, (x0 + 16, y0 + 11), q["title"], f_t_title, q["accent"])
        # Star range pill top-right
        sp_txt = q["stars"]
        spw, _ = _measure_text_safe(draw, sp_txt, f_t_pill)
        draw.rounded_rectangle([x1 - spw - 32, y0 + 11, x1 - 14, y0 + 35], radius=5, fill=q["pill_bg"], outline=q["accent"], width=1)
        _draw_centered_text(draw, (x1 - spw - 32, y0 + 11, x1 - 14, y0 + 35), sp_txt, f_t_pill, q["accent"])

        # Crisp rendered Courtyard Map on left (510 x 360 @ tile_px=15)
        tier_im = _build_fortress_tier_image(q["tier"], tile_px=15)
        mx, my = x0 + 14, y0 + 42
        draw.rectangle([mx - 2, my - 2, mx + tier_im.width + 1, my + tier_im.height + 1], outline=q["accent"], width=2)
        sheet.paste(tier_im, (mx, my))

        # Right Tier Dossier column (x = mx + 522 .. x1 - 14, width ~368px)
        dx = mx + tier_im.width + 16
        d_max_w = x1 - 16 - dx

        # Atmosphere pill
        draw.rounded_rectangle([dx, my, x1 - 14, my + 28], radius=5, fill=q["pill_bg"], outline=q["accent"], width=1)
        _draw_centered_text(draw, (dx, my, x1 - 14, my + 28), q["atmo"], f_t_pill, q["accent"])

        # Narrative description
        dy = my + 38
        for dline in _wrap_text_safe(draw, q["desc"], f_t_body, d_max_w)[:3]:
            _draw_text_safe(draw, (dx, dy), dline, f_t_body, UI_TEXT_CREAM)
            dy += 19

        # Structured progression cards
        info_blocks = [
            ("COURTYARD PROPS", q["decor"], q["accent"]),
            ("UNLOCKED WINGS", q["wings"], UI_TEXT_CREAM),
            ("KEY FACILITIES", q["facilities"], (176, 224, 255, 255)),
            ("GARRISON MORALE", q["bonus"], (132, 236, 158, 255)),
        ]
        by = my + 106
        for b_hdr, b_val, b_col in info_blocks:
            draw.rounded_rectangle([dx, by, x1 - 14, by + 56], radius=5, fill=(26, 25, 40, 245), outline=(72, 64, 52, 220), width=1)
            _draw_text_safe(draw, (dx + 10, by + 6), b_hdr, f_t_sec, UI_TEXT_GOLD)
            v_lines = _wrap_text_safe(draw, b_val, f_t_stat, d_max_w - 20)
            vy = by + 23
            for vl in v_lines[:2]:
                _draw_text_safe(draw, (dx + 10, vy), _truncate_safe(draw, vl, f_t_stat, d_max_w - 20), f_t_stat, b_col)
                vy += 15
            by += 64

    # Bottom Strip: 8 Bespoke Facility UI Pixel Emblems (y=942..1068, x=26..1894)
    strip_box = (26, 942, 1894, 1068)
    _draw_ui_panel(draw, strip_box, bg=(18, 17, 29, 255), border=UI_BORDER_GOLD, radius=8, border_w=2)
    _draw_text_safe(draw, (42, 950), "FORTRESS ALABASTER FACILITIES & MINI-GAMES  •  8 BESPOKE RETRO DIFFUSION PIXEL EMBLEMS", f_emb_hdr, UI_TEXT_GOLD)

    emblems = [
        ("icon_forge_hammer.png", "Apex Forge", "Lv 1–16 Weapons"),
        ("icon_alchemy_flask.png", "Alchemy Lab", "Potions & Crafting"),
        ("icon_fishing_koi.png", "Silver-Weir Pier", "Fishing Mini-Game"),
        ("icon_card_banner.png", "Banner Tactica", "Tabletop Card Game"),
        ("icon_theater_masks.png", "Grand Theater", "108-Star Plays"),
        ("icon_bounty_skull.png", "Bounty Board", "Monster Hunts"),
        ("icon_suggestion_letter.png", "Suggestion Box", "Castle Petitions"),
        ("icon_medal_starlight.png", "Hall of Medals", "108-Star Honors"),
    ]
    n_emb = len(emblems)
    e_gap = 10
    e_x0 = 40
    e_w = (1840 - e_gap * (n_emb - 1)) // n_emb  # ~221px each
    e_y0, e_y1 = 974, 1054
    for i, (fname, etitle, esub) in enumerate(emblems):
        ex0 = e_x0 + i * (e_w + e_gap)
        ex1 = ex0 + e_w
        draw.rounded_rectangle([ex0, e_y0, ex1, e_y1], radius=6, fill=(28, 25, 42, 245), outline=(146, 118, 58, 220), width=1)
        ic_p = ART / "ui" / fname
        if ic_p.exists():
            ic_im = Image.open(ic_p).convert("RGBA").resize((52, 52), Image.Resampling.NEAREST)
            draw.rounded_rectangle([ex0 + 9, e_y0 + 13, ex0 + 65, e_y0 + 69], radius=5, fill=(16, 14, 24, 255), outline=UI_BORDER_GOLD, width=1)
            sheet.alpha_composite(ic_im, (ex0 + 11, e_y0 + 15))
        _draw_text_safe(draw, (ex0 + 74, e_y0 + 21), etitle, f_emb_t, UI_TEXT_GOLD)
        _draw_text_safe(draw, (ex0 + 74, e_y0 + 43), esub, f_emb_s, UI_TEXT_CREAM)

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_06_castle_evolution_1920x1080.png"
    sheet.save(out, optimize=True)
    return out


def _draw_pill_badge(
    draw: ImageDraw.ImageDraw,
    x: int,
    y: int,
    text: str,
    font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
    fg: tuple[int, int, int, int],
    bg: tuple[int, int, int, int],
    border: tuple[int, int, int, int],
    pad_x: int = 8,
    height: int = 22,
    icon_img: Image.Image | None = None,
    target_canvas: Image.Image | None = None,
    icon_sz: int = 16,
    radius: int = 5,
) -> int:
    """Draw a compact rounded badge pill with optional crisp pixel icon; returns total pill width."""
    tw, _ = _measure_text_safe(draw, text, font)
    ic_w = (icon_sz + 4) if (icon_img is not None and target_canvas is not None) else 0
    pw = pad_x * 2 + ic_w + tw
    draw.rounded_rectangle([x, y, x + pw, y + height], radius=radius, fill=bg, outline=border, width=1)
    tx = x + pad_x
    if icon_img is not None and target_canvas is not None:
        ic_r = icon_img.resize((icon_sz, icon_sz), Image.Resampling.NEAREST)
        target_canvas.alpha_composite(ic_r, (tx, y + (height - icon_sz) // 2))
        tx += icon_sz + 4
    _, th = _measure_text_safe(draw, text, font)
    _draw_text_safe(draw, (tx, y + (height - th) // 2 - 1), text, font, fg)
    return pw


def _draw_ivory_die(
    canvas: Image.Image,
    draw: ImageDraw.ImageDraw,
    x: int,
    y: int,
    size: int,
    value: int,
    glow: bool = False,
) -> None:
    """Draw a sculpted 3D carved ivory die with ruby (1) / ebony-gold pips for Chinchirorin."""
    if glow:
        gl = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        ImageDraw.Draw(gl).rounded_rectangle([x - 6, y - 6, x + size + 6, y + size + 6], radius=14, fill=(255, 206, 86, 98))
        canvas.alpha_composite(gl.filter(ImageFilter.GaussianBlur(radius=6)))
    # Drop shadow on oak bowl
    draw.rounded_rectangle([x + 3, y + 4, x + size + 3, y + size + 4], radius=max(6, size // 6), fill=(16, 8, 4, 175))
    # Ivory body with warm bevel
    r = max(6, size // 6)
    draw.rounded_rectangle(
        [x, y, x + size, y + size],
        radius=r,
        fill=(248, 240, 222, 255),
        outline=(255, 214, 102, 255) if glow else (196, 178, 146, 255),
        width=2,
    )
    draw.rounded_rectangle(
        [x + 3, y + 3, x + size - 3, y + size - 3],
        radius=max(4, r - 2),
        fill=(242, 232, 208, 255),
        outline=(255, 252, 242, 200),
        width=1,
    )
    # Recessed dimple pips
    pip_coords = {
        1: [(0.50, 0.50)],
        2: [(0.28, 0.28), (0.72, 0.72)],
        3: [(0.26, 0.26), (0.50, 0.50), (0.74, 0.74)],
        4: [(0.28, 0.28), (0.72, 0.28), (0.28, 0.72), (0.72, 0.72)],
        5: [(0.27, 0.27), (0.73, 0.27), (0.50, 0.50), (0.27, 0.73), (0.73, 0.73)],
        6: [(0.28, 0.24), (0.72, 0.24), (0.28, 0.50), (0.72, 0.50), (0.28, 0.76), (0.72, 0.76)],
    }.get(value, [(0.50, 0.50)])
    pr = max(4, int(size * (0.145 if value == 1 else 0.088)))
    p_fill = (196, 30, 44, 255) if value in (1, 4) else (32, 26, 38, 255)
    p_hi = (248, 128, 122, 200) if value in (1, 4) else (92, 84, 104, 180)
    for fx, fy in pip_coords:
        px = int(round(x + size * fx))
        py = int(round(y + size * fy))
        draw.ellipse([px - pr, py - pr, px + pr, py + pr], fill=p_fill, outline=(96, 16, 22, 255) if value in (1, 4) else (16, 14, 22, 255), width=1)
        hr = max(1, pr // 3)
        draw.ellipse([px - pr // 2, py - pr // 2, px - pr // 2 + hr, py - pr // 2 + hr], fill=p_hi)


# ------------------------------------------------------------------------------
# SCREEN 07: FULL-SCREEN PAUSE MENU — 6-HERO PARTY & RICH SAVE-SLOT CARD (1280x720)
# ------------------------------------------------------------------------------
def render_screen_07_pause_party_save() -> Path:
    """Faithful 1280x720 PauseMenu.gd render: _frame 1200x688 at (40,16), 10-tab nav rail,
    6-Hero Party Grid with Star Bio Quick-Peek & Elemental Tempers, and Rich 6-Hero Save-Slot Card."""
    W, H = 1280, 720
    # Soft darkened Fortress Alabaster Tier 4 Courtyard backdrop behind PauseMenu scrim
    fort_bg = _build_fortress_tier_image(4, tile_px=40)
    bg = ImageOps.fit(fort_bg, (W, H), method=Image.Resampling.LANCZOS)
    bg = bg.filter(ImageFilter.GaussianBlur(radius=2.2))
    # Exact PauseMenu.gd:82 Color(0.03, 0.02, 0.05, 0.82) backdrop dimmer
    bg.alpha_composite(Image.new("RGBA", (W, H), (8, 5, 13, 209)))

    ui = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(ui)

    # Exact PauseMenu.gd:85-92 outer _frame: 1200x688 at (40, 16) -> (40, 16, 1240, 704)
    frame_box = (40, 16, 1240, 704)
    _draw_ui_panel(draw, frame_box, bg=(18, 16, 29, 246), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(116, 95, 50, 145))

    # Fonts
    f_brand = _load_font(17, bold=True, serif=True)
    f_nav = _load_font(13, bold=True)
    f_nav_hint = _load_font(11, bold=False)
    f_nav_sum = _load_font(11, bold=True)
    f_foot_btn = _load_font(13, bold=True)
    f_pane_hdr = _load_font(21, bold=True, serif=True)
    f_pane_sub = _load_font(12, bold=False)
    f_act_btn = _load_font(12, bold=True)
    f_row_hdr = _load_font(12, bold=True)
    f_hero_n = _load_font(14, bold=True)
    f_hero_lv = _load_font(12, bold=True)
    f_bio = _load_font(11, bold=False)
    f_stat = _load_font(11, bold=True)
    f_stat_dim = _load_font(11, bold=False)
    f_pill = _load_font(10, bold=True)
    f_save_hdr = _load_font(11, bold=True)
    f_save_t = _load_font(14, bold=True)
    f_save_meta = _load_font(12, bold=True)
    f_save_sub = _load_font(11, bold=False)

    # --- LEFT NAV RAIL (x=54..290, width=236px, exact PauseMenu.gd:100) ---
    nx0, nx1 = 54, 290
    _draw_centered_text(draw, (nx0, 26, nx1, 50), "THE ASHEN BANNER", f_brand, UI_TEXT_GOLD)
    draw.line([(nx0 + 6, 54), (nx1 - 6, 54)], fill=(128, 104, 54, 185), width=1)

    nav_tabs = [
        ("party", "▸  Party & Formation", True),
        ("equipment", "Equipment", False),
        ("compendium", "Unites & Runes", False),
        ("chronicle", "Chronicle & Goals", False),
        ("side_quests", "Side Quests (24)", False),
        ("stars", "108 Stars Tablet", False),
        ("items", "Convoy Inventory", False),
        ("world_map", "World Map Travel", False),
        ("save", "Save / Load (12)", False),
        ("settings", "Settings", False),
    ]
    ny = 62
    for tkey, tlbl, is_act in nav_tabs:
        st = "hover" if is_act else "normal"
        acc = UI_GOLD_GLOW if is_act else (142, 118, 66, 210)
        bg_ov = (78, 28, 42, 248) if is_act else (28, 24, 42, 232)
        _draw_ui_button(draw, (nx0, ny, nx1, ny + 32), tlbl, f_nav, state=st, accent=acc, radius=5, bg_override=bg_ov, align="left", pad_x=11)
        if tkey == "save":
            # Subtle indicator badge showing live Save Preview strip below
            _draw_pill_badge(draw, nx1 - 54, ny + 6, "CARD", _load_font(9, bold=True), UI_TEXT_GOLD, (46, 36, 18, 235), UI_BORDER_GOLD, pad_x=5, height=19, radius=4)
        ny += 36

    # Spacer + Nav Hints & Compact Chronicle Summary (y=432..646)
    _draw_centered_text(draw, (nx0, 558, nx1, 574), "[Q/E] or [L1/R1]: Switch Tabs", f_nav_hint, (194, 219, 245, 235))
    _draw_ui_panel(draw, (nx0, 579, nx1, 646), bg=(24, 21, 36, 238), border=(112, 92, 52, 210), radius=5, border_w=1)
    _draw_text_safe(draw, (nx0 + 10, 586), "Fortress Alabaster  •  Tier 4", f_nav_sum, UI_TEXT_GOLD)
    _draw_text_safe(draw, (nx0 + 10, 605), "108/108 Stars  •  48,250 Potch", f_nav_hint, UI_TEXT_CREAM)
    _draw_text_safe(draw, (nx0 + 10, 623), "♛ NG+", f_nav_sum, (255, 226, 108, 255))
    _draw_text_safe(draw, (nx0 + 58, 623), "•  Tactician  •  24:41", f_nav_sum, (168, 238, 184, 255))

    # Bottom Side-by-Side Footer Buttons: Title + Close [Esc] (115x34 each, gap=6px, exact PauseMenu.gd:149-170)
    _draw_ui_button(draw, (nx0, 654, nx0 + 115, 688), "Title", f_foot_btn, state="normal", accent=UI_BORDER_CRIMSON, radius=5, bg_override=(42, 20, 30, 244))
    _draw_ui_button(draw, (nx0 + 121, 654, nx1, 688), "Close [Esc]", f_foot_btn, state="normal", accent=UI_BORDER_CRIMSON, radius=5, bg_override=(42, 20, 30, 244))

    # Subtle vertical separator between Nav Rail and Content Pane
    draw.line([(300, 28), (300, 692)], fill=(96, 80, 48, 165), width=1)

    # --- RIGHT CONTENT PANE (x=312..1226, width=914px) ---
    rx0, rx1 = 312, 1226
    _draw_text_safe(draw, (rx0, 26), "Party & Formation", f_pane_hdr, UI_TEXT_GOLD)
    _draw_text_safe(draw, (rx0, 51), "Front Row (S/M-Range)  •  Back Row (M/L-Range)  •  Active 6-Hero Squad", f_pane_sub, UI_TEXT_MUTED)

    # Top-Right Action Buttons: Preset I + Auto-Build + Highlighted "✦ Field Heal Party"
    _draw_ui_button(draw, (rx1 - 364, 28, rx1 - 280, 60), "Preset I ★", f_act_btn, state="normal", accent=UI_BORDER_GOLD, radius=5, bg_override=(34, 30, 50, 240))
    _draw_ui_button(draw, (rx1 - 272, 28, rx1 - 178, 60), "Auto-Build", f_act_btn, state="normal", accent=(116, 196, 242, 255), radius=5, bg_override=(24, 34, 52, 240))
    # Radiant emerald-gold Field Heal Party button
    _draw_ui_button(draw, (rx1 - 170, 28, rx1, 60), "✦ Field Heal Party", f_act_btn, state="hover", accent=(98, 228, 142, 255), radius=5, bg_override=(20, 66, 44, 248))

    # Row Headers above 2-Column x 3-Row 6-Hero Party Grid
    col_w = 450
    col_gap = 14
    col_xs = [rx0, rx0 + col_w + col_gap]
    _draw_text_safe(draw, (col_xs[0] + 2, 72), "FRONT ROW  •  VANGUARD (S / M-RANGE)", f_row_hdr, UI_TEXT_GOLD)
    _draw_text_safe(draw, (col_xs[1] + 2, 72), "BACK ROW  •  ARCANA & SUPPORT (M / L-RANGE)", f_row_hdr, (168, 214, 252, 255))

    # Cache real 64x64 Elemental Seal icons for Wpn Lv.16 Temper pills
    elem_icons: dict[str, Image.Image] = {}
    for ek in ("fire", "ice", "wind", "earth", "radiant"):
        ep = ART / "ui" / f"icon_elem_{ek}.png"
        if ep.exists():
            elem_icons[ek] = Image.open(ep).convert("RGBA")

    party_cards = [
        # Front Row (col 0)
        {
            "slot": "F1", "col": 0, "row": 0, "id": "kaelen", "name": "Kaelen Vance", "lv": 60, "rng": "S",
            "bio": "#001 Heavenly Hearth Star — Bearer of the Hearth-Ember",
            "hp": 1680, "max_hp": 1680, "mp": "9/7/5/3", "stats": "STR 142  DEF 118  MAG 96  SPD 84",
            "bonded": True, "wpn_lv": 16, "temper": "Ember", "elem": "fire",
            "t_col": (255, 148, 92, 255), "t_bg": (64, 24, 18, 242), "unites": 4,
        },
        {
            "slot": "F2", "col": 0, "row": 1, "id": "garrick", "name": "Garrick Thorne", "lv": 59, "rng": "S",
            "bio": "#004 Heavenly Bastion Star — The Iron-Scarred Lion",
            "hp": 1820, "max_hp": 1950, "mp": "6/4/2/0", "stats": "STR 154  DEF 146  MAG 52  SPD 62",
            "bonded": True, "wpn_lv": 16, "temper": "Ironclad", "elem": "earth",
            "t_col": (198, 214, 236, 255), "t_bg": (34, 42, 56, 242), "unites": 3,
        },
        {
            "slot": "F3", "col": 0, "row": 2, "id": "torin", "name": "Torin Ironbrow", "lv": 58, "rng": "S",
            "bio": "#008 Heavenly Forge Star — Master of the Ember Anvil",
            "hp": 1590, "max_hp": 1760, "mp": "7/5/3/1", "stats": "STR 148  DEF 138  MAG 64  SPD 54",
            "bonded": True, "wpn_lv": 16, "temper": "Ember", "elem": "fire",
            "t_col": (255, 148, 92, 255), "t_bg": (64, 24, 18, 242), "unites": 2,
        },
        # Back Row (col 1)
        {
            "slot": "B1", "col": 1, "row": 0, "id": "liora", "name": "Liora Vance", "lv": 59, "rng": "M",
            "bio": "#003 Heavenly Dawn Star — Spear of Greenhollow",
            "hp": 1310, "max_hp": 1440, "mp": "9/8/5/3", "stats": "STR 124  DEF 104  MAG 118  SPD 76",
            "bonded": True, "wpn_lv": 16, "temper": "Gale", "elem": "wind",
            "t_col": (106, 236, 164, 255), "t_bg": (18, 56, 38, 242), "unites": 4,
        },
        {
            "slot": "B2", "col": 1, "row": 1, "id": "elena", "name": "Elena Maris", "lv": 58, "rng": "M",
            "bio": "#002 Heavenly Stratagem Star — Architect of Silver River",
            "hp": 1180, "max_hp": 1280, "mp": "9/9/7/5", "stats": "STR 78   DEF 96   MAG 152  SPD 70",
            "bonded": True, "wpn_lv": 16, "temper": "Frost", "elem": "ice",
            "t_col": (118, 218, 255, 255), "t_bg": (18, 46, 72, 242), "unites": 3,
        },
        {
            "slot": "B3", "col": 1, "row": 2, "id": "seraphina", "name": "Seraphina Dusk", "lv": 59, "rng": "L",
            "bio": "#009 Heavenly Arcane Star — Keeper of Fractured Seals",
            "hp": 1120, "max_hp": 1240, "mp": "9/9/8/6", "stats": "STR 68   DEF 88   MAG 164  SPD 74",
            "bonded": True, "wpn_lv": 16, "temper": "Starlight", "elem": "radiant",
            "t_col": (240, 206, 255, 255), "t_bg": (56, 32, 74, 242), "unites": 3,
        },
    ]

    card_h = 132
    card_vgap = 9
    grid_y0 = 92
    for hc in party_cards:
        cx0 = col_xs[hc["col"]]
        cy0 = grid_y0 + hc["row"] * (card_h + card_vgap)
        cx1 = cx0 + col_w
        cy1 = cy0 + card_h
        is_lead = hc["id"] == "kaelen"
        _draw_ui_panel(
            draw,
            (cx0, cy0, cx1, cy1),
            bg=(34, 28, 48, 242) if is_lead else (26, 22, 38, 236),
            border=UI_GOLD_GLOW if is_lead else (178, 146, 74, 235),
            radius=6,
            border_w=2,
        )
        # Left Nano Banana 3 portrait (82x82) + Slot Badge + Swap mini-button
        pt = _load_portrait(hc["id"], (82, 82))
        px0, py0 = cx0 + 10, cy0 + 10
        if pt is not None:
            ui.alpha_composite(pt, (px0, py0))
            draw.rectangle([px0, py0, px0 + 82, py0 + 82], outline=UI_BORDER_GOLD, width=2)
        # Slot tag overlay top-left of portrait
        draw.rounded_rectangle([px0 + 2, py0 + 2, px0 + 28, py0 + 18], radius=3, fill=(14, 12, 22, 226), outline=UI_BORDER_GOLD, width=1)
        _draw_centered_text(draw, (px0 + 2, py0 + 2, px0 + 28, py0 + 18), hc["slot"], _load_font(10, bold=True), UI_TEXT_GOLD)
        # Compact Swap button cleanly beneath portrait
        _draw_ui_button(draw, (px0, py0 + 88, px0 + 82, cy1 - 8), "Swap Star", _load_font(10, bold=True), state="normal", accent=(148, 124, 68, 215), radius=4, bg_override=(34, 29, 48, 235))

        # Right hero telemetry block (tx = cx0 + 104 .. cx1 - 10, width=336px)
        tx = cx0 + 104
        t_max_w = cx1 - 10 - tx
        # Line 1: Name + Lv / Range right-aligned
        lv_str = f"Lv.{hc['lv']}  [{hc['rng']}-Rng]"
        lvw, _ = _measure_text_safe(draw, lv_str, f_hero_lv)
        _draw_text_safe(draw, (tx, cy0 + 8), _truncate_safe(draw, hc["name"], f_hero_n, t_max_w - lvw - 10), f_hero_n, UI_TEXT_GOLD)
        _draw_text_safe(draw, (cx1 - 10 - lvw, cy0 + 10), lv_str, f_hero_lv, UI_TEXT_CREAM)

        # Line 2: Star # & Constellation Bio Quick-Peek
        _draw_text_safe(draw, (tx, cy0 + 29), _truncate_safe(draw, hc["bio"], f_bio, t_max_w), f_bio, (182, 216, 248, 245))

        # Line 3: HP bar + HP numeric + Rune MP
        hp_ratio = hc["hp"] / float(hc["max_hp"])
        _draw_hp_bar(draw, (tx, cy0 + 49, tx + 132, cy0 + 58), hp_ratio)
        _draw_text_safe(draw, (tx + 140, cy0 + 46), f"HP {hc['hp']}/{hc['max_hp']}", f_stat, UI_HP_GREEN if hp_ratio > 0.6 else UI_HP_WARN)
        mp_str = f"MP {hc['mp']}"
        mpw, _ = _measure_text_safe(draw, mp_str, f_stat_dim)
        _draw_text_safe(draw, (cx1 - 10 - mpw, cy0 + 46), mp_str, f_stat_dim, (156, 212, 255, 255))

        # Line 4: Combat stats
        _draw_text_safe(draw, (tx, cy0 + 67), hc["stats"], f_stat_dim, UI_TEXT_MUTED)

        # Line 5: Compact Badge Pills — ★ Bonded + Wpn Lv.16 Elemental Temper icon + Unites
        pill_x = tx
        pill_y = cy0 + 92
        pill_x += _draw_pill_badge(
            draw, pill_x, pill_y, "★ Bonded", f_pill, UI_TEXT_GOLD, (56, 40, 16, 242), UI_BORDER_GOLD, pad_x=7, height=24
        ) + 6
        pill_x += _draw_pill_badge(
            draw,
            pill_x,
            pill_y,
            f"Wpn Lv.{hc['wpn_lv']} {hc['temper']}",
            f_pill,
            hc["t_col"],
            hc["t_bg"],
            hc["t_col"],
            pad_x=6,
            height=24,
            icon_img=elem_icons.get(hc["elem"]),
            target_canvas=ui,
            icon_sz=16,
        ) + 6
        _draw_pill_badge(
            draw,
            pill_x,
            pill_y,
            f"⚔ {hc['unites']} Unites",
            f_pill,
            (132, 236, 162, 255),
            (18, 48, 30, 240),
            (84, 198, 120, 230),
            pad_x=6,
            height=24,
        )

    # --- LOWER PREVIEW STRIP: RICH 6-HERO SAVE-SLOT CARD (y=518..690) ---
    sy_hdr = 518
    _draw_text_safe(draw, (rx0 + 2, sy_hdr), "CHRONICLE SAVE / LOAD PREVIEW  •  RICH 6-HERO SAVE-SLOT CARD", f_save_hdr, UI_TEXT_GOLD)
    r_sub = "Autosave + 12 Slots  •  NG+ & Telemetry Badges"
    rsw, _ = _measure_text_safe(draw, r_sub, f_save_sub)
    _draw_text_safe(draw, (rx1 - rsw, sy_hdr), r_sub, f_save_sub, UI_TEXT_MUTED)

    sc_box = (rx0, 538, rx1, 688)
    # Golden NG+ glowing card border (matches PauseMenu.gd:3339!)
    _draw_ui_panel(draw, sc_box, bg=(25, 21, 38, 246), border=(255, 219, 92, 255), radius=7, border_w=2, inner_border=(156, 126, 54, 165))

    # Save Card Row 1: Slot Title + Tactician + ♛ NG+ badges
    _draw_text_safe(draw, (rx0 + 14, 549), "[SLOT 01]  Ch. 18: Dawn of the Ashen Banner  —  Fortress Alabaster", f_save_t, UI_TEXT_GOLD)
    # Right-aligned NG+ & Tactician pills
    ng_w = _measure_text_safe(draw, "♛ NG+", f_pill)[0] + 18
    tac_w = _measure_text_safe(draw, "Tactician", f_pill)[0] + 18
    _draw_pill_badge(draw, rx1 - 14 - ng_w, 547, "♛ NG+", f_pill, (255, 228, 108, 255), (68, 48, 14, 248), (255, 218, 86, 255), pad_x=9, height=23)
    _draw_pill_badge(draw, rx1 - 20 - ng_w - tac_w, 547, "Tactician", f_pill, (255, 168, 148, 255), (66, 22, 28, 246), (232, 92, 86, 255), pad_x=9, height=23)

    # Save Card Row 2: 6 Miniature Hero Portraits + Telemetry Pills + Overwrite/Load buttons
    mini_x = rx0 + 14
    mini_y = 582
    mini_sz = 46
    for hc in party_cards:
        mp = _load_portrait(hc["id"], (mini_sz, mini_sz))
        if mp is not None:
            ui.alpha_composite(mp, (mini_x, mini_y))
        draw.rounded_rectangle([mini_x - 1, mini_y - 1, mini_x + mini_sz, mini_y + mini_sz], radius=4, outline=UI_BORDER_GOLD, width=2)
        mini_x += mini_sz + 6

    # Telemetry badges to the right of the 6 portraits (x=638..1056)
    tel_x = mini_x + 12
    tel_x_cur = tel_x
    tel_x_cur += _draw_pill_badge(draw, tel_x_cur, 583, "★ 108/108 Stars", f_pill, UI_TEXT_GOLD, (54, 40, 16, 242), UI_BORDER_GOLD, pad_x=8, height=23) + 6
    tel_x_cur += _draw_pill_badge(draw, tel_x_cur, 583, "Fortress T4", f_pill, (148, 232, 176, 255), (18, 50, 32, 242), (88, 204, 126, 240), pad_x=8, height=23) + 6
    tel_x_cur += _draw_pill_badge(draw, tel_x_cur, 583, "24:41", f_pill, (168, 218, 255, 255), (20, 38, 60, 242), (108, 186, 245, 240), pad_x=8, height=23) + 6
    _draw_pill_badge(draw, tel_x_cur, 583, "48,250 Potch", f_pill, UI_TEXT_CREAM, (36, 30, 50, 242), (142, 118, 66, 230), pad_x=8, height=23)

    _draw_text_safe(draw, (tel_x, 613), "True Ending Ready  •  8/8 Wars Won  •  24/24 Side Quests  •  Saved Dec 14", f_save_sub, UI_TEXT_CREAM)

    # Save / Load action buttons on right of card
    _draw_ui_button(draw, (rx1 - 160, 584, rx1 - 80, 622), "Overwrite", f_act_btn, state="normal", accent=UI_BORDER_GOLD, radius=5, bg_override=(40, 32, 54, 244))
    _draw_ui_button(draw, (rx1 - 74, 584, rx1 - 14, 622), "Load", f_act_btn, state="normal", accent=(115, 209, 255, 255), radius=5, bg_override=(24, 42, 66, 244))

    # Divider + compact Autosave footer strip inside Save Card (y=642..680)
    draw.line([(rx0 + 14, 642), (rx1 - 14, 642)], fill=(104, 88, 54, 155), width=1)
    _draw_text_safe(draw, (rx0 + 14, 653), "[AUTOSAVE]  Fortress Alabaster Courtyard  •  108/108 Stars  •  Fortress T4  •  24:38  •  Tactician  •  ♛ NG+", f_save_sub, UI_TEXT_MUTED)
    es_w = _measure_text_safe(draw, "10 Empty Slots", f_pill)[0] + 16
    _draw_pill_badge(draw, rx1 - 14 - es_w, 650, "10 Empty Slots", f_pill, (210, 206, 222, 245), (34, 30, 48, 235), (124, 114, 142, 225), pad_x=8, height=22)

    bg.alpha_composite(ui)
    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_07_pause_party_save_1280x720.png"
    bg.save(out, optimize=True)
    return out


# ------------------------------------------------------------------------------
# SCREEN 08: FORTRESS ALABASTER FACILITIES 2x2 QUAD SHOWCASE (1920x1080)
# ------------------------------------------------------------------------------
def render_screen_08_fortress_facilities() -> Path:
    """1920x1080 2x2 Quad Showcase of 4 Signature Fortress Alabaster Facilities & Mini-Games:
    TL: Alabaster Blacksmith Forge (Torin + Lv.16 Masterwork + 5 Elemental Seal Tempers)
    TR: Crown-Dice Chinchirorin Bowl (High-Roller Seraphina + Triple Ones 5x GRAND JACKPOT!)
    BL: Banner & Crown 3x3 Tabletop Card Game (icon_card_banner + directional ranks + captures)
    BR: Clara Meridian's 7-Region Political Atlas (live 108/108 Stars, 24/24 Quests, 11/11 Puzzles + Trade Arbitrage)."""
    W, H = 1920, 1080
    sheet = Image.new("RGBA", (W, H), (11, 11, 19, 255))
    draw = ImageDraw.Draw(sheet)

    # Fonts
    f_hdr = _load_font(28, bold=True, serif=True)
    f_hdr_sub = _load_font(14, bold=False)
    f_q_title = _load_font(20, bold=True, serif=True)
    f_q_sub = _load_font(13, bold=False)
    f_sec = _load_font(12, bold=True)
    f_body = _load_font(13, bold=False)
    f_body_b = _load_font(13, bold=True)
    f_big = _load_font(18, bold=True, serif=True)
    f_small = _load_font(11, bold=False)
    f_small_b = _load_font(11, bold=True)
    f_tiny = _load_font(10, bold=True)
    f_rank = _load_font(12, bold=True)

    # Top Studio Header (y=0..76)
    draw.rectangle([0, 0, W, 76], fill=(17, 16, 26, 255))
    draw.line([(0, 76), (W, 76)], fill=UI_BORDER_GOLD, width=2)
    draw.line([(0, 72), (W, 72)], fill=(122, 96, 48, 200), width=1)
    _draw_centered_text(draw, (0, 10, W, 44), "THE ASHEN BANNER  —  FORTRESS ALABASTER FACILITIES & MINI-GAMES", f_hdr, UI_TEXT_GOLD)
    _draw_centered_text(
        draw,
        (0, 46, W, 68),
        "Alabaster Masterwork Forge  •  Crown-Dice Chinchirorin Bowl  •  Banner & Crown 3×3 Card Duel  •  Clara Meridian's 7-Region Political Atlas",
        f_hdr_sub,
        UI_TEXT_MUTED,
    )

    # Quad bounding boxes (2x2 grid with crisp gutters)
    q_tl = (24, 92, 950, 574)     # 926 x 482
    q_tr = (970, 92, 1896, 574)   # 926 x 482
    q_bl = (24, 590, 950, 1064)   # 926 x 474
    q_br = (970, 590, 1896, 1064) # 926 x 474

    # =========================================================================
    # QUAD 1 (TOP-LEFT): ALABASTER BLACKSMITH FORGE
    # =========================================================================
    _draw_ui_panel(draw, q_tl, bg=(19, 17, 29, 255), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(112, 86, 46, 155))
    x0, y0, x1, y1 = q_tl

    # Header bar with real icon_forge_hammer.png + Torin Ironbrow portrait
    draw.rounded_rectangle([x0 + 10, y0 + 10, x1 - 10, y0 + 78], radius=6, fill=(32, 22, 28, 246), outline=(182, 126, 62, 210), width=1)
    fh_p = ART / "ui" / "icon_forge_hammer.png"
    if fh_p.exists():
        draw.rounded_rectangle([x0 + 18, y0 + 17, x0 + 72, y0 + 71], radius=6, fill=(18, 14, 22, 255), outline=UI_BORDER_GOLD, width=2)
        sheet.alpha_composite(Image.open(fh_p).convert("RGBA").resize((48, 48), Image.Resampling.NEAREST), (x0 + 21, y0 + 20))
    tp = _load_portrait("torin", (54, 54))
    if tp is not None:
        sheet.alpha_composite(tp, (x0 + 82, y0 + 17))
        draw.rectangle([x0 + 82, y0 + 17, x0 + 136, y0 + 71], outline=UI_BORDER_GOLD, width=2)
    _draw_text_safe(draw, (x0 + 148, y0 + 19), "ALABASTER BLACKSMITH FORGE", f_q_title, UI_TEXT_GOLD)
    _draw_text_safe(draw, (x0 + 148, y0 + 46), "Master Smith Torin Ironbrow (#008)  •  Mythril Apex Hammer (Lv.1–16)", f_q_sub, UI_TEXT_CREAM)
    potch_pw = _measure_text_safe(draw, "48,250 Potch", f_small_b)[0] + 20
    _draw_pill_badge(draw, x1 - 20 - potch_pw, y0 + 30, "48,250 Potch", f_small_b, UI_TEXT_GOLD, (52, 36, 16, 245), UI_BORDER_GOLD, pad_x=10, height=26)

    # Active Weapon Masterwork Card (Kaelen Vance — Ashwood Twin Tonfas Lv.16)
    wc_box = (x0 + 14, y0 + 88, x1 - 14, y0 + 214)
    _draw_ui_panel(draw, wc_box, bg=(28, 23, 38, 246), border=(246, 198, 92, 245), radius=6, border_w=2)
    kp = _load_portrait("kaelen", (92, 92))
    if kp is not None:
        sheet.alpha_composite(kp, (wc_box[0] + 14, wc_box[1] + 17))
        draw.rectangle([wc_box[0] + 14, wc_box[1] + 17, wc_box[0] + 106, wc_box[1] + 109], outline=UI_GOLD_GLOW, width=2)

    wx = wc_box[0] + 120
    _draw_text_safe(draw, (wx, wc_box[1] + 12), "Kaelen Vance  —  Ashwood Twin Tonfas", f_big, UI_TEXT_GOLD)
    max_pw = _measure_text_safe(draw, "★ MAX LV.16", f_small_b)[0] + 20
    _draw_pill_badge(draw, wc_box[2] - 14 - max_pw, wc_box[1] + 13, "★ MAX LV.16", f_small_b, (255, 232, 128, 255), (68, 44, 14, 248), UI_GOLD_GLOW, pad_x=10, height=25)
    _draw_text_safe(draw, (wx, wc_box[1] + 40), "Mythril Apex Masterwork  •  Weapon ATK +64  •  Starlight-Gilded (+4 ATK / +4 MAG / +4 LCK)", f_body, (238, 224, 252, 255))

    # 16-Pip Masterwork Forge Gauge
    pip_x = wx
    pip_y = wc_box[1] + 66
    pip_w = 33
    for lv_i in range(16):
        pcol = (255, 206, 78, 255) if lv_i < 12 else (216, 168, 255, 255)
        draw.rounded_rectangle([pip_x, pip_y, pip_x + pip_w, pip_y + 14], radius=3, fill=pcol, outline=(72, 52, 24, 255), width=1)
        pip_x += pip_w + 4
    _draw_text_safe(draw, (pip_x + 10, pip_y - 1), "16 / 16", f_body_b, UI_TEXT_GOLD)
    _draw_text_safe(draw, (wx, wc_box[1] + 92), "Active Infusion: Starlight-Gilded Filigree (Lv.12+ Tier)  •  Zero Sharpen Failure Risk", f_small, (162, 232, 184, 255))

    # 5 Elemental Seal Weapon Tempers Section
    _draw_text_safe(draw, (x0 + 18, y0 + 226), "5 ELEMENTAL SEAL WEAPON TEMPERS  •  LV.5+ (800 POTCH)  |  STARLIGHT LV.12+ (2,400 POTCH)", f_sec, UI_TEXT_GOLD)
    tempers = [
        ("icon_elem_fire.png", "Ember", "+6 ATK", "800 Potch", (255, 118, 82, 255), (56, 22, 18, 245), False),
        ("icon_elem_ice.png", "Frost", "+6 MAG", "800 Potch", (108, 214, 255, 255), (18, 42, 64, 245), False),
        ("icon_elem_wind.png", "Gale", "+6 SPD", "800 Potch", (98, 235, 158, 255), (18, 52, 34, 245), False),
        ("icon_elem_earth.png", "Ironclad", "+6 DEF", "800 Potch", (198, 214, 234, 255), (34, 40, 54, 245), False),
        ("icon_elem_radiant.png", "Starlight", "+4 ATK/MAG/LCK", "✓ EQUIPPED", (240, 204, 255, 255), (58, 30, 76, 250), True),
    ]
    t_gap = 10
    t_w = (926 - 28 - t_gap * 4) // 5  # 171px each
    tx0 = x0 + 14
    ty0, ty1 = y0 + 248, y0 + 394
    for fname, tname, tbonus, tstatus, tcol, tbg, is_eq in tempers:
        tx1 = tx0 + t_w
        if is_eq:
            tglow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            ImageDraw.Draw(tglow).rounded_rectangle([tx0 - 4, ty0 - 4, tx1 + 4, ty1 + 4], radius=10, fill=(228, 178, 255, 76))
            sheet.alpha_composite(tglow.filter(ImageFilter.GaussianBlur(radius=5)))
        _draw_ui_panel(draw, (tx0, ty0, tx1, ty1), bg=tbg, border=UI_GOLD_GLOW if is_eq else tcol, radius=6, border_w=3 if is_eq else 1)
        ic_p = ART / "ui" / fname
        if ic_p.exists():
            ic_sz = 52
            ic_x = tx0 + (t_w - ic_sz) // 2
            draw.rounded_rectangle([ic_x - 4, ty0 + 10, ic_x + ic_sz + 4, ty0 + 10 + ic_sz + 8], radius=6, fill=(14, 12, 22, 235), outline=tcol, width=1)
            sheet.alpha_composite(Image.open(ic_p).convert("RGBA").resize((ic_sz, ic_sz), Image.Resampling.NEAREST), (ic_x, ty0 + 14))
        _draw_centered_text(draw, (tx0 + 4, ty0 + 74, tx1 - 4, ty0 + 94), tname, f_body_b, tcol)
        _draw_centered_text(draw, (tx0 + 4, ty0 + 95, tx1 - 4, ty0 + 113), tbonus, f_small_b, UI_TEXT_CREAM)
        st_bg = (32, 68, 42, 245) if is_eq else (24, 22, 34, 230)
        st_fg = (146, 246, 176, 255) if is_eq else UI_TEXT_MUTED
        draw.rounded_rectangle([tx0 + 14, ty0 + 117, tx1 - 14, ty1 - 8], radius=4, fill=st_bg, outline=st_fg if is_eq else (92, 84, 102, 180), width=1)
        _draw_centered_text(draw, (tx0 + 14, ty0 + 117, tx1 - 14, ty1 - 8), tstatus, f_tiny, st_fg)
        tx0 = tx1 + t_gap

    # Bottom Party Forged Roster Strip inside Forge Quad (y0+406..y1-14)
    forge_roster = [
        ("liora", "Liora Vance", "Willow Halberd Lv.16", "Gale (+6 SPD)", (106, 236, 164, 255)),
        ("garrick", "Garrick Thorne", "Ashen Cleaver Lv.16", "Ironclad (+6 DEF)", (198, 214, 236, 255)),
        ("seraphina", "Seraphina Dusk", "Quiet Codex Lv.16", "Frost (+6 MAG)", (118, 218, 255, 255)),
    ]
    fr_w = (926 - 28 - 16) // 3  # 294px each
    frx = x0 + 14
    fry0, fry1 = y0 + 408, y1 - 14
    for fid, fname, fwpn, ftemp, fcol in forge_roster:
        _draw_ui_panel(draw, (frx, fry0, frx + fr_w, fry1), bg=(26, 23, 38, 242), border=(116, 98, 62, 215), radius=5, border_w=1)
        fp = _load_portrait(fid, (44, 44))
        if fp is not None:
            sheet.alpha_composite(fp, (frx + 8, fry0 + 8))
            draw.rectangle([frx + 8, fry0 + 8, frx + 52, fry0 + 52], outline=fcol, width=1)
        _draw_text_safe(draw, (frx + 60, fry0 + 7), fname, f_small_b, UI_TEXT_GOLD)
        _draw_text_safe(draw, (frx + 60, fry0 + 24), fwpn, f_small, UI_TEXT_CREAM)
        _draw_text_safe(draw, (frx + 60, fry0 + 40), ftemp, f_tiny, fcol)
        frx += fr_w + 8

    # =========================================================================
    # QUAD 2 (TOP-RIGHT): CROWN-DICE CHINCHIRORIN BOWL
    # =========================================================================
    _draw_ui_panel(draw, q_tr, bg=(22, 16, 18, 255), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(136, 98, 52, 165))
    x0, y0, x1, y1 = q_tr

    # Header bar with High-Roller Seraphina + Dante host portraits
    draw.rounded_rectangle([x0 + 10, y0 + 10, x1 - 10, y0 + 78], radius=6, fill=(38, 22, 24, 246), outline=(196, 134, 72, 210), width=1)
    sp_ser = _load_portrait("seraphina", (54, 54))
    if sp_ser is not None:
        sheet.alpha_composite(sp_ser, (x0 + 18, y0 + 17))
        draw.rectangle([x0 + 18, y0 + 17, x0 + 72, y0 + 71], outline=(219, 122, 255, 255), width=2)
    dp_dan = _load_portrait("dante", (44, 44))
    if dp_dan is not None:
        sheet.alpha_composite(dp_dan, (x0 + 80, y0 + 22))
        draw.rectangle([x0 + 80, y0 + 22, x0 + 124, y0 + 66], outline=UI_BORDER_GOLD, width=1)
    _draw_text_safe(draw, (x0 + 136, y0 + 19), "CROWN-DICE CHINCHIRORIN BOWL", f_q_title, UI_TEXT_GOLD)
    _draw_text_safe(draw, (x0 + 136, y0 + 46), "Dante's Tavern  •  vs High-Roller Seraphina (Champion Shark · 5,000P Wager)", f_q_sub, UI_TEXT_CREAM)
    _draw_pill_badge(draw, x1 - 178, y0 + 30, "♛ High-Roller Crown", f_small_b, (238, 198, 255, 255), (58, 26, 74, 246), (218, 124, 255, 255), pad_x=9, height=26)

    # Carved-Oak Wooden Chinchirorin Bowl Centerpiece (y0+88..y0+346)
    bowl_box = (x0 + 14, y0 + 88, x1 - 14, y0 + 346)
    # Warm carved-oak outer rim + concentric inner basin
    draw.rounded_rectangle(bowl_box, radius=18, fill=(64, 38, 19, 255), outline=UI_BORDER_GOLD, width=3)
    draw.rounded_rectangle([bowl_box[0] + 8, bowl_box[1] + 8, bowl_box[2] - 8, bowl_box[3] - 8], radius=14, fill=(44, 25, 13, 255), outline=(146, 98, 48, 220), width=2)
    # Subtle wood-grain horizontal accent ribs
    for gy_w in range(bowl_box[1] + 24, bowl_box[3] - 18, 28):
        draw.line([(bowl_box[0] + 18, gy_w), (bowl_box[2] - 18, gy_w)], fill=(78, 46, 22, 62), width=1)

    # Left Bowl Tray: Kaelen's Triple Ones (5x GRAND JACKPOT!)
    p_tray = (bowl_box[0] + 18, bowl_box[1] + 18, bowl_box[0] + 532, bowl_box[3] - 18)
    draw.rounded_rectangle(p_tray, radius=12, fill=(32, 18, 10, 232), outline=(255, 214, 86, 245), width=2)
    _draw_text_safe(draw, (p_tray[0] + 14, p_tray[1] + 11), "KAELEN'S CAST  •  ATTEMPT 1 OF 3", f_sec, UI_TEXT_GOLD)
    t1_txt = "[1-1-1] TRIPLE ONES"
    t1_w = _measure_text_safe(draw, t1_txt, f_small_b)[0] + 18
    _draw_pill_badge(draw, p_tray[2] - 12 - t1_w, p_tray[1] + 7, t1_txt, f_small_b, (255, 234, 136, 255), (78, 34, 14, 248), UI_GOLD_GLOW, pad_x=9, height=24)

    # 3 Large Carved Ivory Dice showing 1 - 1 - 1 with warm jackpot aura!
    die_sz = 78
    die_gap = 28
    die_total_w = die_sz * 3 + die_gap * 2
    die_x0 = p_tray[0] + (p_tray[2] - p_tray[0] - die_total_w) // 2
    die_y0 = p_tray[1] + 44
    for di in range(3):
        _draw_ivory_die(sheet, draw, die_x0 + di * (die_sz + die_gap), die_y0, die_sz, 1, glow=True)

    # Radiant 5x GRAND JACKPOT! Proclamation Banner
    jp_box = (p_tray[0] + 14, p_tray[1] + 138, p_tray[2] - 14, p_tray[3] - 12)
    jglow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(jglow).rounded_rectangle([jp_box[0] - 5, jp_box[1] - 4, jp_box[2] + 5, jp_box[3] + 4], radius=10, fill=(255, 198, 66, 78))
    sheet.alpha_composite(jglow.filter(ImageFilter.GaussianBlur(radius=6)))
    _draw_ui_panel(draw, jp_box, bg=(66, 36, 12, 248), border=(255, 224, 96, 255), radius=7, border_w=2)
    _draw_centered_text(draw, (jp_box[0], jp_box[1] + 6, jp_box[2], jp_box[1] + 34), "★  5× GRAND JACKPOT!  +25,000 POTCH  ★", f_big, (255, 234, 124, 255), outline=(28, 12, 4, 245), outline_w=2)
    _draw_centered_text(draw, (jp_box[0], jp_box[1] + 38, jp_box[2], jp_box[3] - 6), "[1-1-1] Triple Ones beats Storm [4-5-6]!  •  Win Streak: 4  •  Crown Earned", f_sec, UI_TEXT_CREAM)

    # Right Bowl Tray: High-Roller Seraphina's Cast (4-5-6 Storm)
    r_tray = (bowl_box[0] + 546, bowl_box[1] + 18, bowl_box[2] - 18, bowl_box[3] - 18)
    draw.rounded_rectangle(r_tray, radius=12, fill=(28, 17, 26, 232), outline=(196, 118, 236, 220), width=2)
    _draw_text_safe(draw, (r_tray[0] + 14, r_tray[1] + 10), "HIGH-ROLLER SERAPHINA", f_sec, (232, 168, 255, 255))
    _draw_text_safe(draw, (r_tray[0] + 14, r_tray[1] + 29), "Cast 2 of 3  •  Storm [4-5-6] (2×)", f_small, UI_TEXT_MUTED)

    rd_sz = 56
    rd_gap = 14
    rd_x0 = r_tray[0] + (r_tray[2] - r_tray[0] - (rd_sz * 3 + rd_gap * 2)) // 2
    for idx_d, dval in enumerate((4, 5, 6)):
        _draw_ivory_die(sheet, draw, rd_x0 + idx_d * (rd_sz + rd_gap), r_tray[1] + 56, rd_sz, dval, glow=False)
    _draw_centered_text(draw, (r_tray[0] + 8, r_tray[1] + 122, r_tray[2] - 8, r_tray[1] + 146), "[4-5-6]  STORM (2×)", f_body_b, (226, 176, 255, 255))
    draw.rounded_rectangle([r_tray[0] + 12, r_tray[1] + 154, r_tray[2] - 12, r_tray[3] - 12], radius=6, fill=(22, 14, 24, 232), outline=(126, 86, 152, 190), width=1)
    q_lines = _wrap_text_safe(draw, '"Triple ones on the first cast?! Take the High-Roller Crown, Commander."', f_small, r_tray[2] - r_tray[0] - 40)
    qy = r_tray[1] + 162
    for ql in q_lines[:3]:
        _draw_text_safe(draw, (r_tray[0] + 20, qy), ql, f_small, UI_TEXT_CREAM)
        qy += 15

    # Payout Legend Strip (y0+356..y0+388)
    _draw_ui_panel(draw, (x0 + 14, y0 + 356, x1 - 14, y0 + 388), bg=(30, 20, 16, 244), border=(136, 102, 54, 205), radius=5, border_w=1)
    _draw_centered_text(
        draw,
        (x0 + 20, y0 + 356, x1 - 20, y0 + 388),
        "PAYOUTS:   [1-1-1] Triple 1s = 5×   •   Triples = 3×   •   [4-5-6] Storm = 2×   •   Pair + Pt = 1×   •   [1-2-3] Bust = Pay 2×",
        f_sec,
        UI_TEXT_GOLD,
    )

    # 3 Escalating Tavern Rivals Row (y0+398..y1-14)
    rivals_ch = [
        ("pippin_oar", "Dockhand Pip", "Friendly Novice · 100–500P", "BEATEN ✓", (118, 224, 162, 255), False),
        ("arthur_quarter", "Quartermaster Bram", "Veteran Roller · 500–2,000P", "BEATEN ✓", UI_TEXT_GOLD, False),
        ("seraphina", "High-Roller Seraphina", "Champion Shark · 2,000–5,000P", "★ ACTIVE", (228, 156, 255, 255), True),
    ]
    rv_w = (926 - 28 - 16) // 3
    rvx = x0 + 14
    rvy0, rvy1 = y0 + 398, y1 - 14
    for rpid, rname, rsub, rtag, rcol, r_act in rivals_ch:
        _draw_ui_panel(draw, (rvx, rvy0, rvx + rv_w, rvy1), bg=(44, 24, 46, 246) if r_act else (28, 20, 22, 238), border=rcol if r_act else (112, 92, 64, 210), radius=6, border_w=2 if r_act else 1)
        rp = _load_portrait(rpid, (48, 48))
        if rp is not None:
            sheet.alpha_composite(rp, (rvx + 9, rvy0 + 10))
            draw.rectangle([rvx + 9, rvy0 + 10, rvx + 57, rvy0 + 58], outline=rcol, width=1)
        _draw_text_safe(draw, (rvx + 66, rvy0 + 9), _truncate_safe(draw, rname, f_small_b, rv_w - 76), f_small_b, rcol if r_act else UI_TEXT_CREAM)
        _draw_text_safe(draw, (rvx + 66, rvy0 + 27), _truncate_safe(draw, rsub, f_tiny, rv_w - 76), f_tiny, UI_TEXT_MUTED)
        _draw_pill_badge(draw, rvx + 66, rvy0 + 44, rtag, f_tiny, rcol, (22, 16, 28, 238), rcol, pad_x=7, height=19)
        rvx += rv_w + 8

    # =========================================================================
    # QUAD 3 (BOTTOM-LEFT): BANNER & CROWN 3x3 TABLETOP CARD GAME
    # =========================================================================
    _draw_ui_panel(draw, q_bl, bg=(16, 20, 26, 255), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(98, 84, 52, 155))
    x0, y0, x1, y1 = q_bl

    # Header bar with real icon_card_banner.png + Scoreboard
    draw.rounded_rectangle([x0 + 10, y0 + 10, x1 - 10, y0 + 74], radius=6, fill=(24, 22, 36, 246), outline=UI_BORDER_GOLD, width=1)
    cb_p = ART / "ui" / "icon_card_banner.png"
    if cb_p.exists():
        draw.rounded_rectangle([x0 + 18, y0 + 16, x0 + 68, y0 + 66], radius=6, fill=(14, 14, 24, 255), outline=UI_BORDER_GOLD, width=2)
        sheet.alpha_composite(Image.open(cb_p).convert("RGBA").resize((44, 44), Image.Resampling.NEAREST), (x0 + 21, y0 + 19))
    _draw_text_safe(draw, (x0 + 80, y0 + 16), "BANNER & CROWN  —  3×3 TABLETOP CARD DUEL", f_q_title, UI_TEXT_GOLD)
    _draw_text_safe(draw, (x0 + 80, y0 + 43), "Turn 7 of 9  •  vs Dante Sterling (Grandmaster)  •  24 / 24 Cards Collected", f_q_sub, UI_TEXT_CREAM)
    # Dual Crimson vs Blue Scoreboard Pill
    sb_x0, sb_y0, sb_x1, sb_y1 = x1 - 216, y0 + 24, x1 - 20, y0 + 58
    draw.rounded_rectangle([sb_x0, sb_y0, (sb_x0 + sb_x1) // 2, sb_y1], radius=5, fill=(97, 23, 36, 250), outline=(242, 199, 92, 255), width=2)
    draw.rounded_rectangle([(sb_x0 + sb_x1) // 2 + 4, sb_y0, sb_x1, sb_y1], radius=5, fill=(28, 46, 87, 250), outline=(143, 194, 250, 255), width=2)
    _draw_centered_text(draw, (sb_x0, sb_y0, (sb_x0 + sb_x1) // 2, sb_y1), "ASHEN  6", f_body_b, UI_TEXT_GOLD)
    _draw_centered_text(draw, ((sb_x0 + sb_x1) // 2 + 4, sb_y0, sb_x1, sb_y1), "3  VAELOR", f_body_b, (186, 222, 255, 255))

    # Helper to draw a Banner & Crown directional rank card (zero overlap between portrait, compass & status tag!)
    f_rank_sm = _load_font(11, bold=True)

    def draw_bc_card(
        cx0: int, cy0: int, cw: int, ch: int,
        owner: str, name: str, portrait_id: str,
        ranks: tuple[int, int, int, int],
        rarity_col: tuple[int, int, int, int],
        flipped: bool = False,
        highlight: bool = False,
        rarity_tag: str = "",
    ) -> None:
        bg_c = (97, 23, 36, 250) if owner == "player" else (28, 46, 87, 250)
        bdr_c = (255, 230, 102, 255) if (highlight or flipped) else ((242, 199, 92, 255) if owner == "player" else (143, 194, 250, 255))
        bw = 3 if (highlight or flipped) else 2
        draw.rounded_rectangle([cx0, cy0, cx0 + cw, cy0 + ch], radius=6, fill=bg_c, outline=bdr_c, width=bw)

        has_ribbon = flipped or highlight
        # Portrait sized cleanly so it NEVER touches the status ribbon or nameplate!
        if cw >= 165:
            psz = 72
        elif has_ribbon:
            psz = 54
        else:
            psz = 68
        pt_im = _load_portrait(portrait_id, (psz, psz))
        if pt_im is not None:
            px_i = cx0 + cw - psz - 8
            py_i = cy0 + 7
            sheet.alpha_composite(pt_im, (px_i, py_i))
            draw.rectangle([px_i, py_i, px_i + psz, py_i + psz], outline=rarity_col, width=1)

        # Crisp Directional Rank Compass (N, E, S, W) with wide diamond spacing so digits never touch!
        rn, re, rs, rw = ranks
        comp_w = 48
        comp_h = 54
        comp_x0 = cx0 + 7
        comp_y0 = cy0 + 7
        rx_c = comp_x0 + comp_w // 2
        ry_c = comp_y0 + comp_h // 2
        draw.rounded_rectangle([comp_x0, comp_y0, comp_x0 + comp_w, comp_y0 + comp_h], radius=5, fill=(14, 12, 22, 212), outline=(156, 134, 88, 195), width=1)
        for dx_r, dy_r, rv in [(0, -16, rn), (14, 0, re), (0, 16, rs), (-14, 0, rw)]:
            r_col = (255, 228, 108, 255) if rv >= 9 else UI_TEXT_CREAM
            _draw_centered_text(draw, (rx_c + dx_r - 8, ry_c + dy_r - 7, rx_c + dx_r + 8, ry_c + dy_r + 7), str(rv), f_rank_sm, r_col)

        # For wider hand cards, add a clean faction & rarity tag between compass and portrait
        if cw >= 165 and rarity_tag:
            _draw_text_safe(draw, (comp_x0, comp_y0 + comp_h + 6), rarity_tag, _load_font(9, bold=True), rarity_col)

        # Flipped / Played ribbon cleanly below both compass (y+61) and portrait (y+61)!
        if flipped:
            draw.rounded_rectangle([cx0 + 6, cy0 + 65, cx0 + cw - 6, cy0 + 81], radius=3, fill=(64, 42, 10, 246), outline=(255, 226, 98, 255), width=1)
            _draw_centered_text(draw, (cx0 + 6, cy0 + 65, cx0 + cw - 6, cy0 + 81), "↻ CAPTURED!", _load_font(9, bold=True), (255, 234, 122, 255))
        elif highlight:
            draw.rounded_rectangle([cx0 + 6, cy0 + 65, cx0 + cw - 6, cy0 + 81], radius=3, fill=(76, 30, 18, 246), outline=(255, 226, 98, 255), width=1)
            _draw_centered_text(draw, (cx0 + 6, cy0 + 65, cx0 + cw - 6, cy0 + 81), "★ PLAYED!", _load_font(9, bold=True), (255, 234, 122, 255))

        # Bottom Nameplate
        draw.rounded_rectangle([cx0 + 4, cy0 + ch - 23, cx0 + cw - 4, cy0 + ch - 4], radius=3, fill=(14, 12, 22, 228))
        _draw_centered_text(draw, (cx0 + 6, cy0 + ch - 23, cx0 + cw - 6, cy0 + ch - 4), _truncate_safe(draw, name, f_tiny, cw - 14), f_tiny, rarity_col)

    # Left Column: Player Hand + Double Flip Callout (x0+14..x0+228, y0+84..y1-14)
    lh_box = (x0 + 14, y0 + 84, x0 + 230, y1 - 14)
    _draw_ui_panel(draw, lh_box, bg=(26, 16, 22, 238), border=(186, 122, 68, 210), radius=6, border_w=1)
    _draw_centered_text(draw, (lh_box[0], lh_box[1] + 6, lh_box[2], lh_box[1] + 24), "ASHEN HAND (2 LEFT)", f_sec, UI_TEXT_GOLD)
    draw_bc_card(lh_box[0] + 12, lh_box[1] + 30, 192, 106, "player", "Liora Vance", "liora", (6, 7, 5, 6), (97, 199, 255, 255), rarity_tag="RARE · ASHEN")
    draw_bc_card(lh_box[0] + 12, lh_box[1] + 146, 192, 106, "player", "Garrick Thorne", "garrick", (7, 6, 5, 5), (97, 199, 255, 255), rarity_tag="RARE · ASHEN")
    # Double Flip Callout Card
    cf_box = (lh_box[0] + 10, lh_box[1] + 266, lh_box[2] - 10, lh_box[3] - 10)
    _draw_ui_panel(draw, cf_box, bg=(62, 34, 14, 248), border=(255, 224, 96, 255), radius=6, border_w=2)
    _draw_centered_text(draw, (cf_box[0], cf_box[1] + 10, cf_box[2], cf_box[1] + 32), "★ DOUBLE FLIP! ★", f_body_b, (255, 234, 124, 255))
    _draw_centered_text(draw, (cf_box[0] + 6, cf_box[1] + 36, cf_box[2] - 6, cf_box[1] + 54), "Kaelen (N:9 / W:8) flips", f_small, UI_TEXT_CREAM)
    _draw_centered_text(draw, (cf_box[0] + 6, cf_box[1] + 54, cf_box[2] - 6, cf_box[1] + 72), "Malakor (S:6) & Cassian (E:7)!", f_small, UI_TEXT_GOLD)
    _draw_centered_text(draw, (cf_box[0] + 6, cf_box[1] + 76, cf_box[2] - 6, cf_box[3] - 6), "+2 Ashen Momentum", f_tiny, (132, 238, 164, 255))

    # Center Column: 3x3 Tabletop Felt Board (x0+242..x0+674, y0+84..y1-14 -> 432x376)
    bd_box = (x0 + 242, y0 + 84, x0 + 674, y1 - 14)
    # Deep emerald tavern felt with antique gold rail
    draw.rounded_rectangle(bd_box, radius=10, fill=(19, 34, 30, 255), outline=UI_BORDER_GOLD, width=3)
    draw.rounded_rectangle([bd_box[0] + 6, bd_box[1] + 6, bd_box[2] - 6, bd_box[3] - 6], radius=7, fill=(15, 28, 25, 255), outline=(92, 118, 96, 165), width=1)

    cell_w, cell_h = 128, 110
    cgap_x, cgap_y = 12, 12
    bx0_g = bd_box[0] + (bd_box[2] - bd_box[0] - (cell_w * 3 + cgap_x * 2)) // 2
    by0_g = bd_box[1] + (bd_box[3] - bd_box[1] - (cell_h * 3 + cgap_y * 2)) // 2

    # 3x3 Board State (row, col): mid-match with dramatic Double Flip capture!
    board_cards: dict[tuple[int, int], tuple[str, str, str, tuple[int, int, int, int], tuple[int, int, int, int], bool, bool]] = {
        (0, 0): ("player", "Elena Maris", "elena", (7, 8, 6, 7), (214, 128, 255, 255), False, False),
        (0, 1): ("player", "Prince Malakor", "malakor", (8, 8, 6, 7), (214, 128, 255, 255), True, False),   # Flipped from Vaelor -> Ashen!
        (0, 2): ("rival", "Emperor Soren", "soren", (8, 9, 8, 7), (255, 214, 82, 255), False, False),
        (1, 0): ("player", "Gen. Cassian", "cassian", (8, 7, 7, 6), (214, 128, 255, 255), True, False),   # Flipped from Vaelor -> Ashen!
        (1, 1): ("player", "Kaelen Vance", "kaelen", (9, 8, 7, 8), (255, 214, 82, 255), False, True),     # Just played!
        (2, 0): ("player", "Seraphina", "seraphina", (5, 6, 7, 6), (97, 199, 255, 255), False, False),
        (2, 2): ("rival", "Lord Corvus", "corvus", (6, 5, 5, 4), (92, 224, 158, 255), False, False),
    }
    for r_i in range(3):
        for c_i in range(3):
            cx_c = bx0_g + c_i * (cell_w + cgap_x)
            cy_c = by0_g + r_i * (cell_h + cgap_y)
            spec = board_cards.get((r_i, c_i))
            if spec is None:
                draw.rounded_rectangle([cx_c, cy_c, cx_c + cell_w, cy_c + cell_h], radius=6, fill=(20, 31, 28, 235), outline=(107, 92, 61, 215), width=2)
                _draw_centered_text(draw, (cx_c, cy_c, cx_c + cell_w, cy_c + cell_h), "OPEN SLOT", f_tiny, (124, 146, 134, 195))
            else:
                ow, nm, pid, rks, rcol, flp, hi = spec
                draw_bc_card(cx_c, cy_c, cell_w, cell_h, ow, nm, pid, rks, rcol, flipped=flp, highlight=hi)

    # Crisp golden capture chevrons strictly inside the 12px gutter between center (1,1) -> (0,1) and (1,0)
    cc_x = bx0_g + 1 * (cell_w + cgap_x)
    cc_y = by0_g + 1 * (cell_h + cgap_y)
    # Up chevron cleanly inside top 12px gutter (never touches Malakor's nameplate!)
    ux = cc_x + cell_w // 2
    draw.polygon([(ux, cc_y - 11), (ux - 8, cc_y - 1), (ux + 8, cc_y - 1)], fill=(255, 230, 96, 255), outline=(42, 24, 8, 255))
    # Left chevron cleanly inside left 12px gutter (never touches Cassian's border!)
    ly_a = cc_y + cell_h // 2
    draw.polygon([(cc_x - 11, ly_a), (cc_x - 1, ly_a - 8), (cc_x - 1, ly_a + 8)], fill=(255, 230, 96, 255), outline=(42, 24, 8, 255))

    # Right Column: Rival Panel (Dante Sterling) + Hidden Hand + Rules (x0+686..x1-14)
    rh_box = (x0 + 686, y0 + 84, x1 - 14, y1 - 14)
    _draw_ui_panel(draw, rh_box, bg=(20, 24, 38, 240), border=(116, 162, 224, 215), radius=6, border_w=1)
    _draw_centered_text(draw, (rh_box[0], rh_box[1] + 6, rh_box[2], rh_box[1] + 24), "RIVAL  •  GRANDMASTER", f_sec, (162, 208, 255, 255))
    dp_big = _load_portrait("dante", (84, 84))
    if dp_big is not None:
        px_d = rh_box[0] + (rh_box[2] - rh_box[0] - 84) // 2
        sheet.alpha_composite(dp_big, (px_d, rh_box[1] + 30))
        draw.rectangle([px_d, rh_box[1] + 30, px_d + 84, rh_box[1] + 114], outline=(143, 194, 250, 255), width=2)
    _draw_centered_text(draw, (rh_box[0] + 6, rh_box[1] + 120, rh_box[2] - 6, rh_box[1] + 138), "Dante Sterling", f_body_b, UI_TEXT_GOLD)
    dq_lines = _wrap_text_safe(draw, '"Your Starlight Kaelen card just swept my center cross! Bravo, Captain!"', f_small, rh_box[2] - rh_box[0] - 24)
    dqy = rh_box[1] + 144
    for dl in dq_lines[:3]:
        _draw_centered_text(draw, (rh_box[0] + 10, dqy, rh_box[2] - 10, dqy + 15), dl, f_small, UI_TEXT_CREAM)
        dqy += 16

    # Rival 2 Hidden Card Backs
    _draw_centered_text(draw, (rh_box[0], rh_box[1] + 206, rh_box[2], rh_box[1] + 222), "VAELOR HAND (1 LEFT)", f_tiny, (162, 208, 255, 255))
    cb_w, cb_h = 84, 58
    cb_x = rh_box[0] + (rh_box[2] - rh_box[0] - cb_w) // 2
    draw.rounded_rectangle([cb_x, rh_box[1] + 228, cb_x + cb_w, rh_box[1] + 228 + cb_h], radius=6, fill=(24, 38, 72, 250), outline=(143, 194, 250, 255), width=2)
    draw.rounded_rectangle([cb_x + 6, rh_box[1] + 234, cb_x + cb_w - 6, rh_box[1] + 228 + cb_h - 6], radius=4, outline=UI_BORDER_GOLD, width=1)
    _draw_centered_text(draw, (cb_x, rh_box[1] + 228, cb_x + cb_w, rh_box[1] + 228 + cb_h), "♛ ?", f_big, UI_TEXT_GOLD)

    # Compact Rules Box at bottom of right column
    rl_box = (rh_box[0] + 10, rh_box[1] + 298, rh_box[2] - 10, rh_box[3] - 10)
    draw.rounded_rectangle(rl_box, radius=5, fill=(14, 18, 30, 232), outline=(86, 114, 152, 180), width=1)
    _draw_text_safe(draw, (rl_box[0] + 8, rl_box[1] + 6), "RULES QUICK-KEY", f_tiny, UI_TEXT_GOLD)
    _draw_text_safe(draw, (rl_box[0] + 8, rl_box[1] + 22), "• Higher touching rank flips", f_tiny, UI_TEXT_CREAM)
    _draw_text_safe(draw, (rl_box[0] + 8, rl_box[1] + 36), "• 6 Rivals • 24 Hero Cards", f_tiny, UI_TEXT_MUTED)
    _draw_text_safe(draw, (rl_box[0] + 8, rl_box[1] + 50), "• Win Prize: +1,800 Potch", f_tiny, (138, 238, 168, 255))

    # =========================================================================
    # QUAD 4 (BOTTOM-RIGHT): CLARA MERIDIAN'S 7-REGION POLITICAL ATLAS
    # =========================================================================
    _draw_ui_panel(draw, q_br, bg=(16, 18, 28, 255), border=UI_BORDER_GOLD, radius=8, border_w=2, inner_border=(96, 98, 62, 155))
    x0, y0, x1, y1 = q_br

    # Compute exact live per-region metrics from data/lore/region_atlas.json & registries!
    ra_doc = json.loads((DATA / "lore" / "region_atlas.json").read_text())
    ra_regions = ra_doc.get("regions", ra_doc) if isinstance(ra_doc, dict) else ra_doc
    sr_raw = json.loads((DATA / "graphs" / "star_recruitment_graph.json").read_text())
    sr_list = sr_raw.get("stars", sr_raw.get("nodes", sr_raw)) if isinstance(sr_raw, dict) else sr_raw
    sr_nodes = list(sr_list.values()) if isinstance(sr_list, dict) else sr_list
    sq_raw = json.loads((DATA / "quests" / "side_quests.json").read_text())
    sqs = sq_raw.get("side_quests", sq_raw) if isinstance(sq_raw, dict) else sq_raw

    atlas_rows: list[dict] = []
    tot_stars, tot_quests, tot_puzzles, tot_maps = 0, 0, 0, 0
    for reg in ra_regions:
        mids = list(reg.get("map_ids", []))
        mset = set(mids)
        sc = sum(1 for n in sr_nodes if n.get("map_id") in mset)
        qc = 0
        for q in sqs:
            qm = q.get("giver_map", "")
            sts = q.get("stages", [])
            if sts and isinstance(sts[0], dict) and sts[0].get("map_id"):
                qm = sts[0]["map_id"]
            if qm in mset:
                qc += 1
        pc = 0
        for mid in mset:
            mp = DATA / "world" / "maps" / f"{mid}.json"
            if mp.exists():
                pc += len(json.loads(mp.read_text()).get("puzzles", []))
        tot_stars += sc
        tot_quests += qc
        tot_puzzles += pc
        tot_maps += len(mset)
        atlas_rows.append({
            "name": reg["name"],
            "faction": reg.get("faction_control", ""),
            "maps": len(mset),
            "stars": sc,
            "quests": qc,
            "puzzles": pc,
        })

    # Clara Meridian Header Card (y0+10..y0+88)
    draw.rounded_rectangle([x0 + 10, y0 + 10, x1 - 10, y0 + 88], radius=6, fill=(22, 24, 38, 246), outline=UI_BORDER_GOLD, width=1)
    cp_clara = _load_portrait("clara_chart", (62, 62))
    if cp_clara is not None:
        sheet.alpha_composite(cp_clara, (x0 + 18, y0 + 18))
        draw.rectangle([x0 + 18, y0 + 18, x0 + 80, y0 + 80], outline=UI_BORDER_GOLD, width=2)
    _draw_text_safe(draw, (x0 + 92, y0 + 15), "CLARA MERIDIAN'S 7-REGION POLITICAL ATLAS", f_q_title, UI_TEXT_GOLD)
    _draw_text_safe(draw, (x0 + 92, y0 + 39), "Clara Meridian (#060 Earthly Compass Star)  •  Silver-Weir & Two Realms Survey", f_small, UI_TEXT_MUTED)
    # 4 Basin-Wide Completion Pills (y0+58)
    px_a = x0 + 92
    px_a += _draw_pill_badge(draw, px_a, y0 + 58, f"★ {tot_stars}/{tot_stars} Stars", f_tiny, UI_TEXT_GOLD, (54, 40, 16, 245), UI_BORDER_GOLD, pad_x=8, height=22) + 8
    px_a += _draw_pill_badge(draw, px_a, y0 + 58, f"! {tot_quests}/{tot_quests} Quests", f_tiny, (118, 236, 255, 255), (16, 44, 58, 245), (86, 212, 242, 240), pad_x=8, height=22) + 8
    px_a += _draw_pill_badge(draw, px_a, y0 + 58, f"◆ {tot_puzzles}/{tot_puzzles} Puzzles", f_tiny, (132, 242, 166, 255), (18, 48, 30, 245), (86, 212, 128, 240), pad_x=8, height=22) + 8
    _draw_pill_badge(draw, px_a, y0 + 58, f"⚑ 7 Regions ({tot_maps} Maps)", f_tiny, (186, 218, 248, 255), (24, 36, 56, 245), (128, 178, 232, 230), pad_x=8, height=22)

    # 7 Regional Progress Rows (y0+98..y0+366, 7 rows x 35px + 3px gap = 263px)
    ry = y0 + 98
    row_h = 34
    short_names = {
        "Fortress Alabaster & Silver-Weir Basin": "Fortress Alabaster & Silver-Weir",
        "Mirefen Wetlands & Highspire Highlands": "Mirefen & Highspire Highlands",
    }
    short_factions = {
        "Contested Borderland (Local Militia & Ashen Banner Vanguard)": "Militia & Ashen Vanguard",
        "Free League Harbor Council & River Corsair Republic": "Harbor Council & Corsairs",
        "The Ashen Banner — Neutral Island Stronghold of the 108 Stars": "Ashen Banner Stronghold",
        "Free League of Orenthia (Fractured Senate & Reformist River Guilds)": "Free League Senate",
        "Mirefen Frontier Wardens & Neutral Highspire Sanctuary Abbey": "Frontier Wardens & Abbey",
        "Free Forge-Clans of Cinderpeak & Allied Brassgate Garrison": "Cinderpeak Forge-Clans",
        "Vaelorian Hegemony & Independent Silverfang Wolf-Clans": "Vaelorian Hegemony",
    }

    def draw_mini_progress(bx: int, by: int, bw: int, lbl: str, val: int, fill_c: tuple[int, int, int, int]) -> None:
        _draw_text_safe(draw, (bx, by + 2), lbl, f_tiny, fill_c)
        bar_x0 = bx + 48
        bar_x1 = bx + bw
        draw.rounded_rectangle([bar_x0, by + 4, bar_x1, by + 13], radius=3, fill=(22, 24, 34, 245), outline=(74, 82, 98, 220), width=1)
        if val > 0:
            draw.rounded_rectangle([bar_x0 + 1, by + 5, bar_x1 - 1, by + 12], radius=2, fill=fill_c)
        else:
            draw.rounded_rectangle([bar_x0 + 1, by + 5, bar_x1 - 1, by + 12], radius=2, fill=(72, 92, 82, 210))

    for idx_r, ar in enumerate(atlas_rows):
        _draw_ui_panel(draw, (x0 + 14, ry, x1 - 14, ry + row_h), bg=(22, 32, 28, 244), border=(76, 168, 108, 215), radius=5, border_w=1)
        r_disp = short_names.get(ar["name"], ar["name"])
        f_disp = short_factions.get(ar["faction"], ar["faction"])
        _draw_text_safe(draw, (x0 + 24, ry + 3), f"{idx_r + 1}. {r_disp}", f_small_b, UI_TEXT_GOLD)
        _draw_text_safe(draw, (x0 + 24, ry + 18), f"⚑ {f_disp}  •  {ar['maps']} Maps", f_tiny, (172, 206, 232, 230))

        # 3 Live Regional Progress Bars (Stars / Quests / Puzzles)
        draw_mini_progress(x0 + 318, ry + 9, 152, f"★ {ar['stars']}/{ar['stars']}", ar["stars"], (245, 204, 86, 255))
        draw_mini_progress(x0 + 486, ry + 9, 134, f"! {ar['quests']}/{ar['quests']}", ar["quests"], (84, 222, 248, 255))
        p_lbl = f"◆ {ar['puzzles']}/{ar['puzzles']}" if ar["puzzles"] > 0 else "◆ —/—"
        draw_mini_progress(x0 + 636, ry + 9, 128, p_lbl, ar["puzzles"], (108, 224, 142, 255))

        # Mastered check pill on right
        m_pw = _measure_text_safe(draw, "✓ MASTERED", f_tiny)[0] + 14
        _draw_pill_badge(draw, x1 - 22 - m_pw, ry + 6, "✓ MASTERED", f_tiny, (142, 246, 174, 255), (18, 52, 30, 246), (88, 212, 128, 235), pad_x=7, height=22)
        ry += row_h + 4

    # Bottom Trade Arbitrage Routes Strip (y0+372..y1-14)
    _draw_text_safe(draw, (x0 + 18, y0 + 372), "TOP SILVER-WEIR TRADE ARBITRAGE ROUTES  •  LIVE EXCHANGE MULTIPLIERS", f_sec, UI_TEXT_GOLD)
    routes = [
        ("Frostwatch Pelts", "Frostwatch → Sunhaven Port", "2.10× PROFIT", (128, 244, 166, 255), (18, 48, 32, 246)),
        ("Celadon Porcelain", "Fortress Alabaster → Frostwatch", "1.90× PROFIT", (255, 218, 102, 255), (54, 38, 16, 246)),
        ("Orenthian Silk", "Orenthia Senate → Frostwatch", "1.85× PROFIT", (124, 222, 255, 255), (18, 40, 58, 246)),
    ]
    tr_w = (926 - 28 - 16) // 3  # 294px each
    trx = x0 + 14
    try0, try1 = y0 + 392, y1 - 14
    for good, path_txt, mult_txt, rcol, rbg in routes:
        _draw_ui_panel(draw, (trx, try0, trx + tr_w, try1), bg=rbg, border=rcol, radius=6, border_w=1)
        _draw_text_safe(draw, (trx + 10, try0 + 8), good, f_body_b, UI_TEXT_CREAM)
        mpw = _measure_text_safe(draw, mult_txt, f_tiny)[0] + 12
        _draw_pill_badge(draw, trx + tr_w - 8 - mpw, try0 + 6, mult_txt, f_tiny, rcol, (14, 16, 24, 238), rcol, pad_x=6, height=21)
        _draw_text_safe(draw, (trx + 10, try0 + 34), path_txt, f_small, rcol)
        _draw_text_safe(draw, (trx + 10, try0 + 50), "Fast-Travel Hub Unlocked  •  Direct Caravan", f_tiny, UI_TEXT_MUTED)
        trx += tr_w + 8

    OUT.mkdir(parents=True, exist_ok=True)
    out = OUT / "screen_08_fortress_facilities_1920x1080.png"
    sheet.save(out, optimize=True)
    return out


def render_all_screens() -> list[Path]:
    """Render all 8 true-to-engine full-screen showcase composite frames."""
    return [
        render_screen_01_title(),
        render_screen_02_greenhollow_dialogue(),
        render_screen_03_battle_6hero_boss(),
        render_screen_04_duel_willow(),
        render_screen_05_army_war_grid(),
        render_screen_06_castle_evolution(),
        render_screen_07_pause_party_save(),
        render_screen_08_fortress_facilities(),
    ]


BIOME_BADGE_STYLES: dict[str, tuple[tuple[int, int, int, int], tuple[int, int, int, int], tuple[int, int, int, int]]] = {
    # biome: (text_col, bg_col, border_col)
    "meadow":   ((168, 242, 158, 255), (24, 52, 28, 245),  (102, 198, 108, 235)),
    "port":     ((134, 224, 252, 255), (18, 46, 68, 245),  (82, 184, 228, 235)),
    "castle":   ((244, 224, 152, 255), (52, 42, 22, 245),  (212, 178, 96, 235)),
    "forest":   ((132, 236, 174, 255), (16, 46, 32, 245),  (74, 186, 122, 235)),
    "city":     ((242, 232, 206, 255), (46, 42, 54, 245),  (198, 182, 146, 235)),
    "marsh":    ((166, 234, 188, 255), (22, 46, 40, 245),  (98, 176, 136, 235)),
    "mountain": ((255, 176, 118, 255), (58, 28, 20, 245),  (228, 124, 68, 235)),
    "snow":     ((192, 234, 255, 255), (24, 44, 66, 245),  (138, 198, 242, 235)),
    "ruins":    ((204, 184, 252, 255), (38, 28, 62, 245),  (154, 128, 218, 235)),
    "palace":   ((255, 156, 166, 255), (62, 20, 30, 245),  (218, 86, 98, 235)),
}


def _is_save_crystal_facility_py(fac: dict, props: list[list[int]]) -> bool:
    """Mirror MapScene._is_save_crystal_facility 1:1."""
    ft = str(fac.get("facility_type", ""))
    if ft in ("save_crystal", "save_point"):
        return True
    lbl = str(fac.get("label", "")).lower()
    if "save" in lbl and "crystal" in lbl:
        return True
    if ft == "inn":
        fx = int(fac.get("x", -1))
        fy = int(fac.get("y", -1))
        if 0 <= fy < len(props) and 0 <= fx < len(props[fy]) and int(props[fy][fx]) == 29:
            return True
    return False


def render_map_image(
    map_id: str,
    tile_px: int = 24,
    include_entities: bool = True,
    highlight_landmarks: bool = True,
) -> Image.Image:
    """Faithfully render a single map with biome tileset, props, MapDepthOverlay, entities,
    and optional subtle MapScene landmark halos (Save Crystals, portals without prop tile, puzzles)."""
    canvas = _build_map_image(map_id, tile_px=tile_px, include_entities=include_entities)
    if not highlight_landmarks:
        return canvas

    bp = json.loads((DATA / "world" / "maps" / f"{map_id}.json").read_text())
    props = bp.get("props", [])
    fx_layer = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fx_layer)
    half = tile_px // 2

    # Save Crystals: subtle ice-cyan diamond aura matching MapScene Save Crystal glow
    for fac in bp.get("facilities", []):
        if _is_save_crystal_facility_py(fac, props):
            cx = int(fac["x"]) * tile_px + half
            cy = int(fac["y"]) * tile_px + half
            r = max(6, int(round(tile_px * 0.56)))
            fd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(92, 232, 255, 58), outline=(158, 246, 255, 195), width=2)

    # Dungeon puzzle switches & reward chests: subtle arcane cyan / antique gold rings
    for pz in bp.get("puzzles", []):
        for sw in pz.get("switches", []):
            sx = int(sw["x"]) * tile_px + half
            sy = int(sw["y"]) * tile_px + half
            r = max(5, int(round(tile_px * 0.48)))
            fd.ellipse([sx - r, sy - r, sx + r, sy + r], fill=(64, 224, 255, 42), outline=(112, 240, 255, 190), width=2)
        rc = pz.get("reward_chest")
        if isinstance(rc, dict) and "x" in rc and "y" in rc:
            rx = int(rc["x"]) * tile_px + half
            ry = int(rc["y"]) * tile_px + half
            r = max(5, int(round(tile_px * 0.48)))
            fd.ellipse([rx - r, ry - r, rx + r, ry + r], fill=(255, 212, 86, 48), outline=(255, 228, 118, 200), width=2)

    canvas.alpha_composite(fx_layer)
    return canvas


def _collect_all_34_maps_ordered() -> list[dict]:
    """Return all map entries from data/world/maps/*.json ordered cleanly by world_graph.json progression."""
    wg_doc = json.loads((DATA / "graphs" / "world_graph.json").read_text())
    wg_maps = wg_doc.get("maps", [])
    wg_by_id = {m["id"]: m for m in wg_maps}

    ordered_ids: list[str] = []
    for m in wg_maps:
        mid = m["id"]
        if (DATA / "world" / "maps" / f"{mid}.json").exists():
            ordered_ids.append(mid)
    seen = set(ordered_ids)
    for mp in sorted((DATA / "world" / "maps").glob("*.json")):
        if mp.stem not in seen:
            ordered_ids.append(mp.stem)
            seen.add(mp.stem)

    entries: list[dict] = []
    for idx, mid in enumerate(ordered_ids, 1):
        bp = json.loads((DATA / "world" / "maps" / f"{mid}.json").read_text())
        meta = wg_by_id.get(mid, {})
        props = bp.get("props", [])
        facs = bp.get("facilities", [])
        sc_count = sum(1 for f in facs if _is_save_crystal_facility_py(f, props))
        entries.append({
            "index": idx,
            "id": mid,
            "name": meta.get("name", bp.get("name", mid.replace("_", " ").title())),
            "region": meta.get("region", bp.get("region", "Silver-Weir Basin")),
            "map_type": meta.get("map_type", bp.get("map_type", "field")),
            "biome": meta.get("biome", bp.get("biome", "meadow")),
            "recommended_level": int(meta.get("recommended_level", bp.get("recommended_level", 1))),
            "width": int(bp["width"]),
            "height": int(bp["height"]),
            "npcs": len(bp.get("npcs", [])),
            "facilities": len(facs),
            "save_crystals": sc_count,
            "chests": len(bp.get("chests", [])),
            "portals": len(bp.get("portals", [])),
            "puzzles": len(bp.get("puzzles", [])),
        })
    return entries


def _render_34_maps_audit_page(
    entries: list[dict],
    all_entries: list[dict],
    title: str,
    subtitle: str,
    out_filename: str,
    include_legend_card: bool = False,
) -> Path:
    """Render up to 18 maps in a crisp 6x3 high-res visual audit contact sheet."""
    cols, rows = 6, 3
    img_w, img_h = 336, 224
    cell_w, cell_h = 356, 308
    pad = 14
    hdr_h = 74

    total_w = cols * cell_w + (cols + 1) * pad
    total_h = hdr_h + rows * cell_h + (rows + 1) * pad
    sheet = Image.new("RGBA", (total_w, total_h), (12, 12, 20, 255))
    draw = ImageDraw.Draw(sheet)

    f_hdr = _load_font(26, bold=True, serif=True)
    f_sub = _load_font(13, bold=False)
    f_name = _load_font(13, bold=True)
    f_meta = _load_font(11, bold=False)
    f_stat = _load_font(11, bold=True)
    f_pill = _load_font(10, bold=True)
    f_leg_h = _load_font(15, bold=True, serif=True)

    # Top header banner
    draw.rectangle([0, 0, total_w, hdr_h], fill=(18, 17, 28, 255))
    draw.line([(0, hdr_h - 2), (total_w, hdr_h - 2)], fill=UI_BORDER_GOLD, width=2)
    _draw_centered_text(draw, (0, 8, total_w, 42), title, f_hdr, UI_TEXT_GOLD)
    _draw_centered_text(draw, (0, 44, total_w, 66), subtitle, f_sub, UI_TEXT_MUTED)

    for slot, item in enumerate(entries):
        c = slot % cols
        r = slot // cols
        x0 = pad + c * (cell_w + pad)
        y0 = hdr_h + pad + r * (cell_h + pad)
        x1 = x0 + cell_w
        y1 = y0 + cell_h

        biome = item["biome"]
        b_txt_col, b_bg_col, b_border_col = BIOME_BADGE_STYLES.get(
            biome, (UI_TEXT_GOLD, (36, 32, 44, 245), UI_BORDER_GOLD)
        )
        _draw_panel(draw, (x0, y0, x1, y1), fill=(20, 19, 30, 255), outline=b_border_col, inner_outline=(72, 68, 86, 150), radius=7)

        # Render full map faithfully with MapDepthOverlay, props, chests, Save Crystals, portals, and entities
        raw_map = render_map_image(item["id"], tile_px=24, include_entities=True, highlight_landmarks=True)
        fitted = ImageOps.contain(raw_map, (img_w, img_h), method=Image.Resampling.LANCZOS)
        vp_x0, vp_y0 = x0 + 10, y0 + 10
        draw.rectangle([vp_x0, vp_y0, vp_x0 + img_w, vp_y0 + img_h], fill=(9, 10, 16, 255), outline=(92, 86, 106, 210), width=1)
        vx = vp_x0 + (img_w - fitted.width) // 2
        vy = vp_y0 + (img_h - fitted.height) // 2
        sheet.paste(fitted, (vx, vy))

        # Subtle top-left index tag over viewport border
        idx_lbl = f"#{item['index']:02d}"
        _draw_pill_badge(draw, vp_x0 + 4, vp_y0 + 4, idx_lbl, f_pill, UI_TEXT_GOLD, (14, 13, 22, 224), UI_BORDER_GOLD, pad_x=5, height=17)

        # Footer metadata strip (y = vp_y0 + img_h + 6 .. y1 - 8)
        fy = vp_y0 + img_h + 7

        # Right-aligned Biome Badge Pill on line 1
        biome_lbl = biome.upper()
        bw = _measure_text_safe(draw, biome_lbl, f_pill)[0] + 12
        bx = x1 - 10 - bw
        _draw_pill_badge(draw, bx, fy, biome_lbl, f_pill, b_txt_col, b_bg_col, b_border_col, pad_x=6, height=18)

        # Left-aligned Map Name (clipped cleanly before badge)
        max_name_w = (bx - 6) - (x0 + 10)
        disp_name = item["name"]
        while len(disp_name) > 8 and _measure_text_safe(draw, disp_name, f_name)[0] > max_name_w:
            disp_name = disp_name[:-2].rstrip() + "…"
        _draw_text_safe(draw, (x0 + 10, fy + 1), disp_name, f_name, UI_TEXT_CREAM)

        # Line 2: id • dims • map_type • Lv
        line2 = f"{item['id']}  •  {item['width']}×{item['height']}  •  {item['map_type']}  •  Lv.{item['recommended_level']}"
        if _measure_text_safe(draw, line2, f_meta)[0] > cell_w - 20:
            line2 = f"{item['id']} • {item['width']}×{item['height']} • {item['map_type']}"
        _draw_text_safe(draw, (x0 + 10, fy + 22), line2, f_meta, UI_TEXT_MUTED)

        # Line 3: Crisp color-coded entity telemetry strip (NPC / Chest / Portal / Save Crystal / Puzzle)
        sy = fy + 41
        sx = x0 + 10
        stats = [
            (f"NPC:{item['npcs']}", (214, 226, 246, 255)),
            (f"CH:{item['chests']}", (252, 206, 108, 255)),
            (f"PT:{item['portals']}", (242, 186, 114, 255)),
            (f"SC:{item['save_crystals']}", (118, 240, 255, 255) if item["save_crystals"] > 0 else (128, 134, 148, 220)),
            (f"FAC:{item['facilities']}", (166, 214, 244, 255)),
        ]
        if item["puzzles"] > 0:
            stats.append((f"PZ:{item['puzzles']}", (142, 242, 174, 255)))
        for st_txt, st_col in stats:
            _draw_text_safe(draw, (sx, sy), st_txt, f_stat, st_col)
            sx += _measure_text_safe(draw, st_txt, f_stat)[0] + 11

    # Optional 2-slot Legend & World Telemetry Card on Sheet B (slots 16 & 17)
    if include_legend_card and len(entries) <= 16:
        lx0 = pad + 4 * (cell_w + pad)
        ly0 = hdr_h + pad + 2 * (cell_h + pad)
        lx1 = lx0 + 2 * cell_w + pad
        ly1 = ly0 + cell_h
        _draw_panel(draw, (lx0, ly0, lx1, ly1), fill=(18, 18, 30, 255), outline=UI_BORDER_GOLD, inner_outline=COL_GOLD_DIM, radius=8)

        _draw_text_safe(draw, (lx0 + 18, ly0 + 14), "34-MAP WORLD & BIOME AUDIT SUMMARY", f_leg_h, UI_TEXT_GOLD)
        _draw_text_safe(
            draw,
            (lx0 + 18, ly0 + 36),
            "Full MapDepthOverlay (6 HD-2D passes) • Biome Tilesets • Props • Chests • Save Crystals • Portals",
            f_meta,
            UI_TEXT_MUTED,
        )
        draw.line([(lx0 + 16, ly0 + 56), (lx1 - 16, ly0 + 56)], fill=COL_GOLD_DIM, width=1)

        # World totals row
        tot_maps = len(all_entries)
        tot_npcs = sum(e["npcs"] for e in all_entries)
        tot_facs = sum(e["facilities"] for e in all_entries)
        tot_chests = sum(e["chests"] for e in all_entries)
        tot_portals = sum(e["portals"] for e in all_entries)
        tot_sc = sum(e["save_crystals"] for e in all_entries)
        tot_puz = sum(e["puzzles"] for e in all_entries)

        kpi_items = [
            ("MAPS", str(tot_maps), UI_TEXT_GOLD),
            ("NPCS", str(tot_npcs), (214, 226, 246, 255)),
            ("CHESTS", str(tot_chests), (252, 206, 108, 255)),
            ("PORTALS", str(tot_portals), (242, 186, 114, 255)),
            ("CRYSTALS", str(tot_sc), (118, 240, 255, 255)),
            ("FACILITIES", str(tot_facs), (166, 214, 244, 255)),
            ("PUZZLES", str(tot_puz), (142, 242, 174, 255)),
        ]
        kw = (lx1 - lx0 - 32 - 6 * 8) // len(kpi_items)
        kx = lx0 + 16
        ky = ly0 + 66
        f_kpi_v = _load_font(18, bold=True)
        for k_lbl, k_val, k_col in kpi_items:
            draw.rounded_rectangle([kx, ky, kx + kw, ky + 48], radius=5, fill=(14, 15, 24, 242), outline=(82, 86, 108, 210), width=1)
            _draw_centered_text(draw, (kx, ky + 4, kx + kw, ky + 28), k_val, f_kpi_v, k_col)
            _draw_centered_text(draw, (kx, ky + 29, kx + kw, ky + 45), k_lbl, f_pill, UI_TEXT_MUTED)
            kx += kw + 8

        # 10-Biome Breakdown Grid (2 rows x 5 cols)
        _draw_text_safe(draw, (lx0 + 18, ly0 + 126), "10 BIOME TILESETS COVERAGE", f_name, UI_TEXT_GOLD)
        biome_counts: dict[str, int] = {}
        for e in all_entries:
            biome_counts[e["biome"]] = biome_counts.get(e["biome"], 0) + 1
        biome_order = ["meadow", "port", "castle", "forest", "city", "marsh", "mountain", "snow", "ruins", "palace"]
        bw_c = (lx1 - lx0 - 32 - 4 * 8) // 5
        for bi, bname in enumerate(biome_order):
            bc = bi % 5
            br = bi // 5
            bx0 = lx0 + 16 + bc * (bw_c + 8)
            by0 = ly0 + 148 + br * 36
            tcol, bgcol, brdcol = BIOME_BADGE_STYLES[bname]
            draw.rounded_rectangle([bx0, by0, bx0 + bw_c, by0 + 28], radius=5, fill=bgcol, outline=brdcol, width=1)
            _draw_centered_text(draw, (bx0, by0, bx0 + bw_c, by0 + 28), f"{bname.upper()} ({biome_counts.get(bname, 0)})", f_pill, tcol)

        # Visual Legend footer
        _draw_text_safe(
            draw,
            (lx0 + 18, ly0 + 232),
            "OVERLAY KEY:  Cyan Ring = Save Crystal / Rune Switch   •   Gold Ring = Secret Vault Reward Chest",
            f_meta,
            (164, 224, 246, 255),
        )
        _draw_text_safe(
            draw,
            (lx0 + 18, ly0 + 252),
            "TELEMETRY KEY:  NPC = Blueprint NPCs  •  CH = Treasure Chests  •  PT = Map Portals  •  SC = Save Crystals  •  FAC = Facilities",
            f_meta,
            UI_TEXT_MUTED,
        )
        _draw_text_safe(
            draw,
            (lx0 + 18, ly0 + 272),
            "RENDER PIPELINE:  24px/tile faithful tileset + 6-pass MapDepthOverlay + hero/NPC shadows → LANCZOS 336×224",
            f_meta,
            UI_TEXT_MUTED,
        )

    OUT.mkdir(parents=True, exist_ok=True)
    out_path = OUT / out_filename
    sheet.save(out_path, optimize=True)
    return out_path


def render_all_34_maps_audit() -> tuple[Path, Path]:
    """Render ALL 34 playable maps into two crisp 6x3 visual audit contact sheets (Maps 1–18 and 19–34)."""
    all_entries = _collect_all_34_maps_ordered()
    page_a = all_entries[:18]
    page_b = all_entries[18:]

    out_a = _render_34_maps_audit_page(
        entries=page_a,
        all_entries=all_entries,
        title=f"THE ASHEN BANNER  —  ALL-34-MAPS VISUAL AUDIT SHEET A (MAPS 01–{len(page_a):02d} OF {len(all_entries)})",
        subtitle="6×3 Grid @ 336×224 LANCZOS  •  Full MapDepthOverlay, Biome Tilesets, Props, Chests, Save Crystals & Portals  •  Narrative Order",
        out_filename="sheet_34_maps_a.png",
        include_legend_card=False,
    )
    out_b = _render_34_maps_audit_page(
        entries=page_b,
        all_entries=all_entries,
        title=f"THE ASHEN BANNER  —  ALL-34-MAPS VISUAL AUDIT SHEET B (MAPS {len(page_a) + 1:02d}–{len(all_entries):02d} OF {len(all_entries)})",
        subtitle="6×3 Grid @ 336×224 LANCZOS  •  Full MapDepthOverlay, Biome Tilesets, Props, Chests, Save Crystals & Portals  •  + World Audit Summary",
        out_filename="sheet_34_maps_b.png",
        include_legend_card=True,
    )
    return (out_a, out_b)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--map", default="")
    ap.add_argument("--duel", action="store_true")
    ap.add_argument("--war", action="store_true")
    ap.add_argument("--dungeons", action="store_true")
    ap.add_argument("--fortress", action="store_true")
    ap.add_argument("--screens", action="store_true")
    ap.add_argument("--cgs", action="store_true")
    ap.add_argument("--backdrops", action="store_true")
    ap.add_argument("--audit-sheets", action="store_true")
    ap.add_argument("--enemy-audit", action="store_true")
    ap.add_argument("--all-maps-audit", action="store_true")
    args = ap.parse_args()
    if args.map:
        print("Rendered:", render_map_preview(args.map))
        return 0
    if args.duel or args.war or args.dungeons or args.fortress or args.screens or args.cgs or args.backdrops or args.audit_sheets or args.enemy_audit or args.all_maps_audit:
        if args.duel:
            print("Rendered duel:", render_duel_preview())
        if args.war:
            print("Rendered war:", render_war_battle_preview())
        if args.dungeons:
            print("Rendered dungeons:", render_10_dungeons_showcase())
        if args.fortress:
            print("Rendered fortress dawn/dusk:", render_fortress_day_dusk_showcase())
        if args.screens:
            for p in render_all_screens():
                print("Rendered screen:", p)
        if args.cgs:
            print("Rendered CG sheet:", render_sheet_12_cgs())
        if args.backdrops:
            print("Rendered backdrop sheet:", render_sheet_15_backdrops())
        if args.audit_sheets:
            audit = audit_portraits_and_battle_sprites()
            bh_stats = audit["battle_heroes_stats"]
            covs = [s["cov_pct"] for s in bh_stats]
            print(
                f"Audit Portraits: {audit['portraits_count']} files | dims={audit['portraits_dims']} "
                f"| blank={len(audit['portraits_blank'])} | dup_hashes={len(audit['portraits_dups'])}"
            )
            print(
                f"Audit Battle Heroes: {audit['battle_heroes_count']} files "
                f"| cov={min(covs):.1f}%..{max(covs):.1f}% (avg {sum(covs)/len(covs):.1f}%) "
                f"| <5%_blank={sum(1 for s in bh_stats if s['cov_pct'] < 5.0)} "
                f"| semi_alpha={sum(1 for s in bh_stats if s['semi_any'] > 0)} "
                f"| stray_specks={sum(1 for s in bh_stats if s['stray_comps'] > 0)} "
                f"| wide_bot>=28px={sum(1 for s in bh_stats if s['max_bot_row'] >= 28)} "
                f"| dup_hashes={len(audit['battle_heroes_dups'])}"
            )
            print("Rendered 82 battle heroes sheet:", render_sheet_82_battle_heroes())
            pa, pb = render_sheet_108_portraits_hi()
            print("Rendered portraits hi A:", pa)
            print("Rendered portraits hi B:", pb)
        if args.enemy_audit:
            eaudit = audit_enemies_bosses_and_walksheets()
            print_enemy_boss_walksheet_audit(eaudit)
            print("Rendered 20 bosses hi sheet:", render_sheet_20_bosses_hi())
            print("Rendered 58 enemies hi sheet:", render_sheet_58_enemies_hi())
        if args.all_maps_audit:
            ma, mb = render_all_34_maps_audit()
            print("Rendered 34-maps audit sheet A:", ma)
            print("Rendered 34-maps audit sheet B:", mb)
        return 0
    for mid in ["fortress_courtyard", "red_lantern_camp", "sunhaven_port", "world_overworld", "frostwatch_village"]:
        print("Rendered map:", render_map_preview(mid))
    print("Rendered battle:", render_battle_preview("bg_red_lantern_night", "boss_malakor_vanguard"))
    print("Rendered battle:", render_battle_preview("bg_vault_of_covenants", "boss_covenant_shade"))
    print("Rendered duel:", render_duel_preview())
    print("Rendered war:", render_war_battle_preview())
    print("Rendered dungeons:", render_10_dungeons_showcase())
    print("Rendered fortress dawn/dusk:", render_fortress_day_dusk_showcase())
    for p in render_all_screens():
        print("Rendered screen:", p)
    for p in render_contact_sheets():
        print("Rendered sheet:", p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
