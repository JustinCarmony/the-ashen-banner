#!/usr/bin/env python3
"""Nano Banana 3 (models/gemini-nano-banana-3) art pipeline for The Ashen Banner.

Generates and verifies:
- 113 painted character portraits (108 Stars + 5 key antagonists)
- 14 painted 16:9 regional battle & duel backdrops
- 12 key story CG illustrations + Title Screen + Illustrated World Map
Uses caching (skips existing valid PNGs unless --force), rate-limited concurrency,
and strict image integrity verification.
"""
import argparse
import concurrent.futures
import io
import json
import os
import subprocess
import sys
import time
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ART = ROOT / "assets" / "art"
PORTRAITS_DIR = ART / "portraits"
BACKDROPS_DIR = ART / "backdrops"
CGS_DIR = ART / "cgs"
MANIFEST_PATH = ART / "art_manifest.json"

MODEL_ID = "gemini-nano-banana-3"

STYLE_PORTRAIT = (
    "Classic 1998 PlayStation 1 JRPG character bust portrait in the timeless hand-painted "
    "watercolor and crisp ink-line aesthetic of Junko Kawano and Fumi Ishikawa (Suikoden II era). "
    "Expressive eyes, warm painterly shading, grounded medieval-fantasy wartime attire, "
    "clean dark warm parchment-vignette background, head and shoulders centered cleanly in frame, "
    "no text, no letters, no watermarks, no UI borders."
)

STYLE_BACKDROP = (
    "Lush 16:9 hand-painted 2D JRPG battle background illustration in rich 32-bit PS1 painterly "
    "gouache and watercolor style (Suikoden II / Legend of Mana / SaGa Frontier 2 aesthetic). "
    "Clear open ground plane in the lower half for 6v6 character sprites to stand on, dramatic "
    "atmospheric scenery and sky in the upper half, rich lighting, zero characters, zero text, zero UI."
)

STYLE_CG = (
    "Cinematic 16:9 hand-painted JRPG key event illustration in evocative watercolor, ink, and "
    "warm dramatic lighting (classic late-90s fantasy anime painting style, emotional and grounded). "
    "High artistic detail, zero text, zero logos, zero speech bubbles, zero UI borders."
)

ANTAGONIST_PORTRAITS = [
    {
        "id": "soren",
        "name": "Soren Halstead",
        "prompt": "Young man age 20, dark raven hair swept back, haunted steel-blue eyes filled with quiet sorrow and resolve, wearing an austere charcoal-and-silver Vaelorian imperial tactician coat with a single wilted willow leaf tucked near the collar, tragic noble rival.",
    },
    {
        "id": "malakor",
        "name": "Prince Malakor",
        "prompt": "Imposing cruel prince age 28, pale angular face, fierce amber eyes, slicked platinum-blond hair, ornate black-and-crimson spiked steel armor with a fur-trimmed war cloak, terrifying ruthless warlord smirk.",
    },
    {
        "id": "cassian",
        "name": "General Cassian Falk",
        "prompt": "Weathered veteran general age 52, iron-grey beard and short cropped hair, scarred brow, weary honorable slate-grey eyes, heavy brushed-steel Vaelorian plate armor with medals and faded crimson cape.",
    },
    {
        "id": "corvus",
        "name": "Lord Corvus",
        "prompt": "Scheming Orenthian senator age 58, sharp hawkish nose, silver-streaked goatee, calculating narrow eyes, luxurious deep-purple velvet robes trimmed in gold filigree and ruby clasp.",
    },
    {
        "id": "covenant_shade",
        "name": "The Shattered Covenant",
        "prompt": "Ethereal ancient war-spirit entity formed of fractured golden crown shards and swirling crimson embers, hollow glowing white eyes beneath a cracked porcelain mask, mythic awe-inspiring celestial dread.",
    },
]

BACKDROPS = [
    ("bg_meadow_border", "Sunlit green borderlands meadow beside the shimmering Silver-Weir River, distant wooden watchtower and stone hills, warm afternoon clouds, flat grassy foreground."),
    ("bg_red_lantern_night", "Moonlit riverside military encampment burning softly in the distance, glowing red paper lanterns swaying by a timber bridge over a deep gorge, drifting embers, flat dirt ground."),
    ("bg_willow_shrine", "Ancient weathered stone shrine beneath a colossal weeping willow tree at golden twilight, fireflies over calm river shallows, flat mossy flagstones."),
    ("bg_sunhaven_port", "Mediterranean-inspired river-sea port plaza with whitewashed stone walls, terracotta roofs, docked merchant caravels, sparkling azure water, bright sunny sky, wide stone quay foreground."),
    ("bg_whispering_woods", "Dense ancient cedar and emerald forest glade pierced by golden sunbeams, mossy fallen logs and ferns, tranquil dirt clearing in foreground."),
    ("bg_senate_city", "Grand sunlit marble plaza of Orenthia Senate City with tall arched colonnades, crimson banners, fountains, and wide paved stone courtyard foreground."),
    ("bg_sunken_reliquary", "Subterranean ancient stone temple with glowing amber and cerulean rune pillars, shallow reflective water channels, cracked mosaic stone floor."),
    ("bg_mirefen_marsh", "Misty twilight wetland boardwalk surrounded by twisted cypress trees, glowing marsh lanterns, ruins half-sunk in murky water, mossy stone causeway foreground."),
    ("bg_highspire_abbey", "High mountain monastery cloister with stained-glass gothic arches, white stone courtyard, drifting clouds below mountain peaks, warm candlelit twilight."),
    ("bg_cinderpeak_mines", "Vast subterranean dwarven forge cavern illuminated by molten lava channels, iron scaffolding, glowing ember crystals, sturdy basalt rock floor."),
    ("bg_brassgate_fortress", "Imposing bronze-and-stone mountain fortress battlements with banners snapping in the wind, mountain pass behind, wide stone rampart foreground."),
    ("bg_frostwatch_glacier", "Crisp snow-swept northern highland ridge with frosted pine trees, shimmering aurora over jagged ice peaks, packed snow battle ground."),
    ("bg_ironcrown_palace", "Colossal obsidian-and-gold imperial throne hall of Vaelor, towering stained glass windows, crimson carpet runner, dramatic torches, wide polished marble floor."),
    ("bg_vault_of_covenants", "Surreal mythic celestial chamber suspended in twilight stars, giant floating fractured rune rings of gold and ember, ancient circular stone altar platform."),
    ("bg_fortress_alabaster", "Grand sunlit river-island castle courtyard with white limestone towers, fluttering crimson-and-gold banners, flowering willow trees, cobblestone plaza."),
]

CGS = [
    ("cg_title_banner", "Epic heroic key art: a tattered crimson-and-gold banner planted on a cliff overlooking a sunlit silver river valley and white island fortress, two silhouettes of young warriors looking toward a glowing dawn sky with 108 faint stars fading into morning gold."),
    ("cg_red_lantern_leap", "Dramatic moonlit scene of two teenage soldiers leaping hand-in-hand off a high cliff waterfall into a glowing mist-filled river below as red lanterns and firelight burn on the ridge above."),
    ("cg_twin_seals", "Inside a darkened ancient stone reliquary, two young men stand before twin glowing runic monoliths: one radiating warm hearth-ember light, the other cold imperial golden starlight."),
    ("cg_raising_banner", "A young commander raising a freshly stitched crimson-and-ash banner atop the crumbling battlements of a white limestone island castle as dozens of diverse townsfolk and soldiers cheer at sunrise."),
    ("cg_night_raid_vanguard", "Fierce nocturnal battlefield illuminated by torchlight and fireflies: a coalition of heroes clashing against a towering armored warlord in black-and-crimson spiked plate surrounded by burning banners."),
    ("cg_soren_coronation", "A solitary young man in dark imperial robes sitting heavily upon an immense iron-and-gold throne in a cavernous hall, staring down at a small woven willow charm in his hand, tragic quiet majesty."),
    ("cg_siege_ironcrown", "Grand sweeping panorama of river ships and allied banners crossing a misty bridge toward a massive northern snow-dusted obsidian fortress at dawn."),
    ("cg_final_duel", "Two childhood friends facing each other with drawn blades beneath a colossal weeping willow tree at sunset, petals and golden embers swirling between them."),
    ("cg_ending_normal", "Bittersweet sunset hilltop overlooking a rebuilding river town; a lone commander places a broken sword beside a stone shrine under a willow tree."),
    ("cg_ending_bad", "Somber rain-drenched stone throne room, an empty crown resting on cold marble while grey ash drifts through a broken window."),
    ("cg_ending_true_108", "Radiant golden morning beneath the blooming weeping willow tree by the Silver-Weir River: three reunited childhood friends—a young man with tonfas, a smiling young woman, and a relieved dark-haired tactician—laughing together as 108 warm golden sparks drift skyward."),
    ("cg_world_map", "Hand-painted antique fantasy parchment cartography map of the Riverlands of Orenthia in the south and the snowy Iron Marches of Vaelor in the north, divided by the winding Silver-Weir River with a white island castle in the center, illustrated mountains, forests, ports, compass rose, no text labels."),
]


def get_api_key() -> str:
    env_key = os.environ.get("GEMINI_API_KEY") or os.environ.get("NANOBANANA_KEY")
    if env_key:
        return env_key.strip()
    out = subprocess.check_output(
        ["op-sa", "read", "op://Personal Agents - Always Allow/GEMINI_KEYS/nanobanana_key"],
        text=True,
    )
    return out.strip()


def generate_image(client, prompt: str, aspect: str, out_path: Path, target_size: tuple[int, int]) -> tuple[bool, str]:
    from google.genai import types

    out_path.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(1, 4):
        try:
            resp = client.models.generate_content(
                model=MODEL_ID,
                contents=prompt,
                config=types.GenerateContentConfig(
                    response_modalities=["IMAGE"],
                    image_config=types.ImageConfig(aspect_ratio=aspect),
                ),
            )
            img_bytes = None
            for cand in getattr(resp, "candidates", []) or []:
                content = getattr(cand, "content", None)
                for part in getattr(content, "parts", []) or []:
                    inline = getattr(part, "inline_data", None)
                    if inline and getattr(inline, "data", None):
                        img_bytes = inline.data
                        break
                if img_bytes:
                    break
            if not img_bytes:
                raise RuntimeError("No image bytes returned by Nano Banana 3")
            im = Image.open(io.BytesIO(img_bytes)).convert("RGBA")
            im = ImageOps.fit(im, target_size, method=Image.Resampling.LANCZOS)
            tmp = out_path.with_suffix(".tmp.png")
            im.save(tmp, format="PNG", optimize=True)
            tmp.replace(out_path)
            return True, f"generated {out_path.name} ({target_size[0]}x{target_size[1]})"
        except Exception as exc:
            if attempt == 3:
                return False, f"FAILED {out_path.name}: {exc}"
            time.sleep(2.0 * attempt)
    return False, f"FAILED {out_path.name}"


def load_portrait_jobs() -> list[tuple[str, str, Path]]:
    jobs = []
    stars_path = DATA / "characters" / "stars_108.json"
    if stars_path.exists():
        stars = json.loads(stars_path.read_text()).get("stars", [])
        for s in stars:
            sid = s["id"]
            desc = s.get("portrait_prompt") or f"{s['name']}, {s.get('title', '')}, {s.get('bio', '')}"
            prompt = f"{STYLE_PORTRAIT} Character: {s['name']} ({s.get('title', '')}). {desc}"
            jobs.append((sid, prompt, PORTRAITS_DIR / f"portrait_{sid}.png"))
    for a in ANTAGONIST_PORTRAITS:
        prompt = f"{STYLE_PORTRAIT} Character: {a['name']}. {a['prompt']}"
        jobs.append((a["id"], prompt, PORTRAITS_DIR / f"portrait_{a['id']}.png"))
    return jobs


def verify_all(require_all_stars: bool = True) -> int:
    errors = []
    counts = {"portraits": 0, "backdrops": 0, "cgs": 0}
    expected_portraits = [p for _, _, p in load_portrait_jobs()]
    if require_all_stars and len(expected_portraits) < 113:
        errors.append(f"Expected >= 113 portrait specs (108 stars + 5 antagonists), found {len(expected_portraits)}")
    for p in expected_portraits:
        if not p.exists() or p.stat().st_size < 2048:
            errors.append(f"Missing or corrupt portrait: {p.name}")
        else:
            counts["portraits"] += 1
    for bid, _ in BACKDROPS:
        p = BACKDROPS_DIR / f"{bid}.png"
        if not p.exists() or p.stat().st_size < 4096:
            errors.append(f"Missing or corrupt backdrop: {p.name}")
        else:
            counts["backdrops"] += 1
    for cid, _ in CGS:
        p = CGS_DIR / f"{cid}.png"
        if not p.exists() or p.stat().st_size < 4096:
            errors.append(f"Missing or corrupt CG: {p.name}")
        else:
            counts["cgs"] += 1
    print(json.dumps({"counts": counts, "missing_count": len(errors), "sample_errors": errors[:15]}, indent=2))
    return 1 if errors else 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--verify", action="store_true")
    ap.add_argument("--batch", choices=["all", "cgs", "backdrops", "portraits", "smoke"], default="all")
    ap.add_argument("--limit", type=int, default=0, help="Max assets to generate in this invocation (0 = unlimited)")
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--force", action="store_true")
    args = ap.parse_args()

    if args.verify:
        return verify_all()

    from google import genai
    client = genai.Client(api_key=get_api_key())

    tasks = []  # (kind, id, prompt, aspect, out_path, size)
    if args.batch == "smoke":
        cid, desc = CGS[0]
        tasks.append(("cg", cid, f"{STYLE_CG} Scene: {desc}", "16:9", CGS_DIR / f"{cid}.png", (1280, 720)))
        bid, bdesc = BACKDROPS[0]
        tasks.append(("backdrop", bid, f"{STYLE_BACKDROP} Environment: {bdesc}", "16:9", BACKDROPS_DIR / f"{bid}.png", (1280, 720)))
        a = ANTAGONIST_PORTRAITS[0]
        tasks.append(("portrait", a["id"], f"{STYLE_PORTRAIT} Character: {a['name']}. {a['prompt']}", "1:1", PORTRAITS_DIR / f"portrait_{a['id']}.png", (256, 256)))
    else:
        if args.batch in ("all", "cgs"):
            for cid, desc in CGS:
                tasks.append(("cg", cid, f"{STYLE_CG} Scene: {desc}", "16:9", CGS_DIR / f"{cid}.png", (1280, 720)))
        if args.batch in ("all", "backdrops"):
            for bid, desc in BACKDROPS:
                tasks.append(("backdrop", bid, f"{STYLE_BACKDROP} Environment: {desc}", "16:9", BACKDROPS_DIR / f"{bid}.png", (1280, 720)))
        if args.batch in ("all", "portraits"):
            for sid, prompt, out_path in load_portrait_jobs():
                tasks.append(("portrait", sid, prompt, "1:1", out_path, (256, 256)))

    pending = [t for t in tasks if args.force or not (t[4].exists() and t[4].stat().st_size >= 2048)]
    if args.limit > 0:
        pending = pending[: args.limit]
    print(f"[ART] Model={MODEL_ID} | Total={len(tasks)} | Pending={len(pending)} | Workers={args.workers}")
    if not pending:
        print("[ART] Nothing pending; all assets cached.")
        return 0

    ok_cnt, fail_cnt = 0, 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        futs = {
            pool.submit(generate_image, client, prompt, aspect, out_path, size): (kind, aid)
            for kind, aid, prompt, aspect, out_path, size in pending
        }
        for fut in concurrent.futures.as_completed(futs):
            kind, aid = futs[fut]
            ok, msg = fut.result()
            if ok:
                ok_cnt += 1
            else:
                fail_cnt += 1
            print(f"  [{'OK' if ok else 'ERR'}] ({ok_cnt + fail_cnt}/{len(pending)}) {kind}:{aid} -> {msg}", flush=True)

    # Update manifest
    manifest = {
        "model": MODEL_ID,
        "portraits": sorted(p.name for p in PORTRAITS_DIR.glob("*.png")) if PORTRAITS_DIR.exists() else [],
        "backdrops": sorted(p.name for p in BACKDROPS_DIR.glob("*.png")) if BACKDROPS_DIR.exists() else [],
        "cgs": sorted(p.name for p in CGS_DIR.glob("*.png")) if CGS_DIR.exists() else [],
    }
    MANIFEST_PATH.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"[ART] Done: {ok_cnt} ok, {fail_cnt} failed.")
    return 1 if fail_cnt else 0


if __name__ == "__main__":
    sys.exit(main())
