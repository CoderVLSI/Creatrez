#!/usr/bin/env python3
"""Static integrity checker for Creatrez.

Validates:
1. Every res:// path referenced in .gd, .tscn, .tres, and project.godot exists.
2. Every .glb, .png, and .wav under assets/ is non-empty and has valid header magic.
3. Cross-checks species model_id entries in scripts/data/species.gd against
   assets/models/ and assets/portraits/.
"""

import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

RES_PATH_RE = re.compile(r'res://([A-Za-z0-9_./\-]+)')
MAGIC_CHECKS = {
    ".glb": (b"glTF", "GLB binary glTF header"),
    ".png": (b"\x89PNG\r\n\x1a\n", "PNG signature"),
    ".wav": (b"RIFF", "WAV RIFF header"),
}


def check_binary_assets() -> tuple[list[str], dict[str, int]]:
    errors: list[str] = []
    counts = {"glb": 0, "png": 0, "wav": 0, "art": 0, "portraits": 0, "models": 0}
    assets_dir = ROOT / "assets"
    if not assets_dir.exists():
        errors.append("assets/: directory missing")
        return errors, counts

    for path in sorted(assets_dir.rglob("*")):
        if not path.is_file() or path.name.endswith(".import"):
            continue
        rel = path.relative_to(ROOT).as_posix()
        ext = path.suffix.lower()
        size = path.stat().st_size

        if ext in MAGIC_CHECKS:
            key = ext.lstrip(".")
            counts[key] += 1
            if "assets/art/" in rel:
                counts["art"] += 1
            elif "assets/portraits/" in rel:
                counts["portraits"] += 1
            elif "assets/models/" in rel:
                counts["models"] += 1

            if size == 0:
                errors.append(f"{rel}: empty file (0 bytes)")
                continue
            expected, label = MAGIC_CHECKS[ext]
            with path.open("rb") as f:
                header = f.read(len(expected))
            if header != expected:
                errors.append(f"{rel}: invalid {label} (got {header!r})")
    return errors, counts


def check_res_references() -> tuple[list[str], int]:
    errors: list[str] = []
    warnings: list[str] = []
    checked = 0
    scan_exts = {".gd", ".tscn", ".tres", ".godot"}

    for path in sorted(ROOT.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(ROOT).as_posix()
        if any(part in {".git", ".godot", "tools", "tests"} for part in path.parts):
            continue
        if path.suffix.lower() not in scan_exts and path.name != "project.godot":
            continue

        try:
            text = path.read_text(encoding="utf-8", errors="replace")
        except OSError as exc:
            errors.append(f"{rel}: failed to read ({exc})")
            continue

        for lineno, line in enumerate(text.splitlines(), start=1):
            stripped = line.lstrip()
            if stripped.startswith("#") or stripped.startswith("##"):
                continue
            for m in RES_PATH_RE.finditer(line):
                res_rel = m.group(1).rstrip(".,;:\"')]} ")
                # Skip format-string templates like res://assets/models/%s.glb
                if "%" in res_rel or "{" in res_rel or res_rel.endswith("/"):
                    continue
                # Skip user:// style or wildcard globs
                if "*" in res_rel:
                    continue
                target = ROOT / res_rel
                checked += 1
                if not target.exists():
                    errors.append(f"{rel}:{lineno}: missing res://{res_rel}")

    return errors, checked


def check_species_assets() -> tuple[list[str], list[str]]:
    missing_models: list[str] = []
    missing_portraits: list[str] = []
    species_file = ROOT / "scripts" / "data" / "species.gd"
    if not species_file.exists():
        return ["scripts/data/species.gd missing"], []

    text = species_file.read_text(encoding="utf-8", errors="replace")
    model_ids = sorted(set(re.findall(r'"model_id"\s*:\s*"([^"]+)"', text)))
    for mid in model_ids:
        glb = ROOT / "assets" / "models" / f"{mid}.glb"
        if not glb.exists():
            missing_models.append(f"assets/models/{mid}.glb")
        png = ROOT / "assets" / "portraits" / f"{mid}.png"
        if not png.exists():
            missing_portraits.append(f"assets/portraits/{mid}.png")
    return missing_models, missing_portraits


def main() -> int:
    print("=== Creatrez Project Integrity Check ===")
    asset_errors, counts = check_binary_assets()
    print(
        f"Assets: {counts['glb']} .glb, {counts['png']} .png "
        f"(art={counts['art']}, portraits={counts['portraits']}), {counts['wav']} .wav"
    )

    ref_errors, ref_count = check_res_references()
    print(f"res:// references scanned: {ref_count}")

    missing_models, missing_portraits = check_species_assets()
    print(
        f"Species asset coverage: missing_models={len(missing_models)}, "
        f"missing_portraits={len(missing_portraits)}"
    )

    for e in asset_errors:
        print(f"  [ASSET ERROR] {e}")
    for e in ref_errors:
        print(f"  [REF ERROR] {e}")
    for m in missing_models:
        print(f"  [MISSING MODEL] {m}")
    for p in missing_portraits:
        print(f"  [MISSING PORTRAIT] {p}")

    # Only fail on asset corruption and broken res:// references; report missing optional species assets clearly
    total_hard_errors = len(asset_errors) + len(ref_errors)
    print(f"Summary: {total_hard_errors} hard errors, {len(missing_models)} missing models, {len(missing_portraits)} missing portraits")
    return 0 if total_hard_errors == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
