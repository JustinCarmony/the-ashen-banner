#!/usr/bin/env python3
"""GDScript Hygiene Gate (L1f / 16th CI Gate) for The Ashen Banner.

Scans all .gd and .tscn files under src/ and tests/ and verifies:
  1. Zero dangling static res:// paths in src/**/*.gd and tests/**/*.gd (ERROR)
  2. Zero production stubs (TODO/FIXME/PLACEHOLDER/XXX) or print_debug( in src/**/*.gd (ERROR)
  3. Audit of raw JSON.parse_string( calls in src/**/*.gd (WARN until migrated to JSON.new())
  4. Balanced .tscn script & ext_resource references under src/ and tests/ (ERROR)
  5. Cross-platform glyph safety: zero non-BMP emoji (ord(ch) > 0xFFFF), U+FE0F variation selectors,
     or fragile Unicode die faces (U+2680..U+2685) in src/**/*.gd code (ERROR)
"""
from __future__ import annotations

import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

RES_LITERAL_RE = re.compile(r'(["\'])(res://[^"\'\s]+)\1')
STUB_OR_DEBUG_RE = re.compile(r'\b(TODO|FIXME|PLACEHOLDER|XXX)\b|\bprint_debug\s*\(')
JSON_PARSE_STRING_RE = re.compile(r'\bJSON\.parse_string\s*\(')
EXT_RESOURCE_RE = re.compile(r'^\[ext_resource\b([^\]]*)\]')
ATTR_RE = re.compile(r'(\w+)="([^"]*)"')
SCRIPT_ASSIGN_RE = re.compile(r'^\s*script\s*=\s*ExtResource\(\s*"([^"]+)"\s*\)')
ANY_EXT_REF_RE = re.compile(r'ExtResource\(\s*"([^"]+)"\s*\)')


def strip_gd_comment(line: str) -> str:
    """Return the portion of a GDScript line before any unquoted # comment."""
    in_quote: str | None = None
    escaped = False
    for idx, ch in enumerate(line):
        if escaped:
            escaped = False
            continue
        if in_quote is not None:
            if ch == "\\":
                escaped = True
            elif ch == in_quote:
                in_quote = None
        else:
            if ch in ('"', "'"):
                in_quote = ch
            elif ch == "#":
                return line[:idx]
    return line


def check_static_res_paths(gd_files: list[Path]) -> tuple[int, int, list[str]]:
    """Check all static res:// string literals in .gd files exist on disk."""
    checked = 0
    skipped_dynamic = 0
    errors: list[str] = []

    for gd_path in gd_files:
        rel_file = gd_path.relative_to(ROOT).as_posix()
        text = gd_path.read_text(encoding="utf-8", errors="replace")
        for lineno, raw_line in enumerate(text.splitlines(), 1):
            code = strip_gd_comment(raw_line)
            for m in RES_LITERAL_RE.finditer(code):
                res_path = m.group(2)
                tail = code[m.end():].lstrip()
                if (
                    res_path.endswith("/")
                    or res_path.endswith("_")
                    or "%" in res_path
                    or "{" in res_path
                    or "}" in res_path
                    or tail.startswith("+")
                ):
                    skipped_dynamic += 1
                    continue
                checked += 1
                disk_rel = res_path[len("res://"):]
                if not (ROOT / disk_rel).exists():
                    errors.append(f"{rel_file}:{lineno}: dangling res:// path '{res_path}'")
    return checked, skipped_dynamic, errors


def check_production_stubs(src_gd_files: list[Path]) -> list[str]:
    """Ensure zero TODO, FIXME, PLACEHOLDER, XXX, or print_debug( in src/**/*.gd."""
    errors: list[str] = []
    for gd_path in src_gd_files:
        rel_file = gd_path.relative_to(ROOT).as_posix()
        text = gd_path.read_text(encoding="utf-8", errors="replace")
        for lineno, raw_line in enumerate(text.splitlines(), 1):
            m = STUB_OR_DEBUG_RE.search(raw_line)
            if m:
                token = m.group(0).strip()
                errors.append(f"{rel_file}:{lineno}: forbidden production token '{token}' -> {raw_line.strip()}")
    return errors


def check_json_parse_string(src_gd_files: list[Path]) -> list[str]:
    """Warn on raw JSON.parse_string( usage in src/**/*.gd."""
    warnings: list[str] = []
    for gd_path in src_gd_files:
        rel_file = gd_path.relative_to(ROOT).as_posix()
        text = gd_path.read_text(encoding="utf-8", errors="replace")
        for lineno, raw_line in enumerate(text.splitlines(), 1):
            code = strip_gd_comment(raw_line)
            if JSON_PARSE_STRING_RE.search(code):
                warnings.append(f"{rel_file}:{lineno}: raw JSON.parse_string( -> {raw_line.strip()}")
    return warnings


def check_tscn_script_references(tscn_files: list[Path]) -> tuple[int, int, list[str]]:
    """Verify every .tscn ext_resource path exists and every ExtResource/script ref is balanced."""
    ext_checked = 0
    scripts_checked = 0
    errors: list[str] = []

    for tscn_path in tscn_files:
        rel_file = tscn_path.relative_to(ROOT).as_posix()
        text = tscn_path.read_text(encoding="utf-8", errors="replace")
        declared: dict[str, dict[str, str]] = {}

        for lineno, raw_line in enumerate(text.splitlines(), 1):
            em = EXT_RESOURCE_RE.match(raw_line.strip())
            if em:
                attrs = dict(ATTR_RE.findall(em.group(1)))
                res_id = attrs.get("id", "")
                res_type = attrs.get("type", "")
                res_path = attrs.get("path", "")
                if res_id:
                    declared[res_id] = {"type": res_type, "path": res_path}
                if res_path.startswith("res://"):
                    ext_checked += 1
                    if res_type == "Script" or res_path.endswith(".gd"):
                        scripts_checked += 1
                    disk_rel = res_path[len("res://"):]
                    if not (ROOT / disk_rel).exists():
                        errors.append(f"{rel_file}:{lineno}: missing ext_resource target '{res_path}'")
                continue

            sm = SCRIPT_ASSIGN_RE.match(raw_line)
            if sm:
                ref_id = sm.group(1)
                if ref_id not in declared:
                    errors.append(f"{rel_file}:{lineno}: script references undeclared ExtResource(\"{ref_id}\")")
                else:
                    info = declared[ref_id]
                    if not info.get("path", "").endswith(".gd"):
                        errors.append(
                            f"{rel_file}:{lineno}: script ExtResource(\"{ref_id}\") is not a .gd script ('{info.get('path', '')}')"
                        )
                continue

            for rm in ANY_EXT_REF_RE.finditer(raw_line):
                ref_id = rm.group(1)
                if ref_id not in declared:
                    errors.append(f"{rel_file}:{lineno}: undeclared ExtResource(\"{ref_id}\")")

    return ext_checked, scripts_checked, errors


def check_cross_platform_glyph_safety(src_gd_files: list[Path]) -> tuple[int, list[str]]:
    """Ensure zero non-BMP emoji (U+10000+), U+FE0F variation selectors, or U+2680..U+2685 dice in src/**/*.gd code."""
    lines_scanned = 0
    errors: list[str] = []
    for gd_path in src_gd_files:
        rel_file = gd_path.relative_to(ROOT).as_posix()
        text = gd_path.read_text(encoding="utf-8", errors="replace")
        for lineno, raw_line in enumerate(text.splitlines(), 1):
            lines_scanned += 1
            code = strip_gd_comment(raw_line)
            for col, ch in enumerate(code, 1):
                cp = ord(ch)
                if cp > 0xFFFF or cp == 0xFE0F or (0x2680 <= cp <= 0x2685):
                    uname = unicodedata.name(ch, "UNKNOWN")
                    kind = (
                        "variation selector U+FE0F"
                        if cp == 0xFE0F
                        else (
                            "fragile die glyph"
                            if 0x2680 <= cp <= 0x2685
                            else "non-BMP emoji"
                        )
                    )
                    errors.append(
                        f"{rel_file}:{lineno}:{col}: forbidden {kind} U+{cp:04X} ({uname}) -> {raw_line.strip()}"
                    )
    return lines_scanned, errors


def main() -> int:
    src_gd_files = sorted((ROOT / "src").rglob("*.gd"))
    tests_gd_files = sorted((ROOT / "tests").rglob("*.gd"))
    all_gd_files = src_gd_files + tests_gd_files
    tscn_files = sorted(list((ROOT / "src").rglob("*.tscn")) + list((ROOT / "tests").rglob("*.tscn")))

    res_checked, res_skipped, res_errors = check_static_res_paths(all_gd_files)
    stub_errors = check_production_stubs(src_gd_files)
    json_warnings = check_json_parse_string(src_gd_files)
    ext_checked, scripts_checked, tscn_errors = check_tscn_script_references(tscn_files)
    glyph_lines, glyph_errors = check_cross_platform_glyph_safety(src_gd_files)

    all_errors = res_errors + stub_errors + tscn_errors + glyph_errors

    rows = [
        (
            "1. Static res:// Paths",
            f"{len(all_gd_files)} .gd files ({res_checked} static, {res_skipped} dynamic skipped)",
            "PASS" if not res_errors else "FAIL",
            f"{len(res_errors)} errors",
        ),
        (
            "2. Production Stubs / Debug",
            f"{len(src_gd_files)} src/**/*.gd (TODO/FIXME/PLACEHOLDER/XXX/print_debug)",
            "PASS" if not stub_errors else "FAIL",
            f"{len(stub_errors)} errors",
        ),
        (
            "3. JSON.parse_string Audit",
            f"{len(src_gd_files)} src/**/*.gd (advisory warning until migrated)",
            "PASS" if not json_warnings else "WARN",
            f"{len(json_warnings)} warnings",
        ),
        (
            "4. Balanced .tscn Script Refs",
            f"{len(tscn_files)} .tscn files ({scripts_checked} .gd scripts, {ext_checked} ext_res)",
            "PASS" if not tscn_errors else "FAIL",
            f"{len(tscn_errors)} errors",
        ),
        (
            "5. Cross-Platform Glyph Safety",
            f"{len(src_gd_files)} src/**/*.gd ({glyph_lines} lines; 0 non-BMP/FE0F)",
            "PASS" if not glyph_errors else "FAIL",
            f"{len(glyph_errors)} errors",
        ),
    ]

    print("=" * 112)
    print("GDScript Hygiene Gate (L1f) — The Ashen Banner")
    print("=" * 112)
    print(f"{'Check':<30} | {'Scope':<58} | {'Status':<6} | {'Result'}")
    print("-" * 112)
    for chk, scope, status, result in rows:
        print(f"{chk:<30} | {scope:<58} | {status:<6} | {result}")
    print("=" * 112)

    if json_warnings:
        print(f"\n[WARNINGS] Raw JSON.parse_string( occurrences in src/ ({len(json_warnings)}):")
        for w in json_warnings:
            print(f"  - {w}")

    if all_errors:
        print(f"\n[ERRORS] GDScript Hygiene failures ({len(all_errors)}):")
        for e in all_errors:
            print(f"  - {e}")
        return 1

    print(
        f"\nGDScript Hygiene PASS: {len(all_gd_files)} .gd files & {len(tscn_files)} .tscn files audited "
        f"(0 errors, {len(json_warnings)} warnings)."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
