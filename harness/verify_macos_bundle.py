#!/usr/bin/env python3
"""Verify The Ashen Banner universal macOS .app bundle ZIP export.

Checks:
  1. ZIP archive exists and passes CRC integrity test (testzip() == None).
  2. Required bundle members inside 'The Ashen Banner.app/Contents/':
     - Info.plist (valid XML plist with CFBundleName, CFBundleExecutable, CFBundleIconFile)
     - Resources/icon.icns (present, non-empty, starts with Apple 'icns' magic header)
     - Resources/The Ashen Banner.pck (present, >= 50 MB packed assets)
     - MacOS/The Ashen Banner (present, Mach-O FAT Universal magic 0xCAFEBABE / 0xBEBAFECA,
       containing BOTH arm64 (0x0100000C) and x86_64 (0x01000007) slices).

Exits 0 on full pass, non-zero on any verification failure.
"""

from __future__ import annotations

import argparse
import os
import plistlib
import struct
import sys
import zipfile
from pathlib import Path

DEFAULT_ZIP_PATH = "export_builds/TheAshenBanner-macOS.zip"
APP_ROOT = "The Ashen Banner.app/Contents"

REQUIRED_PLIST_KEYS = ("CFBundleName", "CFBundleExecutable", "CFBundleIconFile")
MIN_PCK_BYTES = 50 * 1024 * 1024  # 50 MiB (>= 50 MB)

FAT_MAGIC_BE = 0xCAFEBABE
FAT_CIGAM_LE = 0xBEBAFECA
FAT_MAGIC_64_BE = 0xCAFEBABF
FAT_CIGAM_64_LE = 0xBFBAFECA

CPU_TYPE_X86_64 = 0x01000007
CPU_TYPE_ARM64 = 0x0100000C
CPU_TYPE_NAMES = {
    CPU_TYPE_X86_64: "x86_64",
    CPU_TYPE_ARM64: "arm64",
}


def format_size(num_bytes: int) -> str:
    mb = num_bytes / (1024.0 * 1024.0)
    return f"{num_bytes:,} bytes ({mb:.2f} MiB)"


def parse_macho_fat_architectures(header: bytes) -> tuple[int, list[dict[str, int]]]:
    """Parse a Mach-O FAT universal binary header and return (magic, slices)."""
    if len(header) < 8:
        raise ValueError(f"Mach-O header truncated ({len(header)} bytes)")

    magic_be = struct.unpack(">I", header[:4])[0]
    if magic_be == FAT_MAGIC_BE:
        endian = ">"
        is_64 = False
    elif magic_be == FAT_CIGAM_LE:
        endian = "<"
        is_64 = False
    elif magic_be == FAT_MAGIC_64_BE:
        endian = ">"
        is_64 = True
    elif magic_be == FAT_CIGAM_64_LE:
        endian = "<"
        is_64 = True
    else:
        raise ValueError(
            f"Not a Mach-O FAT Universal binary (magic=0x{magic_be:08X}; "
            f"expected 0xCAFEBABE / 0xBEBAFECA)"
        )

    nfat_arch = struct.unpack(f"{endian}I", header[4:8])[0]
    if nfat_arch == 0 or nfat_arch > 16:
        raise ValueError(f"Unexpected FAT slice count: {nfat_arch}")

    entry_size = 32 if is_64 else 20
    needed = 8 + nfat_arch * entry_size
    if len(header) < needed:
        raise ValueError(f"FAT arch table truncated (have {len(header)} bytes, need {needed})")

    slices: list[dict[str, int]] = []
    for i in range(nfat_arch):
        off = 8 + i * entry_size
        if is_64:
            cputype, cpusubtype, slice_off, slice_size, align, _reserved = struct.unpack(
                f"{endian}IIQQII", header[off : off + 32]
            )
        else:
            cputype, cpusubtype, slice_off, slice_size, align = struct.unpack(
                f"{endian}IIIII", header[off : off + 20]
            )
        slices.append(
            {
                "cputype": cputype,
                "cpusubtype": cpusubtype,
                "offset": slice_off,
                "size": slice_size,
                "align": align,
            }
        )
    return magic_be, slices


def verify_macos_bundle(zip_path: Path) -> int:
    errors: list[str] = []

    print("=" * 72)
    print("  THE ASHEN BANNER — MACOS UNIVERSAL .APP BUNDLE VERIFIER")
    print("=" * 72)
    print(f"Target ZIP : {zip_path}")

    if not zip_path.is_file():
        print(f"FAIL: Bundle archive not found: {zip_path}", file=sys.stderr)
        return 1

    zip_size = zip_path.stat().st_size
    print(f"Bundle ZIP : {format_size(zip_size)}")

    if not zipfile.is_zipfile(zip_path):
        print(f"FAIL: File is not a valid ZIP archive: {zip_path}", file=sys.stderr)
        return 1

    info_plist_member = f"{APP_ROOT}/Info.plist"
    icon_member = f"{APP_ROOT}/Resources/icon.icns"
    pck_member = f"{APP_ROOT}/Resources/The Ashen Banner.pck"
    exec_member = f"{APP_ROOT}/MacOS/The Ashen Banner"

    with zipfile.ZipFile(zip_path, "r") as zf:
        # 1. ZIP CRC integrity
        bad_member = zf.testzip()
        if bad_member is not None:
            errors.append(f"ZIP CRC integrity check failed on member: {bad_member}")
        else:
            print(f"[PASS] ZIP CRC integrity  : OK ({len(zf.infolist())} entries)")

        members = {info.filename: info for info in zf.infolist()}

        # 2. Info.plist
        if info_plist_member not in members:
            errors.append(f"Missing required member: {info_plist_member}")
        else:
            raw_plist = zf.read(info_plist_member)
            try:
                plist_data = plistlib.loads(raw_plist)
                if not isinstance(plist_data, dict):
                    raise ValueError("Info.plist root is not a dictionary")
                missing_keys = [
                    k for k in REQUIRED_PLIST_KEYS if not str(plist_data.get(k, "")).strip()
                ]
                if missing_keys:
                    errors.append(f"Info.plist missing required keys: {', '.join(missing_keys)}")
                else:
                    print(
                        "[PASS] Info.plist         : valid XML plist "
                        f"(CFBundleName={plist_data['CFBundleName']!r}, "
                        f"CFBundleExecutable={plist_data['CFBundleExecutable']!r}, "
                        f"CFBundleIconFile={plist_data['CFBundleIconFile']!r})"
                    )
            except Exception as exc:
                errors.append(f"Invalid XML Info.plist: {exc}")

        # 3. Resources/icon.icns
        if icon_member not in members:
            errors.append(f"Missing required member: {icon_member}")
        else:
            icon_info = members[icon_member]
            with zf.open(icon_member, "r") as f_icon:
                icon_magic = f_icon.read(4)
            if icon_info.file_size <= 0:
                errors.append("Resources/icon.icns is empty")
            elif icon_magic != b"icns":
                errors.append(
                    f"Resources/icon.icns has invalid magic header {icon_magic!r} (expected b'icns')"
                )
            else:
                print(
                    f"[PASS] icon.icns          : magic=b'icns', {format_size(icon_info.file_size)}"
                )

        # 4. Resources/The Ashen Banner.pck
        if pck_member not in members:
            errors.append(f"Missing required member: {pck_member}")
        else:
            pck_info = members[pck_member]
            if pck_info.file_size < MIN_PCK_BYTES:
                errors.append(
                    f"Resources/The Ashen Banner.pck too small: {format_size(pck_info.file_size)} "
                    f"(required >= {format_size(MIN_PCK_BYTES)})"
                )
            else:
                print(f"[PASS] Packed .pck        : {format_size(pck_info.file_size)}")

        # 5. MacOS/The Ashen Banner (Mach-O FAT Universal: arm64 + x86_64)
        if exec_member not in members:
            errors.append(f"Missing required member: {exec_member}")
        else:
            exec_info = members[exec_member]
            with zf.open(exec_member, "r") as f_exec:
                macho_hdr = f_exec.read(512)
            try:
                magic, slices = parse_macho_fat_architectures(macho_hdr)
                cpu_types = [s["cputype"] for s in slices]
                arch_labels: list[str] = []
                for s in slices:
                    ct = s["cputype"]
                    arch_name = CPU_TYPE_NAMES.get(ct, f"0x{ct:08X}")
                    arch_mib = s["size"] / (1024.0 * 1024.0)
                    arch_labels.append(f"{arch_name} ({arch_mib:.2f} MiB)")
                has_arm64 = CPU_TYPE_ARM64 in cpu_types
                has_x86_64 = CPU_TYPE_X86_64 in cpu_types
                if not has_arm64:
                    errors.append("MacOS/The Ashen Banner missing arm64 (0x0100000C) slice")
                if not has_x86_64:
                    errors.append("MacOS/The Ashen Banner missing x86_64 (0x01000007) slice")
                if has_arm64 and has_x86_64:
                    print(
                        f"[PASS] Universal binary   : magic=0x{magic:08X}, "
                        f"{format_size(exec_info.file_size)}"
                    )
                    print(f"[PASS] Architectures      : {', '.join(arch_labels)}")
            except Exception as exc:
                errors.append(f"MacOS/The Ashen Banner Mach-O check failed: {exc}")

    print("-" * 72)
    if errors:
        print(f"RESULT: FAIL ({len(errors)} error(s))", file=sys.stderr)
        for err in errors:
            print(f"  * {err}", file=sys.stderr)
        print("=" * 72)
        return 1

    print("RESULT: PASS — Universal macOS .app bundle verified (arm64 + x86_64 + icns + .pck)!")
    print("=" * 72)
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Verify The Ashen Banner universal macOS .app export ZIP."
    )
    parser.add_argument(
        "--zip",
        dest="zip_path",
        default=DEFAULT_ZIP_PATH,
        help=f"Path to macOS export ZIP (default: {DEFAULT_ZIP_PATH})",
    )
    args = parser.parse_args()
    return verify_macos_bundle(Path(args.zip_path))


if __name__ == "__main__":
    raise SystemExit(main())
