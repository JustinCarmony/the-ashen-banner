#!/usr/bin/env python3
"""2D Map Blueprint Compiler & Graph/BFS Reachability Verifier for The Ashen Banner.

Generates all 34 playable 2D tilemap JSON blueprints in `data/world/maps/<id>.json`
from `data/graphs/world_graph.json`, using the exact 32-tile tileset atlas defined
in `tools/sprite_pipeline.py` and collision rules in `src/world/MapScene.gd`.

Usage:
    python3 tools/map_compiler.py --generate
    python3 tools/map_compiler.py --verify
    python3 tools/map_compiler.py --generate --verify
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import random
import sys
from collections import deque
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = ROOT / "data"
WORLD_GRAPH_PATH = DATA_DIR / "graphs" / "world_graph.json"
MAPS_OUT_DIR = DATA_DIR / "world" / "maps"
ITEMS_PATH = DATA_DIR / "combat" / "items.json"
SHOPS_PATH = DATA_DIR / "castle" / "shops.json"

# Exact tile indices from tools/sprite_pipeline.py
T_GROUND = 0
T_DETAIL = 1
T_PATH = 2
T_PLAZA = 3
T_WATER = 4       # Water (or Lava in mountain biome)
T_BRIDGE = 5
T_WOOD = 6
T_CARPET = 7
T_WALL = 8
T_TIMBER = 9      # Half-timbered wall w/ glowing window
T_ROOF = 10
T_DOOR = 11       # Walkable arched door
T_BATTLEMENT = 12
T_BANNER = 13     # Ashen Banner wall standard
T_CLIFF = 14
T_STAIRS = 15     # Walkable stairs
T_TREE = 16
T_WILLOW = 17     # Weeping willow / pine tree
T_CHEST = 18      # Walkable closed chest prop
T_CHEST_OPEN = 19
T_LANTERN = 20    # Walkable red lantern post
T_TABLET = 21     # Walkable Stone Tablet of 108 Stars
T_ANVIL = 22      # Solid forge anvil
T_FIRE = 23       # Walkable campfire / torch brazier
T_STALL = 24      # Solid market stall
T_TABLE = 25      # Solid tavern table
T_BED = 26        # Walkable inn bed
T_FOUNTAIN = 27   # Solid stone fountain
T_BOAT = 28       # Walkable river boat
T_RUNE = 29       # Walkable glowing rune pedestal
T_PORTAL = 30     # Walkable portal glow marker
T_SIGN = 31       # Walkable wooden signpost

# Must match `src/world/MapScene.gd` line 115 exactly!
SOLID_TILES = frozenset({4, 8, 9, 10, 12, 13, 14, 16, 17, 22, 24, 25, 27})

# Tiered chest loot tables (used if data/combat/items.json isn't present yet,
# or intersected/mapped when items.json is available).
FALLBACK_LOOT_TIERS: dict[int, list[tuple[str, int, int]]] = {
    1: [
        ("item_herb_poultice", 3, 180),
        ("item_antidote_leaf", 2, 150),
        ("item_camp_ration", 2, 220),
        ("item_leather_vest", 1, 250),
        ("item_bronze_buckler", 1, 300),
    ],
    2: [
        ("item_herb_poultice", 4, 420),
        ("item_camp_ration", 3, 480),
        ("item_iron_cuirass", 1, 550),
        ("item_silver_amulet", 1, 600),
        ("item_mega_poultice", 2, 500),
    ],
    3: [
        ("item_mega_poultice", 3, 850),
        ("item_revive_incense", 1, 950),
        ("item_steel_helm", 1, 1100),
        ("item_ember_brooch", 1, 1200),
        ("item_camp_ration", 4, 900),
    ],
    4: [
        ("item_mega_poultice", 4, 1500),
        ("item_revive_incense", 2, 1750),
        ("item_mithril_mail", 1, 2100),
        ("item_gale_boots", 1, 1900),
        ("item_star_elixir", 1, 2400),
    ],
    5: [
        ("item_star_elixir", 2, 3200),
        ("item_revive_incense", 3, 2800),
        ("item_sovereign_plate", 1, 4000),
        ("item_covenant_ring", 1, 4500),
        ("item_imperial_cloak", 1, 3600),
    ],
}


def load_tiered_loot() -> dict[int, list[tuple[str, int, int]]]:
    """Load real items from data/combat/items.json if available, else fallback."""
    if not ITEMS_PATH.exists():
        return FALLBACK_LOOT_TIERS
    try:
        doc = json.loads(ITEMS_PATH.read_text(encoding="utf-8"))
        items = doc.get("items", [])
        if not items:
            return FALLBACK_LOOT_TIERS
        sorted_items = sorted(items, key=lambda x: int(x.get("price", 100)))
        n = len(sorted_items)
        tiers: dict[int, list[tuple[str, int, int]]] = {t: [] for t in range(1, 6)}
        for idx, it in enumerate(sorted_items):
            tier = min(5, max(1, 1 + (idx * 5) // max(1, n)))
            iid = str(it["id"])
            price = int(it.get("price", 150 * tier))
            itype = str(it.get("type", "consumable")).lower()
            qty = 2 if itype == "consumable" else 1
            potch = max(150, int(price * 0.65) + tier * 120)
            tiers[tier].append((iid, qty, potch))
        for t in range(1, 6):
            if not tiers[t]:
                tiers[t] = FALLBACK_LOOT_TIERS[t]
        return tiers
    except Exception:
        return FALLBACK_LOOT_TIERS


def level_to_tier(rec_level: int) -> int:
    if rec_level <= 9:
        return 1
    if rec_level <= 19:
        return 2
    if rec_level <= 30:
        return 3
    if rec_level <= 42:
        return 4
    return 5


class MapCanvas:
    """Rich architectural 2D tilemap builder with guaranteed BFS reachability."""

    def __init__(
        self,
        meta: dict[str, Any],
        width: int,
        height: int,
        base_ground: int = T_GROUND,
        loot_tiers: dict[int, list[tuple[str, int, int]]] | None = None,
    ) -> None:
        self.meta = meta
        self.map_id: str = meta["id"]
        self.width = width
        self.height = height
        self.rng = random.Random(int(hashlib.md5(self.map_id.encode()).hexdigest()[:8], 16))
        self.ground: list[list[int]] = [[base_ground for _ in range(width)] for _ in range(height)]
        self.props: list[list[int]] = [[-1 for _ in range(width)] for _ in range(height)]
        self.spawns: dict[str, list[int]] = {}
        self.portals: list[dict[str, Any]] = []
        self.chests: list[dict[str, Any]] = []
        self.facilities: list[dict[str, Any]] = []
        self.npcs: list[dict[str, Any]] = []
        self._occupied: set[tuple[int, int]] = set()
        self._portal_coords: set[tuple[int, int]] = set()
        self._loot_tiers = loot_tiers or FALLBACK_LOOT_TIERS
        self._tier = level_to_tier(int(meta.get("recommended_level", 1)))
        self._chest_seq = 0

    def in_bounds(self, x: int, y: int) -> bool:
        return 0 <= x < self.width and 0 <= y < self.height

    def in_interior(self, x: int, y: int) -> bool:
        return 1 <= x < self.width - 1 and 1 <= y < self.height - 1

    def is_walkable(self, x: int, y: int) -> bool:
        if not self.in_bounds(x, y):
            return False
        return (self.ground[y][x] not in SOLID_TILES) and (self.props[y][x] not in SOLID_TILES)

    def set_ground(self, x: int, y: int, tile: int) -> None:
        if self.in_bounds(x, y):
            self.ground[y][x] = tile

    def set_prop(self, x: int, y: int, tile: int) -> None:
        if self.in_bounds(x, y):
            self.props[y][x] = tile

    def clear_walkable(self, x: int, y: int, fallback_ground: int = T_PATH) -> None:
        if not self.in_bounds(x, y):
            return
        if self.ground[y][x] in SOLID_TILES:
            self.ground[y][x] = T_BRIDGE if self.ground[y][x] == T_WATER else fallback_ground
        if self.props[y][x] in SOLID_TILES:
            self.props[y][x] = -1

    def fill_rect(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        ground: int | None = None,
        prop: int | None = None,
    ) -> None:
        for yy in range(max(0, y), min(self.height, y + h)):
            for xx in range(max(0, x), min(self.width, x + w)):
                if ground is not None:
                    self.ground[yy][xx] = ground
                if prop is not None:
                    self.props[yy][xx] = prop

    def dither_ground(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        base: int = T_GROUND,
        detail: int = T_DETAIL,
        chance: float = 0.24,
    ) -> None:
        for yy in range(max(0, y), min(self.height, y + h)):
            for xx in range(max(0, x), min(self.width, x + w)):
                self.ground[yy][xx] = detail if self.rng.random() < chance else base

    def border(
        self,
        tile: int,
        as_prop: bool = False,
        thickness: int = 1,
        under_ground: int | None = None,
    ) -> None:
        for t in range(thickness):
            for x in range(self.width):
                for y in (t, self.height - 1 - t):
                    if as_prop:
                        if under_ground is not None:
                            self.ground[y][x] = under_ground
                        self.props[y][x] = tile
                    else:
                        self.ground[y][x] = tile
                        self.props[y][x] = -1
            for y in range(self.height):
                for x in (t, self.width - 1 - t):
                    if as_prop:
                        if under_ground is not None:
                            self.ground[y][x] = under_ground
                        self.props[y][x] = tile
                    else:
                        self.ground[y][x] = tile
                        self.props[y][x] = -1

    def draw_road(
        self,
        x1: int,
        y1: int,
        x2: int,
        y2: int,
        tile: int = T_PATH,
        width: int = 2,
        horiz_first: bool = True,
    ) -> None:
        """Draw an L-shaped road; automatically places bridges over water tiles."""
        def paint(px: int, py: int) -> None:
            for dy in range(width):
                for dx in range(width):
                    nx, ny = px + dx, py + dy
                    if self.in_interior(nx, ny):
                        if self.ground[ny][nx] in (T_WATER, T_BRIDGE):
                            self.ground[ny][nx] = T_BRIDGE
                        else:
                            self.ground[ny][nx] = tile
                        if self.props[ny][nx] in SOLID_TILES:
                            self.props[ny][nx] = -1

        cx, cy = x1, y1
        if horiz_first:
            step = 1 if x2 >= cx else -1
            while cx != x2:
                paint(cx, cy)
                cx += step
            step = 1 if y2 >= cy else -1
            while cy != y2:
                paint(cx, cy)
                cy += step
            paint(cx, cy)
        else:
            step = 1 if y2 >= cy else -1
            while cy != y2:
                paint(cx, cy)
                cy += step
            step = 1 if x2 >= cx else -1
            while cx != x2:
                paint(cx, cy)
                cx += step
            paint(cx, cy)

    def draw_river_horizontal(self, y_center: int, thickness: int = 3, wave: int = 1, x0: int = 0, x1: int | None = None) -> None:
        x1 = self.width if x1 is None else x1
        for x in range(max(0, x0), min(self.width, x1)):
            offset = int(round(math.sin(x * 0.25) * wave)) if wave else 0
            yc = y_center + offset
            for dy in range(-(thickness // 2), (thickness + 1) // 2):
                yy = yc + dy
                if self.in_bounds(x, yy):
                    self.ground[yy][x] = T_WATER
                    self.props[yy][x] = -1

    def draw_river_vertical(self, x_center: int, thickness: int = 3, wave: int = 1, y0: int = 0, y1: int | None = None) -> None:
        y1 = self.height if y1 is None else y1
        for y in range(max(0, y0), min(self.height, y1)):
            offset = int(round(math.sin(y * 0.28) * wave)) if wave else 0
            xc = x_center + offset
            for dx in range(-(thickness // 2), (thickness + 1) // 2):
                xx = xc + dx
                if self.in_bounds(xx, y):
                    self.ground[y][xx] = T_WATER
                    self.props[y][xx] = -1

    def draw_bridge(self, x: int, y: int, w: int, h: int, tile: int = T_BRIDGE) -> None:
        self.fill_rect(x, y, w, h, ground=tile, prop=-1)

    def draw_building(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        roof: int = T_ROOF,
        wall: int = T_TIMBER,
        corner_wall: int = T_WALL,
        door_dx: int | None = None,
        roof_rows: int | None = None,
        banner: bool = False,
    ) -> tuple[int, int]:
        """Draw a crisp 2D RPG building facade with shingle roof, windows & arched door.
        Returns the tile coordinate directly in front of the door (walkable entrance).
        """
        r_rows = roof_rows if roof_rows is not None else max(1, h - 2)
        if door_dx is None:
            door_dx = w // 2
        for dy in range(h):
            for dx in range(w):
                xx, yy = x + dx, y + dy
                if not self.in_bounds(xx, yy):
                    continue
                self.props[yy][xx] = -1
                if dy < r_rows:
                    self.ground[yy][xx] = roof
                elif dy == h - 1 and dx == door_dx:
                    self.ground[yy][xx] = T_DOOR
                elif dx == 0 or dx == w - 1:
                    self.ground[yy][xx] = corner_wall
                elif banner and dy == r_rows and dx in (door_dx - 1, door_dx + 1):
                    self.ground[yy][xx] = T_BANNER
                else:
                    self.ground[yy][xx] = wall
        front = (x + door_dx, min(self.height - 2, y + h))
        self.clear_walkable(front[0], front[1], T_PATH)
        return front

    def draw_room(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        floor: int = T_WOOD,
        wall: int = T_WALL,
        doors: list[tuple[int, int]] | None = None,
        carpet_center: bool = False,
        banners_top: bool = False,
    ) -> None:
        """Draw an interior walled chamber with walkable openings."""
        for dy in range(h):
            for dx in range(w):
                xx, yy = x + dx, y + dy
                if not self.in_bounds(xx, yy):
                    continue
                is_edge = dy == 0 or dy == h - 1 or dx == 0 or dx == w - 1
                if is_edge:
                    if banners_top and dy == 0 and dx % 3 == 1 and 0 < dx < w - 1:
                        self.ground[yy][xx] = T_BANNER
                    else:
                        self.ground[yy][xx] = wall
                    self.props[yy][xx] = -1
                else:
                    self.ground[yy][xx] = floor
                    self.props[yy][xx] = -1
        if carpet_center and w >= 5 and h >= 5:
            self.fill_rect(x + 2, y + 2, w - 4, h - 4, ground=T_CARPET)
        for dx, dy in (doors or []):
            xx, yy = x + dx, y + dy
            if self.in_bounds(xx, yy):
                self.ground[yy][xx] = floor
                self.props[yy][xx] = -1

    def draw_plaza(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        tile: int = T_PLAZA,
        lanterns: bool = True,
        fountain_offset: tuple[int, int] | None = None,
    ) -> None:
        self.fill_rect(x, y, w, h, ground=tile, prop=-1)
        if lanterns and w >= 4 and h >= 4:
            for lx, ly in (
                (x, y),
                (x + w - 1, y),
                (x, y + h - 1),
                (x + w - 1, y + h - 1),
            ):
                if self.in_interior(lx, ly):
                    self.set_prop(lx, ly, T_LANTERN)
        if fountain_offset is not None:
            fx, fy = x + fountain_offset[0], y + fountain_offset[1]
            if self.in_interior(fx, fy):
                self.set_prop(fx, fy, T_FOUNTAIN)

    def draw_grove(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        tree: int = T_TREE,
        density: float = 0.45,
        keep_clear: set[tuple[int, int]] | None = None,
    ) -> None:
        keep_clear = keep_clear or set()
        for yy in range(max(1, y), min(self.height - 1, y + h)):
            for xx in range(max(1, x), min(self.width - 1, x + w)):
                if (xx, yy) in keep_clear or (xx, yy) in self._occupied:
                    continue
                if self.ground[yy][xx] in (T_GROUND, T_DETAIL) and self.props[yy][xx] == -1:
                    if self.rng.random() < density:
                        self.props[yy][xx] = tree

    def _find_free_walkable_near(self, x: int, y: int, avoid_portals: bool = True) -> tuple[int, int]:
        x = max(1, min(self.width - 2, x))
        y = max(1, min(self.height - 2, y))
        for r in range(0, 7):
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    nx, ny = x + dx, y + dy
                    if not self.in_interior(nx, ny):
                        continue
                    if (nx, ny) in self._occupied:
                        continue
                    if avoid_portals and (nx, ny) in self._portal_coords:
                        continue
                    if self.is_walkable(nx, ny):
                        return (nx, ny)
        # Fallback: carve the requested tile itself
        self.clear_walkable(x, y, T_PLAZA)
        return (x, y)

    def set_default_spawn(self, x: int, y: int) -> tuple[int, int]:
        x = max(2, min(self.width - 3, x))
        y = max(2, min(self.height - 3, y))
        self.clear_walkable(x, y, T_PLAZA)
        # Ensure 3x3 breathing room around default spawn for dynamic Star spawns
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                nx, ny = x + dx, y + dy
                if self.in_interior(nx, ny) and (nx, ny) not in self._portal_coords:
                    if self.ground[ny][nx] in SOLID_TILES:
                        self.ground[ny][nx] = T_PLAZA
                    if self.props[ny][nx] in SOLID_TILES:
                        self.props[ny][nx] = -1
        self.spawns["default"] = [x, y]
        return (x, y)

    def add_portal(
        self,
        x: int,
        y: int,
        conn: dict[str, Any],
        inward_dir: tuple[int, int] | None = None,
        ground_tile: int | None = None,
        place_sign: bool = False,
    ) -> tuple[int, int]:
        x = max(1, min(self.width - 2, x))
        y = max(1, min(self.height - 2, y))
        # Avoid stacking two portals on identical tile
        if (x, y) in self._occupied:
            x, y = self._find_free_walkable_near(x, y, avoid_portals=True)
        if ground_tile is not None:
            self.ground[y][x] = ground_tile
        else:
            self.clear_walkable(x, y, T_PATH)
        self.props[y][x] = T_PORTAL
        self._occupied.add((x, y))
        self._portal_coords.add((x, y))

        target_map = conn["target_map"]
        portal_entry = {
            "x": x,
            "y": y,
            "target_map": target_map,
            "label": conn.get("label", target_map.replace("_", " ").title()),
            "spawn_id": f"from_{self.map_id}",
            "direction": conn.get("direction", "outside"),
            "unlock_flag": conn.get("unlock_flag", None),
        }
        self.portals.append(portal_entry)

        # Compute clean arrival spawn 1 tile inward from the portal
        if inward_dir is None:
            dx = 1 if x <= 2 else (-1 if x >= self.width - 3 else 0)
            dy = 1 if y <= 2 else (-1 if y >= self.height - 3 else 0)
            if dx == 0 and dy == 0:
                dy = 1 if y < self.height // 2 else -1
            inward_dir = (dx, dy)
        sx = max(1, min(self.width - 2, x + inward_dir[0]))
        sy = max(1, min(self.height - 2, y + inward_dir[1]))
        if (sx, sy) == (x, y) or (sx, sy) in self._portal_coords:
            for ddx, ddy in ((0, 1), (0, -1), (1, 0), (-1, 0)):
                tx, ty = x + ddx, y + ddy
                if self.in_interior(tx, ty) and (tx, ty) not in self._portal_coords:
                    sx, sy = tx, ty
                    break
        self.clear_walkable(sx, sy, T_PATH)
        self.spawns[f"from_{target_map}"] = [sx, sy]

        if place_sign:
            for ddx, ddy in ((1, 0), (-1, 0), (0, -1), (0, 1)):
                tx, ty = x + ddx, y + ddy
                if (
                    self.in_interior(tx, ty)
                    and (tx, ty) not in self._occupied
                    and (tx, ty) != (sx, sy)
                    and self.is_walkable(tx, ty)
                    and self.props[ty][tx] == -1
                ):
                    self.props[ty][tx] = T_SIGN
                    break
        return (x, y)

    def add_chest(
        self,
        x: int,
        y: int,
        item_id: str | None = None,
        qty: int | None = None,
        potch: int | None = None,
        tier_override: int | None = None,
    ) -> tuple[int, int]:
        self._chest_seq += 1
        tier = tier_override or self._tier
        pool = self._loot_tiers.get(tier, FALLBACK_LOOT_TIERS[1])
        pick = pool[(self._chest_seq - 1 + self.rng.randint(0, 99)) % len(pool)]
        final_item = item_id or pick[0]
        final_qty = qty if qty is not None else pick[1]
        final_potch = potch if potch is not None else pick[2]

        cx, cy = self._find_free_walkable_near(x, y, avoid_portals=True)
        self.clear_walkable(cx, cy, T_PLAZA)
        self.props[cy][cx] = T_CHEST
        self._occupied.add((cx, cy))
        self.chests.append({
            "id": f"chest_{self._chest_seq:02d}",
            "x": cx,
            "y": cy,
            "item_id": final_item,
            "qty": final_qty,
            "potch": final_potch,
        })
        return (cx, cy)

    def add_facility(
        self,
        facility_type: str,
        label: str,
        x: int,
        y: int,
        npc_id: str = "",
        shop_id: str = "",
        prop_at: int | None = None,
        prop_behind: int | None = None,
    ) -> tuple[int, int]:
        fx, fy = self._find_free_walkable_near(x, y, avoid_portals=True)
        self.clear_walkable(fx, fy, T_PLAZA)
        if prop_at is not None and prop_at not in SOLID_TILES:
            self.props[fy][fx] = prop_at
        if prop_behind is not None and self.in_interior(fx, fy - 1):
            if (fx, fy - 1) not in self._occupied and (fx, fy - 1) not in self._portal_coords:
                if self.ground[fy - 1][fx] in SOLID_TILES:
                    self.ground[fy - 1][fx] = T_PLAZA
                self.props[fy - 1][fx] = prop_behind
        self._occupied.add((fx, fy))
        entry: dict[str, Any] = {
            "facility_type": facility_type,
            "label": label,
            "x": fx,
            "y": fy,
        }
        if npc_id:
            entry["npc_id"] = npc_id
        if shop_id:
            entry["shop_id"] = shop_id
        self.facilities.append(entry)
        return (fx, fy)

    def add_npc(
        self,
        name: str,
        x: int,
        y: int,
        chatter: str,
        sprite_id: str = "",
        dialogue_id: str = "",
        role: str = "townsfolk",
    ) -> tuple[int, int]:
        nx, ny = self._find_free_walkable_near(x, y, avoid_portals=True)
        self.clear_walkable(nx, ny, T_PLAZA)
        self._occupied.add((nx, ny))
        entry: dict[str, Any] = {
            "name": name,
            "x": nx,
            "y": ny,
            "role": role,
            "chatter": chatter,
        }
        if sprite_id:
            entry["sprite_id"] = sprite_id
        if dialogue_id:
            entry["dialogue_id"] = dialogue_id
        self.npcs.append(entry)
        return (nx, ny)

    def bfs_reachable(self, start: tuple[int, int]) -> set[tuple[int, int]]:
        sx, sy = start
        if not self.is_walkable(sx, sy):
            return set()
        seen: set[tuple[int, int]] = {(sx, sy)}
        q: deque[tuple[int, int]] = deque([(sx, sy)])
        while q:
            cx, cy = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = cx + dx, cy + dy
                if (nx, ny) not in seen and self.is_walkable(nx, ny):
                    seen.add((nx, ny))
                    q.append((nx, ny))
        return seen

    def ensure_all_reachable(self) -> None:
        """Guarantee every portal, chest, facility, NPC & spawn is 100% reachable from default spawn."""
        if "default" not in self.spawns:
            self.set_default_spawn(self.width // 2, self.height // 2)
        start = (self.spawns["default"][0], self.spawns["default"][1])
        self.clear_walkable(start[0], start[1], T_PLAZA)

        targets: list[tuple[int, int]] = []
        for p in self.portals:
            targets.append((p["x"], p["y"]))
        for c in self.chests:
            targets.append((c["x"], c["y"]))
        for f in self.facilities:
            targets.append((f["x"], f["y"]))
        for n in self.npcs:
            targets.append((n["x"], n["y"]))
        for sp in self.spawns.values():
            targets.append((sp[0], sp[1]))

        # Keep center safe for MapScene dynamic recruitable Stars too
        center_tile = (self.width // 2, self.height // 2)
        if not self.is_walkable(*center_tile):
            self.clear_walkable(center_tile[0], center_tile[1], T_PLAZA)
        targets.append(center_tile)

        reachable = self.bfs_reachable(start)
        for tx, ty in targets:
            if (tx, ty) in reachable:
                continue
            # Find nearest already-reachable tile and carve a clean path/bridge
            best = min(reachable, key=lambda r: abs(r[0] - tx) + abs(r[1] - ty))
            cx, cy = tx, ty
            self.clear_walkable(cx, cy, T_PATH)
            while (cx, cy) != best:
                if cx != best[0]:
                    cx += 1 if best[0] > cx else -1
                elif cy != best[1]:
                    cy += 1 if best[1] > cy else -1
                if not self.is_walkable(cx, cy):
                    self.clear_walkable(cx, cy, T_PATH)
            reachable = self.bfs_reachable(start)

    def to_blueprint(self) -> dict[str, Any]:
        self.ensure_all_reachable()
        return {
            "id": self.map_id,
            "name": self.meta["name"],
            "region": self.meta.get("region", ""),
            "map_type": self.meta.get("map_type", "field"),
            "biome": self.meta.get("biome", "meadow"),
            "bgm": self.meta.get("bgm", "bgm_town_peaceful"),
            "recommended_level": int(self.meta.get("recommended_level", 1)),
            "width": self.width,
            "height": self.height,
            "ground": self.ground,
            "props": self.props,
            "spawns": self.spawns,
            "portals": self.portals,
            "chests": self.chests,
            "facilities": self.facilities,
            "npcs": self.npcs,
        }


def conn_by_target(meta: dict[str, Any]) -> dict[str, dict[str, Any]]:
    return {c["target_map"]: c for c in meta.get("connections", [])}


# =============================================================================
# BESPOKE MAP BUILDERS — ALL 34 MAPS OF THE SILVER-WEIR BASIN
# =============================================================================

def build_world_overworld(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Grand 40x28 regional map of the Silver-Weir Basin with all 15 hub portals."""
    c = MapCanvas(meta, 40, 28, T_GROUND, loot)
    c.dither_ground(0, 0, 40, 28, T_GROUND, T_DETAIL, 0.28)
    c.border(T_CLIFF, as_prop=False, thickness=1)

    # Northern Vaelorian Iron Marches: mountain ranges & snow-stone tundra
    c.fill_rect(1, 1, 38, 7, ground=T_PLAZA)
    c.fill_rect(1, 1, 7, 6, ground=T_CLIFF)
    c.fill_rect(31, 1, 8, 6, ground=T_CLIFF)
    for mx in (10, 11, 12, 26, 27, 28):
        c.set_ground(mx, 2, T_CLIFF)
        c.set_ground(mx, 3, T_CLIFF)
    # Mountain ridge dividing Vaelor (north) from Orenthia (south), with Iron Pass gap
    for x in range(1, 39):
        if x not in (18, 19, 20, 21, 29, 30):
            c.set_ground(x, 8, T_CLIFF)
    # Eastern Highlands & Brassgate ridges
    c.fill_rect(32, 9, 7, 7, ground=T_PLAZA)
    for rx, ry in ((35, 9), (36, 9), (37, 10), (37, 11), (36, 13)):
        c.set_ground(rx, ry, T_CLIFF)

    # Silver-Weir River running East-West across the valley + widening around Fortress Island
    c.draw_river_horizontal(15, thickness=3, wave=1, x0=1, x1=34)
    # Southern estuary draining to Sunhaven Sea in southwest
    for y in range(16, 27):
        for x in range(1, 9):
            if y >= 22 or (x <= 5 and y >= 19):
                c.set_ground(x, y, T_WATER)
    # Mirefen wetlands delta in far southeast
    for y in range(18, 25):
        for x in range(32, 38):
            if (x + y) % 3 == 0:
                c.set_ground(x, y, T_WATER)

    # Central Island — Fortress Alabaster (x=17..23, y=13..17)
    c.fill_rect(16, 12, 9, 7, ground=T_WATER, prop=-1)
    c.fill_rect(17, 13, 7, 5, ground=T_PLAZA, prop=-1)
    for bx in (17, 23):
        c.set_prop(bx, 13, T_BATTLEMENT)
        c.set_prop(bx, 17, T_BATTLEMENT)
    c.set_ground(20, 13, T_BANNER)

    # Four strategic bridges connecting Fortress Alabaster & Emerald Bridge & Ferry Crossing
    c.draw_bridge(19, 11, 3, 2)   # North island span
    c.draw_bridge(19, 18, 3, 2)   # South island span
    c.draw_bridge(14, 14, 3, 2)   # West island span
    c.draw_bridge(24, 14, 3, 2)   # East island span
    c.draw_bridge(10, 13, 3, 4)   # Emerald Bridge (NW crossing)
    c.draw_bridge(11, 19, 3, 2)   # Ferry road bridge
    c.draw_bridge(30, 14, 3, 4)   # Eastern highland bridge

    # Continental highway network
    c.draw_road(20, 3, 20, 23, tile=T_PATH, width=2)      # Great North-South Spine
    c.draw_road(8, 12, 34, 12, tile=T_PATH, width=2)      # Northern Heartland Highway
    c.draw_road(10, 21, 34, 21, tile=T_PATH, width=2)     # Southern Border Highway
    c.draw_road(16, 5, 24, 5, tile=T_PATH, width=2)       # Frostwatch - Ironcrown Road

    # Regional Forests: Whispering Woods (W), Northern Pines (N), Southern Orchards (S), Mirefen Willows (E)
    c.draw_grove(4, 10, 8, 8, tree=T_TREE, density=0.38)
    c.draw_grove(12, 2, 16, 6, tree=T_WILLOW, density=0.30)
    c.draw_grove(22, 22, 10, 4, tree=T_TREE, density=0.32)
    c.draw_grove(31, 18, 7, 8, tree=T_WILLOW, density=0.36)

    # River boats on Sunhaven bay & Silver-Weir
    for bx, by in ((4, 23), (7, 25), (15, 16), (26, 16)):
        c.set_prop(bx, by, T_BOAT)

    # Decorative micro-landmarks beside key hubs
    c.set_prop(27, 23, T_LANTERN)     # Red Lantern Camp glow
    c.set_prop(28, 22, T_FIRE)
    c.set_prop(7, 11, T_BANNER)       # Orenthia Senate City
    c.set_prop(20, 2, T_BANNER)       # Ironcrown Citadel approach

    # Place all 15 regional portals at accurate geographical coordinates
    conns = conn_by_target(meta)
    portal_layout = {
        "ironcrown_outskirts":       (20, 3,  (0, 1)),
        "frostwatch_village":        (15, 5,  (1, 0)),
        "iron_pass_fort":            (20, 8,  (0, 1)),
        "brassgate_citadel":         (30, 10, (-1, 0)),
        "highspire_abbey":           (35, 14, (-1, 0)),
        "orenthia_senate_city":      (7,  12, (1, 0)),
        "emerald_bridge":            (12, 13, (0, -1)),
        "cedarvale_town":            (11, 17, (1, 0)),
        "fortress_courtyard":        (20, 15, (0, 1)),
        "mirefen_outpost":           (34, 21, (-1, 0)),
        "border_watch_road":         (26, 19, (-1, 0)),
        "red_lantern_camp":          (29, 23, (-1, 0)),
        "greenhollow_village":       (22, 24, (0, -1)),
        "silverweir_ferry_crossing": (13, 21, (1, 0)),
        "sunhaven_port":             (9,  24, (1, 0)),
    }
    for tid, (px, py, idir) in portal_layout.items():
        if tid in conns:
            c.add_portal(px, py, conns[tid], inward_dir=idir, place_sign=True)

    # Fallback for any unexpected connection in world_graph
    for tid, conn in conns.items():
        if tid not in portal_layout:
            c.add_portal(20, 20, conn, place_sign=True)

    c.set_default_spawn(20, 16)

    # Overworld scouts & travelers
    c.add_npc(
        "River Courier",
        18, 21,
        "Barges along the Silver-Weir carry half of Orenthia's grain—and twice its rumors. Watch the northern passes.",
        sprite_id="vesper",
        role="courier",
    )
    c.add_npc(
        "Border Cartographer",
        24, 12,
        "South lies Greenhollow and Sunhaven Bay; across the Silver-Weir rise Emerald Bridge, Brassgate, and the frost of Vaelor.",
        sprite_id="cedric",
        role="scholar",
    )
    # 2 Hidden overworld caches
    c.add_chest(4, 9, tier_override=2)
    c.add_chest(36, 25, tier_override=3)
    return c


def build_fortress_courtyard(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Fortress Alabaster Courtyard: Tablet of 108 Stars, Inn, Recruiting Banner, Keep facade."""
    c = MapCanvas(meta, 34, 24, T_PLAZA, loot)
    # River moat around island fortress
    c.border(T_WATER, as_prop=False, thickness=2)
    # Inner limestone battlement perimeter
    for x in range(2, 32):
        c.set_ground(x, 2, T_WALL)
        c.set_ground(x, 21, T_PLAZA)
        c.set_prop(x, 21, T_BATTLEMENT)
    for y in range(2, 22):
        c.set_ground(2, y, T_PLAZA)
        c.set_prop(2, y, T_BATTLEMENT)
        c.set_ground(31, y, T_PLAZA)
        c.set_prop(31, y, T_BATTLEMENT)

    # Grand Northern Keep Facade (Great Hall entrance)
    c.fill_rect(8, 2, 18, 4, ground=T_WALL, prop=-1)
    c.fill_rect(9, 2, 16, 2, ground=T_ROOF, prop=-1)
    for bx in (11, 14, 19, 22):
        c.set_ground(bx, 4, T_BANNER)
    for wx in (10, 12, 13, 20, 21, 23):
        c.set_ground(wx, 5, T_TIMBER)
    c.set_ground(16, 5, T_DOOR)
    c.set_ground(17, 5, T_DOOR)

    # Courtyard lawn wings & willow gardens
    c.dither_ground(4, 7, 8, 12, T_GROUND, T_DETAIL, 0.35)
    c.dither_ground(22, 7, 8, 12, T_GROUND, T_DETAIL, 0.35)
    c.draw_plaza(12, 6, 10, 14, tile=T_PLAZA, lanterns=True)
    # Royal carpet strip leading up to Great Hall doors
    c.fill_rect(16, 6, 2, 6, ground=T_CARPET, prop=-1)
    # Stone fountain off-center north-west of plaza so center spawn is open
    c.set_prop(13, 9, T_FOUNTAIN)

    # Flowering willows & training yard campfire
    for wx, wy in ((5, 8), (5, 16), (28, 8), (28, 16), (8, 18)):
        c.set_prop(wx, wy, T_WILLOW)
    c.set_prop(8, 14, T_FIRE)

    # East Guest Quarter / Inn Building
    c.draw_building(23, 8, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2, banner=True)
    c.set_prop(28, 12, T_BED)

    # West Tablet Pavilion
    c.fill_rect(5, 9, 5, 4, ground=T_PLAZA, prop=-1)
    c.set_prop(5, 9, T_LANTERN)
    c.set_prop(9, 9, T_LANTERN)

    # Paths connecting all four exits & central square
    c.draw_road(16, 6, 16, 22, tile=T_PATH, width=2)     # North-South axis
    c.draw_road(3, 13, 30, 13, tile=T_PATH, width=2)     # East-West axis
    c.fill_rect(16, 6, 2, 7, ground=T_CARPET, prop=-1)   # Royal carpet to Great Hall doors
    c.draw_bridge(16, 21, 2, 3)                          # Southern drawbridge over moat
    c.draw_bridge(1, 13, 3, 2)                           # West bridge to Docks & Garden
    c.draw_bridge(30, 13, 3, 2)                          # East bridge to Market Wing

    # Portals
    conns = conn_by_target(meta)
    c.add_portal(17, 5,  conns["fortress_great_hall"],   inward_dir=(0, 1), ground_tile=T_DOOR)
    c.add_portal(31, 13, conns["fortress_market_wing"],  inward_dir=(-1, 0), ground_tile=T_BRIDGE)
    c.add_portal(2,  13, conns["fortress_docks_garden"], inward_dir=(1, 0), ground_tile=T_BRIDGE)
    c.add_portal(17, 22, conns["world_overworld"],       inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)

    c.set_default_spawn(17, 14)

    # Required Facilities: Tablet of 108 Stars, Inn, Recruiting Banner
    c.add_facility(
        "tablet",
        "Stone Tablet of 108 Stars",
        7, 11,
        npc_id="cedric",
        prop_at=T_TABLET,
    )
    c.add_facility(
        "inn",
        "Fortress Alabaster Inn",
        25, 12,
        npc_id="isolde",
    )
    c.add_npc(
        "Ashen Banner Herald",
        19, 10,
        "Look upon the Ashen Banner, Commander! Every day new souls cross the Silver-Weir to stand with us.",
        sprite_id="mireille",
        role="recruiter",
    )
    c.add_npc(
        "Garrick Stone",
        10, 14,
        "Drilling fresh border recruits by the watchfire. Keep their boots dry and their spears sharp—Malakor won't wait.",
        sprite_id="garrick",
        role="drillmaster",
    )

    c.add_chest(4, 19, tier_override=2)
    c.add_chest(29, 19, tier_override=2)
    return c


def build_fortress_great_hall(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Fortress Alabaster Great Hall: Elena's War Council Table, Sovereign Banner Hall, Tablet Alcove."""
    c = MapCanvas(meta, 32, 22, T_PLAZA, loot)
    c.border(T_WALL, as_prop=False, thickness=2)

    # Vaulted hall interior with north banner dais
    c.fill_rect(2, 2, 28, 18, ground=T_PLAZA, prop=-1)
    for bx in range(4, 28, 3):
        c.set_ground(bx, 1, T_BANNER)
        c.set_ground(bx, 2, T_BANNER)
    # Royal crimson grand carpet from south door to sovereign dais
    c.fill_rect(14, 4, 4, 16, ground=T_CARPET, prop=-1)
    # Raised Sovereign Banner Dais
    c.fill_rect(10, 3, 12, 4, ground=T_CARPET, prop=-1)
    for lx, ly in ((10, 3), (21, 3), (10, 6), (21, 6), (13, 11), (18, 11), (13, 17), (18, 17)):
        c.set_prop(lx, ly, T_FIRE)

    # West Wing: Kaelen's Quarters & Infirmary
    c.draw_room(3, 8, 8, 9, floor=T_WOOD, wall=T_WALL, doors=[(7, 4), (7, 5)])
    c.set_prop(5, 10, T_BED)
    c.set_prop(5, 14, T_BED)
    c.set_prop(8, 10, T_LANTERN)

    # East Wing: Covenant Archive & Embers Tablet Alcove
    c.draw_room(21, 8, 8, 9, floor=T_WOOD, wall=T_WALL, doors=[(0, 4), (0, 5)])
    c.set_prop(26, 10, T_RUNE)
    c.set_prop(26, 14, T_RUNE)

    # War Council Table centerpiece (flanking solid tables, walkable center for Elena!)
    c.set_prop(14, 9, T_TABLE)
    c.set_prop(17, 9, T_TABLE)

    # Southern exit door to Courtyard
    conns = conn_by_target(meta)
    c.add_portal(16, 20, conns["fortress_courtyard"], inward_dir=(0, -1), ground_tile=T_DOOR)
    c.set_default_spawn(16, 15)

    # Facilities
    c.add_facility(
        "war_room",
        "Elena's War Council Table",
        16, 10,
        npc_id="elena",
    )
    c.add_facility(
        "tablet",
        "Stone Tablet of Embers",
        24, 12,
        npc_id="cedric",
        prop_at=T_TABLET,
    )
    c.add_facility(
        "inn",
        "Commander's Quarters & Infirmary",
        7, 12,
        npc_id="isolde",
    )

    # Sovereign Hall NPCs
    c.add_npc(
        "Liora Vance",
        15, 5,
        "Every time I look at these banners, I remember Greenhollow's hearth. Whatever happens in the North, we come home together.",
        sprite_id="liora",
        role="companion",
    )
    c.add_npc(
        "Sovereign Honor Guard",
        12, 16,
        "The War Council maps are updated hourly with Vesper's dispatches from Emerald Bridge and Iron Pass.",
        sprite_id="talia",
        role="guard",
    )

    c.add_chest(4, 4, tier_override=2)
    c.add_chest(27, 4, tier_override=3)
    return c


def build_fortress_market_wing(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Fortress Alabaster Market Wing: Torin's Blacksmith, Seraphina's Rune Sanctuary,
    Rowan's Cooking Kitchen, Dante's Crown-Dice Tavern, Castle Item & Armor Shops."""
    c = MapCanvas(meta, 36, 24, T_PLAZA, loot)
    c.border(T_WALL, as_prop=False, thickness=2)
    c.fill_rect(2, 2, 32, 20, ground=T_PLAZA, prop=-1)

    # Central Grand Bazaar Promenade
    c.fill_rect(14, 2, 8, 20, ground=T_PATH, prop=-1)
    c.fill_rect(2, 10, 32, 4, ground=T_PATH, prop=-1)
    for lx, ly in ((14, 10), (21, 10), (14, 13), (21, 13), (17, 4), (18, 19)):
        c.set_prop(lx, ly, T_LANTERN)

    # 1. NW Bay: Torin's Master Blacksmith
    c.draw_room(2, 2, 11, 8, floor=T_PLAZA, wall=T_WALL, doors=[(5, 7), (6, 7), (10, 4)])
    c.set_prop(4, 4, T_ANVIL)
    c.set_prop(6, 4, T_FIRE)
    c.set_prop(9, 4, T_ANVIL)

    # 2. NE Bay: Seraphina's Rune Sanctuary
    c.draw_room(23, 2, 11, 8, floor=T_PLAZA, wall=T_WALL, doors=[(4, 7), (5, 7), (0, 4)], carpet_center=True)
    c.set_prop(25, 4, T_RUNE)
    c.set_prop(31, 4, T_RUNE)

    # 3. SW Bay: Rowan's Iron Skillet Cooking Showdown Kitchen
    c.draw_room(2, 14, 11, 8, floor=T_WOOD, wall=T_WALL, doors=[(5, 0), (6, 0), (10, 4)])
    c.set_prop(4, 16, T_FIRE)
    c.set_prop(9, 16, T_FIRE)
    c.set_prop(5, 19, T_TABLE)
    c.set_prop(9, 19, T_TABLE)

    # 4. SE Bay: Dante's Crown-Dice Tavern
    c.draw_room(23, 14, 11, 8, floor=T_WOOD, wall=T_WALL, doors=[(4, 0), (5, 0), (0, 4)])
    c.set_prop(25, 16, T_TABLE)
    c.set_prop(31, 16, T_TABLE)
    c.set_prop(25, 19, T_TABLE)
    c.set_prop(31, 19, T_LANTERN)

    # West exit back to Courtyard
    conns = conn_by_target(meta)
    c.add_portal(2, 12, conns["fortress_courtyard"], inward_dir=(1, 0), ground_tile=T_DOOR)
    c.set_default_spawn(17, 12)

    # ALL Interactive Facilities!
    c.add_facility(
        "blacksmith",
        "Torin's Master Blacksmith",
        7, 6,
        npc_id="torin",
        prop_behind=T_ANVIL,
    )
    c.add_facility(
        "rune_master",
        "Seraphina's Rune Sanctuary",
        28, 6,
        npc_id="seraphina",
        prop_at=T_RUNE,
    )
    c.add_facility(
        "cooking",
        "Rowan's Cooking Showdown Kitchen",
        7, 17,
        npc_id="rowan",
    )
    c.add_facility(
        "dice",
        "Dante's Crown-Dice Tavern",
        28, 18,
        npc_id="dante",
        prop_behind=T_TABLE,
    )
    c.add_facility(
        "shop",
        "Castle Item Emporium",
        16, 6,
        npc_id="mireille",
        shop_id="shop_castle_items",
        prop_behind=T_STALL,
    )
    c.add_facility(
        "shop",
        "Castle Armory & Gear",
        20, 6,
        npc_id="fenris",
        shop_id="shop_castle_armor",
        prop_behind=T_STALL,
    )

    c.add_npc(
        "Bazaar Merchant",
        17, 17,
        "Refugees from Cedarvale and Sunhaven are trading silk, iron, and cider under one roof. Feels like peace already.",
        role="merchant",
    )
    c.add_chest(4, 20, tier_override=2)
    c.add_chest(32, 3, tier_override=3)
    return c


def build_fortress_docks_garden(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Fortress Alabaster Docks & Garden: Nyx's Detective Desk, Vesper's River Dock,
    Orion's Fast-Travel Mirror, Willow Shrine Garden."""
    c = MapCanvas(meta, 34, 24, T_GROUND, loot)
    c.dither_ground(0, 0, 34, 24, T_GROUND, T_DETAIL, 0.30)

    # Western & Southern River Waterfront
    c.fill_rect(0, 0, 10, 24, ground=T_WATER, prop=-1)
    c.fill_rect(0, 18, 22, 6, ground=T_WATER, prop=-1)
    # Stone retaining wall & battlements on north/east edges
    for x in range(10, 34):
        c.set_ground(x, 0, T_WALL)
        c.set_ground(x, 1, T_WALL)
    for y in range(0, 24):
        c.set_ground(33, y, T_WALL)
        c.set_ground(32, y, T_PLAZA)
        c.set_prop(32, y, T_BATTLEMENT)
    for x in range(22, 34):
        c.set_ground(x, 23, T_WALL)

    # Fortified River Piers jutting into Silver-Weir
    c.draw_bridge(3, 7, 9, 3)    # Northwest pier (Vesper's River Dock / Sunhaven cutter)
    c.draw_bridge(6, 15, 7, 3)   # Southwest pier (Silver-Weir Ferry pier)
    c.draw_bridge(12, 18, 4, 4)  # South mooring pier
    # Moored Corsair boats
    for bx, by in ((2, 6), (2, 10), (5, 14), (14, 22), (8, 21)):
        c.set_prop(bx, by, T_BOAT)

    # Central Terrace Plaza — Orion's Fast-Travel Mirror
    c.draw_plaza(13, 7, 8, 8, tile=T_PLAZA, lanterns=True)
    c.fill_rect(16, 10, 2, 2, ground=T_CARPET, prop=-1)
    c.set_prop(16, 10, T_RUNE)

    # Northeast Spy Office — Nyx's Detective Desk
    c.draw_room(22, 2, 9, 7, floor=T_WOOD, wall=T_WALL, doors=[(0, 4), (4, 6)])
    c.set_prop(24, 4, T_TABLE)
    c.set_prop(28, 4, T_LANTERN)

    # Southeast Willow Shrine Garden & Steaming Bathhouse Pool
    c.dither_ground(21, 13, 10, 9, T_GROUND, T_DETAIL, 0.40)
    c.fill_rect(25, 16, 4, 3, ground=T_WATER, prop=-1)  # Hot spring bathhouse pool
    c.set_prop(23, 14, T_WILLOW)
    c.set_prop(30, 14, T_WILLOW)
    c.set_prop(23, 20, T_WILLOW)
    c.set_prop(30, 20, T_WILLOW)
    c.set_prop(22, 17, T_FOUNTAIN)
    c.set_prop(24, 18, T_LANTERN)

    # Paths linking docks, terrace, garden, and east stairs to Courtyard
    c.draw_road(11, 11, 31, 11, tile=T_PATH, width=2)
    c.draw_road(12, 8, 12, 18, tile=T_PATH, width=2)
    c.draw_road(20, 11, 20, 19, tile=T_PATH, width=2)

    # Portals
    conns = conn_by_target(meta)
    c.add_portal(31, 11, conns["fortress_courtyard"],        inward_dir=(-1, 0), ground_tile=T_STAIRS)
    c.add_portal(4,  8,  conns["sunhaven_docks"],            inward_dir=(1, 0),  ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(7,  16, conns["silverweir_ferry_crossing"], inward_dir=(1, 0),  ground_tile=T_BRIDGE, place_sign=True)

    c.set_default_spawn(18, 12)

    # Facilities
    c.add_facility(
        "detective",
        "Nyx's Detective Desk",
        26, 5,
        npc_id="nyx",
    )

    # Iconic Castle Docks & Garden NPCs
    c.add_npc(
        "Vesper's River Dock",
        9, 8,
        "Our cutters run dark through the river mist to Sunhaven and Silver-Weir Ferry. Say the word and we cast off.",
        sprite_id="vesper",
        role="dockmaster",
    )
    c.add_npc(
        "Orion's Fast-Travel Mirror",
        17, 10,
        "The star-glass hums with the 108 Constellations. Open your World Map [M] at any time to blink across unlocked regions.",
        sprite_id="orion",
        role="teleporter",
    )
    c.add_npc(
        "Captain Brennan Holt",
        13, 19,
        "Best anchorage on the Silver-Weir! Give me three more barges and we'll blockade Iron Pass ourselves.",
        sprite_id="brennan",
        role="admiral",
    )
    c.add_npc(
        "Willow Garden Keeper",
        24, 15,
        "We planted slips from Greenhollow's old willow beside the warm spring. Even soldiers need quiet water.",
        sprite_id="aeliana",
        role="gardener",
    )

    c.add_chest(29, 21, tier_override=3)
    c.add_chest(13, 4, tier_override=2)
    return c


def build_red_lantern_camp(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Prologue riverside youth-brigade camp with crimson lanterns & sheer gorge bridge."""
    c = MapCanvas(meta, 32, 22, T_GROUND, loot)
    c.dither_ground(0, 0, 32, 22, T_GROUND, T_DETAIL, 0.25)
    c.border(T_CLIFF, as_prop=False, thickness=1)

    # Sheer river gorge along south-west edge
    c.fill_rect(1, 15, 16, 6, ground=T_WATER, prop=-1)
    for x in range(1, 17):
        c.set_ground(x, 14, T_CLIFF)
    # Iconic Gorge Bridge (duel_01 & cg_red_lantern_leap!)
    c.draw_bridge(6, 13, 3, 8, tile=T_BRIDGE)
    c.set_prop(5, 13, T_LANTERN)
    c.set_prop(9, 13, T_LANTERN)
    c.set_prop(5, 18, T_LANTERN)
    c.set_prop(9, 18, T_LANTERN)

    # Youth-brigade barracks & commander tent
    c.draw_building(4, 3, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(21, 3, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2)
    c.draw_building(22, 13, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2)

    # Central Watchfire Plaza ringed with red lanterns
    c.draw_plaza(12, 7, 8, 6, tile=T_PATH, lanterns=True)
    c.set_prop(16, 10, T_FIRE)
    for lx, ly in ((11, 9), (20, 9), (14, 6), (18, 6), (14, 13), (18, 13)):
        c.set_prop(lx, ly, T_LANTERN)

    # Camp roads & trees
    c.draw_road(15, 2, 15, 11, tile=T_PATH, width=2)      # North to Border Watch Road
    c.draw_road(7, 10, 29, 10, tile=T_PATH, width=2)      # Gorge bridge to East Overworld
    c.draw_road(7, 10, 7, 14, tile=T_PATH, width=2)
    c.draw_grove(2, 8, 4, 5, tree=T_TREE, density=0.55)
    c.draw_grove(26, 8, 5, 4, tree=T_WILLOW, density=0.45)

    conns = conn_by_target(meta)
    c.add_portal(7,  20, conns["willow_shrine"],     inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(16, 1,  conns["border_watch_road"], inward_dir=(0, 1),  ground_tile=T_PATH, place_sign=True)
    c.add_portal(30, 10, conns["world_overworld"],   inward_dir=(-1, 0), ground_tile=T_PATH, place_sign=True)

    c.set_default_spawn(15, 11)

    c.add_facility("inn", "Youth Brigade Camp Tent", 7, 7)
    c.add_npc(
        "Soren Halstead",
        14, 10,
        "Tomorrow they sign the armistice, Kaelen. Once we're home in Greenhollow, Liora owes us an apple pie.",
        sprite_id="soren",
        role="sworn_brother",
    )
    c.add_npc(
        "Brigade Sentry",
        17, 4,
        "Strange... Captain ordered extra red lanterns lit along the ridge tonight, and sent the regulars away.",
        role="sentry",
    )
    c.add_npc(
        "Camp Quartermaster",
        24, 17,
        "Keep your packs light, lads. Armistice or not, the Silver-Weir gorge turns treacherous after dusk.",
        role="quartermaster",
    )

    c.add_chest(3, 6, item_id="item_herb_poultice", qty=3, potch=150)
    c.add_chest(28, 18, item_id="item_camp_ration", qty=2, potch=200)
    return c


def build_willow_shrine(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Weathered riverside stone altar beneath a colossal weeping willow."""
    c = MapCanvas(meta, 30, 20, T_GROUND, loot)
    c.dither_ground(0, 0, 30, 20, T_GROUND, T_DETAIL, 0.35)
    c.border(T_TREE, as_prop=True, thickness=1, under_ground=T_GROUND)

    # Winding gentle river along south & east bank
    c.draw_river_horizontal(16, thickness=3, wave=1, x0=0, x1=30)
    c.draw_bridge(13, 14, 4, 5, tile=T_BRIDGE)
    c.set_prop(6, 16, T_BOAT)

    # Sacred Stone Altar & Colossal Weeping Willow Ring
    c.draw_plaza(11, 6, 8, 7, tile=T_PLAZA, lanterns=True)
    c.set_prop(15, 7, T_TABLET)     # Childhood Vow Stone
    c.set_prop(13, 7, T_RUNE)
    c.set_prop(17, 7, T_RUNE)
    # Iconic ring of giant weeping willows framing the sanctuary
    for wx, wy in ((9, 5), (10, 4), (15, 3), (20, 4), (21, 5), (9, 10), (21, 10)):
        c.set_prop(wx, wy, T_WILLOW)
    c.draw_grove(2, 2, 7, 11, tree=T_WILLOW, density=0.35)
    c.draw_grove(22, 2, 6, 11, tree=T_TREE, density=0.35)

    # Paths from NE gorge (Red Lantern Camp) and SW meadow (Greenhollow) — framing the altar without cutting it!
    c.draw_road(19, 8, 27, 4, tile=T_PATH, width=2, horiz_first=True)
    c.draw_road(10, 11, 2, 13, tile=T_PATH, width=2, horiz_first=True)

    conns = conn_by_target(meta)
    c.add_portal(27, 4,  conns["red_lantern_camp"],    inward_dir=(-1, 0), ground_tile=T_PATH, place_sign=True)
    c.add_portal(2,  13, conns["greenhollow_village"], inward_dir=(1, 0),  ground_tile=T_PATH, place_sign=True)

    c.set_default_spawn(15, 10)

    c.add_npc(
        "Shrine Caretaker",
        12, 9,
        "Three children carved their initials beneath these boughs years ago. People say a vow made by the river outlasts any crown.",
        role="caretaker",
    )
    c.add_chest(4, 4, item_id="item_herb_poultice", qty=2, potch=180)
    c.add_chest(24, 12, item_id="item_antidote_leaf", qty=2, potch=220)
    return c


def build_town_or_city(
    meta: dict[str, Any],
    loot: dict,
    size: tuple[int, int],
    *,
    has_river: bool = False,
    river_y: int = 18,
    has_blacksmith: bool = False,
    has_rune: bool = False,
    two_shops: bool = False,
    shop_ids: tuple[str, str] = ("shop_town", "shop_armor"),
    inn_name: str = "Town Inn",
    shop_names: tuple[str, str] = ("General Provisions", "Town Armory"),
    npcs: list[tuple[str, str, str]] | None = None,
    portal_positions: dict[str, tuple[int, int, tuple[int, int], int]] | None = None,
    orchard_tree: int = T_TREE,
    grand_style: bool = False,
) -> MapCanvas:
    """Architectural town/city builder with streets, roofs, windows, fountains, Inns, Shops & NPCs."""
    w, h = size
    base_g = T_PLAZA if grand_style else T_GROUND
    c = MapCanvas(meta, w, h, base_g, loot)
    if not grand_style:
        c.dither_ground(0, 0, w, h, T_GROUND, T_DETAIL, 0.25)

    # Outer border tailored to biome
    biome = meta.get("biome", "meadow")
    if biome in ("city", "castle", "palace"):
        c.border(T_WALL, as_prop=False, thickness=1)
    elif biome in ("mountain", "snow"):
        c.border(T_CLIFF, as_prop=False, thickness=1)
    else:
        c.border(orchard_tree, as_prop=True, thickness=1, under_ground=T_GROUND)

    # Optional coastal/mill river near south edge
    if has_river:
        river_y = min(river_y, h - 4)
        c.draw_river_horizontal(river_y, thickness=2, wave=0, x0=1, x1=w - 1)
        c.draw_bridge(w // 2 - 1, river_y - 1, 3, 4)
        c.draw_bridge(w // 4, river_y - 1, 2, 4)
        c.set_prop(w - 5, river_y, T_BOAT)

    # Main cross-streets first so buildings & plazas sit cleanly alongside them
    c.draw_road(2, h // 2, w - 3, h // 2, tile=T_PATH, width=2)
    c.draw_road(w // 2 - 1, 2, w // 2 - 1, h - 3, tile=T_PATH, width=2)

    # Central town square
    sq_w, sq_h = (10, 8) if grand_style else (8, 6)
    sq_x, sq_y = (w - sq_w) // 2, (h - sq_h) // 2 - 1
    c.draw_plaza(sq_x, sq_y, sq_w, sq_h, tile=T_PLAZA, lanterns=True)
    # Offset fountain so dead center remains walkable for spawns & dynamic Stars
    c.set_prop(sq_x + 2, sq_y + 2, T_FOUNTAIN)
    if grand_style:
        c.set_prop(sq_x + sq_w - 3, sq_y + 2, T_FOUNTAIN)

    # Portals & connecting avenues (before buildings so roofs are never cut!)
    conns = conn_by_target(meta)
    default_slots = [
        (w // 2, h - 2, (0, -1), T_PATH),
        (w // 2, 1, (0, 1), T_PATH),
        (w - 2, h // 2, (-1, 0), T_PATH),
        (1, h // 2, (1, 0), T_PATH),
        (w - 3, 3, (-1, 1), T_PATH),
    ]
    used_idx = 0
    for tid, conn in conns.items():
        if portal_positions and tid in portal_positions:
            px, py, idir, gtile = portal_positions[tid]
        else:
            px, py, idir, gtile = default_slots[used_idx % len(default_slots)]
            used_idx += 1
        c.draw_road(px, py, w // 2, h // 2, tile=T_PATH, width=2, horiz_first=(abs(px - w // 2) > abs(py - h // 2)))
        c.add_portal(px, py, conn, inward_dir=idir, ground_tile=gtile, place_sign=True)

    # Four architectural district buildings cleanly nested in street quadrants
    b1_front = c.draw_building(4, 4, 7, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3, banner=grand_style)
    b2_front = c.draw_building(w - 11, 4, 7, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3, banner=grand_style)
    b3_y = (h // 2 + 2) if has_river else (h - 8)
    b3_front = c.draw_building(4, b3_y, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2)
    b4_front = c.draw_building(w - 10, b3_y, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)

    # Connect building doors neatly to main avenue without crossing roofs
    c.draw_road(b1_front[0], b1_front[1], b1_front[0], h // 2, tile=T_PATH, width=1)
    c.draw_road(b2_front[0], b2_front[1], b2_front[0], h // 2, tile=T_PATH, width=1)
    if grand_style:
        c.fill_rect(w // 2 - 1, 3, 2, sq_y - 2, ground=T_CARPET)

    # Greenery & street banners
    if not grand_style:
        c.draw_grove(2, 9, 4, 3, tree=orchard_tree, density=0.35)
        c.draw_grove(w - 6, 9, 4, 3, tree=orchard_tree, density=0.35)
    else:
        for bx in range(4, w - 4, 4):
            c.set_ground(bx, 1, T_BANNER)

    c.set_default_spawn(w // 2, h // 2)

    # Town Facilities (Inn, Shops, optional Blacksmith / Rune Master)
    c.add_facility("inn", inn_name, b1_front[0], b1_front[1] + 1)
    c.set_prop(b1_front[0] - 2, b1_front[1] + 1, T_LANTERN)
    c.add_facility("shop", shop_names[0], b2_front[0], b2_front[1] + 1, shop_id=shop_ids[0], prop_behind=T_STALL)
    if two_shops:
        c.add_facility("shop", shop_names[1], sq_x + sq_w - 2, sq_y + sq_h - 1, shop_id=shop_ids[1], prop_behind=T_STALL)
    if has_blacksmith:
        c.add_facility("blacksmith", f"{meta['name'].split()[0]} Smithy", b3_front[0], b3_y - 1, prop_behind=T_ANVIL)
    if has_rune:
        c.add_facility("rune_master", f"{meta['name'].split()[0]} Rune Scribe", b4_front[0], b3_y - 1, prop_at=T_RUNE)

    # Town NPCs with grounded wartime gossip
    npc_spots = [
        (sq_x + 4, sq_y + 4),
        (sq_x + 1, sq_y + sq_h + 1),
        (sq_x + sq_w - 1, sq_y + 1),
        (b3_front[0] + 2, h // 2 + 1),
        (b4_front[0] - 2, h // 2 - 1),
    ]
    for idx, (n_name, n_chatter, n_sprite) in enumerate(npcs or []):
        nx, ny = npc_spots[idx % len(npc_spots)]
        c.add_npc(n_name, nx, ny, n_chatter, sprite_id=n_sprite)

    # 3 Hidden town treasure chests
    c.add_chest(2, 2)
    c.add_chest(w - 3, 2)
    c.add_chest(w - 3, h - 3)
    return c


def build_dungeon(
    meta: dict[str, Any],
    loot: dict,
    size: tuple[int, int],
    *,
    wall_tile: int = T_WALL,
    floor_tile: int = T_PLAZA,
    hazard_tile: int | None = T_WATER,
    num_chests: int = 4,
    boss_name: str = "Sanctum Chamber",
    is_forest: bool = False,
    portal_positions: dict[str, tuple[int, int, tuple[int, int], int]] | None = None,
) -> MapCanvas:
    """Atmospheric multi-chamber dungeon with corridors, bridges over water/lava, braziers,
    boss chamber, and 3-5 tiered treasure chests."""
    w, h = size
    if is_forest:
        c = MapCanvas(meta, w, h, T_GROUND, loot)
        c.dither_ground(0, 0, w, h, T_GROUND, T_DETAIL, 0.30)
        # Fill forest canopy with solid trees, then carve organic glades and winding trails
        for y in range(h):
            for x in range(w):
                c.props[y][x] = T_TREE if (x + y) % 3 != 0 else T_WILLOW
    else:
        c = MapCanvas(meta, w, h, wall_tile, loot)

    # Carve 5 distinct interconnected chambers: Entry(SW), West Alcove(NW), Central Hall, East Vault(SE), Boss Sanctum(NE)
    chambers = [
        (3, h - 8, 8, 5),              # SW Entry
        (3, 3, 8, 6),                  # NW Treasure Wing
        (w // 2 - 4, h // 2 - 3, 9, 7),  # Central Nexus
        (w - 11, h - 8, 8, 5),         # SE Guard / Vault Room
        (w - 12, 3, 9, 7),             # NE Boss Sanctum
    ]
    for idx, (rx, ry, rw, rh) in enumerate(chambers):
        fl = T_GROUND if is_forest else floor_tile
        c.fill_rect(rx, ry, rw, rh, ground=fl, prop=-1)
        if is_forest:
            c.dither_ground(rx, ry, rw, rh, T_GROUND, T_DETAIL, 0.35)
        # Brazier / lantern lighting in corners
        for bx, by in ((rx + 1, ry + 1), (rx + rw - 2, ry + rh - 2)):
            c.set_prop(bx, by, T_LANTERN if is_forest else T_FIRE)

    # Boss Sanctum ceremonial detailing
    bx, by, bw, bh = chambers[4]
    if not is_forest:
        c.fill_rect(bx + 2, by + 2, bw - 4, bh - 4, ground=T_CARPET, prop=-1)
    c.set_prop(bx + bw // 2, by + 1, T_RUNE)
    c.set_prop(bx + 1, by + 2, T_RUNE)
    c.set_prop(bx + bw - 2, by + 2, T_RUNE)

    # Winding corridors connecting all 5 chambers
    centers = [(rx + rw // 2, ry + rh // 2) for (rx, ry, rw, rh) in chambers]
    corridor_tile = T_PATH if is_forest else T_PLAZA
    # SW -> Central -> NE (main spine)
    c.draw_road(centers[0][0], centers[0][1], centers[2][0], centers[2][1], tile=corridor_tile, width=2, horiz_first=True)
    c.draw_road(centers[2][0], centers[2][1], centers[4][0], centers[4][1], tile=corridor_tile, width=2, horiz_first=False)
    # Central -> NW and Central -> SE (looping side wings)
    c.draw_road(centers[2][0], centers[2][1], centers[1][0], centers[1][1], tile=corridor_tile, width=2, horiz_first=False)
    c.draw_road(centers[2][0], centers[2][1], centers[3][0], centers[3][1], tile=corridor_tile, width=2, horiz_first=True)
    # Extra back-passage loop NW -> SW & SE -> NE for classic dungeon exploration feel
    c.draw_road(centers[0][0], centers[0][1], centers[1][0], centers[1][1], tile=corridor_tile, width=1, horiz_first=False)
    c.draw_road(centers[3][0], centers[3][1], centers[4][0], centers[4][1], tile=corridor_tile, width=1, horiz_first=False)

    # Optional underground river / lava chasm cleanly separating central hall from east chambers!
    if hazard_tile == T_WATER:
        canal_x = w // 2 + 5
        if w <= 34:
            canal_x = w // 2 + 4
        for y in range(2, h - 2):
            for dx in (0, 1):
                xx = canal_x + dx
                if c.in_interior(xx, y) and xx < chambers[4][0]:
                    if c.ground[y][xx] in (corridor_tile, T_PLAZA, T_PATH, T_GROUND, T_DETAIL):
                        c.ground[y][xx] = T_BRIDGE
                        c.props[y][xx] = -1
                    else:
                        c.ground[y][xx] = T_WATER
                        c.props[y][xx] = -1

    # Portals
    conns = conn_by_target(meta)
    default_p = [
        (centers[0][0], h - 3, (0, -1), T_STAIRS if not is_forest else T_PATH),
        (centers[4][0], 3, (0, 1), T_STAIRS if not is_forest else T_PATH),
    ]
    used = 0
    for tid, conn in conns.items():
        if portal_positions and tid in portal_positions:
            px, py, idir, gtile = portal_positions[tid]
        else:
            px, py, idir, gtile = default_p[used % len(default_p)]
            used += 1
        c.draw_road(px, py, centers[2][0], centers[2][1], tile=corridor_tile, width=2)
        c.add_portal(px, py, conn, inward_dir=idir, ground_tile=gtile, place_sign=True)

    c.set_default_spawn(centers[0][0], centers[0][1])

    # Place 3-5 Dungeon Treasure Chests in side chambers & alcoves!
    chest_spots = [
        (chambers[1][0] + 1, chambers[1][1] + 1),                  # NW wing deep corner
        (chambers[3][0] + chambers[3][2] - 2, chambers[3][1] + 3), # SE vault
        (chambers[4][0] + 1, chambers[4][1] + 1),                  # Boss Sanctum reward
        (chambers[2][0] + 1, chambers[2][1] + chambers[2][3] - 2), # Central alcove
        (chambers[1][0] + chambers[1][2] - 2, chambers[1][1] + 4), # NW secondary cache
    ]
    for i in range(max(3, min(5, num_chests))):
        cx, cy = chest_spots[i]
        boost = 1 if i == 2 and c._tier < 5 else 0
        c.add_chest(cx, cy, tier_override=min(5, c._tier + boost))

    # Atmospheric lore marker / explorer NPC near entry or sanctum
    c.add_npc(
        f"{boss_name} Inscription",
        centers[2][0] + 2, centers[2][1],
        f"Weathered markings warn of fierce guardians guarding the heart of {meta['name']}. Keep your Runes charged.",
        role="lore",
    )
    return c


def build_border_watch_road(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 36, 22, T_GROUND, loot)
    c.dither_ground(0, 0, 36, 22, T_GROUND, T_DETAIL, 0.28)
    c.border(T_TREE, as_prop=True, thickness=1, under_ground=T_GROUND)

    # Stream crossing the border highway
    c.draw_river_vertical(22, thickness=3, wave=1, y0=1, y1=21)
    # Main cobbled military highway
    c.draw_road(12, 20, 12, 10, tile=T_PATH, width=2)
    c.draw_road(4, 18, 12, 14, tile=T_PATH, width=2)
    c.draw_road(12, 10, 33, 10, tile=T_PATH, width=2)
    c.draw_road(12, 10, 12, 2, tile=T_PATH, width=2)
    c.draw_bridge(20, 9, 5, 4)

    # Stone military watchtowers & campfires
    c.draw_building(14, 4, 5, 4, roof=T_WALL, wall=T_BATTLEMENT, door_dx=2, roof_rows=1)
    c.draw_building(26, 13, 5, 4, roof=T_WALL, wall=T_BATTLEMENT, door_dx=2, roof_rows=1)
    c.set_prop(16, 12, T_FIRE)
    c.set_prop(28, 8, T_FIRE)
    c.draw_grove(2, 2, 8, 11, tree=T_TREE, density=0.40)
    c.draw_grove(26, 2, 8, 5, tree=T_WILLOW, density=0.35)

    conns = conn_by_target(meta)
    c.add_portal(12, 20, conns["red_lantern_camp"],    inward_dir=(0, -1), ground_tile=T_PATH, place_sign=True)
    c.add_portal(3,  19, conns["greenhollow_village"], inward_dir=(1, -1), ground_tile=T_PATH, place_sign=True)
    c.add_portal(34, 10, conns["sunken_reliquary"],    inward_dir=(-1, 0), ground_tile=T_STAIRS, place_sign=True)
    c.add_portal(12, 1,  conns["world_overworld"],     inward_dir=(0, 1),  ground_tile=T_PATH, place_sign=True)

    c.set_default_spawn(14, 11)
    c.add_npc(
        "Wounded Border Scout",
        17, 11,
        "Vaelorian dragoons swept the highway at dawn! The old reliquary east of the bridge is the only cover left.",
        role="scout",
    )
    c.add_chest(4, 4)
    c.add_chest(30, 18)
    c.add_chest(19, 3)
    return c


def build_sunhaven_docks(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 34, 22, T_PLAZA, loot)
    # Stone quays north, azure sea south
    c.fill_rect(0, 11, 34, 11, ground=T_WATER, prop=-1)
    c.border(T_WALL, as_prop=False, thickness=1)
    c.fill_rect(1, 11, 32, 10, ground=T_WATER, prop=-1)

    # Waterfront stone promenade & warehouses
    c.fill_rect(1, 1, 32, 10, ground=T_PLAZA, prop=-1)
    c.draw_building(3, 2, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(24, 2, 7, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_road(2, 8, 31, 8, tile=T_PATH, width=2)

    # Three jutting wooden piers into Sunhaven Bay
    c.draw_bridge(5, 10, 4, 9)    # West pier -> Corsair Cove skiff
    c.draw_bridge(15, 10, 4, 10)  # Center pier -> Fortress Alabaster cutter
    c.draw_bridge(25, 10, 4, 9)   # East pier -> Silver-Weir upriver barge
    # Harbor lanterns & moored caravels
    for lx, ly in ((5, 10), (8, 10), (15, 10), (18, 10), (25, 10), (28, 10)):
        c.set_prop(lx, ly, T_LANTERN)
    for bx, by in ((3, 15), (10, 17), (13, 18), (20, 16), (30, 15)):
        c.set_prop(bx, by, T_BOAT)

    conns = conn_by_target(meta)
    c.add_portal(17, 1,  conns["sunhaven_port"],             inward_dir=(0, 1),  ground_tile=T_PATH, place_sign=True)
    c.add_portal(6,  18, conns["corsair_cove"],              inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(17, 19, conns["fortress_docks_garden"],     inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(27, 18, conns["silverweir_ferry_crossing"], inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)

    c.set_default_spawn(17, 8)
    c.add_facility("shop", "Quayside Salt & Provisions", 12, 6, shop_id="shop_sunhaven_docks", prop_behind=T_STALL)
    c.add_npc(
        "Harbor Dockmaster",
        16, 12,
        "Senate customs doubled the river tariffs overnight. Half the river skippers are sneaking cargoes out to Corsair Cove.",
        role="dockmaster",
    )
    c.add_npc(
        "Salted-Fish Hawker",
        22, 8,
        "Fresh silver-carp from the estuary! Buy now before Vaelorian warships close the mouth of the river!",
        role="vendor",
    )
    c.add_chest(2, 9)
    c.add_chest(31, 6)
    return c


def build_silverweir_ferry_crossing(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 34, 22, T_GROUND, loot)
    c.dither_ground(0, 0, 34, 22, T_GROUND, T_DETAIL, 0.25)
    c.border(T_TREE, as_prop=True, thickness=1, under_ground=T_GROUND)

    # Wide Silver-Weir River bisecting north and south banks
    c.draw_river_horizontal(11, thickness=4, wave=0, x0=1, x1=33)
    # Strategic double-wide timber ferry causeway & piers
    c.draw_bridge(15, 8, 4, 7)
    c.draw_bridge(5, 12, 3, 4)   # West boat pier
    c.draw_bridge(26, 12, 3, 4)  # East boat pier
    for bx, by in ((9, 11), (12, 12), (22, 11), (29, 10)):
        c.set_prop(bx, by, T_BOAT)

    # North bank watchtower & South bank staging camp
    c.draw_building(8, 3, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(21, 15, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2)
    c.set_prop(13, 16, T_FIRE)
    c.set_prop(19, 6, T_LANTERN)
    c.draw_road(16, 2, 16, 20, tile=T_PATH, width=2)
    c.draw_road(6, 16, 28, 16, tile=T_PATH, width=2)

    conns = conn_by_target(meta)
    c.add_portal(17, 1,  conns["cedarvale_town"],        inward_dir=(0, 1),  ground_tile=T_PATH, place_sign=True)
    c.add_portal(17, 20, conns["world_overworld"],       inward_dir=(0, -1), ground_tile=T_PATH, place_sign=True)
    c.add_portal(6,  13, conns["sunhaven_docks"],        inward_dir=(0, 1),  ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(27, 13, conns["fortress_docks_garden"], inward_dir=(0, 1),  ground_tile=T_BRIDGE, place_sign=True)

    c.set_default_spawn(17, 15)
    c.add_facility("inn", "Ferryman's Rest House", 11, 7)
    c.add_npc(
        "Old Ferryman",
        14, 14,
        "Whoever holds this crossing holds the throat of Orenthia. Saw banners massing across the northern ridge this morning.",
        role="ferryman",
    )
    c.add_chest(3, 4)
    c.add_chest(30, 4)
    c.add_chest(30, 19)
    return c


def build_corsair_cove(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 32, 22, T_WATER, loot)
    # Crescent cliff sea-cave framing sheltered lagoon
    c.border(T_CLIFF, as_prop=False, thickness=2)
    # Crescent sandy/stone beach around north/east/west
    c.fill_rect(2, 2, 28, 7, ground=T_GROUND, prop=-1)
    c.fill_rect(2, 8, 7, 10, ground=T_GROUND, prop=-1)
    c.fill_rect(23, 8, 7, 10, ground=T_GROUND, prop=-1)
    c.dither_ground(2, 2, 28, 7, T_GROUND, T_DETAIL, 0.25)

    # Central Corsair Deck & Pier Ring over the lagoon
    c.draw_bridge(9, 8, 14, 6, tile=T_WOOD)
    c.draw_bridge(14, 14, 4, 6, tile=T_BRIDGE)  # South exit pier
    c.set_prop(10, 9, T_LANTERN)
    c.set_prop(21, 9, T_LANTERN)
    c.set_prop(11, 12, T_FIRE)
    c.set_prop(20, 12, T_TABLE)
    for bx, by in ((11, 16), (20, 16), (11, 18), (20, 18)):
        c.set_prop(bx, by, T_BOAT)

    # Cove Tavern & Smuggler Boathouse
    c.draw_building(4, 3, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(21, 3, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=2)
    c.draw_road(7, 7, 23, 7, tile=T_PATH, width=2)

    conns = conn_by_target(meta)
    c.add_portal(16, 19, conns["sunhaven_docks"], inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)
    c.set_default_spawn(16, 11)

    c.add_facility("inn", "Tattered Sail Tavern", 7, 7)
    c.add_facility("shop", "Corsair Smuggler's Fence", 23, 7, shop_id="shop_corsair_cove", prop_behind=T_STALL)
    c.add_npc(
        "Corsair Bosun",
        13, 10,
        "Captain Brennan answers to no Senate taxman and no Vaelorian prince. Best bring steel if you want his fleet!",
        role="corsair",
    )
    c.add_chest(3, 16)
    c.add_chest(28, 16)
    c.add_chest(15, 3)
    return c


def build_emerald_bridge(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 36, 22, T_GROUND, loot)
    c.dither_ground(0, 0, 36, 22, T_GROUND, T_DETAIL, 0.28)
    c.border(T_CLIFF, as_prop=False, thickness=1)

    # Raging Silver-Weir running north-south through center
    c.draw_river_vertical(18, thickness=6, wave=0, y0=1, y1=21)
    # Monumental Emerald Stone Span & River-Lock Gate
    c.fill_rect(12, 8, 12, 6, ground=T_PLAZA, prop=-1)
    for x in range(13, 23):
        c.set_prop(x, 8, T_BATTLEMENT)
        c.set_prop(x, 13, T_BATTLEMENT)
    # Lockhouse gate towers flanking both sides of the bridge
    c.draw_building(10, 4, 5, 4, roof=T_WALL, wall=T_BANNER, door_dx=2, roof_rows=1)
    c.draw_building(21, 4, 5, 4, roof=T_WALL, wall=T_BANNER, door_dx=2, roof_rows=1)
    c.set_prop(13, 10, T_LANTERN)
    c.set_prop(22, 10, T_LANTERN)
    c.set_prop(26, 14, T_FIRE)

    # Roads on both banks
    c.draw_road(2, 10, 33, 10, tile=T_PATH, width=2)
    c.draw_road(7, 10, 7, 19, tile=T_PATH, width=2)
    c.draw_road(28, 10, 28, 2, tile=T_PATH, width=2)
    c.draw_road(28, 10, 28, 19, tile=T_PATH, width=2)
    c.draw_grove(2, 2, 7, 6, tree=T_TREE, density=0.45)
    c.draw_grove(2, 14, 4, 5, tree=T_WILLOW, density=0.45)

    conns = conn_by_target(meta)
    c.add_portal(1,  11, conns["orenthia_senate_city"], inward_dir=(1, 0),  ground_tile=T_PATH, place_sign=True)
    c.add_portal(7,  20, conns["cedarvale_town"],       inward_dir=(0, -1), ground_tile=T_PATH, place_sign=True)
    c.add_portal(28, 1,  conns["iron_pass_fort"],       inward_dir=(0, 1),  ground_tile=T_PATH, place_sign=True)
    c.add_portal(28, 20, conns["world_overworld"],      inward_dir=(0, -1), ground_tile=T_PATH, place_sign=True)

    c.set_default_spawn(18, 11)
    c.add_npc(
        "Emerald Lockkeeper",
        15, 11,
        "Thirty winters ago, the Senate ordered these river locks cranked shut during Vaelor's famine. My grandfather never forgave himself.",
        role="lockkeeper",
    )
    c.add_chest(4, 18)
    c.add_chest(32, 4)
    c.add_chest(32, 18)
    return c


def build_mirefen_outpost(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 34, 22, T_WATER, loot)
    c.border(T_WATER, as_prop=False, thickness=1)
    # Stilt-built marsh islands & cypress boardwalks
    c.fill_rect(3, 5, 10, 11, ground=T_GROUND, prop=-1)
    c.fill_rect(18, 4, 12, 13, ground=T_GROUND, prop=-1)
    c.dither_ground(3, 5, 10, 11, T_GROUND, T_DETAIL, 0.35)
    c.dither_ground(18, 4, 12, 13, T_GROUND, T_DETAIL, 0.35)

    # Cypress boardwalk network
    c.draw_bridge(1, 10, 32, 3, tile=T_BRIDGE)
    c.draw_bridge(24, 16, 3, 5, tile=T_BRIDGE)
    c.draw_building(5, 6, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(20, 5, 7, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)

    # Cypress willows, fen-lanterns & reed skiffs
    for wx, wy in ((4, 14), (10, 14), (19, 15), (28, 14), (29, 6)):
        c.set_prop(wx, wy, T_WILLOW)
    for lx, ly in ((13, 10), (17, 10), (13, 12), (17, 12), (24, 17)):
        c.set_prop(lx, ly, T_LANTERN)
    for bx, by in ((14, 7), (16, 16), (6, 18)):
        c.set_prop(bx, by, T_BOAT)

    conns = conn_by_target(meta)
    c.add_portal(1,  11, conns["world_overworld"],  inward_dir=(1, 0),  ground_tile=T_BRIDGE, place_sign=True)
    c.add_portal(25, 20, conns["mist_marsh_ruins"], inward_dir=(0, -1), ground_tile=T_BRIDGE, place_sign=True)

    c.set_default_spawn(15, 11)
    c.add_facility("inn", "Mirefen Stilt-Inn", 8, 10)
    c.add_facility("shop", "Wetlands Apothecary", 23, 9, shop_id="shop_mirefen", prop_behind=T_STALL)
    c.add_npc(
        "Marsh Tracker",
        19, 12,
        "Vaelorian river-barges tried poling through the eastern reeds last night. Follow the lanterns or the bog swallows you whole.",
        role="ranger",
    )
    c.add_npc(
        "Skiff Pilot",
        11, 13,
        "Keep dry boots and antidote leaves handy before stepping onto the Mist Marsh boardwalks.",
        role="pilot",
    )
    c.add_chest(4, 15)
    c.add_chest(28, 15)
    return c


def build_fortress_citadel(
    meta: dict[str, Any],
    loot: dict,
    *,
    has_smith: bool = False,
    has_shop: bool = False,
    shop_id: str = "shop_brassgate",
    portal_positions: dict[str, tuple[int, int, tuple[int, int], int]],
    npcs: list[tuple[str, str, str]],
) -> MapCanvas:
    """Mountain military fortress / bastion (Brassgate Citadel & Iron Pass Fort)."""
    c = MapCanvas(meta, 36, 24, T_PLAZA, loot)
    c.border(T_CLIFF, as_prop=False, thickness=2)

    # Twin fortress curtain walls & magma/moat trench
    c.fill_rect(2, 2, 32, 20, ground=T_PLAZA, prop=-1)
    for x in range(2, 34):
        if x not in (16, 17, 18, 19):
            c.set_ground(x, 7, T_WALL)
            c.set_prop(x, 8, T_BATTLEMENT)
    # Magma / glacier defense moat on lower perimeter
    c.fill_rect(2, 17, 32, 2, ground=T_WATER, prop=-1)
    c.draw_bridge(16, 16, 4, 4, tile=T_BRIDGE)
    c.draw_bridge(5, 16, 3, 4, tile=T_BRIDGE)
    c.draw_bridge(28, 16, 3, 4, tile=T_BRIDGE)

    # Central Courtyard & Banner Avenues first, then buildings cleanly framed around them
    c.draw_road(17, 2, 17, 21, tile=T_PATH, width=2)
    c.draw_road(3, 12, 32, 12, tile=T_PATH, width=2)

    conns = conn_by_target(meta)
    for tid, (px, py, idir, gtile) in portal_positions.items():
        if tid in conns:
            c.draw_road(px, py, 17, 12, tile=T_PATH, width=2, horiz_first=False)
            c.add_portal(px, py, conns[tid], inward_dir=idir, ground_tile=gtile, place_sign=True)

    # Garrison Barracks & Forge Hall tucked clear of portal roads
    c.draw_building(4, 3, 7, 4, roof=T_ROOF, wall=T_WALL, door_dx=3, banner=True)
    c.draw_building(23, 3, 7, 4, roof=T_ROOF, wall=T_WALL, door_dx=3, banner=True)
    c.draw_building(5, 9, 6, 3, roof=T_ROOF, wall=T_TIMBER, door_dx=3, roof_rows=1)
    c.draw_building(25, 9, 6, 3, roof=T_ROOF, wall=T_TIMBER, door_dx=2, roof_rows=1)
    for fx, fy in ((15, 10), (20, 10), (15, 15), (20, 15)):
        c.set_prop(fx, fy, T_FIRE)

    c.set_default_spawn(17, 12)
    c.add_facility("inn", f"{meta['name'].split()[0]} Garrison Quarters", 8, 13)
    if has_shop:
        c.add_facility("shop", "Forge-Clan Armory", 27, 14, shop_id=shop_id, prop_behind=T_STALL)
    if has_smith:
        c.add_facility("blacksmith", "Brassgate Master Forge", 13, 10, prop_behind=T_ANVIL)

    spots = [(15, 13), (21, 13), (12, 15), (24, 15)]
    for idx, (nm, ch, sp) in enumerate(npcs):
        sx, sy = spots[idx % len(spots)]
        c.add_npc(nm, sx, sy, ch, sprite_id=sp)

    c.add_chest(3, 19)
    c.add_chest(32, 19)
    c.add_chest(17, 3)
    return c


def build_ironcrown_outskirts(meta: dict[str, Any], loot: dict) -> MapCanvas:
    c = MapCanvas(meta, 36, 24, T_GROUND, loot)
    c.dither_ground(0, 0, 36, 22, T_GROUND, T_DETAIL, 0.30)
    c.border(T_CLIFF, as_prop=False, thickness=1)

    # Frozen river trench & siege approach to Ironcrown obsidian walls
    c.draw_river_horizontal(14, thickness=3, wave=1, x0=1, x1=35)
    c.draw_bridge(8, 12, 3, 5)
    c.draw_bridge(17, 12, 4, 5)
    c.draw_bridge(26, 12, 3, 5)

    # Looming Northern Obsidian Outer Rampart of Ironcrown
    for x in range(2, 34):
        if x not in (17, 18, 19):
            c.set_ground(x, 3, T_WALL)
            c.set_ground(x, 4, T_BANNER if x % 4 == 0 else T_WALL)
            c.set_prop(x, 5, T_BATTLEMENT)

    # Siege trenches, signal towers & campfires
    c.draw_building(5, 17, 6, 4, roof=T_ROOF, wall=T_TIMBER, door_dx=3)
    c.draw_building(25, 17, 6, 4, roof=T_WALL, wall=T_BATTLEMENT, door_dx=2, roof_rows=1)
    for fx, fy in ((14, 8), (22, 8), (14, 18), (22, 18), (16, 5), (20, 5)):
        c.set_prop(fx, fy, T_FIRE)
    c.draw_grove(2, 6, 7, 6, tree=T_WILLOW, density=0.40)
    c.draw_grove(27, 6, 7, 6, tree=T_WILLOW, density=0.40)

    c.draw_road(18, 2, 18, 22, tile=T_PATH, width=2)
    c.draw_road(4, 18, 18, 18, tile=T_PATH, width=2)

    conns = conn_by_target(meta)
    c.add_portal(18, 2,  conns["ironcrown_palace"],   inward_dir=(0, 1),  ground_tile=T_DOOR, place_sign=True)
    c.add_portal(18, 22, conns["world_overworld"],    inward_dir=(0, -1), ground_tile=T_PATH, place_sign=True)
    c.add_portal(2,  19, conns["frostwatch_village"], inward_dir=(1, 0),  ground_tile=T_PATH, place_sign=True)

    c.set_default_spawn(18, 18)
    c.add_facility("inn", "Siege Forward Camp", 8, 21)
    c.add_npc(
        "Ashen Banner Sapper",
        15, 19,
        "The obsidian gates ahead haven't fallen in two hundred years. Tonight, all 108 Stars march beside you, Commander.",
        role="sapper",
    )
    c.add_npc(
        "Field Medic",
        21, 19,
        "Rest at the forward tent before crossing the frozen ditch. Once inside Ironcrown Palace, there's no turning back.",
        role="medic",
    )
    c.add_chest(3, 8)
    c.add_chest(32, 8)
    c.add_chest(32, 21)
    return c


def build_ironcrown_palace(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Colossal obsidian-and-gold Imperial Palace of the Vaelorian Hegemony."""
    c = MapCanvas(meta, 38, 26, T_PLAZA, loot)
    c.border(T_WALL, as_prop=False, thickness=2)

    # Grand symmetrical imperial palace interior
    c.fill_rect(2, 2, 34, 22, ground=T_PLAZA, prop=-1)
    # Sweeping crimson imperial processional carpet
    c.fill_rect(17, 3, 4, 21, ground=T_CARPET, prop=-1)
    c.fill_rect(6, 12, 26, 2, ground=T_CARPET, prop=-1)

    # Imperial Throne Dais (North)
    c.fill_rect(12, 3, 14, 5, ground=T_CARPET, prop=-1)
    for bx in range(4, 34, 3):
        c.set_ground(bx, 1, T_BANNER)
    for fx, fy in ((13, 4), (24, 4), (15, 9), (22, 9), (15, 16), (22, 16), (15, 21), (22, 21)):
        c.set_prop(fx, fy, T_FIRE)

    # Four symmetrical palace wings (Guard Barracks, Council Chamber, Imperial Treasury, Archive)
    c.draw_room(3, 3, 8, 8, floor=T_WOOD, wall=T_WALL, doors=[(7, 4), (4, 7)], banners_top=True)
    c.draw_room(27, 3, 8, 8, floor=T_WOOD, wall=T_WALL, doors=[(0, 4), (4, 7)], banners_top=True)
    c.draw_room(3, 15, 9, 8, floor=T_WOOD, wall=T_WALL, doors=[(8, 3), (4, 0)], banners_top=True)
    c.draw_room(26, 15, 9, 8, floor=T_WOOD, wall=T_WALL, doors=[(0, 3), (4, 0)], banners_top=True)

    # Ornate fountains & imperial tables
    c.set_prop(13, 11, T_FOUNTAIN)
    c.set_prop(24, 11, T_FOUNTAIN)
    c.set_prop(6, 6, T_TABLE)
    c.set_prop(31, 6, T_TABLE)
    c.set_prop(19, 4, T_RUNE)

    conns = conn_by_target(meta)
    c.add_portal(19, 23, conns["ironcrown_outskirts"], inward_dir=(0, -1), ground_tile=T_DOOR, place_sign=True)
    c.add_portal(19, 3,  conns["vault_of_covenants"],  inward_dir=(0, 1),  ground_tile=T_STAIRS, place_sign=True)

    c.set_default_spawn(19, 18)
    c.add_npc(
        "Imperial Archivist",
        16, 13,
        "Emperor Soren dismissed the palace servants before the siege began... He waits alone beneath the throne, in the Vault of Covenants.",
        role="archivist",
    )

    # 5 Imperial Treasury Chests
    c.add_chest(4, 4, tier_override=5)
    c.add_chest(33, 4, tier_override=5)
    c.add_chest(4, 21, tier_override=5)
    c.add_chest(33, 21, tier_override=5)
    c.add_chest(13, 6, tier_override=5)
    return c


def build_vault_of_covenants(meta: dict[str, Any], loot: dict) -> MapCanvas:
    """Final surreal celestial twilight sanctum with starlit abyss pools & concentric rune rings."""
    c = MapCanvas(meta, 36, 26, T_WATER, loot)
    c.border(T_CLIFF, as_prop=False, thickness=1)

    # Floating geometric sanctuary platforms suspended over twilight starlight water
    c.fill_rect(13, 19, 10, 5, ground=T_PLAZA, prop=-1)   # South Entry Platform
    c.fill_rect(11, 10, 14, 7, ground=T_PLAZA, prop=-1)   # Central Concentric Rune Ring
    c.fill_rect(10, 2, 16, 6, ground=T_PLAZA, prop=-1)    # Celestial Shattered Covenant Altar
    c.fill_rect(3, 10, 6, 6, ground=T_PLAZA, prop=-1)     # West Ember Alcove
    c.fill_rect(27, 10, 6, 6, ground=T_PLAZA, prop=-1)    # East Crown Alcove

    # Celestial bridges & crimson processional carpet
    c.draw_bridge(16, 16, 4, 4, tile=T_BRIDGE)
    c.draw_bridge(16, 7, 4, 4, tile=T_BRIDGE)
    c.draw_bridge(8, 12, 4, 2, tile=T_BRIDGE)
    c.draw_bridge(24, 12, 4, 2, tile=T_BRIDGE)
    c.fill_rect(17, 4, 2, 18, ground=T_CARPET, prop=-1)

    # Glowing Covenant Rune Pedestals in geometric symmetry
    for rx, ry in (
        (13, 11), (22, 11), (13, 15), (22, 15),
        (12, 3), (23, 3), (15, 3), (20, 3),
        (5, 12), (30, 12),
    ):
        c.set_prop(rx, ry, T_RUNE)
    c.set_prop(18, 3, T_TABLET)
    c.set_prop(14, 6, T_FIRE)
    c.set_prop(21, 6, T_FIRE)

    conns = conn_by_target(meta)
    c.add_portal(18, 23, conns["ironcrown_palace"], inward_dir=(0, -1), ground_tile=T_STAIRS, place_sign=True)
    c.set_default_spawn(18, 20)

    c.add_npc(
        "Echo of the First Compact",
        18, 13,
        "Ember without Crown scatters to ash; Crown without Ember freezes to iron. Only mercy unbroken by blood can unmake the Schism.",
        role="echo",
    )

    # 5 Endgame Covenant Relic Chests
    c.add_chest(4, 11, tier_override=5)
    c.add_chest(4, 14, tier_override=5)
    c.add_chest(31, 11, tier_override=5)
    c.add_chest(31, 14, tier_override=5)
    c.add_chest(11, 5, tier_override=5)
    return c


# =============================================================================
# DISPATCHER FOR ALL 34 MAPS
# =============================================================================

def compile_map(meta: dict[str, Any], loot: dict) -> dict[str, Any]:
    mid = meta["id"]

    if mid == "world_overworld":
        return build_world_overworld(meta, loot).to_blueprint()
    if mid == "fortress_courtyard":
        return build_fortress_courtyard(meta, loot).to_blueprint()
    if mid == "fortress_great_hall":
        return build_fortress_great_hall(meta, loot).to_blueprint()
    if mid == "fortress_market_wing":
        return build_fortress_market_wing(meta, loot).to_blueprint()
    if mid == "fortress_docks_garden":
        return build_fortress_docks_garden(meta, loot).to_blueprint()
    if mid == "red_lantern_camp":
        return build_red_lantern_camp(meta, loot).to_blueprint()
    if mid == "willow_shrine":
        return build_willow_shrine(meta, loot).to_blueprint()
    if mid == "border_watch_road":
        return build_border_watch_road(meta, loot).to_blueprint()
    if mid == "sunhaven_docks":
        return build_sunhaven_docks(meta, loot).to_blueprint()
    if mid == "silverweir_ferry_crossing":
        return build_silverweir_ferry_crossing(meta, loot).to_blueprint()
    if mid == "corsair_cove":
        return build_corsair_cove(meta, loot).to_blueprint()
    if mid == "emerald_bridge":
        return build_emerald_bridge(meta, loot).to_blueprint()
    if mid == "mirefen_outpost":
        return build_mirefen_outpost(meta, loot).to_blueprint()
    if mid == "ironcrown_outskirts":
        return build_ironcrown_outskirts(meta, loot).to_blueprint()
    if mid == "ironcrown_palace":
        return build_ironcrown_palace(meta, loot).to_blueprint()
    if mid == "vault_of_covenants":
        return build_vault_of_covenants(meta, loot).to_blueprint()

    # Towns, Cities, Ports & Abbey
    if mid == "greenhollow_village":
        return build_town_or_city(
            meta, loot, (34, 24),
            has_river=True, river_y=18,
            shop_ids=("shop_greenhollow", "shop_greenhollow"),
            inn_name="Greenhollow Mill Inn",
            shop_names=("Orchard General Store", ""),
            orchard_tree=T_TREE,
            portal_positions={
                "willow_shrine": (30, 3, (-1, 1), T_PATH),
                "border_watch_road": (17, 1, (0, 1), T_PATH),
                "world_overworld": (17, 22, (0, -1), T_PATH),
            },
            npcs=[
                ("Village Elder", "Kaelen! Liora's been watching the willow trail every dusk since the brigade marched out.", ""),
                ("Apple Orchard Keeper", "Black smoke drifted down from the border gorge last night. The harvest can wait—hide the children first!", ""),
                ("Watermill Miller", "Vaelorian scouts rode past our pasture fence asking about boys from Red Lantern Camp.", ""),
            ],
        ).to_blueprint()

    if mid == "sunhaven_port":
        return build_town_or_city(
            meta, loot, (36, 24),
            has_river=True, river_y=19,
            has_rune=True, two_shops=True,
            shop_ids=("shop_sunhaven_items", "shop_sunhaven_armor"),
            inn_name="Terracotta Harbor Inn",
            shop_names=("Sunhaven Spice & Herb Guild", "Sunhaven Coastal Armory"),
            portal_positions={
                "sunken_aqueduct": (18, 1, (0, 1), T_STAIRS),
                "sunhaven_docks": (18, 22, (0, -1), T_PATH),
                "world_overworld": (34, 12, (-1, 0), T_PATH),
            },
            npcs=[
                ("Merchant Guild Broker", "Senator Corvus bought out every grain barge on the bay before war even started. Coincidence? Not on my ledger.", ""),
                ("Refugee Dockhand", "Word is a disgraced naval strategist named Elena Maris has been drawing river battle maps in the back tavern.", ""),
                ("Harbor Watchman", "Keep clear of the northern aqueduct grate—bounty hunters and cistern monsters both prowl down there.", ""),
                ("Spice Peddler", "If Fortress Alabaster really opens its gates again, every free trader in Sunhaven will sail upriver!", ""),
            ],
        ).to_blueprint()

    if mid == "cedarvale_town":
        return build_town_or_city(
            meta, loot, (34, 24),
            has_river=False, has_blacksmith=True,
            shop_ids=("shop_cedarvale", "shop_cedarvale"),
            inn_name="Autumn Cider Inn",
            shop_names=("Cedarvale Timber & Goods", ""),
            orchard_tree=T_WILLOW,
            portal_positions={
                "emerald_bridge": (17, 1, (0, 1), T_PATH),
                "silverweir_ferry_crossing": (17, 22, (0, -1), T_PATH),
                "whispering_woods": (1, 12, (1, 0), T_PATH),
                "world_overworld": (32, 12, (-1, 0), T_PATH),
            },
            npcs=[
                ("Cider Brewer", "Pressed fifty casks for the autumn fair, and now we're loading them onto supply wagons for the Ashen Banner.", ""),
                ("Woodland Carpenter", "Rowan Alder knows every hidden deer-track through Whispering Woods. Never enter the cedars without a guide.", ""),
                ("Refugee Wagoner", "Prince Malakor's red dragoons burned three farmsteads east of the bridge. Doesn't feel like a soldier's war anymore.", ""),
            ],
        ).to_blueprint()

    if mid == "orenthia_senate_city":
        return build_town_or_city(
            meta, loot, (38, 26),
            has_river=False, has_rune=True, two_shops=True, grand_style=True,
            shop_ids=("shop_senate_items", "shop_senate_armor"),
            inn_name="Grand Marble Inn",
            shop_names=("Senate Plaza Emporium", "Six-Leagues Master Armory"),
            portal_positions={
                "senate_undercroft": (19, 2, (0, 1), T_STAIRS),
                "emerald_bridge": (36, 13, (-1, 0), T_PATH),
                "whispering_woods": (34, 23, (-1, -1), T_PATH),
                "world_overworld": (19, 24, (0, -1), T_PATH),
            },
            npcs=[
                ("Senate Clerk", "Six city-states, six speeches, and not a single relief column voted through while Lord Corvus chairs the committee.", ""),
                ("Civic Guard Veteran", "Captain Seraphina Vale was the only officer who dared inspect Corvus's sealed undercroft vaults.", ""),
                ("Grain Speculator", "Thirty years ago the locks closed to protect our credit. Now Vaelor's sons are marching down with iron receipts.", ""),
                ("Pamphleteer", "Read it yourself! Someone inside the Rotunda signed travel writs for Vaelorian agents before Red Lantern burned!", ""),
            ],
        ).to_blueprint()

    if mid == "highspire_abbey":
        return build_town_or_city(
            meta, loot, (34, 24),
            has_river=False, has_rune=True, grand_style=True,
            shop_ids=("shop_highspire", "shop_highspire"),
            inn_name="Highspire Pilgrim Infirmary",
            shop_names=("Monastic Herbalist & Relics", ""),
            orchard_tree=T_WILLOW,
            portal_positions={
                "plague_catacombs": (17, 2, (0, 1), T_STAIRS),
                "brassgate_citadel": (3, 3, (1, 1), T_PATH),
                "world_overworld": (17, 22, (0, -1), T_PATH),
            },
            npcs=[
                ("Bell-Ringer Monk", "The bronze bells ring for neither Orenthia nor Vaelor—only for the wounded climbing the ridge.", ""),
                ("Abbey Astronomer", "Orion Starweaver says all 108 lights in the southern sky have awakened for the first time in a millennium.", ""),
                ("Novice Healer", "Ever since masked men slipped into the catacombs beneath the chapel, a bitter green mist rises from the crypts.", ""),
            ],
        ).to_blueprint()

    if mid == "frostwatch_village":
        return build_town_or_city(
            meta, loot, (34, 24),
            has_river=True, river_y=18, has_blacksmith=True,
            shop_ids=("shop_frostwatch", "shop_frostwatch"),
            inn_name="Frostwatch Hearthhouse",
            shop_names=("Northern Fur & Provisioner", ""),
            orchard_tree=T_WILLOW,
            portal_positions={
                "wolf_ridge_trail": (3, 3, (1, 1), T_PATH),
                "ironcrown_outskirts": (30, 3, (-1, 1), T_PATH),
                "iron_pass_fort": (31, 21, (-1, -1), T_PATH),
                "world_overworld": (17, 22, (0, -1), T_PATH),
            },
            npcs=[
                ("Granary Keeper", "You're Orenthian, aren't you? Look at our stone granaries. Every brick was laid after the Great Winter Famine when your Senate closed Emerald Bridge.", ""),
                ("Vaelorian Grandmother", "My boy died under Prince Malakor's lash, not Orenthian spears. Folk say the new Sovereign Soren actually feeds the villages first.", ""),
                ("Northern Skald", "General Cassian Falk waits up on Wolf Ridge Trail. If you carry honor on your blade, he'll hear you out.", ""),
            ],
        ).to_blueprint()

    # Mountain Fortresses
    if mid == "brassgate_citadel":
        return build_fortress_citadel(
            meta, loot,
            has_smith=True, has_shop=True, shop_id="shop_brassgate",
            portal_positions={
                "world_overworld": (17, 21, (0, -1), T_PATH),
                "highspire_abbey": (32, 20, (-1, -1), T_PATH),
                "cinderpeak_mines": (32, 4, (-1, 1), T_STAIRS),
                "iron_pass_fort": (2, 12, (1, 0), T_PATH),
            },
            npcs=[
                ("Forge-Clan Captain", "Torin Ironhand's hammer echoes through every blade we ship to Fortress Alabaster!", ""),
                ("Ore Cart Driver", "Watch your step in Cinderpeak Mines—the deeper shafts open right onto the volcanic Ember Foundry.", ""),
                ("Bastion Watchman", "Soren's banners appeared on the western ridge at sunrise. Even our veterans respect his discipline.", ""),
            ],
        ).to_blueprint()

    if mid == "iron_pass_fort":
        return build_fortress_citadel(
            meta, loot,
            has_smith=False, has_shop=False,
            portal_positions={
                "world_overworld": (17, 21, (0, -1), T_PATH),
                "emerald_bridge": (4, 21, (1, -1), T_PATH),
                "brassgate_citadel": (33, 12, (-1, 0), T_PATH),
                "frostwatch_village": (5, 3, (1, 1), T_PATH),
            },
            npcs=[
                ("Defected Imperial Conscript", "Once we broke Malakor's vanguard, half the garrison laid down their halberds. Nobody wants to burn villages for a mad prince.", ""),
                ("Pass Quartermaster", "Beyond the northern gate the snow never truly melts. Frostwatch is half a day's march up the canyon.", ""),
            ],
        ).to_blueprint()

    # Bespoke Dungeons (each with 3-5 chests, distinct biome & architecture)
    dungeon_specs: dict[str, dict[str, Any]] = {
        "sunken_reliquary": {
            "size": (34, 24), "wall_tile": T_WALL, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Twin Seals Reliquary",
            "portal_positions": {"border_watch_road": (3, 18, (1, 0), T_STAIRS)},
        },
        "sunken_aqueduct": {
            "size": (34, 24), "wall_tile": T_WALL, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Cistern Hydra",
            "portal_positions": {"sunhaven_port": (16, 21, (0, -1), T_STAIRS)},
        },
        "whispering_woods": {
            "size": (36, 24), "wall_tile": T_TREE, "floor_tile": T_GROUND,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Elder Cedar Glade",
            "is_forest": True,
            "portal_positions": {
                "cedarvale_town": (33, 18, (-1, 0), T_PATH),
                "orenthia_senate_city": (4, 4, (1, 1), T_PATH),
            },
        },
        "senate_undercroft": {
            "size": (34, 24), "wall_tile": T_WALL, "floor_tile": T_PLAZA,
            "hazard_tile": None, "num_chests": 4, "boss_name": "Corvus Ledger Vault",
            "portal_positions": {"orenthia_senate_city": (16, 21, (0, -1), T_STAIRS)},
        },
        "mist_marsh_ruins": {
            "size": (36, 24), "wall_tile": T_CLIFF, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Fen Leviathan Basin",
            "portal_positions": {"mirefen_outpost": (4, 4, (1, 1), T_BRIDGE)},
        },
        "plague_catacombs": {
            "size": (34, 24), "wall_tile": T_WALL, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Blight Ossuary",
            "portal_positions": {"highspire_abbey": (16, 21, (0, -1), T_STAIRS)},
        },
        "cinderpeak_mines": {
            "size": (36, 24), "wall_tile": T_CLIFF, "floor_tile": T_PATH,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Ember-Crystal Shaft",
            "portal_positions": {
                "brassgate_citadel": (4, 20, (1, -1), T_STAIRS),
                "ember_foundry_depths": (31, 4, (-1, 1), T_STAIRS),
            },
        },
        "ember_foundry_depths": {
            "size": (36, 26), "wall_tile": T_CLIFF, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 5, "boss_name": "Volcanic Crucible",
            "portal_positions": {"cinderpeak_mines": (17, 23, (0, -1), T_STAIRS)},
        },
        "wolf_ridge_trail": {
            "size": (36, 24), "wall_tile": T_CLIFF, "floor_tile": T_PATH,
            "hazard_tile": T_WATER, "num_chests": 4, "boss_name": "Cassian's Ridge Plateau",
            "portal_positions": {
                "frostwatch_village": (31, 20, (-1, -1), T_PATH),
                "glacier_sanctum": (4, 4, (1, 1), T_STAIRS),
            },
        },
        "glacier_sanctum": {
            "size": (36, 26), "wall_tile": T_WALL, "floor_tile": T_PLAZA,
            "hazard_tile": T_WATER, "num_chests": 5, "boss_name": "First Schism Sanctum",
            "portal_positions": {"wolf_ridge_trail": (31, 22, (-1, -1), T_STAIRS)},
        },
    }
    if mid in dungeon_specs:
        return build_dungeon(meta, loot, **dungeon_specs[mid]).to_blueprint()

    # Generic safe fallback (should never be hit since all 34 maps are explicitly handled)
    return build_dungeon(meta, loot, (32, 22), num_chests=3).to_blueprint()


# =============================================================================
# GENERATION & STRICT GRAPH + BFS VERIFICATION
# =============================================================================

def generate_all() -> int:
    world = json.loads(WORLD_GRAPH_PATH.read_text(encoding="utf-8"))
    maps = world.get("maps", [])
    loot = load_tiered_loot()
    MAPS_OUT_DIR.mkdir(parents=True, exist_ok=True)

    for meta in maps:
        bp = compile_map(meta, loot)
        out_path = MAPS_OUT_DIR / f"{meta['id']}.json"
        out_path.write_text(json.dumps(bp, indent=2) + "\n", encoding="utf-8")

    print(f"[MAP_COMPILER] Generated {len(maps)} playable 2D map blueprints in {MAPS_OUT_DIR}")
    return 0


def bfs_blueprint(bp: dict[str, Any], start: tuple[int, int]) -> set[tuple[int, int]]:
    w, h = int(bp["width"]), int(bp["height"])
    ground, props = bp["ground"], bp["props"]

    def walkable(x: int, y: int) -> bool:
        if x < 0 or y < 0 or x >= w or y >= h:
            return False
        return (int(ground[y][x]) not in SOLID_TILES) and (int(props[y][x]) not in SOLID_TILES)

    sx, sy = start
    if not walkable(sx, sy):
        return set()
    visited = {(sx, sy)}
    q: deque[tuple[int, int]] = deque([(sx, sy)])
    while q:
        cx, cy = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = cx + dx, cy + dy
            if (nx, ny) not in visited and walkable(nx, ny):
                visited.add((nx, ny))
                q.append((nx, ny))
    return visited


def verify_all() -> int:
    world = json.loads(WORLD_GRAPH_PATH.read_text(encoding="utf-8"))
    maps = world.get("maps", [])
    map_ids = {m["id"] for m in maps}
    errors: list[str] = []

    stats = {
        "total_maps_expected": len(maps),
        "maps_verified": 0,
        "total_portals": 0,
        "total_chests": 0,
        "total_facilities": 0,
        "total_npcs": 0,
        "reachable_portals": 0,
        "reachable_chests": 0,
        "reachable_facilities": 0,
        "reachable_npcs": 0,
    }

    fortress_facilities_found: set[str] = set()
    compiled_adj: dict[str, set[str]] = {mid: set() for mid in map_ids}

    for meta in maps:
        mid = meta["id"]
        path = MAPS_OUT_DIR / f"{mid}.json"
        if not path.exists():
            errors.append(f"[{mid}] Missing compiled map blueprint: {path}")
            continue
        try:
            bp = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"[{mid}] Invalid JSON: {exc}")
            continue

        # 1. Schema & dimension checks
        for req_key in ("id", "width", "height", "ground", "props", "spawns", "portals", "chests", "facilities", "npcs"):
            if req_key not in bp:
                errors.append(f"[{mid}] Missing required key '{req_key}'")
        if bp.get("id") != mid:
            errors.append(f"[{mid}] Blueprint id mismatch: {bp.get('id')}")

        w, h = int(bp.get("width", 0)), int(bp.get("height", 0))
        if not (28 <= w <= 40 and 20 <= h <= 28):
            errors.append(f"[{mid}] Dimensions ({w}x{h}) outside required 28..40 x 20..28")

        ground = bp.get("ground", [])
        props = bp.get("props", [])
        if len(ground) != h or len(props) != h:
            errors.append(f"[{mid}] Row count mismatch: ground={len(ground)} props={len(props)} vs height={h}")
            continue
        bad_tile = False
        for y in range(h):
            if len(ground[y]) != w or len(props[y]) != w:
                errors.append(f"[{mid}] Col count mismatch at row {y}")
                bad_tile = True
                break
            for x in range(w):
                if not (0 <= int(ground[y][x]) <= 31):
                    errors.append(f"[{mid}] Invalid ground tile {ground[y][x]} at ({x},{y})")
                    bad_tile = True
                    break
                if not (-1 <= int(props[y][x]) <= 31):
                    errors.append(f"[{mid}] Invalid prop tile {props[y][x]} at ({x},{y})")
                    bad_tile = True
                    break
            if bad_tile:
                break

        # 2. Default spawn & BFS flood-fill
        spawns = bp.get("spawns", {})
        if "default" not in spawns or len(spawns["default"]) != 2:
            errors.append(f"[{mid}] Missing valid spawns['default']")
            continue
        def_sp = (int(spawns["default"][0]), int(spawns["default"][1]))
        reachable = bfs_blueprint(bp, def_sp)
        if not reachable:
            errors.append(f"[{mid}] spawns['default'] {def_sp} is BLOCKED!")
            continue

        # Check all secondary spawns
        for sname, scoord in spawns.items():
            st = (int(scoord[0]), int(scoord[1]))
            if st not in reachable:
                errors.append(f"[{mid}] Spawn '{sname}' at {st} is unreachable from default spawn {def_sp}")

        # 3. Verify connections <-> portals
        portals = bp.get("portals", [])
        portal_targets = set()
        seen_coords: dict[tuple[int, int], str] = {}
        for p in portals:
            stats["total_portals"] += 1
            pt = (int(p["x"]), int(p["y"]))
            tm = str(p.get("target_map", ""))
            portal_targets.add(tm)
            compiled_adj[mid].add(tm)
            if tm not in map_ids:
                errors.append(f"[{mid}] Portal targets unknown map '{tm}'")
            if pt == def_sp:
                errors.append(f"[{mid}] Portal to '{tm}' sits directly on spawns['default'] {def_sp}")
            if pt in seen_coords:
                errors.append(f"[{mid}] Entity overlap at {pt}: portal '{tm}' vs {seen_coords[pt]}")
            seen_coords[pt] = f"portal:{tm}"
            if pt in reachable:
                stats["reachable_portals"] += 1
            else:
                errors.append(f"[{mid}] Portal to '{tm}' at {pt} is UNREACHABLE from {def_sp}!")

        for conn in meta.get("connections", []):
            ct = conn["target_map"]
            if ct not in portal_targets:
                errors.append(f"[{mid}] Missing portal for world_graph connection -> '{ct}'")

        # 4. Verify chests
        chests = bp.get("chests", [])
        if meta.get("map_type") == "dungeon" and not (3 <= len(chests) <= 5):
            errors.append(f"[{mid}] Dungeon expected 3..5 chests, found {len(chests)}")
        for ch in chests:
            stats["total_chests"] += 1
            ct = (int(ch["x"]), int(ch["y"]))
            if ct in seen_coords:
                errors.append(f"[{mid}] Entity overlap at {ct}: chest '{ch.get('id')}' vs {seen_coords[ct]}")
            seen_coords[ct] = f"chest:{ch.get('id')}"
            if ct in reachable:
                stats["reachable_chests"] += 1
            else:
                errors.append(f"[{mid}] Chest '{ch.get('id')}' at {ct} is UNREACHABLE from {def_sp}!")

        # 5. Verify facilities
        for fac in bp.get("facilities", []):
            stats["total_facilities"] += 1
            ft = (int(fac["x"]), int(fac["y"]))
            ftype = str(fac.get("facility_type", ""))
            if mid.startswith("fortress_"):
                fortress_facilities_found.add(ftype)
            if ft in seen_coords:
                errors.append(f"[{mid}] Entity overlap at {ft}: facility '{ftype}' vs {seen_coords[ft]}")
            seen_coords[ft] = f"facility:{ftype}"
            if ft in reachable:
                stats["reachable_facilities"] += 1
            else:
                errors.append(f"[{mid}] Facility '{ftype}' at {ft} is UNREACHABLE from {def_sp}!")

        # 6. Verify NPCs
        for npc in bp.get("npcs", []):
            stats["total_npcs"] += 1
            nt = (int(npc["x"]), int(npc["y"]))
            if nt in seen_coords:
                errors.append(f"[{mid}] Entity overlap at {nt}: npc '{npc.get('name')}' vs {seen_coords[nt]}")
            seen_coords[nt] = f"npc:{npc.get('name')}"
            if nt in reachable:
                stats["reachable_npcs"] += 1
            else:
                errors.append(f"[{mid}] NPC '{npc.get('name')}' at {nt} is UNREACHABLE from {def_sp}!")

        stats["maps_verified"] += 1

    # 7. Verify all Fortress Alabaster required facilities exist across the 4 fortress maps
    required_castle_facs = {"tablet", "inn", "war_room", "blacksmith", "rune_master", "cooking", "dice", "shop", "detective"}
    missing_facs = sorted(required_castle_facs - fortress_facilities_found)
    if missing_facs:
        errors.append(f"Fortress Alabaster missing required facility types: {missing_facs}")

    # 8. Global world-graph reachability from start_map via compiled portals
    start_map = world.get("start_map", "red_lantern_camp")
    vis_maps = {start_map}
    mq: deque[str] = deque([start_map])
    while mq:
        cur = mq.popleft()
        for nxt in compiled_adj.get(cur, set()):
            if nxt in map_ids and nxt not in vis_maps:
                vis_maps.add(nxt)
                mq.append(nxt)
    unreached_maps = sorted(map_ids - vis_maps)
    if unreached_maps:
        errors.append(f"Global portal graph cannot reach maps from '{start_map}': {unreached_maps}")

    report = {
        "status": "PASS" if not errors else "FAIL",
        **stats,
        "fortress_facilities_present": sorted(fortress_facilities_found),
        "global_maps_reachable_from_start": len(vis_maps),
        "errors_count": len(errors),
        "errors": errors[:25],
    }
    print(json.dumps(report, indent=2))
    return 0 if not errors else 1


def main() -> int:
    ap = argparse.ArgumentParser(description="Compile and verify all 34 2D maps for The Ashen Banner.")
    ap.add_argument("--generate", action="store_true", help="Compile all 34 map blueprints into data/world/maps/")
    ap.add_argument("--verify", action="store_true", help="Verify schema, graph edges, and BFS reachability for all 34 maps")
    args = ap.parse_args()

    if not args.generate and not args.verify:
        ap.print_help()
        return 1

    rc = 0
    if args.generate:
        rc = generate_all()
        if rc != 0:
            return rc
    if args.verify:
        rc = verify_all()
    return rc


if __name__ == "__main__":
    sys.exit(main())
