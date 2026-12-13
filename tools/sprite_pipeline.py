#!/usr/bin/env python3
"""32-bit HD Pixel Art Sprite, Tileset, Enemy/Boss, and UI generator for The Ashen Banner.

Produces crisp, shaded, outlined 32-bit PS1 RPG pixel art:
- 10 biome tilesets (256x256, 8x8 atlas of 32x32 tiles)
- 113 character sprite sheets (108 Stars + 5 antagonists, 192x256: walk + battle poses)
- 70+ enemy & multi-tile boss battle sprites (64x64 and 128x128)
- Ornate Suikoden-style UI panels, icons, cursors, and war-unit tokens
"""
import argparse
import hashlib
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ART = ROOT / "assets" / "art"
TILESETS_DIR = ART / "tilesets"
HERO_SPRITES_DIR = ART / "sprites" / "heroes"
ENEMY_SPRITES_DIR = ART / "sprites" / "enemies"
UI_DIR = ART / "ui"


def hex_to_rgba(h: str, a: int = 255) -> tuple[int, int, int, int]:
    h = (h or "#888888").lstrip("#")
    if len(h) != 6:
        h = "888888"
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shade(col: tuple[int, int, int, int], factor: float) -> tuple[int, int, int, int]:
    r, g, b, a = col
    return (
        max(0, min(255, int(r * factor))),
        max(0, min(255, int(g * factor))),
        max(0, min(255, int(b * factor))),
        a,
    )


def blend(c1, c2, t: float):
    return (
        int(c1[0] * (1 - t) + c2[0] * t),
        int(c1[1] * (1 - t) + c2[1] * t),
        int(c1[2] * (1 - t) + c2[2] * t),
        255,
    )


def add_pixel_outline(img: Image.Image, outline_col=(22, 16, 26, 255)) -> Image.Image:
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 200:
                        dst[x, y] = outline_col
                        break
    return out


BIOME_PALETTES = {
    "meadow": {
        "ground": "#4F8A47", "ground2": "#3E7239", "path": "#C5A879", "water": "#2F6EA6",
        "wall": "#D7C9B1", "wall_trim": "#6B4A32", "roof": "#9E3B33", "stone": "#8A8B8E",
        "foliage": "#2E6A36", "accent": "#E8B94A",
    },
    "port": {
        "ground": "#CBB994", "ground2": "#B5A17C", "path": "#DFD3BA", "water": "#1E6F9F",
        "wall": "#EFE8DA", "wall_trim": "#5B6D82", "roof": "#C15636", "stone": "#9FA6AD",
        "foliage": "#3B7A4B", "accent": "#34A8C7",
    },
    "city": {
        "ground": "#B8B2A6", "ground2": "#9E978B", "path": "#D8D2C5", "water": "#3A78A8",
        "wall": "#E8E1D3", "wall_trim": "#9C7B40", "roof": "#5C2A35", "stone": "#A9A49A",
        "foliage": "#3B7341", "accent": "#D4A43C",
    },
    "forest": {
        "ground": "#366334", "ground2": "#284E29", "path": "#8A6D4B", "water": "#2A5E7A",
        "wall": "#7A583B", "wall_trim": "#4A3220", "roof": "#3E5C34", "stone": "#69736B",
        "foliage": "#1E4C27", "accent": "#9ED86E",
    },
    "marsh": {
        "ground": "#4A5942", "ground2": "#384534", "path": "#6B614C", "water": "#2F4A47",
        "wall": "#666B5E", "wall_trim": "#3B3F36", "roof": "#424F45", "stone": "#5C635A",
        "foliage": "#2B3D2C", "accent": "#76D1B8",
    },
    "mountain": {
        "ground": "#7B6B5C", "ground2": "#625347", "path": "#9E8D7B", "water": "#C84B28",
        "wall": "#5E5855", "wall_trim": "#8F5A32", "roof": "#4A3E3A", "stone": "#6C6662",
        "foliage": "#48593A", "accent": "#F28B30",
    },
    "snow": {
        "ground": "#DCE6EE", "ground2": "#C2D2E0", "path": "#A3B1BD", "water": "#2C587C",
        "wall": "#847261", "wall_trim": "#4E4137", "roof": "#41566E", "stone": "#7D8B99",
        "foliage": "#274D43", "accent": "#8CE0F5",
    },
    "castle": {
        "ground": "#A5A39D", "ground2": "#8E8C86", "path": "#C9B99B", "water": "#336E9E",
        "wall": "#DFDBD2", "wall_trim": "#8B1E24", "roof": "#3A4E6C", "stone": "#96948F",
        "foliage": "#3B7A44", "accent": "#E8BE54",
    },
    "ruins": {
        "ground": "#5A5A64", "ground2": "#484852", "path": "#77747E", "water": "#2B5E78",
        "wall": "#6E6C76", "wall_trim": "#3E3D47", "roof": "#494754", "stone": "#7E7C87",
        "foliage": "#3D5E4A", "accent": "#66B2FF",
    },
    "palace": {
        "ground": "#3A3742", "ground2": "#2C2933", "path": "#8E1F2A", "water": "#29415A",
        "wall": "#4D4959", "wall_trim": "#C9A145", "roof": "#2A1F29", "stone": "#5C5868",
        "foliage": "#2E4A3E", "accent": "#F0C451",
    },
}


def draw_tile_dither(px, ox, oy, c1, c2, rng, speckles=18):
    for y in range(32):
        for x in range(32):
            use_c2 = ((x + y) % 4 == 0 and (x * 3 + y * 5) % 7 == 0)
            px[ox + x, oy + y] = c2 if use_c2 else c1
    for _ in range(speckles):
        sx, sy = rng.randint(1, 30), rng.randint(1, 30)
        col = shade(c1, rng.choice([0.86, 1.12]))
        px[ox + sx, oy + sy] = col
        if rng.random() < 0.4:
            px[ox + min(31, sx + 1), oy + sy] = shade(col, 0.92)


def generate_biome_tileset(biome: str, pal: dict) -> Path:
    """Create a 256x256 (8x8 grid of 32x32 tiles) lush 32-bit pixel tileset."""
    rng = random.Random(int(hashlib.md5(biome.encode()).hexdigest()[:8], 16))
    img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    px = img.load()
    d = ImageDraw.Draw(img)

    g1 = hex_to_rgba(pal["ground"])
    g2 = hex_to_rgba(pal["ground2"])
    pth = hex_to_rgba(pal["path"])
    wat = hex_to_rgba(pal["water"])
    wal = hex_to_rgba(pal["wall"])
    trm = hex_to_rgba(pal["wall_trim"])
    rof = hex_to_rgba(pal["roof"])
    stn = hex_to_rgba(pal["stone"])
    fol = hex_to_rgba(pal["foliage"])
    acc = hex_to_rgba(pal["accent"])

    # Tile index helper: (col, row) -> (ox, oy)
    def pos(idx):
        return (idx % 8) * 32, (idx // 8) * 32

    # 0: Base ground
    draw_tile_dither(px, *pos(0), g1, g2, rng, 26)
    # 1: Ground variant with grass tufts / flowers / pebbles
    ox, oy = pos(1)
    draw_tile_dither(px, ox, oy, g1, g2, rng, 20)
    for _ in range(6):
        fx, fy = rng.randint(3, 27), rng.randint(3, 27)
        d.line([(ox + fx, oy + fy), (ox + fx - 1, oy + fy - 3)], fill=shade(g1, 1.25))
        d.line([(ox + fx + 1, oy + fy), (ox + fx + 2, oy + fy - 3)], fill=shade(g2, 0.85))
        if rng.random() < 0.5:
            px[ox + fx, oy + fy - 4] = acc
    # 2: Dirt / Cobble Path
    ox, oy = pos(2)
    draw_tile_dither(px, ox, oy, pth, shade(pth, 0.88), rng, 30)
    for y in range(0, 32, 8):
        for x in range(0, 32, 10):
            shift = 4 if (y // 8) % 2 else 0
            bx = ox + (x + shift) % 28
            d.rectangle([bx, oy + y, min(ox + 31, bx + 7), min(oy + 31, oy + y + 6)], outline=shade(pth, 0.72))
    # 3: Stone Plaza / Floorboard
    ox, oy = pos(3)
    draw_tile_dither(px, ox, oy, stn, shade(stn, 0.9), rng, 15)
    for y in range(0, 32, 8):
        d.line([(ox, oy + y), (ox + 31, oy + y)], fill=shade(stn, 0.68))
        for x in range((y // 8 % 2) * 8, 32, 16):
            d.line([(ox + x, oy + y), (ox + x, oy + y + 7)], fill=shade(stn, 0.68))
            d.line([(ox + x + 1, oy + y + 1), (ox + x + 14, oy + y + 1)], fill=shade(stn, 1.12))
    # 4: Water / Lava animated-look tile
    ox, oy = pos(4)
    draw_tile_dither(px, ox, oy, wat, shade(wat, 0.85), rng, 16)
    for wy in (6, 15, 24):
        wx = rng.randint(2, 14)
        d.line([(ox + wx, oy + wy), (ox + wx + 10, oy + wy)], fill=shade(wat, 1.38))
        d.line([(ox + wx + 2, oy + wy + 1), (ox + wx + 8, oy + wy + 1)], fill=shade(wat, 1.15))
    # 5: Wooden Bridge
    ox, oy = pos(5)
    draw_tile_dither(px, ox, oy, trm, shade(trm, 0.88), rng, 10)
    for x in range(0, 32, 4):
        d.line([(ox + x, oy), (ox + x, oy + 31)], fill=shade(trm, 0.55))
        d.line([(ox + x + 1, oy + 2), (ox + x + 1, oy + 29)], fill=shade(trm, 1.18))
    d.rectangle([ox, oy, ox + 31, oy + 3], fill=shade(trm, 0.7))
    d.rectangle([ox, oy + 28, ox + 31, oy + 31], fill=shade(trm, 0.7))
    # 6: Interior Wood Floor
    ox, oy = pos(6)
    wood = hex_to_rgba("#8F6743")
    draw_tile_dither(px, ox, oy, wood, shade(wood, 0.92), rng, 12)
    for y in range(0, 32, 6):
        d.line([(ox, oy + y), (ox + 31, oy + y)], fill=shade(wood, 0.65))
        d.line([(ox, oy + y + 1), (ox + 31, oy + y + 1)], fill=shade(wood, 1.1))
    # 7: Royal Crimson Carpet
    ox, oy = pos(7)
    carp = hex_to_rgba("#8C1E28")
    draw_tile_dither(px, ox, oy, carp, shade(carp, 0.9), rng, 10)
    d.rectangle([ox + 2, oy, ox + 29, oy + 31], outline=acc)
    d.rectangle([ox + 5, oy + 4, ox + 26, oy + 27], outline=shade(acc, 0.8))

    # Row 1 (8..15): Walls, Roofs, Doors, Windows
    # 8: Stone/Brick Wall
    ox, oy = pos(8)
    draw_tile_dither(px, ox, oy, wal, shade(wal, 0.9), rng, 14)
    for y in range(0, 32, 8):
        d.line([(ox, oy + y), (ox + 31, oy + y)], fill=shade(wal, 0.55))
        for x in range(((y // 8) % 2) * 8, 32, 16):
            d.line([(ox + x, oy + y), (ox + x, oy + y + 7)], fill=shade(wal, 0.55))
    d.rectangle([ox, oy + 28, ox + 31, oy + 31], fill=shade(wal, 0.5))
    # 9: Half-Timbered Wall with Candle Window
    ox, oy = pos(9)
    draw_tile_dither(px, ox, oy, wal, shade(wal, 0.92), rng, 8)
    d.rectangle([ox, oy, ox + 31, oy + 31], outline=trm, width=2)
    d.rectangle([ox + 9, oy + 8, ox + 22, oy + 21], fill=(248, 212, 122, 255), outline=trm, width=2)
    d.line([(ox + 15, oy + 8), (ox + 15, oy + 21)], fill=trm)
    d.line([(ox + 9, oy + 14), (ox + 22, oy + 14)], fill=trm)
    # 10: Shingle Roof
    ox, oy = pos(10)
    draw_tile_dither(px, ox, oy, rof, shade(rof, 0.85), rng, 18)
    for y in range(0, 32, 6):
        d.line([(ox, oy + y), (ox + 31, oy + y)], fill=shade(rof, 0.6))
        for x in range((y // 6 % 2) * 4, 32, 8):
            d.line([(ox + x, oy + y), (ox + x, min(oy + 31, oy + y + 5))], fill=shade(rof, 0.7))
    # 11: Wooden Arched Door
    ox, oy = pos(11)
    draw_tile_dither(px, ox, oy, wal, shade(wal, 0.9), rng, 8)
    d.rounded_rectangle([ox + 6, oy + 4, ox + 25, oy + 31], radius=7, fill=trm, outline=shade(trm, 0.45), width=2)
    d.line([(ox + 16, oy + 5), (ox + 16, oy + 31)], fill=shade(trm, 0.55))
    d.ellipse([ox + 19, oy + 18, ox + 22, oy + 21], fill=acc)
    # 12: Castle Battlement / Crenellation
    ox, oy = pos(12)
    draw_tile_dither(px, ox, oy, stn, shade(stn, 0.88), rng, 12)
    d.rectangle([ox, oy, ox + 31, oy + 10], fill=(0, 0, 0, 0))
    for bx in (0, 12, 24):
        d.rectangle([ox + bx, oy + 2, ox + min(31, bx + 7), oy + 12], fill=shade(stn, 1.12), outline=shade(stn, 0.5))
    # 13: Ashen Banner Wall Standard
    ox, oy = pos(13)
    draw_tile_dither(px, ox, oy, wal, shade(wal, 0.9), rng, 10)
    d.polygon([(ox + 8, oy + 3), (ox + 23, oy + 3), (ox + 23, oy + 26), (ox + 15, oy + 21), (ox + 8, oy + 26)],
              fill=(140, 28, 38, 255), outline=(235, 195, 92, 255))
    d.ellipse([ox + 13, oy + 10, ox + 18, oy + 15], fill=(245, 210, 110, 255))
    # 14: Cliff / Mountain Rock
    ox, oy = pos(14)
    rk = shade(stn, 0.72)
    draw_tile_dither(px, ox, oy, rk, shade(rk, 0.82), rng, 28)
    d.polygon([(ox + 2, oy + 30), (ox + 10, oy + 6), (ox + 22, oy + 4), (ox + 30, oy + 30)], fill=stn, outline=shade(rk, 0.5))
    d.line([(ox + 10, oy + 6), (ox + 16, oy + 28)], fill=shade(stn, 1.2))
    # 15: Stairs Down/Up
    ox, oy = pos(15)
    for step in range(6):
        sy = oy + step * 5
        d.rectangle([ox + 2, sy, ox + 29, sy + 4], fill=shade(stn, 1.15 - step * 0.1), outline=shade(stn, 0.45))

    # Row 2 (16..23): Trees, Props, Chests, Lanterns, Shrine, Tablet of Stars
    # 16: Lush Pixel Tree (transparent bg)
    ox, oy = pos(16)
    d.ellipse([ox + 7, oy + 24, ox + 25, oy + 30], fill=(15, 20, 15, 110))
    d.rectangle([ox + 13, oy + 18, ox + 18, oy + 28], fill=(96, 62, 38, 255), outline=(45, 28, 18, 255))
    d.ellipse([ox + 4, oy + 4, ox + 27, oy + 22], fill=fol, outline=shade(fol, 0.45))
    d.ellipse([ox + 7, oy + 3, ox + 24, oy + 16], fill=shade(fol, 1.25))
    d.ellipse([ox + 10, oy + 5, ox + 20, oy + 12], fill=shade(fol, 1.48))
    # 17: Weeping Willow / Pine Special Tree
    ox, oy = pos(17)
    d.ellipse([ox + 5, oy + 25, ox + 27, oy + 30], fill=(15, 20, 15, 110))
    d.rectangle([ox + 13, oy + 16, ox + 19, oy + 28], fill=(90, 62, 42, 255))
    for i in range(4):
        y0 = oy + 2 + i * 5
        d.polygon([(ox + 16, y0), (ox + 5 + i, y0 + 9), (ox + 27 - i, y0 + 9)], fill=shade(fol, 1.2 - i * 0.1), outline=shade(fol, 0.45))
    # 18: Treasure Chest (Closed)
    ox, oy = pos(18)
    d.ellipse([ox + 6, oy + 24, ox + 26, oy + 29], fill=(0, 0, 0, 95))
    d.rounded_rectangle([ox + 6, oy + 11, ox + 25, oy + 26], radius=3, fill=(138, 78, 36, 255), outline=(38, 22, 12, 255), width=2)
    d.line([(ox + 6, oy + 17), (ox + 25, oy + 17)], fill=(235, 195, 80, 255), width=2)
    d.rectangle([ox + 14, oy + 15, ox + 18, oy + 20], fill=(245, 215, 105, 255), outline=(60, 40, 15, 255))
    # 19: Treasure Chest (Open)
    ox, oy = pos(19)
    d.rounded_rectangle([ox + 6, oy + 15, ox + 25, oy + 26], radius=2, fill=(110, 60, 28, 255), outline=(38, 22, 12, 255), width=2)
    d.rectangle([ox + 7, oy + 7, ox + 24, oy + 15], fill=(75, 42, 22, 255), outline=(235, 195, 80, 255))
    # 20: Red Lantern Post
    ox, oy = pos(20)
    d.rectangle([ox + 14, oy + 12, ox + 17, oy + 29], fill=(72, 48, 30, 255))
    d.ellipse([ox + 9, oy + 4, ox + 22, oy + 17], fill=(220, 56, 42, 255), outline=(110, 24, 18, 255), width=2)
    d.ellipse([ox + 12, oy + 7, ox + 19, oy + 14], fill=(255, 214, 115, 255))
    # 21: Stone Tablet of 108 Stars
    ox, oy = pos(21)
    d.rounded_rectangle([ox + 6, oy + 3, ox + 25, oy + 29], radius=4, fill=(120, 130, 148, 255), outline=(42, 46, 58, 255), width=2)
    for sy in range(7, 25, 4):
        d.line([(ox + 10, oy + sy), (ox + 21, oy + sy)], fill=(240, 215, 130, 255))
    # 22: Blacksmith Anvil & Forge
    ox, oy = pos(22)
    d.rectangle([ox + 5, oy + 16, ox + 26, oy + 24], fill=(72, 76, 86, 255), outline=(24, 24, 30, 255), width=2)
    d.polygon([(ox + 3, oy + 14), (ox + 28, oy + 14), (ox + 24, oy + 20), (ox + 8, oy + 20)], fill=(112, 118, 130, 255), outline=(24, 24, 30, 255))
    d.ellipse([ox + 11, oy + 5, ox + 20, oy + 13], fill=(255, 138, 42, 255))
    # 23: Campfire / Torch Brazier
    ox, oy = pos(23)
    d.ellipse([ox + 6, oy + 19, ox + 25, oy + 28], fill=(95, 88, 82, 255), outline=(32, 28, 26, 255))
    d.polygon([(ox + 16, oy + 5), (ox + 9, oy + 21), (ox + 23, oy + 21)], fill=(238, 102, 30, 255))
    d.polygon([(ox + 16, oy + 10), (ox + 12, oy + 21), (ox + 20, oy + 21)], fill=(255, 224, 102, 255))

    # Row 3 (24..31): Market Stall, Tavern Table, Bed, Fountain, Dock Boat, Rune Pedestal, Portal Glow, Signpost
    # 24: Market Stall Awning
    ox, oy = pos(24)
    for i in range(4):
        c = (182, 42, 46, 255) if i % 2 == 0 else (240, 230, 205, 255)
        d.rectangle([ox + 2 + i * 7, oy + 4, ox + 9 + i * 7, oy + 16], fill=c, outline=(55, 25, 20, 255))
    d.rectangle([ox + 4, oy + 16, ox + 27, oy + 28], fill=(128, 86, 48, 255), outline=(48, 30, 18, 255))
    # 25: Tavern Table & Mug
    ox, oy = pos(25)
    d.ellipse([ox + 4, oy + 8, ox + 27, oy + 26], fill=(138, 92, 52, 255), outline=(52, 32, 18, 255), width=2)
    d.rectangle([ox + 12, oy + 12, ox + 17, oy + 18], fill=(230, 195, 95, 255), outline=(60, 40, 20, 255))
    # 26: Inn Bed
    ox, oy = pos(26)
    d.rectangle([ox + 5, oy + 3, ox + 26, oy + 28], fill=(116, 74, 42, 255), outline=(42, 24, 14, 255), width=2)
    d.rectangle([ox + 7, oy + 5, ox + 24, oy + 11], fill=(242, 238, 228, 255))
    d.rectangle([ox + 7, oy + 12, ox + 24, oy + 26], fill=(154, 42, 52, 255))
    # 27: Stone Fountain / Shrine
    ox, oy = pos(27)
    d.ellipse([ox + 3, oy + 6, ox + 28, oy + 28], fill=stn, outline=shade(stn, 0.45), width=2)
    d.ellipse([ox + 7, oy + 10, ox + 24, oy + 24], fill=wat)
    d.ellipse([ox + 13, oy + 12, ox + 18, oy + 17], fill=(220, 245, 255, 255))
    # 28: River Boat
    ox, oy = pos(28)
    d.polygon([(ox + 3, oy + 16), (ox + 10, oy + 8), (ox + 26, oy + 8), (ox + 29, oy + 16), (ox + 25, oy + 24), (ox + 10, oy + 24)],
              fill=(136, 86, 46, 255), outline=(45, 28, 16, 255))
    d.rectangle([ox + 14, oy + 6, ox + 16, oy + 22], fill=(235, 228, 212, 255))
    # 29: Glowing Rune Pedestal
    ox, oy = pos(29)
    d.rectangle([ox + 8, oy + 16, ox + 23, oy + 29], fill=stn, outline=shade(stn, 0.4), width=2)
    d.ellipse([ox + 10, oy + 4, ox + 21, oy + 15], fill=acc, outline=(255, 255, 255, 255))
    # 30: Map Transition Portal Marker
    ox, oy = pos(30)
    d.ellipse([ox + 6, oy + 6, ox + 25, oy + 25], fill=(acc[0], acc[1], acc[2], 140), outline=(255, 248, 210, 230), width=2)
    d.polygon([(ox + 16, oy + 9), (ox + 22, oy + 16), (ox + 16, oy + 23), (ox + 10, oy + 16)], fill=(255, 246, 195, 220))
    # 31: Wooden Signpost
    ox, oy = pos(31)
    d.rectangle([ox + 14, oy + 14, ox + 17, oy + 29], fill=(96, 62, 34, 255))
    d.rectangle([ox + 5, oy + 6, ox + 26, oy + 16], fill=(166, 122, 74, 255), outline=(54, 34, 18, 255), width=2)
    d.line([(ox + 8, oy + 10), (ox + 23, oy + 10)], fill=(72, 46, 24, 255))
    d.line([(ox + 8, oy + 13), (ox + 19, oy + 13)], fill=(72, 46, 24, 255))

    TILESETS_DIR.mkdir(parents=True, exist_ok=True)
    out = TILESETS_DIR / f"tileset_{biome}.png"
    img.save(out, format="PNG", optimize=True)
    return out


def draw_hero_frame(
    star: dict,
    direction: int,
    step: int,
    pose: str = "walk",
) -> Image.Image:
    """Draw a crisp 32x32 32-bit PS1 JRPG character sprite frame with shading & weapon."""
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    pal = star.get("sprite_palette", {})
    c_prim = hex_to_rgba(pal.get("primary", "#3A5A8A"))
    c_sec = hex_to_rgba(pal.get("secondary", "#8C2A32"))
    c_hair = hex_to_rgba(pal.get("hair", "#3A2820"))
    c_skin = hex_to_rgba(pal.get("skin", "#F0C8A4"))
    c_acc = hex_to_rgba(pal.get("accent", "#E6BE52"))
    wtype = star.get("weapon_type", "sword")
    sid = star.get("id", "hero")
    seed = int(hashlib.md5(sid.encode()).hexdigest()[:8], 16)

    bob = 0
    leg_l, leg_r = 0, 0
    arm_shift = 0
    if pose == "walk":
        if step == 1:
            bob, leg_l, leg_r = -1, -2, 2
        elif step == 2:
            bob, leg_l, leg_r = -1, 2, -2
    elif pose == "idle_b":
        bob = -1 if step % 2 == 1 else 0
    elif pose == "attack":
        arm_shift = -4 if step == 0 else 5
        bob = -1 if step == 1 else 0
    elif pose == "cast":
        bob = -2
    elif pose == "hurt":
        arm_shift = -3
    elif pose == "victory":
        bob = -2 if step % 2 else 0

    # Ground shadow
    d.ellipse([9, 27, 23, 30], fill=(12, 10, 18, 120))

    # Cape / Cloak behind
    if seed % 3 != 0 or star.get("role") in ("vanguard", "mage", "strategist", "lancer"):
        d.polygon([(10, 15 + bob), (22, 15 + bob), (24, 26 + bob), (8, 26 + bob)], fill=shade(c_sec, 0.78))

    # Boots / Legs
    d.rectangle([11, 23 + max(0, leg_l), 14, 28 + min(1, leg_l)], fill=shade(c_sec, 0.55))
    d.rectangle([18, 23 + max(0, leg_r), 21, 28 + min(1, leg_r)], fill=shade(c_sec, 0.55))

    # Torso / Tunic / Armor
    d.rounded_rectangle([10, 14 + bob, 22, 24 + bob], radius=2, fill=c_prim)
    d.rectangle([10, 14 + bob, 14, 23 + bob], fill=shade(c_prim, 1.16))
    d.rectangle([19, 14 + bob, 22, 23 + bob], fill=shade(c_prim, 0.82))
    # Belt & sash / armor clasp
    d.rectangle([10, 20 + bob, 22, 22 + bob], fill=shade(c_sec, 0.7))
    d.rectangle([15, 20 + bob, 17, 22 + bob], fill=c_acc)
    # Shoulder pads
    d.rectangle([8, 14 + bob, 11, 18 + bob], fill=c_sec)
    d.rectangle([21, 14 + bob, 24, 18 + bob], fill=c_sec)

    # Arms
    ax_l = 8 + (arm_shift if pose == "attack" else 0)
    ax_r = 22 + (arm_shift if pose == "attack" else 0)
    if pose in ("cast", "victory"):
        d.rectangle([7, 9 + bob, 10, 16 + bob], fill=c_prim)
        d.rectangle([7, 8 + bob, 10, 10 + bob], fill=c_skin)
        d.rectangle([22, 9 + bob, 25, 16 + bob], fill=c_prim)
        d.rectangle([22, 8 + bob, 25, 10 + bob], fill=c_skin)
    else:
        d.rectangle([max(3, ax_l), 15 + bob, max(6, ax_l + 2), 21 + bob], fill=c_skin)
        d.rectangle([min(26, ax_r), 15 + bob, min(28, ax_r + 2), 21 + bob], fill=c_skin)

    # Head
    d.rounded_rectangle([11, 5 + bob, 21, 14 + bob], radius=3, fill=c_skin)
    # Hair (varied silhouette by seed)
    hair_style = seed % 4
    d.rounded_rectangle([10, 3 + bob, 22, 9 + bob], radius=3, fill=c_hair)
    d.rectangle([12, 4 + bob, 18, 6 + bob], fill=shade(c_hair, 1.25))
    if hair_style == 1:  # Long hair
        d.rectangle([9, 7 + bob, 12, 16 + bob], fill=c_hair)
        d.rectangle([20, 7 + bob, 23, 16 + bob], fill=c_hair)
    elif hair_style == 2:  # Spiky / headband
        d.rectangle([10, 7 + bob, 22, 8 + bob], fill=c_acc)
    elif hair_style == 3:  # Hat / hood / wolf ears
        if "wolf" in (star.get("bio", "") + star.get("name", "")).lower() or sid == "fenris":
            d.polygon([(10, 5 + bob), (12, 1 + bob), (14, 5 + bob)], fill=c_hair)
            d.polygon([(18, 5 + bob), (20, 1 + bob), (22, 5 + bob)], fill=c_hair)
        else:
            d.rectangle([9, 2 + bob, 23, 6 + bob], fill=c_sec)

    # Face / Eyes depending on direction (0=down, 1=left, 2=right, 3=up)
    if direction == 0:
        d.rectangle([13, 9 + bob, 14, 11 + bob], fill=(28, 22, 34, 255))
        d.rectangle([18, 9 + bob, 19, 11 + bob], fill=(28, 22, 34, 255))
    elif direction == 1:
        d.rectangle([12, 9 + bob, 13, 11 + bob], fill=(28, 22, 34, 255))
    elif direction == 2:
        d.rectangle([19, 9 + bob, 20, 11 + bob], fill=(28, 22, 34, 255))
    else:
        # Facing up: back of hair covers head
        d.rounded_rectangle([10, 5 + bob, 22, 13 + bob], radius=2, fill=c_hair)

    # Battle weapon rendering
    if pose in ("idle_b", "attack", "victory"):
        wx = 25 if pose != "attack" or step == 0 else 28
        wy = 16 + bob
        steel = (210, 222, 236, 255)
        if wtype in ("sword", "greatsword"):
            length = 12 if wtype == "greatsword" else 9
            d.line([(wx, wy), (wx + (2 if pose == "attack" else 0), wy - length)], fill=steel, width=2)
            d.line([(wx - 2, wy - 1), (wx + 2, wy - 1)], fill=c_acc, width=2)
        elif wtype == "spear":
            d.line([(wx - 4, wy + 5), (wx + 3, wy - 12)], fill=(138, 92, 48, 255), width=2)
            d.polygon([(wx + 3, wy - 14), (wx + 1, wy - 9), (wx + 5, wy - 9)], fill=steel)
        elif wtype == "tonfa":
            d.line([(7, wy), (3, wy - 5)], fill=(145, 96, 52, 255), width=2)
            d.line([(wx, wy), (wx + 4, wy - 5)], fill=(145, 96, 52, 255), width=2)
        elif wtype == "bow":
            d.arc([wx - 4, wy - 8, wx + 4, wy + 6], start=-70, end=70, fill=(148, 98, 52, 255), width=2)
            d.line([(wx - 1, wy - 7), (wx - 1, wy + 5)], fill=(235, 230, 215, 255))
        elif wtype in ("staff", "grimoire"):
            d.line([(wx, wy + 6), (wx, wy - 10)], fill=(130, 84, 44, 255), width=2)
            d.ellipse([wx - 2, wy - 13, wx + 2, wy - 9], fill=c_acc)
        elif wtype in ("axe", "hammer"):
            d.line([(wx, wy + 4), (wx, wy - 10)], fill=(128, 82, 44, 255), width=2)
            d.rectangle([wx - 3, wy - 11, wx + 3, wy - 6], fill=steel)
        elif wtype in ("daggers", "claws"):
            d.line([(6, wy), (3, wy - 5)], fill=steel, width=2)
            d.line([(wx, wy), (wx + 3, wy - 5)], fill=steel, width=2)

    # Cast aura ring
    if pose == "cast":
        d.ellipse([5, 4, 26, 27], outline=(c_acc[0], c_acc[1], c_acc[2], 210), width=1)
        d.ellipse([13, 1, 18, 6], fill=(255, 244, 175, 230))

    return add_pixel_outline(img)


def generate_hero_sheet(star: dict) -> Path:
    """Create 192x256 (6 cols x 8 rows of 32x32) sprite sheet."""
    sheet = Image.new("RGBA", (192, 256), (0, 0, 0, 0))
    # Rows 0..3: walk cycles (Down, Left, Right, Up), cols 0..2 walk, cols 3..5 mirror/idle
    for direction in range(4):
        for col in range(6):
            step = col % 3
            fr = draw_hero_frame(star, direction, step, "walk")
            sheet.paste(fr, (col * 32, direction * 32))
    # Row 4: Battle Idle (facing left for player side on right of screen, or right)
    for col in range(6):
        fr = draw_hero_frame(star, 1, col % 2, "idle_b")
        sheet.paste(fr, (col * 32, 4 * 32))
    # Row 5: Battle Attack (windup -> swing)
    for col in range(6):
        fr = draw_hero_frame(star, 1, 0 if col < 3 else 1, "attack")
        sheet.paste(fr, (col * 32, 5 * 32))
    # Row 6: Rune Cast & Hurt
    for col in range(3):
        sheet.paste(draw_hero_frame(star, 1, col, "cast"), (col * 32, 6 * 32))
    for col in range(3, 6):
        sheet.paste(draw_hero_frame(star, 1, col, "hurt"), (col * 32, 6 * 32))
    # Row 7: Victory Pose
    for col in range(6):
        sheet.paste(draw_hero_frame(star, 0, col % 2, "victory"), (col * 32, 7 * 32))

    HERO_SPRITES_DIR.mkdir(parents=True, exist_ok=True)
    out = HERO_SPRITES_DIR / f"{star['id']}.png"
    sheet.save(out, format="PNG", optimize=True)
    return out


def generate_enemy_sprite(enemy: dict) -> Path:
    """Generate crisp 64x64 (or 128x128 for bosses) pixel art enemy sprite."""
    is_boss = bool(enemy.get("is_boss"))
    sz = 128 if is_boss else 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    eid = enemy["id"]
    seed = int(hashlib.md5(eid.encode()).hexdigest()[:8], 16)
    rng = random.Random(seed)
    archetype = (enemy.get("archetype") or enemy.get("category") or "soldier").lower()

    pal_choices = [
        ("#5A2430", "#C89B42", "#D8C8B8"),
        ("#2F465E", "#8EAAC4", "#E2D5C0"),
        ("#3B593E", "#9ED468", "#42362C"),
        ("#4D355C", "#D678F0", "#C9B8D8"),
        ("#6B3B24", "#F08C34", "#9E8272"),
        ("#2A3A48", "#78D8F5", "#DCE8F2"),
    ]
    p_hex, a_hex, s_hex = pal_choices[seed % len(pal_choices)]
    c1 = hex_to_rgba(enemy.get("color_primary", p_hex))
    c2 = hex_to_rgba(enemy.get("color_accent", a_hex))
    c3 = hex_to_rgba(s_hex)

    # Shadow
    d.ellipse([int(sz * 0.16), int(sz * 0.80), int(sz * 0.84), int(sz * 0.94)], fill=(12, 8, 16, 125))

    cx, cy = sz // 2, sz // 2
    if any(k in archetype + eid for k in ("beast", "wolf", "boar", "bear", "serpent", "wyrm", "dragon", "griffin")):
        # Creature / Beast / Wyrm silhouette
        d.ellipse([int(sz * 0.18), int(sz * 0.34), int(sz * 0.78), int(sz * 0.78)], fill=c1)
        d.ellipse([int(sz * 0.24), int(sz * 0.40), int(sz * 0.62), int(sz * 0.68)], fill=shade(c1, 1.22))
        # Head & jaws
        d.ellipse([int(sz * 0.60), int(sz * 0.20), int(sz * 0.88), int(sz * 0.50)], fill=c1)
        d.polygon([(int(sz * 0.70), int(sz * 0.22)), (int(sz * 0.66), int(sz * 0.08)), (int(sz * 0.78), int(sz * 0.22))], fill=c2)
        d.ellipse([int(sz * 0.74), int(sz * 0.28), int(sz * 0.80), int(sz * 0.34)], fill=(255, 220, 70, 255))
        # Wings or spikes
        if any(k in archetype + eid for k in ("wyrm", "dragon", "griffin", "bat", "hawk")):
            d.polygon([(cx, int(sz * 0.40)), (int(sz * 0.12), int(sz * 0.10)), (int(sz * 0.46), int(sz * 0.24))], fill=c2)
        # Legs
        for lx in (0.28, 0.44, 0.58, 0.70):
            d.rectangle([int(sz * lx), int(sz * 0.66), int(sz * (lx + 0.08)), int(sz * 0.86)], fill=shade(c1, 0.75))
    elif any(k in archetype + eid for k in ("golem", "construct", "automaton", "colossus", "covenant", "shade", "wraith")):
        # Hulking / Ethereal Construct or Covenant Spirit
        d.polygon([(cx, int(sz * 0.10)), (int(sz * 0.82), int(sz * 0.38)), (int(sz * 0.70), int(sz * 0.82)), (int(sz * 0.30), int(sz * 0.82)), (int(sz * 0.18), int(sz * 0.38))], fill=c1)
        d.polygon([(cx, int(sz * 0.18)), (int(sz * 0.68), int(sz * 0.42)), (cx, int(sz * 0.70)), (int(sz * 0.32), int(sz * 0.42))], fill=shade(c1, 1.25))
        # Floating rune halo
        d.ellipse([int(sz * 0.22), int(sz * 0.08), int(sz * 0.78), int(sz * 0.44)], outline=c2, width=max(2, sz // 24))
        # Glowing eyes / core
        d.ellipse([int(sz * 0.40), int(sz * 0.32), int(sz * 0.47), int(sz * 0.38)], fill=(255, 245, 170, 255))
        d.ellipse([int(sz * 0.53), int(sz * 0.32), int(sz * 0.60), int(sz * 0.38)], fill=(255, 245, 170, 255))
        d.ellipse([int(sz * 0.44), int(sz * 0.48), int(sz * 0.56), int(sz * 0.60)], fill=c2)
    else:
        # Armored Soldier / Knight / Warlord / Mage / Bandit
        # Cloak
        d.polygon([(int(sz * 0.28), int(sz * 0.34)), (int(sz * 0.72), int(sz * 0.34)), (int(sz * 0.80), int(sz * 0.82)), (int(sz * 0.20), int(sz * 0.82))], fill=shade(c1, 0.72))
        # Boots
        d.rectangle([int(sz * 0.34), int(sz * 0.66), int(sz * 0.46), int(sz * 0.86)], fill=shade(c1, 0.55))
        d.rectangle([int(sz * 0.54), int(sz * 0.66), int(sz * 0.66), int(sz * 0.86)], fill=shade(c1, 0.55))
        # Cuirass
        d.rounded_rectangle([int(sz * 0.30), int(sz * 0.34), int(sz * 0.70), int(sz * 0.68)], radius=sz // 12, fill=c1)
        d.rectangle([int(sz * 0.34), int(sz * 0.42), int(sz * 0.66), int(sz * 0.48)], fill=c2)
        # Pauldrons
        d.ellipse([int(sz * 0.18), int(sz * 0.32), int(sz * 0.38), int(sz * 0.50)], fill=c2)
        d.ellipse([int(sz * 0.62), int(sz * 0.32), int(sz * 0.82), int(sz * 0.50)], fill=c2)
        # Helm / Head
        d.ellipse([int(sz * 0.36), int(sz * 0.14), int(sz * 0.64), int(sz * 0.38)], fill=c3)
        d.arc([int(sz * 0.34), int(sz * 0.10), int(sz * 0.66), int(sz * 0.34)], start=180, end=360, fill=c1, width=max(4, sz // 10))
        if is_boss:
            # Crown / Horns / Plume
            d.polygon([(int(sz * 0.36), int(sz * 0.18)), (int(sz * 0.26), int(sz * 0.04)), (int(sz * 0.44), int(sz * 0.16))], fill=c2)
            d.polygon([(int(sz * 0.64), int(sz * 0.18)), (int(sz * 0.74), int(sz * 0.04)), (int(sz * 0.56), int(sz * 0.16))], fill=c2)
        # Eyes
        d.rectangle([int(sz * 0.42), int(sz * 0.24), int(sz * 0.47), int(sz * 0.28)], fill=(255, 220, 80, 255) if is_boss else (30, 20, 25, 255))
        d.rectangle([int(sz * 0.53), int(sz * 0.24), int(sz * 0.58), int(sz * 0.28)], fill=(255, 220, 80, 255) if is_boss else (30, 20, 25, 255))
        # Weapon
        d.line([(int(sz * 0.76), int(sz * 0.56)), (int(sz * 0.90), int(sz * 0.14))], fill=(220, 228, 240, 255), width=max(3, sz // 18))
        d.line([(int(sz * 0.72), int(sz * 0.50)), (int(sz * 0.84), int(sz * 0.56))], fill=c2, width=max(3, sz // 20))

    img = add_pixel_outline(img)
    ENEMY_SPRITES_DIR.mkdir(parents=True, exist_ok=True)
    out = ENEMY_SPRITES_DIR / f"{eid}.png"
    img.save(out, format="PNG", optimize=True)
    return out


def generate_ui_assets() -> list[Path]:
    UI_DIR.mkdir(parents=True, exist_ok=True)
    created = []

    # 1. Ornate Suikoden-style 9-slice panel (96x96)
    panel = Image.new("RGBA", (96, 96), (24, 20, 34, 232))
    d = ImageDraw.Draw(panel)
    d.rectangle([0, 0, 95, 95], outline=(18, 12, 22, 255), width=2)
    d.rectangle([2, 2, 93, 93], outline=(218, 178, 86, 255), width=3)
    d.rectangle([6, 6, 89, 89], outline=(138, 36, 44, 255), width=2)
    for cx, cy in ((5, 5), (86, 5), (5, 86), (86, 86)):
        d.rectangle([cx, cy, cx + 5, cy + 5], fill=(248, 218, 128, 255))
    p_out = UI_DIR / "ui_panel_frame.png"
    panel.save(p_out)
    created.append(p_out)

    # 2. Pointing Cursor Gauntlet / Arrow (32x32)
    cur = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    dc = ImageDraw.Draw(cur)
    dc.polygon([(4, 6), (26, 16), (4, 26), (10, 16)], fill=(246, 208, 102, 255), outline=(42, 20, 18, 255))
    dc.polygon([(8, 10), (20, 16), (8, 22), (12, 16)], fill=(255, 245, 195, 255))
    c_out = UI_DIR / "ui_cursor.png"
    cur.save(c_out)
    created.append(c_out)

    # 3. Star Icons (Heaven Gold, Earth Silver, Empty)
    for name, fill_c in [("star_heaven", (248, 208, 92, 255)), ("star_earth", (190, 214, 236, 255)), ("star_locked", (72, 74, 86, 255))]:
        si = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        ds = ImageDraw.Draw(si)
        pts = []
        for i in range(10):
            ang = math.radians(i * 36 - 90)
            r = 13 if i % 2 == 0 else 5.5
            pts.append((16 + r * math.cos(ang), 16 + r * math.sin(ang)))
        ds.polygon(pts, fill=fill_c, outline=(32, 24, 34, 255))
        so = UI_DIR / f"icon_{name}.png"
        si.save(so)
        created.append(so)

    # 4. War Unit Tokens (48x48)
    war_types = {
        "infantry": ("#9E2832", "I"),
        "cavalry": ("#C88A2E", "C"),
        "archer": ("#387A46", "A"),
        "mage": ("#5B3E94", "M"),
        "navy": ("#2C6B9E", "N"),
        "support": ("#7A6A4E", "S"),
    }
    for utype, (col, _) in war_types.items():
        tk = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        dt = ImageDraw.Draw(tk)
        base = hex_to_rgba(col)
        dt.rounded_rectangle([4, 4, 43, 43], radius=8, fill=base, outline=(242, 210, 118, 255), width=3)
        if utype == "infantry":
            dt.polygon([(24, 10), (35, 20), (31, 36), (17, 36), (13, 20)], fill=(235, 235, 242, 255))
        elif utype == "cavalry":
            dt.polygon([(14, 34), (18, 14), (30, 12), (35, 20), (26, 24), (32, 34)], fill=(248, 236, 198, 255))
        elif utype == "archer":
            dt.arc([12, 10, 32, 38], start=-75, end=75, fill=(248, 236, 198, 255), width=3)
            dt.line([(16, 24), (36, 24)], fill=(255, 255, 255, 255), width=2)
        elif utype == "mage":
            dt.ellipse([14, 14, 34, 34], fill=(224, 198, 255, 255), outline=(255, 255, 255, 255), width=2)
        elif utype == "navy":
            dt.polygon([(10, 28), (38, 28), (33, 36), (15, 36)], fill=(245, 230, 195, 255))
            dt.polygon([(24, 10), (34, 25), (24, 25)], fill=(255, 255, 255, 255))
        else:
            dt.rectangle([20, 12, 28, 36], fill=(255, 245, 205, 255))
            dt.rectangle([12, 20, 36, 28], fill=(255, 245, 205, 255))
        to = UI_DIR / f"war_unit_{utype}.png"
        tk.save(to)
        created.append(to)

    return created


def verify_all() -> int:
    errors = []
    for biome in BIOME_PALETTES:
        p = TILESETS_DIR / f"tileset_{biome}.png"
        if not p.exists() or p.stat().st_size < 1024:
            errors.append(f"Missing tileset: {p.name}")
    stars_path = DATA / "characters" / "stars_108.json"
    hero_count = 0
    if stars_path.exists():
        for s in json.loads(stars_path.read_text()).get("stars", []):
            p = HERO_SPRITES_DIR / f"{s['id']}.png"
            if not p.exists():
                errors.append(f"Missing hero sprite: {p.name}")
            else:
                hero_count += 1
    enemies_path = DATA / "combat" / "enemies.json"
    enemy_count = 0
    if enemies_path.exists():
        for e in json.loads(enemies_path.read_text()).get("enemies", []):
            p = ENEMY_SPRITES_DIR / f"{e['id']}.png"
            if not p.exists():
                errors.append(f"Missing enemy sprite: {p.name}")
            else:
                enemy_count += 1
    ui_count = len(list(UI_DIR.glob("*.png"))) if UI_DIR.exists() else 0
    if ui_count < 10:
        errors.append(f"Expected >= 10 UI sprites, found {ui_count}")
    print(json.dumps({
        "tilesets": len(BIOME_PALETTES),
        "hero_sprites": hero_count,
        "enemy_sprites": enemy_count,
        "ui_sprites": ui_count,
        "errors_count": len(errors),
        "sample_errors": errors[:12],
    }, indent=2))
    return 1 if errors else 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--generate", action="store_true")
    ap.add_argument("--verify", action="store_true")
    args = ap.parse_args()
    if args.verify:
        return verify_all()

    for biome, pal in BIOME_PALETTES.items():
        generate_biome_tileset(biome, pal)
    generate_ui_assets()

    # Generate antagonist hero sheets too
    antags = [
        {"id": "soren", "weapon_type": "sword", "role": "strategist", "sprite_palette": {"primary": "#2A2F3D", "secondary": "#8C98A8", "hair": "#1C1E26", "skin": "#F2CEAE", "accent": "#E8C96C"}},
        {"id": "malakor", "weapon_type": "greatsword", "role": "vanguard", "sprite_palette": {"primary": "#24181E", "secondary": "#9E1B24", "hair": "#E4DFD4", "skin": "#EED8CC", "accent": "#F2A832"}},
        {"id": "cassian", "weapon_type": "spear", "role": "vanguard", "sprite_palette": {"primary": "#4A525E", "secondary": "#8C262E", "hair": "#8C9096", "skin": "#E6BC9A", "accent": "#D6B254"}},
        {"id": "corvus", "weapon_type": "staff", "role": "strategist", "sprite_palette": {"primary": "#4C2452", "secondary": "#C49B3E", "hair": "#98969E", "skin": "#ECD0B8", "accent": "#D42E3E"}},
    ]
    for a in antags:
        generate_hero_sheet(a)

    stars_path = DATA / "characters" / "stars_108.json"
    if stars_path.exists():
        stars = json.loads(stars_path.read_text()).get("stars", [])
        for s in stars:
            generate_hero_sheet(s)
        print(f"[SPRITES] Generated {len(stars)} Star sprite sheets + {len(antags)} antagonists.")

    enemies_path = DATA / "combat" / "enemies.json"
    if enemies_path.exists():
        enemies = json.loads(enemies_path.read_text()).get("enemies", [])
        for e in enemies:
            generate_enemy_sprite(e)
        print(f"[SPRITES] Generated {len(enemies)} enemy/boss sprites.")

    print(f"[SPRITES] Generated {len(BIOME_PALETTES)} biome tilesets and UI assets.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
