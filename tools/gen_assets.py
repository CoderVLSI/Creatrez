#!/usr/bin/env python3
"""Procedural 3D asset & portrait pipeline for Creatrez using Bob 1.4.

Generates:
  - 22 creature .glb models matching scripts/data/species.gd model_ids
  - 9 environment & stadium prop .glb models
  - 22 square portrait .png renders in assets/portraits/<model_id>.png

Coordinate convention:
  - Bob scripts author in Z-up, metres, facing -Y (front).
  - Bob's GLB exporter automatically converts to glTF/Godot Y-up, grounded at Y=0,
    facing +Z. No -90 deg root rotation is needed in Godot.
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
from typing import Dict, List, Tuple

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BOB_BIN = os.path.join(REPO_ROOT, "tools", "bob", "dist", "bob-linux-x86_64")
MODELS_DIR = os.path.join(REPO_ROOT, "assets", "models")
PORTRAITS_DIR = os.path.join(REPO_ROOT, "assets", "portraits")


def _m(name: str, color: str, metallic: float = 0.0, roughness: float = 0.55,
       emissive: str | None = None, emission: float = 0.0,
       clearcoat: float = 0.0) -> str:
    parts = [f'color="{color}"', f"metallic={metallic:.2f}", f"roughness={roughness:.2f}"]
    if clearcoat > 0.0:
        parts.append(f"clearcoat={clearcoat:.2f}")
    if emissive and emission > 0.0:
        parts.append(f'emissive="{emissive}"')
        parts.append(f"emission={emission:.2f}")
    return f'mat("{name}", {", ".join(parts)})'


def _eyes(x: float, y: float, z: float, r: float = 0.055,
          iris: str = "#0F172A", glint: str = "#FFFFFF",
          emissive_iris: bool = False) -> str:
    em = f', emissive="{iris}", emission=2.0' if emissive_iris else ""
    return f"""
eye_sclera = sphere({r:.3f}) | scale(0.95, 0.58, 1.05) | move({x:.3f}, {y:.3f}, {z:.3f}) | mirror(x) | mat("eye_white", color="#F8FAFC", roughness=0.18, clearcoat=0.6)
eye_iris = sphere({r * 0.62:.3f}) | scale(0.92, 0.55, 1.02) | move({x:.3f}, {y - r * 0.34:.3f}, {z:.3f}) | mirror(x) | mat("eye_iris", color="{iris}", roughness=0.15, clearcoat=0.8{em})
eye_glint = sphere({r * 0.24:.3f}) | move({x + r * 0.20:.3f}, {y - r * 0.56:.3f}, {z + r * 0.26:.3f}) | mirror(x) | mat("eye_glint", color="{glint}", roughness=0.05, emissive="{glint}", emission=1.4)
"""


def _creature_header(name: str) -> str:
    return f"# Creatrez creature: {name}\n# Z-up in Bob -> Y-up in Godot GLB, facing -Y (+Z in Godot)\n"


# =============================================================================
# 22 Creature Bob-Pipe Builders (exact colors & identities from species.gd)
# =============================================================================

def build_sproutling() -> str:
    # Matches assets/art/starter_grass.png: owl-stag fawn with branched gold antlers,
    # fluffy cream owl face mask & chest, layered emerald leaf-feather wings & dainty hooves.
    sage, cream, leaf_l, leaf_d, antler, beak = "#8FA86B", "#F5F0DC", "#4ADE80", "#166534", "#C29B48", "#8C7355"
    return _creature_header("sproutling") + f"""
# Quadruped fawn torso & neck
body = sphere(0.20) | scale(0.86, 1.38, 0.88) | move(0, 0.06, 0.42) | {_m("sage", sage, roughness=0.72)}
chest = sphere(0.18) | scale(0.88, 0.92, 1.12) | move(0, -0.16, 0.44) | {_m("cream", cream, roughness=0.82)}
chest_tuft = cone(0.13, 0.02, 0.22, segs=10) | rot(162, 0, 0) | move(0, -0.26, 0.34) | {_m("cream2", cream, roughness=0.85)}
# Tapered fawn legs + dark hooves
front_upper = tube([(0.10, -0.14, 0.40), (0.11, -0.18, 0.22)], r=[0.068, 0.044], segs=10) | mirror(x) | {_m("sage_l", sage, roughness=0.75)}
front_lower = tube([(0.11, -0.18, 0.22), (0.11, -0.17, 0.05)], r=[0.044, 0.030], segs=10) | mirror(x) | {_m("cream_l", cream, roughness=0.8)}
front_hoof = cone(0.036, 0.026, 0.055, segs=8, z0=0.0) | move(0.11, -0.17, 0) | mirror(x) | {_m("hoof", beak, roughness=0.55)}
back_upper = tube([(0.11, 0.20, 0.42), (0.12, 0.26, 0.22)], r=[0.075, 0.046], segs=10) | mirror(x) | {_m("sage_bl", sage, roughness=0.75)}
back_lower = tube([(0.12, 0.26, 0.22), (0.11, 0.23, 0.05)], r=[0.046, 0.030], segs=10) | mirror(x) | {_m("cream_bl", cream, roughness=0.8)}
back_hoof = cone(0.036, 0.026, 0.055, segs=8, z0=0.0) | move(0.11, 0.23, 0) | mirror(x) | {_m("hoof_b", beak, roughness=0.55)}
# Owl head + cream facial disc + eyebrow plumes + hooked beak
head = sphere(0.20) | scale(1.06, 0.94, 0.95) | move(0, -0.22, 0.68) | {_m("head_sage", sage, roughness=0.72)}
face_mask = sphere(0.17) | scale(1.04, 0.56, 0.92) | move(0, -0.33, 0.66) | {_m("mask_cream", cream, roughness=0.82)}
brow_tufts = cone(0.052, 0.008, 0.19, segs=8) | rot(10, 68, -22) | move(0.12, -0.33, 0.78) | mirror(x) | {_m("brow", cream, roughness=0.78)}
ear_tufts = cone(0.068, 0.010, 0.24, segs=8) | rot(-14, 34, 0) | move(0.18, -0.18, 0.84) | mirror(x) | {_m("ears", sage, roughness=0.72)}
ear_inner = cone(0.040, 0.008, 0.16, segs=8) | rot(-14, 34, 0) | move(0.18, -0.21, 0.83) | mirror(x) | {_m("ear_in", cream, roughness=0.82)}
beak = cone(0.042, 0.006, 0.095, segs=8) | rot(-112, 0, 0) | move(0, -0.43, 0.64) | {_m("beak", beak, roughness=0.45)}
# Branched golden antlers with green leaf buds
antler_main = tube([(0.09, -0.18, 0.82), (0.14, -0.16, 0.96), (0.18, -0.12, 1.09), (0.16, -0.10, 1.18)], r=[0.024, 0.018, 0.012, 0.007], segs=8) | mirror(x) | {_m("antler", antler, roughness=0.38, metallic=0.28)}
antler_fork = tube([(0.14, -0.16, 0.96), (0.24, -0.14, 1.04)], r=[0.015, 0.007], segs=8) | mirror(x) | {_m("antler_f", antler, roughness=0.38, metallic=0.28)}
antler_leaf = sphere(0.032) | scale(1.4, 0.45, 0.75) | rot(0, -30, 18) | move(0.26, -0.14, 1.05) | mirror(x) | {_m("aleaf", leaf_l, roughness=0.45, emissive=leaf_l, emission=0.35)}
# Layered emerald leaf-feather wings draped over shoulders & flanks
wing_top = cone(0.16, 0.02, 0.48, segs=8) | rot(58, 34, -18) | move(0.20, 0.08, 0.48) | mirror(x) | {_m("wing_top", leaf_l, roughness=0.58)}
wing_mid = cone(0.14, 0.02, 0.44, segs=8) | rot(64, 42, -24) | move(0.24, 0.16, 0.41) | mirror(x) | {_m("wing_mid", "#22C55E", roughness=0.58)}
wing_low = cone(0.12, 0.015, 0.38, segs=8) | rot(70, 50, -30) | move(0.25, 0.24, 0.35) | mirror(x) | {_m("wing_low", leaf_d, roughness=0.6)}
# Feathered tail
tail = cone(0.085, 0.012, 0.24, segs=8) | rot(-52, 0, 0) | move(0, 0.34, 0.50) | {_m("tail", cream, roughness=0.78)}
""" + _eyes(0.086, -0.39, 0.69, r=0.048, iris="#10B981", emissive_iris=True)


def build_brierknave() -> str:
    p, s, a = "#22C55E", "#14532D", "#FB923C"
    return _creature_header("brierknave") + f"""
legs = cyl(0.085, 0.38, segs=12, z0=0.06) | move(0.14, 0, 0) | mirror(x) | {_m("s", s, roughness=0.65)}
boots = box(0.14, 0.22, 0.09, z0=0) | move(0.14, -0.04, 0) | mirror(x) | {_m("boots", "#3F2A1D", roughness=0.72)}
torso = cone(0.23, 0.19, 0.44, segs=14, z0=0.40) | scale(1.0, 0.82, 1.0) | {_m("p", p, roughness=0.55)}
cloak = cone(0.32, 0.22, 0.42, segs=14, z0=0.36) | scale(1.05, 0.62, 1.0) | move(0, 0.10, 0.10) | {_m("s", s, roughness=0.68)}
chest_plate = box(0.26, 0.12, 0.22) | move(0, -0.14, 0.66) | {_m("a", a, roughness=0.35, metallic=0.2)}
shoulders = sphere(0.11) | move(0.24, 0, 0.78) | mirror(x) | {_m("s", s, roughness=0.55)}
arms = cyl(0.06, 0.32, segs=10) | rot(32, 18, 0) | move(0.28, -0.08, 0.66) | mirror(x) | {_m("p", p, roughness=0.58)}
head = sphere(0.20) | scale(0.98, 0.95, 1.02) | move(0, -0.02, 0.98) | {_m("p", p, roughness=0.54)}
helmet_brim = torus(0.19, 0.045, segs=16) | rot(-14, 0, 0) | move(0, 0.01, 1.08) | {_m("s", s, roughness=0.5)}
crest = cone(0.06, 0.01, 0.24, segs=10) | rot(-18, 0, 0) | move(0, 0.02, 1.24) | {_m("a", a, roughness=0.35, emissive=a, emission=0.4)}
staff = cyl(0.028, 1.15, segs=10, z0=0.04) | rot(8, -10, 0) | move(0.36, -0.18, 0) | {_m("wood", "#78350F", roughness=0.65)}
staff_gem = sphere(0.07) | move(0.42, -0.25, 1.18) | {_m("gem", a, roughness=0.2, emissive=a, emission=1.1)}
""" + _eyes(0.08, -0.19, 1.00, r=0.044, iris="#052E16")


def build_sylvanlord() -> str:
    p, s, a = "#16A34A", "#052E16", "#FACC15"
    return _creature_header("sylvanlord") + f"""
legs = cyl(0.12, 0.64, segs=14, z0=0.10) | move(0.22, 0, 0) | mirror(x) | {_m("s", s, roughness=0.48, metallic=0.2)}
greaves = box(0.20, 0.30, 0.14, z0=0) | move(0.22, -0.06, 0) | mirror(x) | {_m("gold", a, metallic=0.72, roughness=0.28)}
torso = cone(0.36, 0.28, 0.72, segs=16, z0=0.66) | scale(1.05, 0.78, 1.0) | {_m("p", p, roughness=0.42, metallic=0.15)}
armor_trim = box(0.42, 0.16, 0.40) | move(0, -0.18, 1.08) | {_m("gold", a, metallic=0.75, roughness=0.25)}
cape = cone(0.58, 0.34, 1.05, segs=14, z0=0.26) | scale(1.15, 0.48, 1.0) | move(0, 0.24, 0.16) | {_m("s", s, roughness=0.68)}
pauldrons = sphere(0.21) | scale(1.25, 0.95, 0.85) | move(0.40, 0, 1.32) | mirror(x) | {_m("p", p, roughness=0.38, metallic=0.25)}
pauldron_gold = torus(0.18, 0.035, segs=14) | rot(0, 65, 0) | move(0.44, 0, 1.36) | mirror(x) | {_m("gold", a, metallic=0.82, roughness=0.22)}
arms = cyl(0.085, 0.56, segs=12) | rot(26, 16, 0) | move(0.46, -0.10, 1.06) | mirror(x) | {_m("s", s, roughness=0.5)}
head = sphere(0.24) | scale(0.95, 0.95, 1.08) | move(0, -0.02, 1.56) | {_m("s", s, roughness=0.42, metallic=0.2)}
visor = box(0.30, 0.16, 0.10) | move(0, -0.16, 1.56) | {_m("gold", a, metallic=0.8, roughness=0.2)}
antlers = cone(0.07, 0.01, 0.52, segs=10) | rot(-18, 36, 0) | move(0.22, 0.02, 1.84) | mirror(x) | {_m("gold", a, metallic=0.78, roughness=0.24, emissive=a, emission=0.4)}
crown_plume = cone(0.09, 0.01, 0.36, segs=10) | rot(-25, 0, 0) | move(0, 0.04, 1.90) | {_m("p", "#4ADE80", roughness=0.45, emissive="#4ADE80", emission=0.4)}
sword_hilt = cyl(0.04, 0.34, segs=10) | rot(60, 0, 15) | move(0.60, -0.26, 0.94) | {_m("gold", a, metallic=0.85, roughness=0.22)}
sword_guard = box(0.26, 0.06, 0.07) | rot(20, 0, 15) | move(0.62, -0.34, 1.02) | {_m("gold", a, metallic=0.85, roughness=0.2)}
sword_blade = box(0.11, 0.04, 1.15) | rot(28, -8, 12) | move(0.66, -0.60, 1.48) | {_m("blade", "#4ADE80", metallic=0.35, roughness=0.22, emissive="#22C55E", emission=0.9)}
""" + _eyes(0.085, -0.22, 1.56, r=0.036, iris="#FEF08A", emissive_iris=True)


def build_cindercub() -> str:
    # Matches assets/art/starter_fire.png: fiery fox cub with blazing yellow crest & mane,
    # cream chest fluff & muzzle, tall charcoal-tipped fox ears, dark lower-leg socks, bushy flame tail.
    fox, cream, dark, flame_y, flame_o = "#E85D2A", "#FDE6C4", "#3B3330", "#FDE047", "#F97316"
    return _creature_header("cindercub") + f"""
# Sleek fox body + cream chest fluff
body = sphere(0.20) | scale(0.88, 1.42, 0.86) | move(0, 0.06, 0.36) | {_m("fox", fox, roughness=0.62)}
chest = sphere(0.17) | scale(0.92, 0.85, 1.05) | move(0, -0.17, 0.38) | {_m("cream", cream, roughness=0.78)}
chest_tuft = cone(0.12, 0.015, 0.20, segs=8) | rot(162, 0, 0) | move(0, -0.26, 0.28) | {_m("cream_t", cream, roughness=0.8)}
# Blazing golden flame mane cascading behind head/neck
mane_top = cone(0.085, 0.01, 0.24, segs=8) | rot(-28, 0, 0) | move(0, -0.16, 0.84) | {_m("flame_top", flame_y, roughness=0.25, emissive=flame_o, emission=1.5)}
mane_mid = cone(0.095, 0.01, 0.26, segs=8) | rot(-54, 0, 0) | move(0, 0.02, 0.68) | {_m("flame_mid", flame_y, roughness=0.28, emissive=flame_o, emission=1.4)}
mane_side = cone(0.075, 0.01, 0.22, segs=8) | rot(-44, 34, 0) | move(0.12, -0.04, 0.56) | mirror(x) | {_m("flame_side", flame_o, roughness=0.28, emissive=flame_o, emission=1.2)}
# Tapered fox legs with dark charcoal lower socks & grounded paws
front_upper = tube([(0.12, -0.16, 0.34), (0.13, -0.20, 0.16)], r=[0.072, 0.048], segs=10) | mirror(x) | {_m("f_up", fox, roughness=0.62)}
front_sock = tube([(0.13, -0.20, 0.16), (0.13, -0.19, 0.04)], r=[0.048, 0.040], segs=10) | mirror(x) | {_m("f_sock", dark, roughness=0.7)}
front_paw = sphere(0.052) | scale(1.0, 1.38, 0.65) | move(0.13, -0.22, 0.032) | mirror(x) | {_m("f_paw", dark, roughness=0.72)}
back_upper = tube([(0.13, 0.22, 0.36), (0.14, 0.27, 0.17)], r=[0.082, 0.050], segs=10) | mirror(x) | {_m("b_up", fox, roughness=0.62)}
back_sock = tube([(0.14, 0.27, 0.17), (0.14, 0.24, 0.04)], r=[0.050, 0.042], segs=10) | mirror(x) | {_m("b_sock", dark, roughness=0.7)}
back_paw = sphere(0.054) | scale(1.0, 1.38, 0.65) | move(0.14, 0.21, 0.032) | mirror(x) | {_m("b_paw", dark, roughness=0.72)}
# Sculpted fox head + cheek ruffs + cream muzzle + dark nose
head = sphere(0.20) | scale(1.08, 0.96, 0.92) | move(0, -0.22, 0.64) | {_m("head", fox, roughness=0.6)}
cheek_ruff = cone(0.095, 0.012, 0.20, segs=8) | rot(8, 76, -12) | move(0.19, -0.22, 0.58) | mirror(x) | {_m("cheek", cream, roughness=0.78)}
muzzle = sphere(0.105) | scale(1.02, 1.35, 0.72) | move(0, -0.37, 0.57) | {_m("muzzle", cream, roughness=0.75)}
nose = sphere(0.030) | scale(1.15, 0.9, 0.85) | move(0, -0.49, 0.59) | {_m("nose", "#1C1917", roughness=0.22)}
# Tall pointed fox ears with dark outer rim & cream inner tuft
ears = cone(0.088, 0.010, 0.30, segs=8) | rot(6, 22, 0) | move(0.15, -0.18, 0.84) | mirror(x) | {_m("ears", dark, roughness=0.68)}
ear_in = cone(0.056, 0.008, 0.22, segs=8) | rot(6, 22, 0) | move(0.145, -0.215, 0.82) | mirror(x) | {_m("ear_in", cream, roughness=0.8)}
# Sweeping bushy fox tail: orange base -> golden flame tip
tail_base = tube([(0, 0.24, 0.36), (0, 0.44, 0.44), (0, 0.54, 0.62)], r=[0.075, 0.13, 0.095], segs=12) | {_m("tail_o", fox, roughness=0.58)}
tail_tip = tube([(0, 0.54, 0.62), (0, 0.50, 0.78), (0, 0.56, 0.92)], r=[0.095, 0.068, 0.012], segs=10) | {_m("tail_y", flame_y, roughness=0.22, emissive=flame_o, emission=1.9)}
""" + _eyes(0.092, -0.38, 0.66, r=0.048, iris="#F59E0B", emissive_iris=True)


def build_pyrehound() -> str:
    p, s, a = "#EA580C", "#1C1917", "#FACC15"
    return _creature_header("pyrehound") + f"""
body = sphere(0.29) | scale(0.90, 1.55, 0.88) | move(0, 0.04, 0.56) | {_m("s", s, roughness=0.52)}
mane = sphere(0.24) | scale(1.18, 0.92, 1.05) | move(0, -0.26, 0.72) | {_m("p", p, roughness=0.46, emissive=p, emission=0.4)}
front_legs = cyl(0.072, 0.52, segs=12, z0=0.0) | move(0.18, -0.26, 0) | mirror(x) | {_m("s", s, roughness=0.55)}
back_legs = cyl(0.082, 0.52, segs=12, z0=0.0) | move(0.19, 0.32, 0) | mirror(x) | {_m("s", s, roughness=0.55)}
anklets = torus(0.08, 0.025, segs=12) | move(0.18, -0.26, 0.14) | mirror(x) | {_m("a", a, roughness=0.25, emissive=p, emission=1.2)}
head = sphere(0.22) | scale(0.92, 1.15, 0.96) | move(0, -0.40, 0.90) | {_m("s", s, roughness=0.48)}
snout = cone(0.11, 0.055, 0.24, segs=12) | rot(-90, 0, 0) | move(0, -0.58, 0.86) | {_m("p", p, roughness=0.5)}
horns = cone(0.055, 0.01, 0.28, segs=10) | rot(38, 20, 0) | move(0.12, -0.32, 1.10) | mirror(x) | {_m("a", a, metallic=0.35, roughness=0.3)}
tail_base = cyl(0.048, 0.42, segs=10) | rot(-62, 0, 0) | move(0, 0.52, 0.72) | {_m("s", s, roughness=0.5)}
tail_tip = cone(0.11, 0.01, 0.28, segs=12) | rot(-35, 0, 0) | move(0, 0.72, 0.94) | {_m("flame", a, roughness=0.18, emissive="#F97316", emission=2.6)}
""" + _eyes(0.095, -0.56, 0.94, r=0.042, iris="#FACC15", emissive_iris=True)


def build_solarmonarch() -> str:
    p, s, a = "#DC2626", "#18181B", "#FDE047"
    return _creature_header("solarmonarch") + f"""
body = sphere(0.42) | scale(0.98, 1.48, 0.95) | move(0, 0.06, 0.92) | {_m("s", s, roughness=0.42, metallic=0.25)}
chest_core = sphere(0.24) | move(0, -0.44, 0.94) | {_m("core", a, roughness=0.15, emissive="#F97316", emission=2.8)}
mane_ring = torus(0.42, 0.14, segs=18) | rot(78, 0, 0) | move(0, -0.38, 1.24) | {_m("p", p, roughness=0.35, emissive=p, emission=1.1)}
mane_spikes = cone(0.11, 0.01, 0.42, segs=10) | rot(25, 0, 0) | move(0, -0.32, 1.68) | {_m("a", a, roughness=0.2, emissive="#F97316", emission=2.2)}
mane_sides = cone(0.10, 0.01, 0.36, segs=10) | rot(10, 58, 0) | move(0.44, -0.36, 1.28) | mirror(x) | {_m("a", a, roughness=0.2, emissive="#F97316", emission=2.0)}
front_legs = cyl(0.115, 0.84, segs=14, z0=0.08) | move(0.27, -0.38, 0) | mirror(x) | {_m("s", s, roughness=0.45, metallic=0.22)}
back_legs = cyl(0.13, 0.82, segs=14, z0=0.08) | move(0.29, 0.46, 0) | mirror(x) | {_m("s", s, roughness=0.45, metallic=0.22)}
paws = sphere(0.15) | scale(1.0, 1.35, 0.65) | move(0.27, -0.42, 0.09) | mirror(x) | {_m("p", p, roughness=0.45)}
back_paws = sphere(0.16) | scale(1.0, 1.35, 0.65) | move(0.29, 0.42, 0.09) | mirror(x) | {_m("p", p, roughness=0.45)}
head = sphere(0.29) | scale(0.96, 1.18, 0.96) | move(0, -0.58, 1.34) | {_m("s", s, roughness=0.4, metallic=0.25)}
snout = cone(0.15, 0.08, 0.32, segs=12) | rot(-90, 0, 0) | move(0, -0.86, 1.28) | {_m("p", p, roughness=0.42)}
crown = torus(0.20, 0.045, segs=16) | rot(-18, 0, 0) | move(0, -0.56, 1.62) | {_m("gold", a, metallic=0.88, roughness=0.18, emissive=a, emission=0.8)}
tail = cyl(0.065, 0.72, segs=12) | rot(-62, 0, 0) | move(0, 0.78, 1.14) | {_m("s", s, roughness=0.45)}
tail_orb = sphere(0.18) | scale(0.9, 0.9, 1.35) | move(0, 1.10, 1.48) | {_m("flame", a, roughness=0.15, emissive="#F97316", emission=3.0)}
""" + _eyes(0.13, -0.82, 1.40, r=0.048, iris="#FDE047", emissive_iris=True)


def build_droplett() -> str:
    # Matches assets/art/starter_water.png: sleek quadrupedal otter-drake with teal scales,
    # pearl-white throat/chest/muzzle, curved slate dragon horns, glowing cyan dorsal fin crest & tail fin.
    teal, pearl, fin_c, horn_s = "#22B8CF", "#F1F5F9", "#7DD3FC", "#475569"
    return _creature_header("droplett") + f"""
# Sleek curving otter-drake body & arched neck
torso = sphere(0.18) | scale(0.92, 1.56, 0.88) | move(0, 0.08, 0.28) | {_m("teal", teal, roughness=0.34, clearcoat=0.65)}
neck = tube([(0, -0.14, 0.30), (0, -0.22, 0.44), (0, -0.24, 0.56)], r=[0.13, 0.115, 0.105], segs=12) | {_m("neck", teal, roughness=0.34, clearcoat=0.65)}
belly = tube([(0, -0.27, 0.46), (0, -0.22, 0.28), (0, 0.02, 0.19), (0, 0.26, 0.23)], r=[0.10, 0.125, 0.13, 0.08], segs=10) | {_m("pearl", pearl, roughness=0.45)}
# Quadruped webbed legs & paws
front_leg = tube([(0.12, -0.14, 0.28), (0.14, -0.18, 0.13), (0.14, -0.22, 0.04)], r=[0.068, 0.048, 0.042], segs=10) | mirror(x) | {_m("fleg", teal, roughness=0.36, clearcoat=0.5)}
front_paw = sphere(0.056) | scale(1.18, 1.42, 0.52) | move(0.14, -0.24, 0.028) | mirror(x) | {_m("fpaw", "#0284C7", roughness=0.38)}
back_leg = tube([(0.13, 0.22, 0.29), (0.15, 0.28, 0.13), (0.14, 0.25, 0.04)], r=[0.078, 0.050, 0.042], segs=10) | mirror(x) | {_m("bleg", teal, roughness=0.36, clearcoat=0.5)}
back_paw = sphere(0.058) | scale(1.18, 1.42, 0.52) | move(0.14, 0.23, 0.028) | mirror(x) | {_m("bpaw", "#0284C7", roughness=0.38)}
# Cute otter-drake head + white cheek tufts + muzzle
head = sphere(0.19) | scale(1.04, 0.96, 0.92) | move(0, -0.26, 0.62) | {_m("head", teal, roughness=0.32, clearcoat=0.65)}
cheeks = sphere(0.115) | scale(1.15, 0.68, 0.72) | move(0.08, -0.34, 0.57) | mirror(x) | {_m("cheeks", pearl, roughness=0.45)}
muzzle = sphere(0.095) | scale(1.05, 1.12, 0.68) | move(0, -0.40, 0.57) | {_m("muzzle", pearl, roughness=0.45)}
nose = sphere(0.028) | scale(1.2, 0.9, 0.8) | move(0, -0.50, 0.59) | {_m("nose", "#0F172A", roughness=0.2)}
# Curved swept-back slate dragon horns
horns = tube([(0.095, -0.20, 0.74), (0.14, -0.14, 0.84), (0.13, -0.06, 0.92)], r=[0.032, 0.022, 0.008], segs=10) | mirror(x) | {_m("horns", horn_s, roughness=0.38, metallic=0.35)}
# Glowing translucent cyan dorsal head crest & spine fin
crest_head = box(0.028, 0.22, 0.16) | rot(-24, 0, 0) | move(0, -0.22, 0.81) | {_m("crest_h", fin_c, roughness=0.18, emissive=teal, emission=1.1)}
crest_back = box(0.026, 0.34, 0.14) | rot(8, 0, 0) | move(0, 0.08, 0.45) | {_m("crest_b", fin_c, roughness=0.18, emissive=teal, emission=1.0)}
# Sweeping curved drake tail with fanned aquatic tip
tail = tube([(0, 0.30, 0.28), (0, 0.52, 0.32), (0, 0.64, 0.48), (0, 0.58, 0.68)], r=[0.085, 0.064, 0.044, 0.018], segs=10) | {_m("tail", teal, roughness=0.34, clearcoat=0.6)}
tail_fin = box(0.032, 0.22, 0.26) | rot(-18, 0, 0) | move(0, 0.62, 0.66) | {_m("tfin", fin_c, roughness=0.16, emissive=teal, emission=1.2)}
""" + _eyes(0.086, -0.41, 0.65, r=0.044, iris="#06B6D4", emissive_iris=True)


def build_crestknight() -> str:
    p, s, a = "#0284C7", "#334155", "#7DD3FC"
    return _creature_header("crestknight") + f"""
legs = cyl(0.095, 0.42, segs=12, z0=0.06) | move(0.16, 0, 0) | mirror(x) | {_m("s", s, metallic=0.65, roughness=0.35)}
feet = box(0.16, 0.24, 0.09, z0=0) | move(0.16, -0.05, 0) | mirror(x) | {_m("s", s, metallic=0.7, roughness=0.32)}
torso = cone(0.28, 0.24, 0.50, segs=14, z0=0.44) | scale(1.08, 0.88, 1.0) | {_m("p", p, roughness=0.32, metallic=0.25, clearcoat=0.4)}
breastplate = sphere(0.22) | scale(0.95, 0.68, 0.92) | move(0, -0.14, 0.72) | {_m("s", s, metallic=0.72, roughness=0.28)}
shield_arm = box(0.12, 0.34, 0.42) | rot(10, 0, 12) | move(-0.34, -0.12, 0.70) | {_m("a", a, metallic=0.45, roughness=0.22, emissive=a, emission=0.4)}
lance_arm = cone(0.075, 0.012, 0.86, segs=12) | rot(-82, 0, -6) | move(0.32, -0.44, 0.72) | {_m("lance", a, metallic=0.7, roughness=0.2)}
pauldrons = sphere(0.14) | move(0.29, 0, 0.88) | mirror(x) | {_m("s", s, metallic=0.75, roughness=0.26)}
head = sphere(0.22) | move(0, -0.02, 1.08) | {_m("p", p, roughness=0.32, clearcoat=0.5)}
helm_crest = box(0.06, 0.28, 0.22) | move(0, -0.02, 1.28) | {_m("a", a, metallic=0.55, roughness=0.2, emissive=p, emission=0.6)}
""" + _eyes(0.088, -0.22, 1.09, r=0.044, iris="#E0F2FE", emissive_iris=True)


def build_tidewarden() -> str:
    p, s, a = "#0369A1", "#1E293B", "#38BDF8"
    return _creature_header("tidewarden") + f"""
legs = cyl(0.16, 0.68, segs=14, z0=0.10) | move(0.30, 0, 0) | mirror(x) | {_m("s", s, metallic=0.75, roughness=0.3)}
feet = box(0.28, 0.42, 0.14, z0=0) | move(0.30, -0.08, 0) | mirror(x) | {_m("s", s, metallic=0.8, roughness=0.26)}
torso = cyl(0.46, 0.84, segs=16, z0=0.68) | scale(1.12, 0.92, 1.0) | {_m("p", p, metallic=0.38, roughness=0.28, clearcoat=0.5)}
chest_core = sphere(0.22) | move(0, -0.40, 1.16) | {_m("core", a, roughness=0.15, emissive=a, emission=2.4)}
pauldrons = box(0.34, 0.44, 0.34) | rot(0, -14, 0) | move(0.58, 0, 1.44) | mirror(x) | {_m("s", s, metallic=0.82, roughness=0.24)}
cannons = cyl(0.085, 0.62, segs=12) | rot(-90, 0, 0) | move(0.58, -0.18, 1.64) | mirror(x) | {_m("a", a, metallic=0.85, roughness=0.2)}
shield = box(0.14, 0.68, 0.96) | rot(8, 0, 18) | move(-0.68, -0.26, 1.06) | {_m("shield", p, metallic=0.55, roughness=0.22, emissive=a, emission=0.45)}
trident = cyl(0.045, 1.45, segs=10) | rot(16, -6, 0) | move(0.68, -0.32, 1.08) | {_m("a", a, metallic=0.82, roughness=0.2)}
head = sphere(0.28) | scale(1.05, 0.98, 1.0) | move(0, -0.06, 1.72) | {_m("s", s, metallic=0.78, roughness=0.25)}
crest = cone(0.12, 0.01, 0.38, segs=12) | rot(-18, 0, 0) | move(0, -0.06, 2.02) | {_m("a", a, metallic=0.5, roughness=0.18, emissive=a, emission=1.2)}
""" + _eyes(0.11, -0.30, 1.72, r=0.045, iris="#7DD3FC", emissive_iris=True)


def build_voltpip() -> str:
    p, s, a = "#FACC15", "#1E293B", "#38BDF8"
    return _creature_header("voltpip") + f"""
body = sphere(0.19) | scale(0.95, 1.08, 0.98) | move(0, 0, 0.24) | {_m("p", p, roughness=0.48)}
feet = sphere(0.068) | scale(0.9, 1.35, 0.6) | move(0.10, -0.04, 0.045) | mirror(x) | {_m("s", s, roughness=0.55)}
head = sphere(0.18) | scale(1.08, 0.94, 0.95) | move(0, -0.04, 0.48) | {_m("p", p, roughness=0.46)}
cheeks = sphere(0.052) | move(0.14, -0.14, 0.45) | mirror(x) | {_m("a", a, roughness=0.2, emissive=a, emission=1.8)}
ears = cone(0.055, 0.01, 0.26, segs=10) | rot(-10, 26, 0) | move(0.13, 0, 0.68) | mirror(x) | {_m("s", s, roughness=0.5)}
tail = box(0.04, 0.12, 0.34) | rot(-32, 0, 0) | move(0, 0.25, 0.34) | {_m("p", p, roughness=0.32, emissive=p, emission=0.8)}
""" + _eyes(0.08, -0.19, 0.50, r=0.042, iris="#0F172A")


def build_sparklynx() -> str:
    p, s, a = "#EAB308", "#0F172A", "#60A5FA"
    return _creature_header("sparklynx") + f"""
body = sphere(0.27) | scale(0.88, 1.56, 0.85) | move(0, 0.04, 0.56) | {_m("s", s, roughness=0.48)}
collar = torus(0.24, 0.075, segs=14) | rot(76, 0, 0) | move(0, -0.26, 0.72) | {_m("p", p, roughness=0.38, emissive=p, emission=0.6)}
front_legs = cyl(0.068, 0.50, segs=12, z0=0.0) | move(0.17, -0.26, 0) | mirror(x) | {_m("p", p, roughness=0.5)}
back_legs = cyl(0.078, 0.52, segs=12, z0=0.0) | move(0.18, 0.32, 0) | mirror(x) | {_m("s", s, roughness=0.5)}
head = sphere(0.20) | scale(1.06, 1.05, 0.92) | move(0, -0.40, 0.86) | {_m("p", p, roughness=0.44)}
ears = cone(0.068, 0.01, 0.28, segs=10) | rot(10, 22, 0) | move(0.14, -0.36, 1.08) | mirror(x) | {_m("s", s, roughness=0.45)}
tail = box(0.05, 0.42, 0.06) | rot(-36, 0, 0) | move(0, 0.62, 0.82) | {_m("a", a, roughness=0.2, emissive=a, emission=1.8)}
""" + _eyes(0.09, -0.58, 0.89, r=0.042, iris="#60A5FA", emissive_iris=True)


def build_pebblo() -> str:
    p, s, a = "#A8A29E", "#57534E", "#F59E0B"
    return _creature_header("pebblo") + f"""
shell = icosphere(0.32, subdiv=1) | scale(1.12, 1.04, 0.88) | move(0, 0, 0.30) | {_m("p", p, roughness=0.82)}
ridge = icosphere(0.18, subdiv=1) | move(0, 0.08, 0.52) | {_m("s", s, roughness=0.86)}
gem = cone(0.07, 0.01, 0.16, segs=6) | move(0, -0.02, 0.64) | {_m("a", a, roughness=0.2, emissive=a, emission=1.2)}
feet = box(0.14, 0.18, 0.10, z0=0) | move(0.20, -0.14, 0) | mirror(x) | {_m("s", s, roughness=0.85)}
back_feet = box(0.14, 0.18, 0.10, z0=0) | move(0.20, 0.16, 0) | mirror(x) | {_m("s", s, roughness=0.85)}
""" + _eyes(0.11, -0.32, 0.34, r=0.045, iris="#F59E0B", emissive_iris=True)


def build_bastionite() -> str:
    p, s, a = "#78716C", "#334155", "#FBBF24"
    return _creature_header("bastionite") + f"""
legs = box(0.34, 0.36, 0.62, z0=0) | move(0.34, 0, 0) | mirror(x) | {_m("s", s, metallic=0.65, roughness=0.55)}
torso = box(0.96, 0.68, 0.92, z0=0.58) | {_m("p", p, roughness=0.78)}
chest_core = icosphere(0.20, subdiv=1) | move(0, -0.34, 1.06) | {_m("a", a, roughness=0.22, emissive=a, emission=1.8)}
shoulders = box(0.38, 0.54, 0.44) | move(0.64, 0, 1.38) | mirror(x) | {_m("s", s, metallic=0.72, roughness=0.45)}
arms = box(0.28, 0.30, 0.78) | move(0.66, -0.08, 0.82) | mirror(x) | {_m("p", p, roughness=0.76)}
head = box(0.46, 0.42, 0.42, z0=1.46) | {_m("s", s, metallic=0.68, roughness=0.42)}
turrets = cone(0.12, 0.04, 0.34, segs=6) | move(0.22, 0.06, 1.92) | mirror(x) | {_m("a", a, metallic=0.75, roughness=0.28)}
""" + _eyes(0.12, -0.22, 1.66, r=0.048, iris="#FBBF24", emissive_iris=True)


def build_gustwing() -> str:
    p, s, a = "#60A5FA", "#1E3A8A", "#E2E8F0"
    return _creature_header("gustwing") + f"""
body = sphere(0.19) | scale(0.92, 1.18, 0.95) | move(0, 0, 0.30) | {_m("p", p, roughness=0.5)}
belly = sphere(0.14) | move(0, -0.08, 0.28) | {_m("a", a, roughness=0.55)}
wings = box(0.32, 0.16, 0.05) | rot(0, -24, 10) | move(0.28, 0.02, 0.36) | mirror(x) | {_m("s", s, roughness=0.48)}
head = sphere(0.16) | move(0, -0.10, 0.52) | {_m("p", p, roughness=0.48)}
beak = cone(0.055, 0.01, 0.14, segs=8) | rot(-90, 0, 0) | move(0, -0.28, 0.50) | {_m("beak", "#FBBF24", roughness=0.35)}
crest = cone(0.05, 0.01, 0.18, segs=8) | rot(-32, 0, 0) | move(0, -0.04, 0.68) | {_m("s", s, roughness=0.45)}
feet = cyl(0.022, 0.14, segs=8, z0=0) | move(0.075, -0.02, 0) | mirror(x) | {_m("foot", "#F59E0B", roughness=0.5)}
tail = box(0.16, 0.22, 0.04) | rot(22, 0, 0) | move(0, 0.24, 0.28) | {_m("s", s, roughness=0.48)}
""" + _eyes(0.078, -0.22, 0.54, r=0.038, iris="#0F172A")


def build_galehawk() -> str:
    p, s, a = "#334155", "#0F172A", "#38BDF8"
    return _creature_header("galehawk") + f"""
legs = cyl(0.068, 0.42, segs=10, z0=0.04) | move(0.18, 0, 0) | mirror(x) | {_m("talons", a, metallic=0.82, roughness=0.22)}
torso = sphere(0.38) | scale(0.92, 1.05, 1.25) | move(0, 0, 0.92) | {_m("s", s, metallic=0.68, roughness=0.3)}
chest = sphere(0.30) | scale(0.9, 0.65, 1.1) | move(0, -0.18, 0.96) | {_m("p", p, metallic=0.75, roughness=0.26)}
wing_inner = box(0.68, 0.16, 0.42) | rot(10, -22, 12) | move(0.56, 0.08, 1.18) | mirror(x) | {_m("s", s, metallic=0.78, roughness=0.28)}
wing_blades = box(0.76, 0.08, 0.18) | rot(10, -34, 16) | move(1.06, 0.16, 1.38) | mirror(x) | {_m("a", a, metallic=0.85, roughness=0.18, emissive=a, emission=0.7)}
head = sphere(0.24) | scale(0.92, 1.05, 1.0) | move(0, -0.10, 1.54) | {_m("p", p, metallic=0.75, roughness=0.26)}
beak = cone(0.095, 0.012, 0.28, segs=10) | rot(-96, 0, 0) | move(0, -0.38, 1.50) | {_m("a", a, metallic=0.85, roughness=0.2)}
crest = box(0.06, 0.34, 0.18) | rot(-20, 0, 0) | move(0, 0.02, 1.78) | {_m("a", a, metallic=0.8, roughness=0.2, emissive=a, emission=0.8)}
tail = box(0.38, 0.48, 0.06) | rot(38, 0, 0) | move(0, 0.46, 0.62) | {_m("p", p, metallic=0.7, roughness=0.28)}
""" + _eyes(0.11, -0.30, 1.58, r=0.044, iris="#38BDF8", emissive_iris=True)


def build_thornmaiden() -> str:
    p, s, a = "#86EFAC", "#166534", "#F472B6"
    return _creature_header("thornmaiden") + f"""
gown = cone(0.42, 0.16, 0.88, segs=16, z0=0.0) | {_m("s", s, roughness=0.58)}
petals = torus(0.32, 0.09, segs=16) | move(0, 0, 0.56) | {_m("a", a, roughness=0.38, emissive=a, emission=0.35)}
torso = cyl(0.15, 0.34, segs=12, z0=0.76) | {_m("p", p, roughness=0.5)}
arms = cyl(0.045, 0.38, segs=10) | rot(20, 46, 0) | move(0.24, -0.06, 0.94) | mirror(x) | {_m("p", p, roughness=0.48)}
head = sphere(0.20) | move(0, 0, 1.24) | {_m("p", p, roughness=0.45)}
crown = torus(0.19, 0.048, segs=16) | move(0, 0, 1.38) | {_m("a", a, roughness=0.25, emissive=a, emission=0.8)}
blossoms = sphere(0.085) | move(0.18, -0.04, 1.42) | mirror(x) | {_m("a", a, roughness=0.28, emissive=a, emission=0.7)}
""" + _eyes(0.078, -0.18, 1.24, r=0.042, iris="#EC4899", emissive_iris=True)


def build_magmacore() -> str:
    p, s, a = "#EA580C", "#292524", "#FDE047"
    return _creature_header("magmacore") + f"""
legs = cyl(0.20, 0.58, segs=12, z0=0.0) | move(0.34, 0, 0) | mirror(x) | {_m("s", s, roughness=0.82)}
body = sphere(0.60) | scale(1.08, 0.96, 1.05) | move(0, 0, 1.04) | {_m("s", s, roughness=0.78)}
furnace = sphere(0.34) | move(0, -0.44, 1.08) | {_m("a", a, roughness=0.15, emissive=p, emission=3.0)}
vents = pipe(0.14, 0.09, 0.34, segs=12) | move(0.36, 0.10, 1.62) | mirror(x) | {_m("s", s, roughness=0.8)}
vent_glow = sphere(0.09) | move(0.36, 0.10, 1.78) | mirror(x) | {_m("glow", a, roughness=0.2, emissive="#F97316", emission=2.6)}
arms = box(0.30, 0.34, 0.72) | move(0.72, -0.10, 0.92) | mirror(x) | {_m("s", s, roughness=0.8)}
fists = sphere(0.22) | move(0.72, -0.14, 0.52) | mirror(x) | {_m("p", p, roughness=0.32, emissive=p, emission=1.1)}
head = box(0.42, 0.36, 0.34, z0=1.48) | {_m("s", s, roughness=0.78)}
""" + _eyes(0.11, -0.20, 1.64, r=0.046, iris="#FDE047", emissive_iris=True)


def build_glacialis() -> str:
    p, s, a = "#7DD3FC", "#1E3A8A", "#FFFFFF"
    return _creature_header("glacialis") + f"""
skirt = cone(0.48, 0.18, 0.92, segs=12, z0=0.0) | {_m("p", p, roughness=0.18, clearcoat=0.85, emissive=p, emission=0.45)}
torso = cyl(0.17, 0.42, segs=12, z0=0.82) | {_m("s", s, roughness=0.25, clearcoat=0.7)}
aurora_ring = torus(0.42, 0.04, segs=18) | rot(32, 0, 0) | move(0, 0.08, 1.24) | {_m("a", a, roughness=0.12, emissive=p, emission=1.8)}
arms = cone(0.06, 0.012, 0.44, segs=8) | rot(20, 48, 0) | move(0.28, -0.06, 1.06) | mirror(x) | {_m("a", a, roughness=0.15, clearcoat=0.9)}
head = sphere(0.20) | move(0, 0, 1.40) | {_m("p", p, roughness=0.16, clearcoat=0.85)}
tiara = cone(0.06, 0.008, 0.28, segs=6) | rot(-10, 0, 0) | move(0, -0.02, 1.66) | {_m("a", a, roughness=0.1, emissive=p, emission=1.6)}
""" + _eyes(0.082, -0.18, 1.40, r=0.04, iris="#FFFFFF", emissive_iris=True)


def build_stormwyrm() -> str:
    p, s, a = "#FACC15", "#312E81", "#38BDF8"
    return _creature_header("stormwyrm") + f"""
legs = cyl(0.14, 0.68, segs=12, z0=0.08) | move(0.32, 0.06, 0) | mirror(x) | {_m("s", s, roughness=0.35, metallic=0.3)}
torso = sphere(0.44) | scale(0.95, 1.25, 1.15) | move(0, 0, 0.98) | {_m("s", s, roughness=0.34, metallic=0.3)}
belly = sphere(0.32) | scale(0.85, 0.72, 1.05) | move(0, -0.26, 0.96) | {_m("p", p, roughness=0.3, emissive=p, emission=0.45)}
neck = cyl(0.18, 0.72, segs=12) | rot(18, 0, 0) | move(0, -0.24, 1.62) | {_m("s", s, roughness=0.35, metallic=0.3)}
head = sphere(0.28) | scale(0.92, 1.25, 0.90) | move(0, -0.44, 2.02) | {_m("s", s, roughness=0.34, metallic=0.3)}
snout = cone(0.15, 0.06, 0.34, segs=10) | rot(-90, 0, 0) | move(0, -0.74, 1.98) | {_m("p", p, roughness=0.3)}
horns = cone(0.075, 0.01, 0.56, segs=8) | rot(36, 26, 0) | move(0.18, -0.26, 2.34) | mirror(x) | {_m("a", a, roughness=0.2, emissive=a, emission=1.6)}
wings = box(0.92, 0.12, 0.54) | rot(14, -28, 12) | move(0.76, 0.18, 1.48) | mirror(x) | {_m("wing", p, roughness=0.25, emissive=p, emission=0.75)}
tail = cone(0.22, 0.025, 1.15, segs=12) | rot(-70, 0, 0) | move(0, 0.86, 0.68) | {_m("s", s, roughness=0.35)}
""" + _eyes(0.13, -0.68, 2.06, r=0.048, iris="#FACC15", emissive_iris=True)


def build_ironcoloss() -> str:
    p, s, a = "#94A3B8", "#1E293B", "#EF4444"
    return _creature_header("ironcoloss") + f"""
legs = box(0.32, 0.38, 0.78, z0=0) | move(0.32, 0, 0) | mirror(x) | {_m("s", s, metallic=0.84, roughness=0.26)}
torso = box(0.98, 0.62, 0.92, z0=0.74) | {_m("p", p, metallic=0.86, roughness=0.22)}
reactor = cyl(0.18, 0.12, axis=y, segs=16) | move(0, -0.32, 1.24) | {_m("a", a, roughness=0.14, emissive=a, emission=2.6)}
pauldrons = box(0.42, 0.56, 0.42) | move(0.68, 0, 1.56) | mirror(x) | {_m("p", p, metallic=0.88, roughness=0.2)}
arms = box(0.28, 0.30, 0.86) | move(0.72, -0.06, 0.96) | mirror(x) | {_m("s", s, metallic=0.82, roughness=0.28)}
fists = box(0.36, 0.38, 0.32) | move(0.72, -0.10, 0.48) | mirror(x) | {_m("a", a, metallic=0.65, roughness=0.26)}
head = box(0.44, 0.42, 0.40, z0=1.70) | {_m("p", p, metallic=0.88, roughness=0.2)}
visor = box(0.34, 0.12, 0.11) | move(0, -0.20, 1.90) | {_m("a", a, roughness=0.12, emissive=a, emission=2.6)}
antenna = cone(0.06, 0.01, 0.36, segs=8) | move(0, 0, 2.26) | {_m("a", a, metallic=0.8, roughness=0.2)}
"""


def build_astralseraph() -> str:
    p, s, a = "#F472B6", "#4C1D95", "#FEF08A"
    return _creature_header("astralseraph") + f"""
robe = cone(0.46, 0.18, 1.18, segs=16, z0=0.06) | {_m("s", s, roughness=0.38, emissive=s, emission=0.35)}
torso = sphere(0.24) | scale(0.95, 0.85, 1.25) | move(0, 0, 1.24) | {_m("p", p, roughness=0.32, emissive=p, emission=0.45)}
head = sphere(0.22) | move(0, 0, 1.66) | {_m("p", p, roughness=0.28, clearcoat=0.6)}
halo = torus(0.42, 0.036, segs=24) | rot(78, 0, 0) | move(0, 0.16, 1.74) | {_m("a", a, roughness=0.12, emissive=a, emission=2.5)}
wings_top = box(0.98, 0.08, 0.28) | rot(10, -28, 12) | move(0.72, 0.18, 1.64) | mirror(x) | {_m("p", p, roughness=0.24, emissive=p, emission=0.9)}
wings_mid = box(0.84, 0.07, 0.22) | rot(10, -8, 12) | move(0.64, 0.20, 1.32) | mirror(x) | {_m("a", a, roughness=0.18, emissive=a, emission=1.1)}
wings_low = box(0.68, 0.07, 0.18) | rot(10, 18, 12) | move(0.54, 0.22, 1.02) | mirror(x) | {_m("p", p, roughness=0.24, emissive=p, emission=0.8)}
""" + _eyes(0.088, -0.20, 1.66, r=0.042, iris="#FEF08A", emissive_iris=True)


def build_eclipsesovereign() -> str:
    # Matches assets/art/eclipse_sovereign.png: armored obsidian-slate dragon lord,
    # golden branching crown-horns + floating golden halo, magenta diamond chest core & brow gem,
    # sharp gold-trimmed pauldrons, jagged crystal-webbed magenta wings framed by dark bone struts.
    armor, dark, gold, mag, vio = "#3F3F52", "#1E1B2E", "#EAB308", "#EC4899", "#A855F7"
    return _creature_header("eclipsesovereign") + f"""
# Armored bipedal dragon stance (legs + claws grounded at z=0)
legs = tube([(0.44, 0.08, 1.05), (0.50, 0.14, 0.52), (0.48, 0.02, 0.10)], r=[0.24, 0.18, 0.15], segs=12) | mirror(x) | {_m("legs", armor, metallic=0.68, roughness=0.34)}
claws = cone(0.11, 0.015, 0.34, segs=8) | rot(-78, 0, 0) | move(0.48, -0.18, 0.08) | mirror(x) | {_m("claws", gold, metallic=0.82, roughness=0.22)}
# Armored sculpted chest + rib plates + glowing diamond magenta core
torso = sphere(0.62) | scale(0.95, 0.78, 1.18) | move(0, 0, 1.48) | {_m("torso", armor, metallic=0.72, roughness=0.3)}
chest_trim = torus(0.48, 0.065, segs=16) | rot(76, 0, 0) | move(0, -0.34, 1.62) | {_m("ctrim", gold, metallic=0.86, roughness=0.2)}
core_frame = cone(0.28, 0.06, 0.16, segs=4) | rot(-90, 0, 45) | move(0, -0.44, 1.60) | {_m("cframe", gold, metallic=0.88, roughness=0.2)}
core_gem = icosphere(0.18, subdiv=1) | scale(1.0, 0.55, 1.25) | move(0, -0.50, 1.60) | {_m("core", mag, roughness=0.1, emissive=mag, emission=3.4)}
energy_ribs = torus(0.44, 0.035, segs=16) | rot(76, 0, 0) | move(0, -0.22, 1.24) | {_m("eribs", vio, roughness=0.18, emissive=vio, emission=2.2)}
# Angular shoulder armor pauldrons with gold trim & spikes
pauldrons = cone(0.42, 0.08, 0.58, segs=6) | rot(10, -54, 0) | move(0.66, -0.02, 1.98) | mirror(x) | {_m("pauldron", armor, metallic=0.78, roughness=0.26)}
pauldron_trim = torus(0.32, 0.042, segs=14) | rot(10, 38, 0) | move(0.62, -0.04, 1.92) | mirror(x) | {_m("ptrim", gold, metallic=0.88, roughness=0.18)}
arms = tube([(0.72, -0.04, 1.82), (0.86, -0.14, 1.32), (0.82, -0.28, 0.90)], r=[0.16, 0.13, 0.10], segs=10) | mirror(x) | {_m("arms", dark, metallic=0.65, roughness=0.35)}
arm_spikes = cone(0.08, 0.01, 0.34, segs=6) | rot(18, -32, 0) | move(0.96, -0.16, 1.26) | mirror(x) | {_m("aspike", mag, roughness=0.18, emissive=mag, emission=1.8)}
# Segmented dragon neck + fierce sculpted dragon head + snout + glowing brow gem
neck = tube([(0, 0.0, 2.02), (0, -0.14, 2.38), (0, -0.24, 2.68)], r=[0.30, 0.25, 0.23], segs=12) | {_m("neck", armor, metallic=0.7, roughness=0.32)}
head = sphere(0.30) | scale(0.92, 1.24, 0.88) | move(0, -0.32, 2.86) | {_m("head", armor, metallic=0.74, roughness=0.28)}
snout = cone(0.18, 0.075, 0.44, segs=8) | rot(-96, 0, 0) | move(0, -0.66, 2.78) | {_m("snout", dark, metallic=0.72, roughness=0.3)}
brow_gem = icosphere(0.075, subdiv=1) | scale(0.9, 0.55, 1.25) | move(0, -0.58, 3.02) | {_m("bgem", mag, roughness=0.1, emissive=mag, emission=3.0)}
# Iconic massive branching golden crown-horn array + floating golden halo ring
horn_inner = tube([(0.16, -0.24, 3.02), (0.34, -0.14, 3.44), (0.30, -0.02, 3.92)], r=[0.075, 0.052, 0.012], segs=10) | mirror(x) | {_m("h_in", gold, metallic=0.88, roughness=0.18, emissive=gold, emission=0.6)}
horn_mid = tube([(0.24, -0.20, 2.98), (0.58, -0.08, 3.30), (0.76, 0.04, 3.68)], r=[0.068, 0.046, 0.010], segs=10) | mirror(x) | {_m("h_mid", gold, metallic=0.88, roughness=0.18, emissive=gold, emission=0.5)}
horn_low = tube([(0.28, -0.22, 2.90), (0.64, -0.12, 3.06), (0.92, 0.0, 3.24)], r=[0.055, 0.036, 0.008], segs=10) | mirror(x) | {_m("h_low", gold, metallic=0.88, roughness=0.18)}
crown_center = cone(0.11, 0.012, 0.42, segs=6) | rot(-14, 0, 0) | move(0, -0.24, 3.26) | {_m("ccenter", gold, metallic=0.9, roughness=0.16, emissive=gold, emission=0.7)}
halo_ring = torus(0.56, 0.032, segs=24) | rot(18, 0, 0) | move(0, -0.06, 3.74) | {_m("halo", "#FEF08A", roughness=0.12, emissive=gold, emission=2.6)}
halo_star = icosphere(0.10, subdiv=1) | move(0, -0.58, 3.86) | {_m("hstar", "#FFFFFF", roughness=0.05, emissive="#FEF08A", emission=3.6)}
# Giant jagged crystal-webbed wings framed by dark bone struts
wing_strut_top = tube([(0.44, 0.16, 1.98), (1.16, 0.28, 2.78), (2.15, 0.42, 3.10)], r=[0.09, 0.072, 0.025], segs=8) | mirror(x) | {_m("wst", armor, metallic=0.75, roughness=0.3)}
wing_strut_mid = tube([(1.16, 0.28, 2.78), (1.92, 0.36, 2.34)], r=[0.055, 0.018], segs=8) | mirror(x) | {_m("wsm", armor, metallic=0.75, roughness=0.3)}
wing_strut_low = tube([(1.16, 0.28, 2.78), (1.56, 0.34, 1.62)], r=[0.052, 0.018], segs=8) | mirror(x) | {_m("wsl", armor, metallic=0.75, roughness=0.3)}
wing_shard_a = cone(0.46, 0.04, 1.28, segs=6) | scale(1.15, 0.16, 1.0) | rot(8, 56, 10) | move(1.24, 0.30, 2.48) | mirror(x) | {_m("wsa", mag, roughness=0.14, emissive=mag, emission=2.0)}
wing_shard_b = cone(0.38, 0.03, 1.12, segs=6) | scale(1.12, 0.15, 1.0) | rot(10, 78, 12) | move(1.12, 0.30, 2.02) | mirror(x) | {_m("wsb", vio, roughness=0.16, emissive=vio, emission=1.8)}
# Armored sweeping tail
tail = tube([(0, 0.34, 1.24), (0, 0.96, 0.86), (0, 1.56, 1.04), (0, 1.94, 1.48)], r=[0.24, 0.16, 0.10, 0.025], segs=10) | {_m("tail", armor, metallic=0.72, roughness=0.3)}
""" + _eyes(0.16, -0.58, 2.89, r=0.056, iris="#FDE047", emissive_iris=True)


# =============================================================================
# 9 Environment & Stadium Prop Builders
# =============================================================================

def build_stadium_arena() -> str:
    return """# Creatrez Stadium Battle Arena (Y-up in Godot, pitch surface near Y=0)
turf_base = cyl(18.0, 0.30, segs=40, z0=-0.30) | mat("turf", color="#15803D", roughness=0.88)
turf_inner = cyl(12.2, 0.04, segs=36, z0=-0.02) | mat("turf_light", color="#22C55E", roughness=0.85)
pitch_line_outer = pipe(12.25, 11.95, 0.05, segs=40, z0=0.0) | mat("line_white", color="#F8FAFC", roughness=0.45)
pitch_line_mid = box(24.0, 0.28, 0.05, z0=0.0) | mat("line_white2", color="#F8FAFC", roughness=0.45)
power_spot_ring = pipe(3.35, 2.90, 0.08, segs=32, z0=0.0) | mat("ps_ring", color="#EC4899", roughness=0.22, emissive="#EC4899", emission=1.8)
power_spot_core = cyl(2.85, 0.06, segs=32, z0=0.0) | mat("ps_core", color="#4C1D95", roughness=0.3, emissive="#A855F7", emission=1.1)
player_pad = pipe(2.15, 1.88, 0.07, segs=24, z0=0.0) | move(0, -6.2, 0) | mat("pad_cyan", color="#06B6D4", roughness=0.25, emissive="#06B6D4", emission=1.2)
enemy_pad = pipe(2.15, 1.88, 0.07, segs=24, z0=0.0) | move(0, 6.2, 0) | mat("pad_coral", color="#F43F5E", roughness=0.25, emissive="#F43F5E", emission=1.2)
wall_lower = pipe(18.6, 17.6, 2.8, segs=40, z0=0.0) | mat("wall_navy", color="#0F172A", roughness=0.52, metallic=0.25)
wall_trim = pipe(18.8, 17.5, 0.35, segs=40, z0=2.8) | mat("wall_cyan", color="#06B6D4", roughness=0.25, emissive="#06B6D4", emission=1.1)
stands = pipe(22.2, 18.6, 5.2, segs=40, z0=0.0) | mat("stands", color="#1E293B", roughness=0.72)
rim_gold = pipe(22.5, 21.8, 0.48, segs=40, z0=5.2) | mat("rim_gold", color="#FBBF24", metallic=0.78, roughness=0.26)
tower_0 = cyl(0.55, 13.5, segs=12, z0=0.0) | move(16.0, 11.5, 0) | mat("tower_steel", color="#334155", metallic=0.75, roughness=0.35)
tower_1 = cyl(0.55, 13.5, segs=12, z0=0.0) | move(-16.0, 11.5, 0) | mat("tower_steel", color="#334155", metallic=0.75, roughness=0.35)
tower_2 = cyl(0.55, 13.5, segs=12, z0=0.0) | move(16.0, -11.5, 0) | mat("tower_steel", color="#334155", metallic=0.75, roughness=0.35)
tower_3 = cyl(0.55, 13.5, segs=12, z0=0.0) | move(-16.0, -11.5, 0) | mat("tower_steel", color="#334155", metallic=0.75, roughness=0.35)
lamp_0 = box(3.4, 0.9, 1.4) | move(15.2, 10.8, 13.6) | mat("lamp_glow", color="#FEF9C3", roughness=0.1, emissive="#FEF08A", emission=3.0)
lamp_1 = box(3.4, 0.9, 1.4) | move(-15.2, 10.8, 13.6) | mat("lamp_glow", color="#FEF9C3", roughness=0.1, emissive="#FEF08A", emission=3.0)
lamp_2 = box(3.4, 0.9, 1.4) | move(15.2, -10.8, 13.6) | mat("lamp_glow", color="#FEF9C3", roughness=0.1, emissive="#FEF08A", emission=3.0)
lamp_3 = box(3.4, 0.9, 1.4) | move(-15.2, -10.8, 13.6) | mat("lamp_glow", color="#FEF9C3", roughness=0.1, emissive="#FEF08A", emission=3.0)
"""


def build_gym_arch() -> str:
    return """# Creatrez Stadium Gym Entrance Archway
pillars = box(1.1, 1.1, 5.4, z0=0) | move(3.4, 0, 0) | mirror(x) | mat("navy", color="#0F172A", metallic=0.45, roughness=0.38)
bases = box(1.5, 1.5, 0.7, z0=0) | move(3.4, 0, 0) | mirror(x) | mat("slate", color="#334155", metallic=0.5, roughness=0.42)
lintel = box(8.6, 1.35, 1.0, z0=5.1) | mat("navy_top", color="#1E293B", metallic=0.45, roughness=0.35)
trim_cyan = box(8.8, 1.45, 0.24, z0=5.0) | mat("cyan_glow", color="#06B6D4", roughness=0.2, emissive="#06B6D4", emission=1.8)
crest = sphere(0.68) | scale(1.1, 0.5, 1.1) | move(0, -0.58, 5.8) | mat("gold", color="#FBBF24", metallic=0.85, roughness=0.2, emissive="#F59E0B", emission=0.7)
banners = box(0.7, 0.12, 3.2) | move(3.4, -0.62, 3.2) | mirror(x) | mat("banner", color="#F43F5E", roughness=0.55)
"""


def build_pine_tree() -> str:
    return """# Creatrez Stylized Pine Tree
trunk = cyl(0.28, 1.5, segs=10, z0=0.0) | mat("trunk", color="#78350F", roughness=0.85)
tier_1 = cone(1.65, 0.28, 2.2, segs=10, z0=1.15) | mat("pine_dark", color="#14532D", roughness=0.78)
tier_2 = cone(1.32, 0.22, 1.9, segs=10, z0=2.55) | mat("pine_mid", color="#166534", roughness=0.75)
tier_3 = cone(0.95, 0.04, 1.65, segs=10, z0=3.80) | mat("pine_light", color="#22C55E", roughness=0.72)
"""


def build_rock_cluster() -> str:
    return """# Creatrez Stylized Rock Cluster
rock_main = icosphere(0.95, subdiv=1) | scale(1.25, 1.05, 0.85) | move(0, 0, 0.58) | mat("rock_a", color="#78716C", roughness=0.88)
rock_left = icosphere(0.62, subdiv=1) | scale(1.1, 0.95, 0.82) | move(-0.88, 0.24, 0.36) | mat("rock_b", color="#57534E", roughness=0.9)
rock_right = icosphere(0.54, subdiv=1) | scale(1.0, 1.2, 0.72) | move(0.82, -0.30, 0.30) | mat("rock_c", color="#A8A29E", roughness=0.85)
moss = sphere(0.42) | scale(1.3, 1.1, 0.28) | move(-0.1, -0.1, 1.22) | mat("moss", color="#4ADE80", roughness=0.82)
"""


def build_power_spot_crystal() -> str:
    # Matches assets/art/power_spot_ref.png: dark angular basalt boulder ring cradling
    # a towering multi-tiered cluster of magenta-crimson crystal spires with floating shards
    # and swirling violet energy rings.
    return """# Creatrez Wishing Star / Dynamax Den Power Spot Crystal
# Angular basalt rock crater ring
b_0 = icosphere(0.56, subdiv=1) | scale(1.25, 0.92, 0.58) | move(1.28, 0.12, 0.22) | mat("basalt_a", color="#3F3F46", roughness=0.9)
b_1 = icosphere(0.52, subdiv=1) | scale(1.15, 0.96, 0.64) | move(-1.22, 0.20, 0.24) | mat("basalt_b", color="#27272A", roughness=0.92)
b_2 = icosphere(0.58, subdiv=1) | scale(1.08, 1.18, 0.52) | move(0.18, -1.24, 0.20) | mat("basalt_c", color="#3F3F46", roughness=0.9)
b_3 = icosphere(0.54, subdiv=1) | scale(1.22, 1.0, 0.62) | move(-0.24, 1.22, 0.22) | mat("basalt_d", color="#27272A", roughness=0.92)
b_4 = icosphere(0.46, subdiv=1) | scale(1.1, 1.1, 0.72) | move(0.92, -0.92, 0.24) | mat("basalt_e", color="#52525B", roughness=0.88)
b_5 = icosphere(0.46, subdiv=1) | scale(1.1, 1.1, 0.68) | move(-0.96, -0.86, 0.22) | mat("basalt_f", color="#3F3F46", roughness=0.9)
b_6 = icosphere(0.48, subdiv=1) | scale(1.15, 0.95, 0.78) | move(0.90, 0.96, 0.26) | mat("basalt_g", color="#27272A", roughness=0.92)
b_7 = icosphere(0.48, subdiv=1) | scale(1.05, 1.15, 0.70) | move(-0.88, 0.92, 0.24) | mat("basalt_h", color="#52525B", roughness=0.88)
# Glowing energy pool at the heart
pool = cyl(0.96, 0.16, segs=12, z0=0.04) | mat("pool", color="#F472B6", roughness=0.14, emissive="#EC4899", emission=2.8)
# Towering multi-tiered flaring magenta-crimson crystal spires
c_core = cone(0.42, 0.05, 2.85, segs=6, z0=0.08) | mat("crys_core", color="#EC4899", roughness=0.12, emissive="#DB2777", emission=2.6, clearcoat=0.95)
c_mid_1 = cone(0.28, 0.04, 2.05, segs=6, z0=0.12) | rot(10, -14, 0) | move(-0.40, 0.12, 0) | mat("crys_m1", color="#F43F5E", roughness=0.14, emissive="#EC4899", emission=2.2, clearcoat=0.9)
c_mid_2 = cone(0.26, 0.04, 1.92, segs=6, z0=0.12) | rot(-12, 16, 0) | move(0.38, -0.10, 0) | mat("crys_m2", color="#E11D48", roughness=0.14, emissive="#DB2777", emission=2.3, clearcoat=0.9)
c_mid_3 = cone(0.24, 0.03, 1.72, segs=6, z0=0.10) | rot(16, 12, 0) | move(0.20, 0.36, 0) | mat("crys_m3", color="#C026D3", roughness=0.16, emissive="#A855F7", emission=2.1)
c_mid_4 = cone(0.24, 0.03, 1.66, segs=6, z0=0.10) | rot(-18, -10, 0) | move(-0.22, -0.34, 0) | mat("crys_m4", color="#F472B6", roughness=0.14, emissive="#EC4899", emission=2.3)
c_low_1 = cone(0.20, 0.025, 1.18, segs=6, z0=0.06) | rot(22, -28, 0) | move(-0.68, 0.24, 0) | mat("crys_l1", color="#A855F7", roughness=0.16, emissive="#A855F7", emission=1.9)
c_low_2 = cone(0.19, 0.025, 1.12, segs=6, z0=0.06) | rot(-20, 30, 0) | move(0.66, -0.22, 0) | mat("crys_l2", color="#F43F5E", roughness=0.16, emissive="#EC4899", emission=2.0)
c_crown_1 = cone(0.20, 0.03, 1.48, segs=6) | rot(12, -18, 0) | move(-0.34, 0.06, 1.88) | mat("crys_c1", color="#F9A8D4", roughness=0.12, emissive="#EC4899", emission=2.5)
c_crown_2 = cone(0.19, 0.03, 1.38, segs=6) | rot(-14, 20, 0) | move(0.32, -0.06, 1.82) | mat("crys_c2", color="#F9A8D4", roughness=0.12, emissive="#EC4899", emission=2.5)
# Floating crystal shards
shard_1 = icosphere(0.11, subdiv=1) | scale(0.65, 0.65, 1.45) | move(0.88, -0.32, 1.92) | mat("shard1", color="#F472B6", roughness=0.12, emissive="#EC4899", emission=2.8)
shard_2 = icosphere(0.09, subdiv=1) | scale(0.65, 0.65, 1.4) | move(-0.84, 0.28, 1.68) | mat("shard2", color="#E879F9", roughness=0.12, emissive="#C026D3", emission=2.6)
# Dual swirling violet energy rings
ring_low = torus(1.26, 0.042, segs=24) | rot(8, -10, 0) | move(0, 0, 0.72) | mat("aura_1", color="#E879F9", roughness=0.12, emissive="#A855F7", emission=2.4)
ring_mid = torus(1.06, 0.032, segs=24) | rot(-12, 14, 0) | move(0, 0, 1.02) | mat("aura_2", color="#F9A8D4", roughness=0.12, emissive="#EC4899", emission=2.2)
"""


def build_heal_beacon() -> str:
    return """# Creatrez Healing Station Beacon
base = cyl(0.92, 0.22, segs=20, z0=0.0) | mat("base_slate", color="#1E293B", metallic=0.65, roughness=0.35)
pedestal = cone(0.52, 0.34, 1.05, segs=16, z0=0.22) | mat("body_white", color="#F8FAFC", roughness=0.28, clearcoat=0.6)
tray = cyl(0.56, 0.10, segs=20, z0=1.24) | mat("tray_cyan", color="#06B6D4", roughness=0.2, emissive="#06B6D4", emission=1.4)
orb = sphere(0.24) | move(0, 0, 1.72) | mat("heal_orb", color="#38BDF8", roughness=0.12, emissive="#06B6D4", emission=2.4, clearcoat=0.9)
halo = torus(0.42, 0.04, segs=20) | rot(24, 0, 0) | move(0, 0, 1.72) | mat("halo_pink", color="#F472B6", roughness=0.18, emissive="#F472B6", emission=1.8)
"""


def build_village_house() -> str:
    return """# Creatrez Oakhaven Village Cottage
foundation = box(5.4, 4.4, 0.40, z0=0.0) | mat("stone_base", color="#64748B", roughness=0.88)
walls = box(5.0, 4.0, 2.8, z0=0.40) | mat("plaster", color="#FEF3C7", roughness=0.78)
roof = cone(3.75, 0.12, 2.35, segs=4, z0=3.12) | rot(0, 0, 45) | scale(1.18, 0.96, 1.0) | mat("roof_slate", color="#1E3A8A", roughness=0.58)
door = box(0.95, 0.18, 1.85, z0=0.40) | move(0, -2.02, 0) | mat("door_wood", color="#78350F", roughness=0.68)
window_l = box(0.85, 0.16, 0.85) | move(-1.55, -2.01, 1.82) | mat("win_glow", color="#FDE047", roughness=0.15, emissive="#FBBF24", emission=1.5)
window_r = box(0.85, 0.16, 0.85) | move(1.55, -2.01, 1.82) | mat("win_glow", color="#FDE047", roughness=0.15, emissive="#FBBF24", emission=1.5)
chimney = box(0.75, 0.75, 1.8, z0=3.4) | move(1.45, 0.65, 0) | mat("chimney", color="#57534E", roughness=0.88)
"""


def build_capture_orb() -> str:
    # Matches assets/art/capture_orb_ref.png: crimson glossy top shell with flush central obsidian stripe
    # & champagne-gold trim bands, pearlescent white lower shell, glowing cyan equator ring,
    # armored hexagonal metallic bezel housing an uninterrupted glowing hexagonal cyan core.
    return """# Creatrez Capture Orb (hero high-tech hexagonal core)
lower_shell = sphere(0.280) | move(0, 0, 0.280) | mat("pearl", color="#E2E8F0", metallic=0.18, roughness=0.22, clearcoat=0.92)
upper_cap = sphere(0.284) | scale(1.0, 1.0, 0.92) | move(0, 0, 0.302) | mat("crimson", color="#991B1B", metallic=0.38, roughness=0.18, clearcoat=0.96)
obsidian_band = torus(0.268, 0.022, segs=24) | rot(0, 90, 0) | scale(1.0, 1.04, 0.99) | move(0, 0, 0.314) | mat("obs_stripe", color="#18181B", metallic=0.72, roughness=0.28)
gold_trim_top = torus(0.285, 0.012, segs=28) | move(0, 0, 0.326) | mat("gold_t", color="#D4AF37", metallic=0.9, roughness=0.2)
gold_trim_bot = torus(0.285, 0.012, segs=28) | move(0, 0, 0.270) | mat("gold_b", color="#D4AF37", metallic=0.9, roughness=0.2)
eq_channel = torus(0.282, 0.024, segs=28) | move(0, 0, 0.298) | mat("eq_dark", color="#18181B", metallic=0.78, roughness=0.26)
eq_glow = torus(0.296, 0.011, segs=28) | move(0, 0, 0.298) | mat("eq_cyan", color="#7DD3FC", roughness=0.08, emissive="#38BDF8", emission=3.2)
hex_bezel = cyl(0.106, 0.056, axis=y, segs=6) | move(0, -0.272, 0.298) | mat("hex_metal", color="#27272A", metallic=0.84, roughness=0.24)
hex_gold = cyl(0.086, 0.064, axis=y, segs=6) | move(0, -0.276, 0.298) | mat("hex_gold", color="#D4AF37", metallic=0.9, roughness=0.2)
hex_core = cyl(0.062, 0.072, axis=y, segs=6) | move(0, -0.284, 0.298) | mat("hex_core", color="#E0F2FE", roughness=0.08, emissive="#38BDF8", emission=3.6)
"""


def build_crown_monument() -> str:
    return """# Creatrez Golden Crownhold Monument
plinth = cyl(1.8, 0.45, segs=8, z0=0.0) | mat("marble", color="#E2E8F0", roughness=0.38)
pillar = cone(1.05, 0.68, 2.8, segs=8, z0=0.45) | mat("pillar_navy", color="#0F172A", metallic=0.45, roughness=0.35)
ring = torus(0.82, 0.09, segs=20) | move(0, 0, 3.30) | mat("ring_cyan", color="#06B6D4", roughness=0.18, emissive="#06B6D4", emission=1.8)
crown_band = pipe(0.72, 0.56, 0.42, segs=16, z0=3.55) | mat("gold_band", color="#FBBF24", metallic=0.88, roughness=0.2, emissive="#F59E0B", emission=0.6)
spires = cone(0.16, 0.02, 0.62, segs=6, z0=3.95) | move(0.60, 0, 0) | mirror(x) | mat("gold_spire", color="#FDE047", metallic=0.9, roughness=0.18, emissive="#FBBF24", emission=0.8)
spire_f = cone(0.18, 0.02, 0.78, segs=6, z0=3.95) | move(0, -0.60, 0) | mat("gold_spire2", color="#FDE047", metallic=0.9, roughness=0.18, emissive="#FBBF24", emission=0.8)
gem = sphere(0.20) | move(0, 0, 4.18) | mat("crown_gem", color="#EC4899", roughness=0.12, emissive="#EC4899", emission=2.6)
"""


def build_player_trainer() -> str:
    # Matches assets/art/player_trainer_ref.png: Y-up in GLB, grounded at Y=0, facing +Z (-Y in Bob).
    skin = "#F6C89F"
    navy = "#1E3A5F"
    red = "#DC2626"
    white = "#F8FAFC"
    dark = "#27272A"
    coral = "#F97316"
    gold = "#EAB308"
    cyan = "#38BDF8"
    return _creature_header("player_trainer") + f"""
# Red-and-white high-top sneakers + dark soles + white socks
sole = box(0.135, 0.235, 0.032, z0=0.0) | move(0.105, -0.04, 0) | mirror(x) | {_m("sole", dark, roughness=0.72)}
shoe_base = box(0.125, 0.215, 0.075, z0=0.028) | move(0.105, -0.038, 0) | mirror(x) | {_m("shoe_r", red, roughness=0.45)}
shoe_trim = box(0.130, 0.140, 0.038, z0=0.042) | move(0.105, -0.075, 0) | mirror(x) | {_m("shoe_w", white, roughness=0.5)}
sock = cyl(0.056, 0.08, segs=10, z0=0.095) | move(0.105, -0.01, 0) | mirror(x) | {_m("sock", white, roughness=0.65)}
# Legs & dark athletic shorts
shin = tube([(0.105, -0.01, 0.16), (0.105, -0.01, 0.56)], r=[0.052, 0.068], segs=10) | mirror(x) | {_m("skin_l", skin, roughness=0.62)}
short_legs = cyl(0.098, 0.26, segs=12, z0=0.54) | move(0.105, 0.0, 0) | mirror(x) | {_m("shorts", dark, roughness=0.68)}
pelvis = box(0.36, 0.23, 0.16, z0=0.74) | {_m("pelvis", dark, roughness=0.68)}
# White undershirt + navy & crimson stadium jacket with white trim
shirt = box(0.33, 0.22, 0.46, z0=0.86) | {_m("shirt", white, roughness=0.65)}
jacket_back = box(0.39, 0.18, 0.46, z0=0.86) | move(0, 0.04, 0) | {_m("j_navy", navy, roughness=0.55)}
jacket_side = box(0.115, 0.24, 0.45, z0=0.86) | move(0.155, -0.01, 0) | mirror(x) | {_m("j_side", navy, roughness=0.55)}
jacket_yoke = box(0.125, 0.248, 0.18, z0=1.13) | move(0.155, -0.012, 0) | mirror(x) | {_m("j_red", red, roughness=0.48)}
jacket_hem = box(0.41, 0.245, 0.045, z0=0.855) | {_m("j_hem", white, roughness=0.55)}
collar = pipe(0.125, 0.088, 0.075, segs=14, z0=1.30) | {_m("collar", red, roughness=0.5)}
# Sleeves, cuffs, hands & glowing cyan/gold Mega-Dynamax wristband on left wrist (+X)
shoulders = sphere(0.092) | move(0.245, 0.0, 1.24) | mirror(x) | {_m("shldr", navy, roughness=0.55)}
sleeve = tube([(0.245, 0.0, 1.24), (0.295, -0.01, 1.02), (0.310, -0.03, 0.88)], r=[0.078, 0.068, 0.056], segs=10) | mirror(x) | {_m("slv", navy, roughness=0.55)}
cuff = torus(0.056, 0.018, segs=12) | move(0.310, -0.03, 0.88) | mirror(x) | {_m("cuff", white, roughness=0.55)}
forearm = tube([(0.310, -0.03, 0.87), (0.312, -0.04, 0.72)], r=[0.048, 0.042], segs=10) | mirror(x) | {_m("arm_s", skin, roughness=0.62)}
hand = sphere(0.052) | move(0.312, -0.04, 0.68) | mirror(x) | {_m("hand", skin, roughness=0.62)}
band_bezel = cyl(0.056, 0.052, segs=12) | move(0.312, -0.04, 0.745) | {_m("band_g", gold, metallic=0.86, roughness=0.22)}
band_core = sphere(0.032) | move(0.365, -0.045, 0.745) | {_m("band_c", cyan, roughness=0.1, emissive=cyan, emission=3.0)}
# White-and-coral backpack on back (+Y)
pack_body = box(0.30, 0.16, 0.36, z0=0.92) | move(0, 0.20, 0) | {_m("pack_w", white, roughness=0.58)}
pack_trim = box(0.315, 0.08, 0.14, z0=0.91) | move(0, 0.25, 0) | {_m("pack_c", coral, roughness=0.55)}
pack_pocket = box(0.20, 0.07, 0.14, z0=1.06) | move(0, 0.29, 0) | {_m("pack_p", coral, roughness=0.55)}
pack_straps = box(0.055, 0.06, 0.34, z0=0.98) | move(0.14, -0.11, 0) | mirror(x) | {_m("strap", white, roughness=0.6)}
# Neck, head, spiky dark hair & white-red-navy visor cap
neck = cyl(0.062, 0.09, segs=10, z0=1.32) | {_m("neck", skin, roughness=0.62)}
head = sphere(0.165) | scale(0.96, 0.94, 1.02) | move(0, -0.01, 1.50) | {_m("head", skin, roughness=0.6)}
hair_crown = sphere(0.172) | scale(1.04, 1.02, 0.85) | move(0, 0.025, 1.57) | {_m("hair", dark, roughness=0.72)}
spike_top = cone(0.072, 0.01, 0.20, segs=8) | rot(-24, 0, 0) | move(0, 0.04, 1.72) | {_m("spk_t", dark, roughness=0.72)}
spike_side = cone(0.065, 0.01, 0.18, segs=8) | rot(-18, 42, 0) | move(0.15, 0.03, 1.66) | mirror(x) | {_m("spk_s", dark, roughness=0.72)}
spike_back = cone(0.07, 0.01, 0.18, segs=8) | rot(-58, 0, 0) | move(0, 0.18, 1.58) | {_m("spk_b", dark, roughness=0.72)}
# Visor cap
visor_band = pipe(0.174, 0.148, 0.075, segs=18, z0=1.55) | {_m("v_white", white, roughness=0.45)}
visor_brim = box(0.24, 0.18, 0.028) | rot(14, 0, 0) | move(0, -0.185, 1.555) | {_m("v_red", red, roughness=0.42)}
visor_emblem = sphere(0.042) | scale(1.2, 0.45, 0.95) | move(0, -0.168, 1.592) | {_m("v_navy", navy, roughness=0.35)}
""" + _eyes(0.065, -0.152, 1.495, r=0.032, iris="#1E293B")


def _arch_insect(name: str, p: str, s: str, a: str, sc: float = 1.0, evo: int = 0) -> str:
    wing_part = ""
    if evo >= 1:
        wing_part = f'wings = box({0.38 * sc:.3f}, {0.06 * sc:.3f}, {0.26 * sc:.3f}) | rot(14, -22, 16) | move({0.26 * sc:.3f}, {0.04 * sc:.3f}, {0.52 * sc:.3f}) | mirror(x) | {_m("wing", a, roughness=0.25, emissive=a, emission=0.8)}'
    return _creature_header(name) + f"""
seg_back = sphere({0.20 * sc:.3f}) | scale(0.95, 1.32, 0.90) | move(0, {0.20 * sc:.3f}, {0.28 * sc:.3f}) | {_m("s", s, roughness=0.5)}
seg_mid = sphere({0.18 * sc:.3f}) | scale(0.92, 1.05, 0.95) | move(0, {-0.02 * sc:.3f}, {0.32 * sc:.3f}) | {_m("p", p, roughness=0.45, clearcoat=0.4)}
legs = cyl({0.028 * sc:.3f}, {0.22 * sc:.3f}, segs=8, z0=0) | rot(0, 22, 0) | move({0.18 * sc:.3f}, {-0.04 * sc:.3f}, 0) | mirror(x) | {_m("leg", s, roughness=0.6)}
legs_b = cyl({0.028 * sc:.3f}, {0.22 * sc:.3f}, segs=8, z0=0) | rot(0, 22, 0) | move({0.19 * sc:.3f}, {0.16 * sc:.3f}, 0) | mirror(x) | {_m("legb", s, roughness=0.6)}
head = sphere({0.17 * sc:.3f}) | scale(1.06, 0.94, 0.94) | move(0, {-0.22 * sc:.3f}, {0.42 * sc:.3f}) | {_m("p", p, roughness=0.42)}
ant = tube([({0.08 * sc:.3f}, {-0.24 * sc:.3f}, {0.54 * sc:.3f}), ({0.16 * sc:.3f}, {-0.32 * sc:.3f}, {0.70 * sc:.3f}), ({0.22 * sc:.3f}, {-0.30 * sc:.3f}, {0.82 * sc:.3f})], r=[{0.022 * sc:.3f}, {0.016 * sc:.3f}, {0.008 * sc:.3f}], segs=8) | mirror(x) | {_m("a", a, roughness=0.25, emissive=a, emission=1.1)}
mandibles = cone({0.04 * sc:.3f}, {0.008 * sc:.3f}, {0.14 * sc:.3f}, segs=6) | rot(-82, 0, 22) | move({0.09 * sc:.3f}, {-0.36 * sc:.3f}, {0.34 * sc:.3f}) | mirror(x) | {_m("mand", s, roughness=0.35)}
{wing_part}
""" + _eyes(0.085 * sc, -0.36 * sc, 0.44 * sc, r=0.044 * sc, iris=a, emissive_iris=True)


def _arch_spirit(name: str, p: str, s: str, a: str, sc: float = 1.0, halo: bool = True, horns: bool = False) -> str:
    halo_part = f'halo = torus({0.34 * sc:.3f}, {0.032 * sc:.3f}, segs=20) | rot(76, 0, 0) | move(0, {0.14 * sc:.3f}, {0.98 * sc:.3f}) | {_m("halo", a, roughness=0.14, emissive=a, emission=2.2)}' if halo else ""
    horn_part = f'horns = cone({0.065 * sc:.3f}, {0.01 * sc:.3f}, {0.32 * sc:.3f}, segs=8) | rot(-16, 28, 0) | move({0.18 * sc:.3f}, 0, {1.12 * sc:.3f}) | mirror(x) | {_m("horn", a, roughness=0.2, emissive=a, emission=1.2)}' if horns else ""
    return _creature_header(name) + f"""
cloak = cone({0.34 * sc:.3f}, {0.16 * sc:.3f}, {0.68 * sc:.3f}, segs=14, z0={0.10 * sc:.3f}) | {_m("s", s, roughness=0.52, emissive=p, emission=0.28)}
core = sphere({0.12 * sc:.3f}) | move(0, {-0.18 * sc:.3f}, {0.54 * sc:.3f}) | {_m("core", a, roughness=0.12, emissive=a, emission=2.6)}
wisps = cone({0.09 * sc:.3f}, {0.01 * sc:.3f}, {0.34 * sc:.3f}, segs=8) | rot(18, 42, 0) | move({0.34 * sc:.3f}, 0, {0.62 * sc:.3f}) | mirror(x) | {_m("p", p, roughness=0.35, emissive=p, emission=0.9)}
head = sphere({0.25 * sc:.3f}) | move(0, {-0.02 * sc:.3f}, {0.86 * sc:.3f}) | {_m("p", p, roughness=0.35, emissive=p, emission=0.35)}
hood = cone({0.28 * sc:.3f}, {0.04 * sc:.3f}, {0.28 * sc:.3f}, segs=12) | rot(-18, 0, 0) | move(0, {0.06 * sc:.3f}, {1.06 * sc:.3f}) | {_m("s", s, roughness=0.45)}
{halo_part}
{horn_part}
""" + _eyes(0.095 * sc, -0.24 * sc, 0.88 * sc, r=0.05 * sc, iris=a, emissive_iris=True)


def _arch_avian(name: str, p: str, s: str, a: str, sc: float = 1.0, moth: bool = False) -> str:
    if moth:
        wings = f"""
wing_u = box({0.68 * sc:.3f}, {0.05 * sc:.3f}, {0.42 * sc:.3f}) | rot(12, -24, 14) | move({0.52 * sc:.3f}, {0.08 * sc:.3f}, {0.88 * sc:.3f}) | mirror(x) | {_m("wu", s, roughness=0.32, emissive=p, emission=0.5)}
wing_d = box({0.48 * sc:.3f}, {0.05 * sc:.3f}, {0.30 * sc:.3f}) | rot(12, 18, 14) | move({0.40 * sc:.3f}, {0.10 * sc:.3f}, {0.58 * sc:.3f}) | mirror(x) | {_m("wd", a, roughness=0.22, emissive=a, emission=1.2)}
"""
    else:
        wings = f"""
wing_u = box({0.78 * sc:.3f}, {0.09 * sc:.3f}, {0.32 * sc:.3f}) | rot(14, -28, 14) | move({0.62 * sc:.3f}, {0.08 * sc:.3f}, {0.92 * sc:.3f}) | mirror(x) | {_m("wu", p, roughness=0.36, emissive=a, emission=0.55)}
wing_tip = box({0.42 * sc:.3f}, {0.06 * sc:.3f}, {0.16 * sc:.3f}) | rot(14, -38, 16) | move({1.02 * sc:.3f}, {0.14 * sc:.3f}, {1.08 * sc:.3f}) | mirror(x) | {_m("wt", a, roughness=0.22, emissive=a, emission=1.2)}
"""
    return _creature_header(name) + f"""
legs = cyl({0.042 * sc:.3f}, {0.32 * sc:.3f}, segs=8, z0=0) | move({0.14 * sc:.3f}, 0, 0) | mirror(x) | {_m("leg", a, roughness=0.45)}
body = sphere({0.28 * sc:.3f}) | scale(0.92, 1.05, 1.25) | move(0, 0, {0.66 * sc:.3f}) | {_m("p", p, roughness=0.42)}
chest = sphere({0.22 * sc:.3f}) | scale(0.88, 0.65, 1.05) | move(0, {-0.15 * sc:.3f}, {0.68 * sc:.3f}) | {_m("s", s, roughness=0.45)}
head = sphere({0.20 * sc:.3f}) | move(0, {-0.08 * sc:.3f}, {1.08 * sc:.3f}) | {_m("p", p, roughness=0.4)}
beak = cone({0.068 * sc:.3f}, {0.01 * sc:.3f}, {0.18 * sc:.3f}, segs=8) | rot(-96, 0, 0) | move(0, {-0.28 * sc:.3f}, {1.05 * sc:.3f}) | {_m("beak", a, roughness=0.28)}
crest = cone({0.075 * sc:.3f}, {0.01 * sc:.3f}, {0.28 * sc:.3f}, segs=8) | rot(-24, 0, 0) | move(0, {0.02 * sc:.3f}, {1.30 * sc:.3f}) | {_m("crest", a, roughness=0.2, emissive=a, emission=1.4)}
tail = cone({0.14 * sc:.3f}, {0.02 * sc:.3f}, {0.52 * sc:.3f}, segs=8) | rot(128, 0, 0) | move(0, {0.36 * sc:.3f}, {0.42 * sc:.3f}) | {_m("tail", s, roughness=0.42)}
{wings}
""" + _eyes(0.088 * sc, -0.25 * sc, 1.10 * sc, r=0.042 * sc, iris=a, emissive_iris=True)


def _arch_biped(name: str, p: str, s: str, a: str, sc: float = 1.0, sword: bool = False) -> str:
    wpn = f'blade = box({0.08 * sc:.3f}, {0.03 * sc:.3f}, {0.96 * sc:.3f}) | rot(26, -8, 12) | move({0.52 * sc:.3f}, {-0.46 * sc:.3f}, {1.12 * sc:.3f}) | {_m("blade", a, metallic=0.65, roughness=0.2, emissive=a, emission=1.1)}' if sword else ""
    return _creature_header(name) + f"""
legs = cyl({0.11 * sc:.3f}, {0.54 * sc:.3f}, segs=12, z0={0.06 * sc:.3f}) | move({0.19 * sc:.3f}, 0, 0) | mirror(x) | {_m("s", s, metallic=0.45, roughness=0.4)}
feet = box({0.18 * sc:.3f}, {0.26 * sc:.3f}, {0.10 * sc:.3f}, z0=0) | move({0.19 * sc:.3f}, {-0.05 * sc:.3f}, 0) | mirror(x) | {_m("a", a, metallic=0.55, roughness=0.32)}
torso = cone({0.30 * sc:.3f}, {0.24 * sc:.3f}, {0.62 * sc:.3f}, segs=14, z0={0.56 * sc:.3f}) | scale(1.05, 0.80, 1.0) | {_m("p", p, metallic=0.32, roughness=0.38)}
chest = box({0.34 * sc:.3f}, {0.14 * sc:.3f}, {0.30 * sc:.3f}) | move(0, {-0.16 * sc:.3f}, {0.92 * sc:.3f}) | {_m("a", a, metallic=0.62, roughness=0.25, emissive=a, emission=0.4)}
pauldrons = sphere({0.16 * sc:.3f}) | move({0.34 * sc:.3f}, 0, {1.12 * sc:.3f}) | mirror(x) | {_m("s", s, metallic=0.55, roughness=0.32)}
arms = tube([({0.34 * sc:.3f}, 0, {1.06 * sc:.3f}), ({0.42 * sc:.3f}, {-0.08 * sc:.3f}, {0.72 * sc:.3f})], r=[{0.085 * sc:.3f}, {0.065 * sc:.3f}], segs=10) | mirror(x) | {_m("p", p, roughness=0.42)}
head = sphere({0.22 * sc:.3f}) | move(0, {-0.02 * sc:.3f}, {1.34 * sc:.3f}) | {_m("p", p, roughness=0.38)}
crest = cone({0.09 * sc:.3f}, {0.01 * sc:.3f}, {0.34 * sc:.3f}, segs=8) | rot(-16, 0, 0) | move(0, {0.02 * sc:.3f}, {1.60 * sc:.3f}) | {_m("crest", a, metallic=0.5, roughness=0.2, emissive=a, emission=1.1)}
cape = cone({0.46 * sc:.3f}, {0.26 * sc:.3f}, {0.88 * sc:.3f}, segs=12, z0={0.22 * sc:.3f}) | scale(1.12, 0.44, 1.0) | move(0, {0.22 * sc:.3f}, {0.14 * sc:.3f}) | {_m("cape", s, roughness=0.62)}
{wpn}
""" + _eyes(0.088 * sc, -0.22 * sc, 1.35 * sc, r=0.042 * sc, iris=a, emissive_iris=True)


def _arch_quadruped(name: str, p: str, s: str, a: str, sc: float = 1.0, horned: bool = False) -> str:
    horns = f'horns = tube([({0.10 * sc:.3f}, {-0.24 * sc:.3f}, {0.78 * sc:.3f}), ({0.16 * sc:.3f}, {-0.18 * sc:.3f}, {0.96 * sc:.3f})], r=[{0.036 * sc:.3f}, {0.01 * sc:.3f}], segs=8) | mirror(x) | {_m("horn", a, roughness=0.25, emissive=a, emission=0.8)}' if horned else ""
    return _creature_header(name) + f"""
body = sphere({0.24 * sc:.3f}) | scale(0.92, 1.48, 0.88) | move(0, {0.04 * sc:.3f}, {0.42 * sc:.3f}) | {_m("p", p, roughness=0.5)}
ruff = sphere({0.19 * sc:.3f}) | scale(1.12, 0.82, 0.96) | move(0, {-0.20 * sc:.3f}, {0.46 * sc:.3f}) | {_m("a", a, roughness=0.42)}
f_leg = tube([({0.14 * sc:.3f}, {-0.18 * sc:.3f}, {0.40 * sc:.3f}), ({0.14 * sc:.3f}, {-0.22 * sc:.3f}, {0.06 * sc:.3f})], r=[{0.072 * sc:.3f}, {0.046 * sc:.3f}], segs=10) | mirror(x) | {_m("s", s, roughness=0.55)}
b_leg = tube([({0.15 * sc:.3f}, {0.24 * sc:.3f}, {0.42 * sc:.3f}), ({0.15 * sc:.3f}, {0.22 * sc:.3f}, {0.06 * sc:.3f})], r=[{0.08 * sc:.3f}, {0.048 * sc:.3f}], segs=10) | mirror(x) | {_m("s2", s, roughness=0.55)}
paws = sphere({0.058 * sc:.3f}) | scale(1.0, 1.35, 0.65) | move({0.14 * sc:.3f}, {-0.24 * sc:.3f}, {0.036 * sc:.3f}) | mirror(x) | {_m("pw", s, roughness=0.6)}
bpaws = sphere({0.06 * sc:.3f}) | scale(1.0, 1.35, 0.65) | move({0.15 * sc:.3f}, {0.20 * sc:.3f}, {0.036 * sc:.3f}) | mirror(x) | {_m("bpw", s, roughness=0.6)}
head = sphere({0.21 * sc:.3f}) | scale(1.04, 0.98, 0.94) | move(0, {-0.26 * sc:.3f}, {0.68 * sc:.3f}) | {_m("p", p, roughness=0.48)}
snout = sphere({0.10 * sc:.3f}) | scale(1.0, 1.32, 0.72) | move(0, {-0.43 * sc:.3f}, {0.62 * sc:.3f}) | {_m("sn", a, roughness=0.55)}
nose = sphere({0.03 * sc:.3f}) | move(0, {-0.54 * sc:.3f}, {0.64 * sc:.3f}) | {_m("ns", "#18181B", roughness=0.2)}
ears = cone({0.075 * sc:.3f}, {0.01 * sc:.3f}, {0.26 * sc:.3f}, segs=8) | rot(8, 22, 0) | move({0.15 * sc:.3f}, {-0.22 * sc:.3f}, {0.88 * sc:.3f}) | mirror(x) | {_m("ear", s, roughness=0.55)}
tail = tube([(0, {0.30 * sc:.3f}, {0.42 * sc:.3f}), (0, {0.56 * sc:.3f}, {0.58 * sc:.3f}), (0, {0.62 * sc:.3f}, {0.82 * sc:.3f})], r=[{0.08 * sc:.3f}, {0.10 * sc:.3f}, {0.02 * sc:.3f}], segs=10) | {_m("tl", a, roughness=0.32, emissive=a, emission=0.45)}
{horns}
""" + _eyes(0.095 * sc, -0.43 * sc, 0.71 * sc, r=0.044 * sc, iris=a, emissive_iris=True)


def _arch_construct(name: str, p: str, s: str, a: str, sc: float = 1.0) -> str:
    return _creature_header(name) + f"""
legs = box({0.30 * sc:.3f}, {0.34 * sc:.3f}, {0.56 * sc:.3f}, z0=0) | move({0.30 * sc:.3f}, 0, 0) | mirror(x) | {_m("s", s, metallic=0.68, roughness=0.42)}
torso = icosphere({0.56 * sc:.3f}, subdiv=1) | scale(1.08, 0.85, 1.05) | move(0, 0, {0.98 * sc:.3f}) | {_m("p", p, metallic=0.45, roughness=0.62)}
core = icosphere({0.22 * sc:.3f}, subdiv=1) | move(0, {-0.40 * sc:.3f}, {1.02 * sc:.3f}) | {_m("a", a, roughness=0.14, emissive=a, emission=2.6)}
shoulders = box({0.36 * sc:.3f}, {0.46 * sc:.3f}, {0.38 * sc:.3f}) | move({0.62 * sc:.3f}, 0, {1.28 * sc:.3f}) | mirror(x) | {_m("s", s, metallic=0.72, roughness=0.38)}
arms = box({0.26 * sc:.3f}, {0.28 * sc:.3f}, {0.72 * sc:.3f}) | move({0.66 * sc:.3f}, {-0.08 * sc:.3f}, {0.76 * sc:.3f}) | mirror(x) | {_m("p", p, roughness=0.58)}
head = box({0.42 * sc:.3f}, {0.38 * sc:.3f}, {0.36 * sc:.3f}, z0={1.42 * sc:.3f}) | {_m("s", s, metallic=0.68, roughness=0.38)}
horns = cone({0.10 * sc:.3f}, {0.015 * sc:.3f}, {0.34 * sc:.3f}, segs=6) | move({0.22 * sc:.3f}, 0, {1.88 * sc:.3f}) | mirror(x) | {_m("a", a, metallic=0.7, roughness=0.22, emissive=a, emission=0.9)}
""" + _eyes(0.11 * sc, -0.20 * sc, 1.60 * sc, r=0.048 * sc, iris=a, emissive_iris=True)


def _arch_serpent(name: str, p: str, s: str, a: str, sc: float = 1.0, winged: bool = True) -> str:
    wings = f'wings = box({0.78 * sc:.3f}, {0.08 * sc:.3f}, {0.42 * sc:.3f}) | rot(16, -24, 14) | move({0.58 * sc:.3f}, {0.08 * sc:.3f}, {1.26 * sc:.3f}) | mirror(x) | {_m("wing", a, roughness=0.24, emissive=a, emission=0.9)}' if winged else ""
    return _creature_header(name) + f"""
coil = torus({0.48 * sc:.3f}, {0.16 * sc:.3f}, segs=20) | move(0, {0.06 * sc:.3f}, {0.16 * sc:.3f}) | {_m("s", s, roughness=0.42, metallic=0.25)}
body = tube([(0, {0.28 * sc:.3f}, {0.22 * sc:.3f}), (0, {0.06 * sc:.3f}, {0.64 * sc:.3f}), (0, {-0.14 * sc:.3f}, {1.12 * sc:.3f}), (0, {-0.26 * sc:.3f}, {1.52 * sc:.3f})], r=[{0.22 * sc:.3f}, {0.24 * sc:.3f}, {0.20 * sc:.3f}, {0.18 * sc:.3f}], segs=12) | {_m("p", p, roughness=0.36, metallic=0.22)}
fin = box({0.04 * sc:.3f}, {0.26 * sc:.3f}, {0.58 * sc:.3f}) | rot(16, 0, 0) | move(0, {0.10 * sc:.3f}, {1.06 * sc:.3f}) | {_m("fin", a, roughness=0.2, emissive=a, emission=1.1)}
head = sphere({0.25 * sc:.3f}) | scale(0.92, 1.24, 0.90) | move(0, {-0.34 * sc:.3f}, {1.62 * sc:.3f}) | {_m("p", p, roughness=0.34)}
snout = cone({0.14 * sc:.3f}, {0.055 * sc:.3f}, {0.32 * sc:.3f}, segs=8) | rot(-92, 0, 0) | move(0, {-0.62 * sc:.3f}, {1.56 * sc:.3f}) | {_m("s", s, roughness=0.38)}
horns = tube([({0.12 * sc:.3f}, {-0.28 * sc:.3f}, {1.78 * sc:.3f}), ({0.24 * sc:.3f}, {-0.12 * sc:.3f}, {2.04 * sc:.3f})], r=[{0.048 * sc:.3f}, {0.01 * sc:.3f}], segs=8) | mirror(x) | {_m("horn", a, roughness=0.2, emissive=a, emission=1.2)}
{wings}
""" + _eyes(0.11 * sc, -0.54 * sc, 1.66 * sc, r=0.046 * sc, iris=a, emissive_iris=True)


CREATURES: Dict[str, Tuple[callable, float]] = {
    # Original 22
    "sproutling": (build_sproutling, 0.52),
    "brierknave": (build_brierknave, 0.78),
    "sylvanlord": (build_sylvanlord, 1.08),
    "cindercub": (build_cindercub, 0.48),
    "pyrehound": (build_pyrehound, 0.72),
    "solarmonarch": (build_solarmonarch, 1.02),
    "droplett": (build_droplett, 0.48),
    "crestknight": (build_crestknight, 0.78),
    "tidewarden": (build_tidewarden, 1.12),
    "voltpip": (build_voltpip, 0.42),
    "sparklynx": (build_sparklynx, 0.68),
    "pebblo": (build_pebblo, 0.42),
    "bastionite": (build_bastionite, 1.08),
    "gustwing": (build_gustwing, 0.42),
    "galehawk": (build_galehawk, 1.08),
    "thornmaiden": (build_thornmaiden, 0.85),
    "magmacore": (build_magmacore, 1.02),
    "glacialis": (build_glacialis, 0.96),
    "stormwyrm": (build_stormwyrm, 1.28),
    "ironcoloss": (build_ironcoloss, 1.22),
    "astralseraph": (build_astralseraph, 1.16),
    "eclipsesovereign": (build_eclipsesovereign, 1.82),
    # Wave 3: 28 new species (#23-#50)
    "grubmite": (lambda: _arch_insect("grubmite", "#84CC16", "#581C87", "#E879F9", 0.72, 0), 0.36),
    "toxispawn": (lambda: _arch_insect("toxispawn", "#A3E635", "#6B21A8", "#F0ABFC", 0.96, 1), 0.48),
    "venomonarch": (lambda: _arch_avian("venomonarch", "#65A30D", "#7E22CE", "#FDE047", 1.15, moth=True), 0.86),
    "wisplet": (lambda: _arch_spirit("wisplet", "#A78BFA", "#312E81", "#F472B6", 0.68, halo=False), 0.56),
    "duskveil": (lambda: _arch_spirit("duskveil", "#7C3AED", "#18181B", "#38BDF8", 0.95, halo=True), 0.76),
    "reaperwraith": (lambda: _arch_spirit("reaperwraith", "#6D28D9", "#09090B", "#EC4899", 1.22, halo=True, horns=True), 0.98),
    "lunapix": (lambda: _arch_spirit("lunapix", "#F9A8D4", "#701A75", "#FEF08A", 0.66, halo=True), 0.56),
    "starfey": (lambda: _arch_avian("starfey", "#F472B6", "#5B21B6", "#7DD3FC", 0.82), 0.68),
    "oraclefey": (lambda: _arch_biped("oraclefey", "#EC4899", "#4C1D95", "#FEF08A", 1.02, sword=False), 0.88),
    "claypup": (lambda: _arch_quadruped("claypup", "#D97706", "#78350F", "#FDE68A", 0.74), 0.48),
    "sandbrawler": (lambda: _arch_biped("sandbrawler", "#B45309", "#451A03", "#F59E0B", 0.94), 0.78),
    "quakewarden": (lambda: _arch_construct("quakewarden", "#92400E", "#1C1917", "#FBBF24", 1.18), 1.10),
    "rimekit": (lambda: _arch_quadruped("rimekit", "#BAE6FD", "#1E3A8A", "#FFFFFF", 0.70), 0.46),
    "frostfang": (lambda: _arch_quadruped("frostfang", "#38BDF8", "#334155", "#E0F2FE", 0.98, horned=True), 0.66),
    "cryoknight": (lambda: _arch_biped("cryoknight", "#7DD3FC", "#1E293B", "#FFFFFF", 1.10, sword=True), 0.96),
    "drakember": (lambda: _arch_quadruped("drakember", "#FB923C", "#7F1D1D", "#FDE047", 0.78, horned=True), 0.52),
    "cinderwyrm": (lambda: _arch_serpent("cinderwyrm", "#F97316", "#991B1B", "#FACC15", 0.92, winged=False), 0.92),
    "pyrodragon": (lambda: _arch_serpent("pyrodragon", "#DC2626", "#450A0A", "#FEF08A", 1.18, winged=True), 1.14),
    "kelpling": (lambda: _arch_serpent("kelpling", "#2DD4BF", "#065F46", "#F9A8D4", 0.72, winged=False), 0.72),
    "lotusleviathan": (lambda: _arch_serpent("lotusleviathan", "#14B8A6", "#14532D", "#F472B6", 1.14, winged=True), 1.12),
    "fulgurite": (lambda: _arch_construct("fulgurite", "#A8A29E", "#EAB308", "#38BDF8", 0.76), 0.72),
    "voltgolem": (lambda: _arch_construct("voltgolem", "#78716C", "#FACC15", "#60A5FA", 1.12), 1.06),
    "fluffkin": (lambda: _arch_quadruped("fluffkin", "#FEF3C7", "#92400E", "#F472B6", 0.68), 0.44),
    "sagepaca": (lambda: _arch_quadruped("sagepaca", "#FDE68A", "#7E22CE", "#38BDF8", 0.96, horned=True), 0.64),
    "smoglet": (lambda: _arch_spirit("smoglet", "#C084FC", "#3F3F46", "#4ADE80", 0.70, halo=False), 0.56),
    "blightwisp": (lambda: _arch_spirit("blightwisp", "#9333EA", "#18181B", "#84CC16", 1.02, halo=True, horns=True), 0.84),
    "phoenixal": (lambda: _arch_avian("phoenixal", "#F59E0B", "#B91C1C", "#FEF08A", 1.12), 0.92),
    "dreadknight": (lambda: _arch_biped("dreadknight", "#334155", "#7C2D12", "#F43F5E", 1.12, sword=True), 0.96),
}

def build_prof_alder() -> str:
    # ~1.85m tall, Y-up in GLB, grounded at Y=0, facing +Z (-Y in Bob).
    skin = "#F1C29B"
    coat = "#F8FAFC"
    navy = "#1E3A5F"
    tie = "#DC2626"
    slate = "#334155"
    shoes = "#5C3A21"
    hair = "#CBD5E1"
    gold = "#D4AF37"
    cyan = "#38BDF8"
    return _creature_header("prof_alder") + f"""
# Brown leather shoes & dark slate trousers
shoe_base = box(0.13, 0.24, 0.065, z0=0.0) | move(0.11, -0.04, 0) | mirror(x) | {_m("shoes", shoes, roughness=0.45)}
trousers = cyl(0.088, 0.72, segs=12, z0=0.055) | move(0.11, 0, 0) | mirror(x) | {_m("pants", slate, roughness=0.68)}
pelvis = box(0.38, 0.24, 0.16, z0=0.72) | {_m("pelvis", slate, roughness=0.68)}
# Flowing white lab coat over navy sweater vest & crimson tie
vest = box(0.35, 0.23, 0.56, z0=0.84) | {_m("vest", navy, roughness=0.62)}
shirt_v = box(0.13, 0.242, 0.22, z0=1.18) | {_m("shirt_v", coat, roughness=0.55)}
tie_part = box(0.055, 0.252, 0.34, z0=1.02) | {_m("tie", tie, roughness=0.45)}
coat_back = box(0.46, 0.18, 0.92, z0=0.50) | move(0, 0.06, 0) | {_m("coat_b", coat, roughness=0.52)}
coat_side = box(0.15, 0.26, 0.90, z0=0.50) | move(0.165, -0.01, 0) | mirror(x) | {_m("coat_s", coat, roughness=0.52)}
coat_collar = pipe(0.145, 0.095, 0.09, segs=14, z0=1.36) | {_m("coat_c", coat, roughness=0.5)}
# Sleeves, hands & cyan-glowing research tablet in left hand (+X)
shoulders = sphere(0.105) | move(0.28, 0, 1.32) | mirror(x) | {_m("shldr", coat, roughness=0.52)}
arm_r = tube([(-0.28, 0, 1.32), (-0.34, -0.02, 1.06), (-0.33, -0.06, 0.86)], r=[0.082, 0.070, 0.058], segs=10) | {_m("arm_r", coat, roughness=0.52)}
hand_r = sphere(0.054) | move(-0.33, -0.07, 0.82) | {_m("hand_r", skin, roughness=0.62)}
arm_l = tube([(0.28, 0, 1.32), (0.33, -0.10, 1.08), (0.28, -0.26, 0.98)], r=[0.082, 0.070, 0.058], segs=10) | {_m("arm_l", coat, roughness=0.52)}
hand_l = sphere(0.054) | move(0.27, -0.29, 0.98) | {_m("hand_l", skin, roughness=0.62)}
tablet_frame = box(0.24, 0.028, 0.30) | rot(-28, -12, 14) | move(0.28, -0.34, 1.06) | {_m("tab_f", slate, metallic=0.72, roughness=0.28)}
tablet_screen = box(0.20, 0.032, 0.25) | rot(-28, -12, 14) | move(0.28, -0.345, 1.06) | {_m("tab_s", cyan, roughness=0.12, emissive=cyan, emission=1.6)}
# Sculpted head, ears, silver-grey swept hair, beard & round gold-rimmed glasses
neck = cyl(0.068, 0.11, segs=10, z0=1.38) | {_m("neck", skin, roughness=0.62)}
head = sphere(0.18) | scale(0.95, 0.96, 1.06) | move(0, -0.01, 1.61) | {_m("head", skin, roughness=0.58)}
ears = sphere(0.042) | scale(0.55, 0.8, 1.0) | move(0.175, 0.01, 1.60) | mirror(x) | {_m("ears", skin, roughness=0.62)}
hair_top = sphere(0.19) | scale(1.06, 1.08, 0.78) | move(0, 0.03, 1.72) | {_m("hair", hair, roughness=0.68)}
hair_back = box(0.32, 0.16, 0.20) | move(0, 0.12, 1.64) | {_m("hair_b", hair, roughness=0.68)}
hair_sweep = cone(0.09, 0.02, 0.24, segs=8) | rot(-48, 0, 0) | move(0, 0.05, 1.82) | {_m("hair_sw", hair, roughness=0.68)}
beard = sphere(0.125) | scale(1.12, 0.72, 0.78) | move(0, -0.08, 1.48) | {_m("beard", hair, roughness=0.72)}
mustache = box(0.16, 0.055, 0.036) | move(0, -0.172, 1.545) | {_m("stache", hair, roughness=0.72)}
glasses_l = torus(0.050, 0.008, segs=16) | rot(90, 0, 0) | move(0.068, -0.188, 1.622) | mirror(x) | {_m("glass", gold, metallic=0.9, roughness=0.18)}
glasses_bridge = box(0.042, 0.012, 0.012) | move(0, -0.19, 1.625) | {_m("g_br", gold, metallic=0.9, roughness=0.18)}
""" + _eyes(0.068, -0.168, 1.622, r=0.030, iris="#1E293B")


def build_mom() -> str:
    # ~1.68m tall, Y-up in GLB, grounded at Y=0, facing +Z (-Y in Bob).
    skin = "#F6C89F"
    coral = "#E16B6B"
    cream = "#FEF3C7"
    teal = "#0F766E"
    shoes = "#6D4C3D"
    hair = "#6B3E26"
    return _creature_header("mom") + f"""
# Soft brown flats & legs
flats = box(0.115, 0.21, 0.058, z0=0.0) | move(0.095, -0.03, 0) | mirror(x) | {_m("flats", shoes, roughness=0.58)}
legs = tube([(0.095, 0, 0.055), (0.095, 0, 0.50)], r=[0.046, 0.060], segs=10) | mirror(x) | {_m("legs", skin, roughness=0.62)}
# Teal skirt / apron & cream blouse under warm coral-rose cardigan
skirt = cone(0.30, 0.19, 0.48, segs=16, z0=0.44) | scale(1.06, 0.90, 1.0) | {_m("skirt", teal, roughness=0.65)}
apron = box(0.24, 0.04, 0.36, z0=0.50) | move(0, -0.22, 0) | {_m("apron", cream, roughness=0.68)}
blouse = box(0.30, 0.20, 0.42, z0=0.88) | {_m("blouse", cream, roughness=0.6)}
cardigan_back = box(0.36, 0.16, 0.44, z0=0.87) | move(0, 0.04, 0) | {_m("card_b", coral, roughness=0.62)}
cardigan_side = box(0.11, 0.22, 0.44, z0=0.87) | move(0.14, -0.01, 0) | mirror(x) | {_m("card_s", coral, roughness=0.62)}
# Welcoming open-arm pose
shoulders = sphere(0.088) | move(0.23, 0, 1.24) | mirror(x) | {_m("shldr", coral, roughness=0.6)}
arms = tube([(0.23, 0, 1.24), (0.35, -0.08, 1.04), (0.42, -0.20, 0.90)], r=[0.068, 0.054, 0.044], segs=10) | mirror(x) | {_m("arms", coral, roughness=0.6)}
hands = sphere(0.048) | move(0.43, -0.22, 0.88) | mirror(x) | {_m("hands", skin, roughness=0.62)}
# Head, warm chestnut shoulder-length hair w/ bangs & side curls
neck = cyl(0.058, 0.09, segs=10, z0=1.28) | {_m("neck", skin, roughness=0.62)}
head = sphere(0.165) | scale(0.95, 0.94, 1.02) | move(0, -0.01, 1.48) | {_m("head", skin, roughness=0.58)}
hair_crown = sphere(0.178) | scale(1.06, 1.04, 0.92) | move(0, 0.03, 1.54) | {_m("hair_c", hair, roughness=0.64)}
hair_back = box(0.32, 0.14, 0.34, z0=1.22) | move(0, 0.10, 0) | {_m("hair_b", hair, roughness=0.66)}
hair_sides = tube([(0.16, 0.01, 1.52), (0.19, -0.01, 1.36), (0.17, -0.03, 1.24)], r=[0.058, 0.056, 0.048], segs=10) | mirror(x) | {_m("hair_s", hair, roughness=0.64)}
bangs = sphere(0.145) | scale(1.08, 0.45, 0.32) | move(0, -0.105, 1.59) | {_m("bangs", hair, roughness=0.64)}
""" + _eyes(0.065, -0.152, 1.485, r=0.032, iris="#451A03")


PROPS: Dict[str, callable] = {
    "stadium_arena": build_stadium_arena,
    "gym_arch": build_gym_arch,
    "pine_tree": build_pine_tree,
    "rock_cluster": build_rock_cluster,
    "power_spot_crystal": build_power_spot_crystal,
    "heal_beacon": build_heal_beacon,
    "village_house": build_village_house,
    "capture_orb": build_capture_orb,
    "crown_monument": build_crown_monument,
    "player_trainer": build_player_trainer,
    "prof_alder": build_prof_alder,
    "mom": build_mom,
}


def run_bob(args: List[str]) -> subprocess.CompletedProcess:
    return subprocess.run([BOB_BIN, *args], capture_output=True, text=True)


def export_model(pipe_src: str, out_glb: str, name: str, portrait_png: str | None = None,
                 portrait_focus_z: float = 0.8) -> None:
    with tempfile.NamedTemporaryFile("w", suffix=".pipe", delete=False) as tf:
        tf.write(pipe_src)
        pipe_path = tf.name
    try:
        res = run_bob(["eval", "-q", "--scene", "--out", out_glb, pipe_path])
        if res.returncode != 0 or not os.path.exists(out_glb):
            raise RuntimeError(f"GLB export failed for {name}:\n{res.stdout}\n{res.stderr}")
        if portrait_png:
            # Render clean square portrait facing the front (-Y) at slight 3/4 angle
            dist = max(1.6, portrait_focus_z * 3.15)
            cam_src = pipe_src + f"""
world(top="#0F172A", horizon="#1E293B", bottom="#0B1120", strength=1.2)
light("sun", dir=(-0.45, 0.72, -0.52), power=3.2)
light("point", at=(1.8, -2.2, {portrait_focus_z + 1.2:.2f}), color="#38BDF8", power=28.0)
light("point", at=(-2.0, 1.4, {portrait_focus_z + 1.0:.2f}), color="#F472B6", power=22.0)
camera(({dist * 0.42:.2f}, {-dist:.2f}, {portrait_focus_z + dist * 0.24:.2f}), (0, 0, {portrait_focus_z:.2f}), fov=36)
render(size=(256, 256), spp=8, ground=false, transparent=false, tonemap="aces")
"""
            with tempfile.NamedTemporaryFile("w", suffix=".pipe", delete=False) as pf:
                pf.write(cam_src)
                p_pipe = pf.name
            try:
                pres = run_bob(["eval", "-q", "--fast", "--size", "256x256", "--render", portrait_png, p_pipe])
                if pres.returncode != 0 or not os.path.exists(portrait_png):
                    raise RuntimeError(f"Portrait render failed for {name}:\n{pres.stdout}\n{pres.stderr}")
            finally:
                os.unlink(p_pipe)
    finally:
        os.unlink(pipe_path)


def main() -> None:
    if not os.path.exists(BOB_BIN):
        sys.exit(f"ERROR: Bob binary not found at {BOB_BIN}")
    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(PORTRAITS_DIR, exist_ok=True)

    print(f"Generating {len(CREATURES)} creatures + portraits...")
    for cid, (builder, focus_z) in CREATURES.items():
        glb = os.path.join(MODELS_DIR, f"{cid}.glb")
        png = os.path.join(PORTRAITS_DIR, f"{cid}.png")
        export_model(builder(), glb, cid, portrait_png=png, portrait_focus_z=focus_z)
        print(f"  [creature] {cid}.glb ({os.path.getsize(glb)} B) + {cid}.png ({os.path.getsize(png)} B)")

    print(f"Generating {len(PROPS)} environment & stadium props...")
    for pid, builder in PROPS.items():
        glb = os.path.join(MODELS_DIR, f"{pid}.glb")
        export_model(builder(), glb, pid)
        print(f"  [prop]     {pid}.glb ({os.path.getsize(glb)} B)")

    print(f"Done: {len(CREATURES) + len(PROPS)} GLBs, {len(CREATURES)} portraits.")


if __name__ == "__main__":
    main()
