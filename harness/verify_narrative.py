#!/usr/bin/env python3
"""Strict automated narrative, asset-ref, trigger-ref, BBCode, and canon-continuity verifier
for The Ashen Banner.

Validates all JSON files under data/dialogue/ against:
  1. Asset & Reference Integrity (portraits, BGM + AudioManager.BGM_ALIASES, SFX, CGs,
     108 Stars, items, duels, army wars, enemies/bosses, world maps, story chapters/endings,
     choice jump_to labels, scene flags, and data/ dialogue cross-references).
  2. Godot RichTextLabel BBCode safety (balanced tags, valid Godot BBCode tags, no stray
     brackets, no raw Markdown *italics* that render literally in RichTextLabel).
  3. Canon Continuity across the full ~70,000-word script (canonical 108-Star names from
     data/characters/stars_108.json, zero draft surname drift, location/lore spelling
     consistency, complete ch00..ch19 chapter dialogue coverage, all 3 ending scenes, and
     all 108 Star recruitment scenes).
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
DIALOGUE_DIR = DATA / "dialogue"

VALID_GODOT_BBCODE_TAGS = {
    "b", "i", "u", "s", "code", "center", "left", "right", "fill",
    "indent", "url", "hint", "img", "font", "font_size", "dropcap",
    "opentype_features", "color", "bgcolor", "fgcolor", "outline_size",
    "outline_color", "table", "cell", "ul", "ol", "p",
    "pulse", "wave", "tornado", "shake", "fade", "rainbow", "lb", "rb",
}

# Deprecated draft names/surnames (from early DESIGN_BIBLE drafts) -> canonical stars_108.json names
DEPRECATED_NAME_PATTERNS: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r"\bGarrick\s+Stone\b"), "Garrick Thorne"),
    (re.compile(r"\bTalia\s+Reid\b"), "Talia Wren"),
    (re.compile(r"\b(?:Captain\s+)?Brennan\s+Holt\b"), "Brennan Oakhart"),
    (re.compile(r"\b(?:Captain|Admiral)\s+Holt\b"), "Captain/Admiral Oakhart"),
    (re.compile(r",\s*Holt(?=[—\-\.,!\?])"), ", Oakhart"),
    (re.compile(r"\bMireille\s+Laurent\b"), "Mireille Halstead"),
    (re.compile(r"\b(?:Lady|House)\s+Laurent\b"), "Lady/House Halstead"),
    (re.compile(r"\bTorin\s+Ironhand\b"), "Torin Ironbrow"),
    (re.compile(r"\bIronhand\b"), "Ironbrow"),
    (re.compile(r"\bSeraphina\s+Vale\b"), "Seraphina Dusk"),
    (re.compile(r"\bCaptain\s+Vale\b"), "Captain Dusk"),
    (re.compile(r"\bVesper\s+Locke\b"), "Vesper Vane"),
    (re.compile(r"\bLocke\b"), "Vane"),
    (re.compile(r"\bCedric\s+Thorne\b"), "Cedric Hale"),
    (re.compile(r"\bNyx\s+Ashveil\b"), "Nyx Veil"),
    (re.compile(r"\bAshveil\b"), "Veil"),
    (re.compile(r"\bRowan\s+Alder\b"), "Rowan Emberkettle"),
    (re.compile(r"\bDante\s+Crest\b"), "Dante Sterling"),
    (re.compile(r"\bIsolde\s+Morn\b"), "Isolde Frost"),
    (re.compile(r"\bOrion\s+Starweaver\b"), "Orion Blink"),
    (re.compile(r"\bStarweaver\b"), "Blink"),
    (re.compile(r"\bFenris\s+Stormbrow\b"), "Fenris Ashenpaw"),
    (re.compile(r"\bStormbrow\b"), "Ashenpaw"),
    (re.compile(r"\bAeliana\s+Frost\b"), "Aeliana Voss"),
]

# Canon spelling/hyphenation checks for key characters, nations, and places
CANON_SPELLING_PATTERNS: list[tuple[re.Pattern[str], str]] = [
    (re.compile(r"\bSilverweir\b"), "Silver-Weir"),
    (re.compile(r"\bSilver\s+Weir\b"), "Silver-Weir"),
    (re.compile(r"\bAlabaster\s+Fortress\b"), "Fortress Alabaster"),
    (re.compile(r"\bKaelan\b"), "Kaelen"),
    (re.compile(r"\bSoran\b"), "Soren"),
    (re.compile(r"\bOrentia\b"), "Orenthia"),
    (re.compile(r"\bValeror\b"), "Vaelor"),
    (re.compile(r"\bMalakar\b"), "Malakor"),
    (re.compile(r"\bCorvis\b"), "Corvus"),
    (re.compile(r"\bMireile\b"), "Mireille"),
    (re.compile(r"\bHalsted\b"), "Halstead"),
]

# Raw Markdown italics like *sighs* that RichTextLabel prints literally instead of italicizing
RAW_MARKDOWN_ITALIC_RE = re.compile(r"(?<!\*)\*[^*\n]{2,120}\*(?!\*)")
PLACEHOLDER_RE = re.compile(r"\b(?:TODO|FIXME|TBD|XXX|Lorem\s+ipsum)\b", re.IGNORECASE)


def load_json(path: Path) -> dict:
    if not path.exists():
        raise FileNotFoundError(f"Missing required data file: {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def parse_bgm_aliases() -> dict[str, str]:
    am_path = ROOT / "src" / "autoload" / "AudioManager.gd"
    if not am_path.exists():
        return {}
    text = am_path.read_text(encoding="utf-8")
    m = re.search(r"const\s+BGM_ALIASES\s*:=\s*\{(.*?)\}", text, re.DOTALL)
    if not m:
        return {}
    return dict(re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', m.group(1)))


def validate_bbcode(text: str) -> list[str]:
    """Validate Godot RichTextLabel BBCode syntax: balanced tags, valid tags, no stray brackets."""
    issues: list[str] = []
    stack: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "[":
            close = text.find("]", i + 1)
            if close == -1:
                issues.append(f"Unclosed '[' at offset {i}")
                break
            inner = text[i + 1 : close]
            if not inner or "[" in inner:
                issues.append(f"Malformed bracket token '[{inner}]' at offset {i}")
                i += 1
                continue
            if inner.startswith("/"):
                tag = inner[1:].strip().lower()
                if not stack:
                    issues.append(f"Unexpected closing BBCode tag '[/{tag}]' with empty stack")
                elif stack[-1] != tag:
                    issues.append(f"Mismatched BBCode closing tag '[/{tag}]' (expected '[/{stack[-1]}]')")
                else:
                    stack.pop()
            else:
                tag_name = re.split(r"[\s=]", inner, maxsplit=1)[0].strip().lower()
                if tag_name not in VALID_GODOT_BBCODE_TAGS:
                    issues.append(f"Unknown/unsafe Godot BBCode tag '[{inner}]'")
                elif tag_name not in ("lb", "rb", "img"):
                    stack.append(tag_name)
            i = close + 1
        elif ch == "]":
            issues.append(f"Stray closing ']' at offset {i}")
            i += 1
        else:
            i += 1
    if stack:
        issues.append(f"Unclosed BBCode tag(s): {stack}")
    return issues


def check_text_canon(text: str, loc: str, errors: list[str], warnings: list[str]) -> None:
    if not text:
        return
    for pat, canon in DEPRECATED_NAME_PATTERNS:
        m = pat.search(text)
        if m:
            errors.append(f"[canon-name] {loc}: found deprecated name '{m.group(0)}' (canonical: '{canon}')")
    for pat, canon in CANON_SPELLING_PATTERNS:
        m = pat.search(text)
        if m:
            errors.append(f"[canon-spelling] {loc}: found non-canonical spelling '{m.group(0)}' (canonical: '{canon}')")
    for bb_err in validate_bbcode(text):
        errors.append(f"[bbcode] {loc}: {bb_err}")
    md = RAW_MARKDOWN_ITALIC_RE.search(text)
    if md:
        warnings.append(
            f"[markup] {loc}: raw Markdown italics '{md.group(0)}' will display literal '*' in Godot RichTextLabel; use [i]...[/i]"
        )
    if PLACEHOLDER_RE.search(text):
        errors.append(f"[placeholder] {loc}: placeholder token found in text")
    if text.count('"') % 2 != 0:
        warnings.append(f"[quotes] {loc}: unbalanced double quotes in text")


def verify_narrative() -> tuple[list[str], list[str], dict]:
    errors: list[str] = []
    warnings: list[str] = []

    # Load authoritative game databases & asset manifests
    portraits = {
        p.stem.removeprefix("portrait_")
        for p in (ROOT / "assets" / "art" / "portraits").glob("portrait_*.png")
    }
    cgs = {p.stem for p in (ROOT / "assets" / "art" / "cgs").glob("*.png")}
    bgms = {p.stem for p in (ROOT / "assets" / "audio" / "bgm").glob("*.ogg")}
    sfxs = {p.stem for p in (ROOT / "assets" / "audio" / "sfx").glob("*.ogg")}
    bgm_aliases = parse_bgm_aliases()

    stars_list = load_json(DATA / "characters" / "stars_108.json").get("stars", [])
    stars = {s["id"]: s for s in stars_list}
    items = {it["id"]: it for it in load_json(DATA / "combat" / "items.json").get("items", [])}
    duels = {d["id"]: d for d in load_json(DATA / "duels" / "duels.json").get("duels", [])}
    wars = {w["id"]: w for w in load_json(DATA / "army" / "war_battles.json").get("war_battles", [])}
    enemies = {e["id"]: e for e in load_json(DATA / "combat" / "enemies.json").get("enemies", [])}
    world_maps = {m["id"]: m for m in load_json(DATA / "graphs" / "world_graph.json").get("maps", [])}
    story_doc = load_json(DATA / "graphs" / "story_graph.json")
    chapters = {c["id"]: c for c in story_doc.get("chapters", [])}
    endings = {e["id"]: e for e in story_doc.get("endings", [])}

    dialogue_files = sorted(DIALOGUE_DIR.rglob("*.json"))
    if not dialogue_files:
        errors.append("No dialogue JSON files found under data/dialogue/")
        return errors, warnings, {}

    all_scenes: dict[str, tuple[str, dict]] = {}
    flags_set: set[str] = set()
    flags_required: list[tuple[str, str]] = []
    total_lines = 0
    total_words = 0
    total_choices = 0

    for fpath in dialogue_files:
        rel = str(fpath.relative_to(ROOT))
        try:
            doc = load_json(fpath)
        except json.JSONDecodeError as exc:
            errors.append(f"[json] {rel}: invalid JSON ({exc})")
            continue

        scenes = doc.get("scenes", doc.get("dialogues", []))
        if isinstance(scenes, dict):
            scenes = list(scenes.values())

        for sc in scenes:
            sid = str(sc.get("id", ""))
            if not sid:
                errors.append(f"[schema] {rel}: scene missing 'id'")
                continue
            if sid in all_scenes:
                errors.append(f"[duplicate-scene] {rel}:{sid} duplicates {all_scenes[sid][0]}")
            all_scenes[sid] = (rel, sc)

            sloc = f"{rel}:{sid}"
            check_text_canon(str(sc.get("title", "")), f"{sloc}.title", errors, warnings)

            # Scene-level metadata & asset checks
            if sc.get("bgm"):
                raw_bgm = str(sc["bgm"])
                resolved_bgm = bgm_aliases.get(raw_bgm, raw_bgm)
                if resolved_bgm not in bgms:
                    errors.append(f"[bgm] {sloc}: missing BGM '{raw_bgm}' (resolved: '{resolved_bgm}')")
            if sc.get("cg") and str(sc["cg"]) not in cgs:
                errors.append(f"[cg] {sloc}: missing CG '{sc['cg']}'")
            if sc.get("map_id") and str(sc["map_id"]) not in world_maps:
                errors.append(f"[map] {sloc}: unknown map_id '{sc['map_id']}'")
            if sc.get("wing") and str(sc["wing"]) not in world_maps:
                errors.append(f"[map] {sloc}: unknown wing '{sc['wing']}'")
            if sc.get("chapter_id") and str(sc["chapter_id"]) not in chapters:
                errors.append(f"[chapter] {sloc}: unknown chapter_id '{sc['chapter_id']}'")
            if sc.get("ending_id") and str(sc["ending_id"]) not in endings:
                errors.append(f"[ending] {sloc}: unknown ending_id '{sc['ending_id']}'")
            if sc.get("star_id") and str(sc["star_id"]) not in stars:
                errors.append(f"[star] {sloc}: unknown star_id '{sc['star_id']}'")
            for rs in sc.get("required_stars", []):
                if str(rs) not in stars:
                    errors.append(f"[star] {sloc}: unknown required_star '{rs}'")
            for rsid in sc.get("on_complete_recruit", []):
                if str(rsid) not in stars:
                    errors.append(f"[recruit] {sloc}: unknown on_complete_recruit star '{rsid}'")
            for fl in sc.get("on_complete_flags", []):
                flags_set.add(str(fl))

            # Scene-level triggers
            if sc.get("trigger_duel") and str(sc["trigger_duel"]) not in duels:
                errors.append(f"[trigger-duel] {sloc}: unknown trigger_duel '{sc['trigger_duel']}'")
            if sc.get("trigger_war") and str(sc["trigger_war"]) not in wars:
                errors.append(f"[trigger-war] {sloc}: unknown trigger_war '{sc['trigger_war']}'")
            if sc.get("trigger_boss") and str(sc["trigger_boss"]) not in enemies:
                errors.append(f"[trigger-boss] {sloc}: unknown trigger_boss '{sc['trigger_boss']}'")

            lines = sc.get("lines", [])
            if not lines:
                errors.append(f"[schema] {sloc}: scene has 0 lines")
                continue

            # Collect labels for jump_to verification
            labels: set[str] = set()
            for idx, ln in enumerate(lines):
                lbl = ln.get("label")
                if lbl is not None and str(lbl) != "":
                    lbl_s = str(lbl)
                    if lbl_s in labels:
                        errors.append(f"[label] {sloc}[{idx}]: duplicate label '{lbl_s}'")
                    labels.add(lbl_s)

            for idx, ln in enumerate(lines):
                lloc = f"{sloc}[{idx}]"
                total_lines += 1

                if idx == 0 and ln.get("require_flag"):
                    errors.append(f"[flow] {lloc}: line 0 has require_flag '{ln['require_flag']}' (DialogueEngine never filters line 0)")
                if ln.get("require_flag"):
                    flags_required.append((lloc, str(ln["require_flag"])))
                if ln.get("set_flag"):
                    flags_set.add(str(ln["set_flag"]))
                for fl in ln.get("set_flags", []):
                    flags_set.add(str(fl))

                # Portrait & canonical speaker check
                spk_id = str(ln.get("speaker_id", ""))
                spk_name = str(ln.get("speaker", ""))
                if spk_id and spk_id != "narrator":
                    if spk_id not in portraits:
                        errors.append(f"[portrait] {lloc}: missing portrait 'assets/art/portraits/portrait_{spk_id}.png'")
                    if spk_id in stars:
                        canon_name = stars[spk_id]["name"]
                        if spk_name != canon_name:
                            errors.append(
                                f"[speaker-canon] {lloc}: speaker_id='{spk_id}' has speaker='{spk_name}' (canonical stars_108.json name: '{canon_name}')"
                            )
                check_text_canon(spk_name, f"{lloc}.speaker", errors, warnings)

                # Audio / CG / item / star refs on line
                if ln.get("bgm"):
                    raw_bgm = str(ln["bgm"])
                    resolved_bgm = bgm_aliases.get(raw_bgm, raw_bgm)
                    if resolved_bgm not in bgms:
                        errors.append(f"[bgm] {lloc}: missing BGM '{raw_bgm}' (resolved: '{resolved_bgm}')")
                if ln.get("sfx") and str(ln["sfx"]) not in sfxs:
                    errors.append(f"[sfx] {lloc}: missing SFX '{ln['sfx']}'")
                if ln.get("cg") and str(ln["cg"]) not in cgs:
                    errors.append(f"[cg] {lloc}: missing CG '{ln['cg']}'")
                if ln.get("recruit_star") and str(ln["recruit_star"]) not in stars:
                    errors.append(f"[recruit] {lloc}: unknown recruit_star '{ln['recruit_star']}'")
                if ln.get("give_item") and str(ln["give_item"]) not in items:
                    errors.append(f"[item] {lloc}: unknown give_item '{ln['give_item']}'")

                txt = str(ln.get("text", ""))
                if not txt.strip():
                    errors.append(f"[schema] {lloc}: empty dialogue text")
                total_words += len(txt.split())
                check_text_canon(txt, f"{lloc}.text", errors, warnings)

                # Choices checks
                for cidx, ch in enumerate(ln.get("choices", [])):
                    cloc = f"{lloc}.choices[{cidx}]"
                    total_choices += 1
                    ctext = str(ch.get("text", ""))
                    if not ctext.strip():
                        errors.append(f"[schema] {cloc}: empty choice text")
                    check_text_canon(ctext, cloc, errors, warnings)
                    if ch.get("jump_to") and str(ch["jump_to"]) not in labels:
                        errors.append(f"[jump] {cloc}: jump_to '{ch['jump_to']}' has no matching label in scene '{sid}'")
                    if ch.get("recruit_star") and str(ch["recruit_star"]) not in stars:
                        errors.append(f"[recruit] {cloc}: unknown recruit_star '{ch['recruit_star']}'")
                    if ch.get("give_item") and str(ch["give_item"]) not in items:
                        errors.append(f"[item] {cloc}: unknown give_item '{ch['give_item']}'")
                    if ch.get("sfx") and str(ch["sfx"]) not in sfxs:
                        errors.append(f"[sfx] {cloc}: missing choice SFX '{ch['sfx']}'")
                    if ch.get("set_flag"):
                        flags_set.add(str(ch["set_flag"]))
                    for fl in ch.get("set_flags", []):
                        flags_set.add(str(fl))

    # Flag reachability check (every require_flag in dialogue must be set somewhere)
    for lloc, rflag in flags_required:
        if rflag not in flags_set:
            errors.append(f"[flag] {lloc}: require_flag '{rflag}' is never set in any dialogue scene")

    # Chapter coverage: ch00_prologue .. ch19_epilogue MUST have dlg_<chapter_id>
    for cid in sorted(chapters.keys()):
        expected = f"dlg_{cid}"
        if expected not in all_scenes:
            errors.append(f"[chapter-coverage] Missing main story scene '{expected}' for chapter '{cid}'")
        else:
            _, sc = all_scenes[expected]
            if sc.get("chapter_id") != cid:
                errors.append(f"[chapter-coverage] Scene '{expected}' has chapter_id='{sc.get('chapter_id')}' (expected '{cid}')")

    # Ending coverage: all endings in story_graph.json MUST have dlg_<ending_id>
    for eid in sorted(endings.keys()):
        expected = f"dlg_{eid}"
        if expected not in all_scenes:
            errors.append(f"[ending-coverage] Missing ending scene '{expected}' for ending '{eid}'")

    # 108-Star recruitment coverage: all 108 stars MUST have recruit_<star_id> that recruits them
    for star_id in sorted(stars.keys()):
        expected = f"recruit_{star_id}"
        if expected not in all_scenes:
            errors.append(f"[star-coverage] Missing recruitment scene '{expected}' for Star '{star_id}'")
            continue
        _, sc = all_scenes[expected]
        recruited_here = set(sc.get("on_complete_recruit", []))
        for ln in sc.get("lines", []):
            if ln.get("recruit_star"):
                recruited_here.add(str(ln["recruit_star"]))
            for ch in ln.get("choices", []):
                if ch.get("recruit_star"):
                    recruited_here.add(str(ch["recruit_star"]))
        if star_id not in recruited_here:
            errors.append(f"[star-coverage] Recruitment scene '{expected}' never recruits '{star_id}'")

    # Cross-check dialogue_id references in data/ (maps, quests, graphs)
    for fpath in sorted(DATA.rglob("*.json")):
        if DIALOGUE_DIR in fpath.parents:
            continue
        raw = fpath.read_text(encoding="utf-8")
        for m in re.finditer(r'"(?:dialogue_id|scene_id|recruit_dialogue_id|dialogue_scene)"\s*:\s*"([^"]+)"', raw):
            ref = m.group(1)
            if ref not in all_scenes:
                errors.append(f"[xref] {fpath.relative_to(ROOT)} references missing dialogue scene '{ref}'")

    stats = {
        "dialogue_files": len(dialogue_files),
        "total_scenes": len(all_scenes),
        "total_lines": total_lines,
        "total_words": total_words,
        "total_choices": total_choices,
        "chapters_verified": len(chapters),
        "endings_verified": len(endings),
        "stars_recruit_verified": len(stars),
        "errors": len(errors),
        "warnings": len(warnings),
    }
    return errors, warnings, stats


def main() -> int:
    ap = argparse.ArgumentParser(description="Verify narrative integrity and canon continuity.")
    ap.add_argument("--json", action="store_true", help="Output JSON summary")
    ap.add_argument("--max-show", type=int, default=60, help="Max errors/warnings to print")
    args = ap.parse_args()

    errors, warnings, stats = verify_narrative()

    if args.json:
        print(json.dumps({"stats": stats, "errors": errors, "warnings": warnings}, indent=2))
    else:
        print("=== THE ASHEN BANNER — NARRATIVE & CONTINUITY VERIFIER ===")
        print(json.dumps(stats, indent=2))
        if errors:
            print(f"\nERRORS ({len(errors)}):")
            for e in errors[: args.max_show]:
                print(f"  - {e}")
            if len(errors) > args.max_show:
                print(f"  ... and {len(errors) - args.max_show} more error(s)")
        if warnings:
            print(f"\nWARNINGS ({len(warnings)}):")
            for w in warnings[: args.max_show]:
                print(f"  - {w}")
            if len(warnings) > args.max_show:
                print(f"  ... and {len(warnings) - args.max_show} more warning(s)")
        if not errors and not warnings:
            print("\nPASS: 0 errors, 0 warnings across all narrative files.")
        else:
            print(f"\nFAIL: {len(errors)} error(s), {len(warnings)} warning(s).")

    return 1 if (errors or warnings) else 0


if __name__ == "__main__":
    sys.exit(main())
