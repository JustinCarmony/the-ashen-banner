#!/usr/bin/env python3
"""Retro Diffusion 64x64 Battle Hero Sprite Pipeline for all 81 Combat-Playable Stars.

Generates dedicated 32-bit PS1 Suikoden-style 64x64 full-body battle action sprites
in assets/art/sprites/battle_heroes/<star_id>.png for every playable_in_battle Star
that does not yet have one, applies deterministic post-processing (RGBA 64x64 check,
enclosed bright near-white background pocket cleanup, non-empty bbox >= 24px check,
bottom ground-plane baseline normalization), verifies 100% coverage, and renders a
labeled audit contact sheet at harness/screenshots/sheet_battle_heroes_all.png.
"""
from __future__ import annotations

import argparse
import base64
import collections
import concurrent.futures
import io
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

import requests
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DATA_STARS = ROOT / "data" / "characters" / "stars_108.json"
BATTLE_HERO_DIR = ROOT / "assets" / "art" / "sprites" / "battle_heroes"
SHEET_PATH = ROOT / "harness" / "screenshots" / "sheet_battle_heroes_all.png"

RD_URL = "https://api.retrodiffusion.ai/v1/inferences"
RD_CREDITS_URL = "https://api.retrodiffusion.ai/v1/inferences/credits"

ROLE_POSE = {
    "vanguard": "sturdy front-line warrior battle stance",
    "lancer": "poised polearm thrust combat stance",
    "striker": "agile forward-leaning fighter stance",
    "archer": "drawn bow ranged combat stance",
    "mage": "spellcasting arcane battle stance",
    "healer": "calm sacred cleric battle stance",
    "strategist": "composed tactician command stance",
    "support": "ready skirmisher battle stance",
    "artisan": "battle-ready smith fighter stance",
    "specialist": "nimble duelist combat stance",
}

WEAPON_HINT = {
    "sword": "holding sword ready",
    "greatsword": "wielding large two-handed greatsword",
    "spear": "holding long polearm spear",
    "axe": "wielding battle axe",
    "hammer": "wielding warhammer",
    "bow": "holding bow ready to shoot",
    "daggers": "dual-wielding twin blades",
    "staff": "holding magic battle staff",
    "grimoire": "holding open glowing spellbook tome",
    "tonfa": "holding twin martial tonfas",
    "claws": "wearing combat claw gauntlets",
}


def get_rd_token() -> str:
    env_tok = os.environ.get("RD_API_KEY")
    if env_tok and env_tok.strip():
        return env_tok.strip()
    return subprocess.check_output(
        ["op-sa", "read", "op://Personal Agents - Always Allow/RETRO_DIFFUSION/api token"],
        text=True,
    ).strip()


def get_rd_balance(token: str) -> float | None:
    try:
        r = requests.get(RD_CREDITS_URL, headers={"X-RD-Token": token}, timeout=30)
        if r.status_code == 200:
            data = r.json()
            bal = data.get("balance")
            if bal is not None:
                return float(bal)
    except Exception:
        pass
    return None


def clean_appearance_from_prompt(star: dict[str, Any]) -> str:
    """Extract outfit, species, hair, and silhouette cues while stripping portrait-only eye/face cues."""
    raw = star.get("visual_prompt") or star.get("portrait_prompt") or star.get("bio") or ""
    raw = re.sub(r"\bage\s+\d+\b", "", raw, flags=re.IGNORECASE)
    raw = re.sub(r"\s{2,}", " ", raw).strip().rstrip(".")

    parts = [p.strip() for p in raw.split(",") if p.strip()]
    kept: list[str] = []
    expr_words = (
        "eyes", "gaze", "smirk", "grin", "smile", "expression", "scowl", "frown",
        "dignity", "serenity", "statesmanship", "resolve", "determination",
        "confidence", "warmth", "intensity", "poise", "composure", "demeanor",
        "look", "glare", "stare", "aura", "spirit", "charm", "aim",
    )
    for idx, part in enumerate(parts):
        low = part.lower()
        # Always keep clothing/equipment clauses
        if any(k in low for k in ("wearing ", "clad ", "dressed ", "armor", "cloak", "coat", "robe", "tunic", "vest", "cape", "jerkin", "doublet", "kimono", "mantle", "toga", "hat", "hood", "goggles", "scarf", "sash", "helm", "boots", "belt", "fur", "ears", "beard", "hair", "braid")):
            kept.append(part)
            continue
        # Always keep first archetype/body-build clause
        if idx == 0:
            kept.append(part)
            continue
        # Drop eye-color / facial-expression clauses that push diffusion toward portrait crops
        if any(w in low for w in expr_words):
            continue
        kept.append(part)

    cleaned = ", ".join(kept)
    return cleaned[:240]


def build_battle_prompt(star: dict[str, Any], retry_variant: int = 0, action_boost: bool = False) -> str:
    role = star.get("role", "warrior")
    wtype = star.get("weapon_type", "sword")
    wname = star.get("weapon_name", wtype)
    appearance = clean_appearance_from_prompt(star)
    pose = ROLE_POSE.get(role, "combat ready stance")
    whint = WEAPON_HINT.get(wtype, f"wielding {wtype}")

    if action_boost:
        prompt = (
            f"1998 PS1 Suikoden 2 JRPG full-body battle action sprite facing left, dynamic combat lunge, "
            f"prominently brandishing large {wname} ({wtype}) out to the left, {appearance}, "
            f"crisp 32-bit pixel art, dark outline, full legs and boots standing on ground, single character"
        )
    elif retry_variant == 0:
        prompt = (
            f"1998 PS1 Suikoden 2 JRPG full-body battle sprite facing left, standing head to boots, "
            f"{pose}, {whint} ({wname}) clearly visible, {appearance}, "
            f"crisp 32-bit pixel art, dark outline, full legs and boots, single character"
        )
    else:
        prompt = (
            f"small full-body 32-bit PS1 JRPG character sprite standing head to toe with feet visible, "
            f"facing left holding {wname}, {appearance}, clean pixel art, dark outlines, centered full figure"
        )
    return prompt[:380]


def is_near_white(r: int, g: int, b: int, a: int) -> bool:
    if a < 128:
        return False
    return r >= 246 and g >= 246 and b >= 246 and (max(r, g, b) - min(r, g, b)) <= 8


def clean_background_pockets(im: Image.Image) -> tuple[Image.Image, int]:
    """Clean border-connected near-white remnants and large enclosed bright near-white pockets."""
    im = im.convert("RGBA")
    w, h = im.size
    px = im.load()
    cleaned = 0

    # 1. Normalize very faint alpha dust to transparent, keep crisp pixel art alpha
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if 0 < a < 128:
                px[x, y] = (0, 0, 0, 0)
            elif a >= 128 and a < 255:
                px[x, y] = (r, g, b, 255)

    # 2. Flood-fill from image edges to clear any border-connected near-white background remnants
    visited = [[False] * w for _ in range(h)]
    q: collections.deque[tuple[int, int]] = collections.deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_near_white(*px[x, y]):
                visited[y][x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if not visited[y][x] and is_near_white(*px[x, y]):
                visited[y][x] = True
                q.append((x, y))

    while q:
        cx, cy = q.popleft()
        px[cx, cy] = (0, 0, 0, 0)
        cleaned += 1
        for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            nx, ny = cx + dx, cy + dy
            if 0 <= nx < w and 0 <= ny < h and not visited[ny][nx]:
                if is_near_white(*px[nx, ny]):
                    visited[ny][nx] = True
                    q.append((nx, ny))

    # 3. Detect enclosed bright near-white background pockets (flat pure-white blobs >= 16px
    #    bounded by dark outlines, such as trapped background gaps between arms/legs/weapon).
    #    This avoids ever puncturing shaded ivory/white clothing or specular highlights.
    seen = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if seen[y][x]:
                continue
            r, g, b, a = px[x, y]
            if not (a >= 128 and r >= 253 and g >= 253 and b >= 253 and (max(r, g, b) - min(r, g, b)) <= 3):
                continue
            comp: list[tuple[int, int]] = []
            cq: collections.deque[tuple[int, int]] = collections.deque([(x, y)])
            seen[y][x] = True
            touches_dark = False
            while cq:
                cx, cy = cq.popleft()
                comp.append((cx, cy))
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < w and 0 <= ny < h:
                        nr, ng, nb, na = px[nx, ny]
                        if not seen[ny][nx] and na >= 128 and nr >= 253 and ng >= 253 and nb >= 253 and (max(nr, ng, nb) - min(nr, ng, nb)) <= 3:
                            seen[ny][nx] = True
                            cq.append((nx, ny))
                        elif na >= 128 and max(nr, ng, nb) < 90:
                            touches_dark = True
            if len(comp) >= 16 and touches_dark:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
                cleaned += len(comp)

    return im, cleaned


def postprocess_sprite(im: Image.Image) -> tuple[Image.Image | None, dict[str, Any]]:
    """Verify 64x64 RGBA, clean near-white background pockets, validate bbox, normalize bottom baseline."""
    im = im.convert("RGBA")
    if im.size != (64, 64):
        im = im.resize((64, 64), Image.Resampling.NEAREST)

    im, cleaned_px = clean_background_pockets(im)
    bbox = im.getbbox()
    if bbox is None:
        return None, {"reason": "empty image", "cleaned_px": cleaned_px}

    x0, y0, x1, y1 = bbox
    bw, bh = x1 - x0, y1 - y0
    px = im.load()
    opaque = sum(1 for y in range(y0, y1) for x in range(x0, x1) if px[x, y][3] >= 128)

    if bh < 24 or bw < 12 or opaque < 180:
        return None, {
            "reason": f"tiny/clipped bbox {bw}x{bh} opaque={opaque}",
            "bbox": bbox,
            "cleaned_px": cleaned_px,
        }

    # Normalize bottom baseline cleanly to y=64 (bottom opaque pixel at row 63), matching existing 19 sprites.
    # Also gently center horizontally without clipping.
    crop = im.crop(bbox)
    target_bottom = 64
    dest_y = max(0, target_bottom - bh)
    dest_x = max(0, min(64 - bw, (64 - bw) // 2))

    canvas = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    canvas.paste(crop, (dest_x, dest_y))
    final_bbox = canvas.getbbox()
    return canvas, {
        "bbox": final_bbox,
        "bw": bw,
        "bh": bh,
        "opaque": opaque,
        "cleaned_px": cleaned_px,
    }


def rd_infer_once(token: str, prompt: str) -> tuple[Image.Image | None, float, str]:
    headers = {"X-RD-Token": token, "Content-Type": "application/json"}
    payload = {
        "prompt": prompt,
        "prompt_style": "rd_plus__topdown_asset",
        "width": 64,
        "height": 64,
        "num_images": 1,
        "remove_bg": True,
    }
    last_err = "unknown error"
    for attempt in range(1, 6):
        try:
            r = requests.post(RD_URL, json=payload, headers=headers, timeout=120)
            if r.status_code == 200:
                data = r.json()
                imgs = data.get("base64_images") or []
                if not imgs:
                    last_err = "empty base64_images"
                    time.sleep(2.0 * attempt)
                    continue
                im = Image.open(io.BytesIO(base64.b64decode(imgs[0]))).convert("RGBA")
                cost = float(data.get("balance_cost", 0.0) or 0.0)
                return im, cost, "ok"
            if r.status_code in (429, 500, 502, 503, 504):
                wait = min(20.0, 2.5 * (2 ** (attempt - 1)))
                last_err = f"HTTP {r.status_code}: {r.text[:140]}"
                time.sleep(wait)
                continue
            return None, 0.0, f"HTTP {r.status_code}: {r.text[:180]}"
        except Exception as exc:
            last_err = str(exc)
            if attempt < 5:
                time.sleep(min(15.0, 2.5 * attempt))
    return None, 0.0, last_err


def generate_star_sprite(token: str, star: dict[str, Any], action_boost: bool = False) -> dict[str, Any]:
    sid = star["id"]
    total_cost = 0.0
    retries = 0
    last_err = ""

    for variant in (0, 1):
        prompt = build_battle_prompt(star, retry_variant=variant, action_boost=action_boost and variant == 0)
        im, cost, msg = rd_infer_once(token, prompt)
        total_cost += cost
        if im is None:
            last_err = msg
            retries += 1
            continue
        processed, meta = postprocess_sprite(im)
        if processed is not None:
            BATTLE_HERO_DIR.mkdir(parents=True, exist_ok=True)
            out = BATTLE_HERO_DIR / f"{sid}.png"
            tmp = out.with_suffix(".tmp.png")
            processed.save(tmp, format="PNG", optimize=True)
            tmp.replace(out)
            return {
                "id": sid,
                "ok": True,
                "cost": total_cost,
                "retries": retries,
                "meta": meta,
                "msg": f"{meta['bw']}x{meta['bh']} opaque={meta['opaque']} cleaned={meta['cleaned_px']} (${total_cost:.3f})",
            }
        last_err = meta.get("reason", "postprocess rejected")
        retries += 1

    return {
        "id": sid,
        "ok": False,
        "cost": total_cost,
        "retries": retries,
        "meta": {},
        "msg": last_err,
    }


def make_checker_tile(w: int, h: int, sq: int = 8) -> Image.Image:
    tile = Image.new("RGBA", (w, h), (30, 35, 44, 255))
    draw = ImageDraw.Draw(tile)
    c1 = (30, 35, 44, 255)
    c2 = (42, 48, 60, 255)
    for y in range(0, h, sq):
        for x in range(0, w, sq):
            color = c1 if ((x // sq + y // sq) % 2 == 0) else c2
            draw.rectangle([x, y, x + sq - 1, y + sq - 1], fill=color)
    return tile


def render_contact_sheet(stars: list[dict[str, Any]]) -> Path:
    """Render labeled contact sheet of ALL battle hero sprites on a dark slate checkered background."""
    star_by_id = {s["id"]: s for s in stars}
    playable = [s for s in stars if s.get("playable_in_battle")]
    playable.sort(key=lambda s: int(s.get("star_number", 999)))

    # Include all 81 playable Stars first, then any extra battle_heroes PNGs (e.g. soren)
    ordered_entries: list[tuple[str, str, str]] = []
    seen_ids: set[str] = set()
    for s in playable:
        sid = s["id"]
        seen_ids.add(sid)
        label1 = f"#{s['star_number']:03d} {sid}"
        label2 = f"{s.get('role', '')} / {s.get('weapon_type', '')}"
        ordered_entries.append((sid, label1, label2))

    for p in sorted(BATTLE_HERO_DIR.glob("*.png")):
        if p.stem not in seen_ids:
            s = star_by_id.get(p.stem)
            lbl1 = f"EXTRA {p.stem}"
            lbl2 = (s.get("role", "guest") if s else "guest / bonus")
            ordered_entries.append((p.stem, lbl1, lbl2))

    cols = 9
    rows = (len(ordered_entries) + cols - 1) // cols
    sprite_scale = 2
    sprite_px = 64 * sprite_scale  # 128x128
    pad = 8
    label_h = 30
    cell_w = sprite_px + pad * 2
    cell_h = sprite_px + pad + label_h
    header_h = 42

    sheet_w = cols * cell_w + pad
    sheet_h = header_h + rows * cell_h + pad
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (18, 21, 28, 255))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()

    draw.text(
        (14, 14),
        f"THE ASHEN BANNER - ALL BATTLE HERO SPRITES ({len(ordered_entries)} total: {len(playable)} Playable Stars + {len(ordered_entries) - len(playable)} Bonus)",
        fill=(232, 236, 245, 255),
        font=font,
    )

    checker = make_checker_tile(sprite_px, sprite_px, sq=8)

    for idx, (sid, label1, label2) in enumerate(ordered_entries):
        col = idx % cols
        row = idx // cols
        cx = pad + col * cell_w
        cy = header_h + row * cell_h

        # Cell border and checker sprite well
        draw.rectangle([cx, cy, cx + cell_w - pad, cy + cell_h - 4], fill=(24, 28, 37, 255), outline=(56, 64, 78, 255))
        sx = cx + pad // 2
        sy = cy + pad // 2
        sheet.paste(checker, (sx, sy))
        # Subtle ground baseline indicator at bottom of sprite well
        draw.line([(sx, sy + sprite_px - 1), (sx + sprite_px - 1, sy + sprite_px - 1)], fill=(96, 118, 148, 255), width=1)

        sp_path = BATTLE_HERO_DIR / f"{sid}.png"
        if sp_path.exists():
            im = Image.open(sp_path).convert("RGBA").resize((sprite_px, sprite_px), Image.Resampling.NEAREST)
            sheet.alpha_composite(im, (sx, sy))
        else:
            draw.rectangle([sx + 4, sy + 4, sx + sprite_px - 5, sy + sprite_px - 5], outline=(220, 60, 60, 255), width=2)
            draw.text((sx + 34, sy + 56), "MISSING", fill=(255, 90, 90, 255), font=font)

        draw.text((sx + 2, sy + sprite_px + 3), label1[:21], fill=(235, 239, 248, 255), font=font)
        draw.text((sx + 2, sy + sprite_px + 15), label2[:21], fill=(154, 168, 192, 255), font=font)

    SHEET_PATH.parent.mkdir(parents=True, exist_ok=True)
    tmp = SHEET_PATH.with_suffix(".tmp.png")
    sheet.save(tmp, format="PNG", optimize=True)
    tmp.replace(SHEET_PATH)
    return SHEET_PATH


def verify_all(stars: list[dict[str, Any]]) -> tuple[bool, dict[str, Any]]:
    playable = [s for s in stars if s.get("playable_in_battle")]
    missing: list[str] = []
    invalid: list[str] = []
    valid_count = 0
    for s in playable:
        sid = s["id"]
        p = BATTLE_HERO_DIR / f"{sid}.png"
        if not p.exists():
            missing.append(sid)
            continue
        try:
            im = Image.open(p)
            if im.mode != "RGBA" or im.size != (64, 64):
                invalid.append(f"{sid}: mode={im.mode} size={im.size}")
                continue
            bbox = im.getbbox()
            if bbox is None or (bbox[3] - bbox[1]) < 24:
                invalid.append(f"{sid}: bad bbox={bbox}")
                continue
            valid_count += 1
        except Exception as exc:
            invalid.append(f"{sid}: {exc}")

    all_pngs = sorted(p.stem for p in BATTLE_HERO_DIR.glob("*.png"))
    ok = (len(missing) == 0 and len(invalid) == 0 and valid_count == len(playable))
    return ok, {
        "playable_total": len(playable),
        "valid_playable": valid_count,
        "missing": missing,
        "invalid": invalid,
        "total_pngs_in_dir": len(all_pngs),
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Generate 64x64 RD battle hero sprites for all 81 playable Stars.")
    ap.add_argument("--workers", type=int, default=2, help="Concurrent API workers (max 2).")
    ap.add_argument("--limit", type=int, default=0, help="Optional cap on number of sprites to generate.")
    ap.add_argument("--ids", default="", help="Comma-separated star IDs to explicitly (re)generate.")
    ap.add_argument("--action-boost", action="store_true", help="Use extra-dynamic weapon-brandishing prompt.")
    ap.add_argument("--force", action="store_true", help="Regenerate even if PNG already exists.")
    ap.add_argument("--sheet-only", action="store_true", help="Only render contact sheet.")
    ap.add_argument("--verify-only", action="store_true", help="Only run verification and balance check.")
    args = ap.parse_args()

    stars = json.loads(DATA_STARS.read_text())["stars"]
    playable = [s for s in stars if s.get("playable_in_battle")]

    if args.sheet_only:
        out = render_contact_sheet(stars)
        print(f"[SHEET] Rendered: {out}", flush=True)
        return 0

    if args.verify_only:
        ok, report = verify_all(stars)
        token = get_rd_token()
        bal = get_rd_balance(token)
        report["rd_balance"] = bal
        print(json.dumps(report, indent=2), flush=True)
        return 0 if ok else 1

    workers = max(1, min(2, args.workers))
    explicit_ids = {x.strip() for x in args.ids.split(",") if x.strip()}
    if explicit_ids:
        star_map = {s["id"]: s for s in stars}
        pending = [star_map[sid] for sid in explicit_ids if sid in star_map]
    else:
        pending = [
            s for s in playable
            if args.force or not (BATTLE_HERO_DIR / f"{s['id']}.png").exists()
        ]
    if args.limit > 0:
        pending = pending[: args.limit]

    token = get_rd_token()
    bal_before = get_rd_balance(token)
    print(f"[RD-BATTLE] Starting balance: ${bal_before:.2f}" if bal_before is not None else "[RD-BATTLE] Starting balance: unknown", flush=True)
    print(f"[RD-BATTLE] Playable Stars: {len(playable)} | Pending generation: {len(pending)} | Workers: {workers}", flush=True)

    succeeded: list[str] = []
    failed: list[tuple[str, str]] = []
    retried: list[str] = []
    total_cost = 0.0

    if pending:
        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
            futs = [pool.submit(generate_star_sprite, token, s, args.action_boost) for s in pending]
            for i, fut in enumerate(concurrent.futures.as_completed(futs), 1):
                res = fut.result()
                total_cost += res["cost"]
                if res["retries"] > 0:
                    retried.append(res["id"])
                if res["ok"]:
                    succeeded.append(res["id"])
                    print(f"  [OK ] ({i:2d}/{len(pending)}) {res['id']:20s} -> {res['msg']}", flush=True)
                else:
                    failed.append((res["id"], res["msg"]))
                    print(f"  [ERR] ({i:2d}/{len(pending)}) {res['id']:20s} -> {res['msg']}", flush=True)

    sheet_out = render_contact_sheet(stars)
    ok, vrep = verify_all(stars)
    bal_after = get_rd_balance(token)

    print(f"\n[RD-BATTLE] Generated OK: {len(succeeded)}/{len(pending)} | Retried: {len(retried)} | Failed: {len(failed)} | Spent: ${total_cost:.2f}", flush=True)
    if failed:
        print(f"[RD-BATTLE] Failures: {failed}", flush=True)
    print(f"[RD-BATTLE] Contact sheet: {sheet_out}", flush=True)
    print(f"[RD-BATTLE] Verification: {vrep}", flush=True)
    if bal_after is not None:
        print(f"[RD-BATTLE] Remaining RD balance: ${bal_after:.2f}", flush=True)
    return 0 if (ok and not failed) else 1


if __name__ == "__main__":
    sys.exit(main())
