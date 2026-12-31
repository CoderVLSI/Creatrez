#!/usr/bin/env python3
"""Wave 4 asset generator for Creatrez.

Generates:
  1. 6 per-tier Capture Orb .glb models + 6 matching 128x128 RGBA icons
  2. 11 Hero NPC stylized human .glb models
  3. 11 Mega + 9 G-Max distinct .glb variants
  4. 18 type icons, 7 item icons, 4 gym badge emblems, and creatrez_app.png/.ico
"""

from __future__ import annotations

import math
import os
import sys
from typing import Dict, List, Tuple

from PIL import Image, ImageDraw

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO_ROOT, "tools"))

import gen_assets as ga  # noqa: E402

ICONS_DIR = os.path.join(REPO_ROOT, "assets", "icons")


def _orb_pipe(name: str, top_c: str, bot_c: str, band_c: str, trim_c: str, core_c: str,
              crest_c: str | None = None, crowned: bool = False) -> str:
    crest = ""
    if crowned:
        crest = f"""
crown_ring = pipe(0.18, 0.13, 0.08, segs=16, z0=0.52) | mat("crown_g", color="{crest_c or trim_c}", metallic=0.9, roughness=0.18, emissive="{crest_c or trim_c}", emission=0.8)
crown_sp = cone(0.045, 0.008, 0.14, segs=6, z0=0.58) | move(0.15, 0, 0) | mirror(x) | mat("crown_sp", color="{crest_c or trim_c}", metallic=0.9, roughness=0.16, emissive="{crest_c or trim_c}", emission=1.1)
"""
    elif crest_c:
        crest = f"""
wing_crest = box(0.32, 0.06, 0.10) | rot(0, -14, 0) | move(0.18, -0.02, 0.44) | mirror(x) | mat("crest", color="{crest_c}", metallic=0.65, roughness=0.22, emissive="{crest_c}", emission=0.9)
"""
    return f"""# Creatrez Capture Orb: {name}
lower = sphere(0.280) | move(0, 0, 0.280) | mat("bot", color="{bot_c}", metallic=0.18, roughness=0.22, clearcoat=0.92)
upper = sphere(0.284) | scale(1.0, 1.0, 0.92) | move(0, 0, 0.302) | mat("top", color="{top_c}", metallic=0.42, roughness=0.18, clearcoat=0.96)
stripe = torus(0.268, 0.022, segs=24) | rot(0, 90, 0) | scale(1.0, 1.04, 0.99) | move(0, 0, 0.314) | mat("stripe", color="{band_c}", metallic=0.72, roughness=0.26)
trim_t = torus(0.285, 0.012, segs=28) | move(0, 0, 0.326) | mat("trim_t", color="{trim_c}", metallic=0.9, roughness=0.2)
trim_b = torus(0.285, 0.012, segs=28) | move(0, 0, 0.270) | mat("trim_b", color="{trim_c}", metallic=0.9, roughness=0.2)
eq_ch = torus(0.282, 0.024, segs=28) | move(0, 0, 0.298) | mat("eq_ch", color="{band_c}", metallic=0.78, roughness=0.26)
eq_gl = torus(0.296, 0.011, segs=28) | move(0, 0, 0.298) | mat("eq_gl", color="{core_c}", roughness=0.08, emissive="{core_c}", emission=3.0)
bezel = cyl(0.106, 0.056, axis=y, segs=6) | move(0, -0.272, 0.298) | mat("bezel", color="{band_c}", metallic=0.84, roughness=0.24)
h_trim = cyl(0.086, 0.064, axis=y, segs=6) | move(0, -0.276, 0.298) | mat("h_trim", color="{trim_c}", metallic=0.9, roughness=0.2)
core = cyl(0.062, 0.072, axis=y, segs=6) | move(0, -0.284, 0.298) | mat("core", color="{core_c}", roughness=0.08, emissive="{core_c}", emission=3.4)
{crest}
"""


ORBS: Dict[str, Tuple[str, str, str, str, str, str | None, bool]] = {
    "aero_ball": ("#0EA5E9", "#F1F5F9", "#0F172A", "#EAB308", "#7DD3FC", None, False),
    "great_orb": ("#2563EB", "#F8FAFC", "#1E293B", "#CBD5E1", "#38BDF8", "#EF4444", False),
    "ultra_orb": ("#18181B", "#F4F4F5", "#09090B", "#FACC15", "#FDE047", "#FACC15", False),
    "dusk_orb": ("#065F46", "#1F2937", "#0F172A", "#A855F7", "#C084FC", None, False),
    "den_orb": ("#BE123C", "#1E1B2E", "#09090B", "#EC4899", "#F472B6", "#A855F7", False),
    "master_crown": ("#6D28D9", "#F8FAFC", "#1E1B4B", "#FBBF24", "#F472B6", "#FDE047", True),
}


def _human_npc(name: str, height: float, skin: str, jacket: str, inner: str,
               accent: str, pants: str, shoes: str, hair: str,
               cape: bool = False, crown: bool = False, glasses: bool = False,
               hat_c: str | None = None, long_hair: bool = False,
               held_glow: str | None = None) -> str:
    sc = height / 1.75
    cape_s = f'cape = cone({0.46 * sc:.3f}, {0.26 * sc:.3f}, {1.08 * sc:.3f}, segs=12, z0={0.28 * sc:.3f}) | scale(1.12, 0.36, 1.0) | move(0, {0.20 * sc:.3f}, {0.06 * sc:.3f}) | {ga._m("cape", accent, roughness=0.58)}' if cape else ""
    crown_s = f'crown = pipe({0.18 * sc:.3f}, {0.14 * sc:.3f}, {0.09 * sc:.3f}, segs=12, z0={1.68 * sc:.3f}) | {ga._m("crown", accent, metallic=0.88, roughness=0.2, emissive=accent, emission=0.7)}' if crown else ""
    hat_s = f'hat = pipe({0.19 * sc:.3f}, {0.15 * sc:.3f}, {0.09 * sc:.3f}, segs=16, z0={1.60 * sc:.3f}) | {ga._m("hat", hat_c, roughness=0.45)}' if hat_c else ""
    glass_s = f'glasses = torus({0.048 * sc:.3f}, {0.008 * sc:.3f}, segs=14) | rot(90, 0, 0) | move({0.065 * sc:.3f}, {-0.18 * sc:.3f}, {1.53 * sc:.3f}) | mirror(x) | {ga._m("gls", accent, metallic=0.9, roughness=0.18)}' if glasses else ""
    lhair_s = f'hair_long = box({0.31 * sc:.3f}, {0.12 * sc:.3f}, {0.42 * sc:.3f}, z0={1.16 * sc:.3f}) | move(0, {0.11 * sc:.3f}, 0) | {ga._m("hair_l", hair, roughness=0.65)}' if long_hair else ""
    prop_s = f'prop = sphere({0.09 * sc:.3f}) | move({0.34 * sc:.3f}, {-0.26 * sc:.3f}, {0.98 * sc:.3f}) | {ga._m("prop", held_glow, roughness=0.12, emissive=held_glow, emission=2.2)}' if held_glow else ""
    return ga._creature_header(name) + f"""
shoe = box({0.125 * sc:.3f}, {0.23 * sc:.3f}, {0.065 * sc:.3f}, z0=0) | move({0.105 * sc:.3f}, {-0.04 * sc:.3f}, 0) | mirror(x) | {ga._m("shoes", shoes, roughness=0.48)}
leg = cyl({0.082 * sc:.3f}, {0.68 * sc:.3f}, segs=10, z0={0.05 * sc:.3f}) | move({0.105 * sc:.3f}, 0, 0) | mirror(x) | {ga._m("pants", pants, roughness=0.66)}
pelvis = box({0.36 * sc:.3f}, {0.22 * sc:.3f}, {0.16 * sc:.3f}, z0={0.68 * sc:.3f}) | {ga._m("pelvis", pants, roughness=0.66)}
inner_t = box({0.32 * sc:.3f}, {0.21 * sc:.3f}, {0.48 * sc:.3f}, z0={0.82 * sc:.3f}) | {ga._m("inner", inner, roughness=0.6)}
jacket_b = box({0.40 * sc:.3f}, {0.17 * sc:.3f}, {0.50 * sc:.3f}, z0={0.82 * sc:.3f}) | move(0, {0.04 * sc:.3f}, 0) | {ga._m("j_b", jacket, roughness=0.52)}
jacket_s = box({0.125 * sc:.3f}, {0.24 * sc:.3f}, {0.50 * sc:.3f}, z0={0.82 * sc:.3f}) | move({0.155 * sc:.3f}, {-0.01 * sc:.3f}, 0) | mirror(x) | {ga._m("j_s", jacket, roughness=0.52)}
trim = box({0.42 * sc:.3f}, {0.25 * sc:.3f}, {0.05 * sc:.3f}, z0={1.24 * sc:.3f}) | {ga._m("trim", accent, metallic=0.45, roughness=0.35)}
shldr = sphere({0.098 * sc:.3f}) | move({0.26 * sc:.3f}, 0, {1.25 * sc:.3f}) | mirror(x) | {ga._m("shldr", jacket, roughness=0.52)}
arm = tube([({0.26 * sc:.3f}, 0, {1.25 * sc:.3f}), ({0.32 * sc:.3f}, {-0.04 * sc:.3f}, {1.00 * sc:.3f}), ({0.32 * sc:.3f}, {-0.08 * sc:.3f}, {0.82 * sc:.3f})], r=[{0.075 * sc:.3f}, {0.062 * sc:.3f}, {0.052 * sc:.3f}], segs=10) | mirror(x) | {ga._m("arm", jacket, roughness=0.52)}
hand = sphere({0.05 * sc:.3f}) | move({0.32 * sc:.3f}, {-0.09 * sc:.3f}, {0.78 * sc:.3f}) | mirror(x) | {ga._m("hand", skin, roughness=0.62)}
neck = cyl({0.062 * sc:.3f}, {0.10 * sc:.3f}, segs=10, z0={1.30 * sc:.3f}) | {ga._m("neck", skin, roughness=0.62)}
head = sphere({0.168 * sc:.3f}) | scale(0.95, 0.95, 1.04) | move(0, {-0.01 * sc:.3f}, {1.52 * sc:.3f}) | {ga._m("head", skin, roughness=0.58)}
hair_top = sphere({0.18 * sc:.3f}) | scale(1.06, 1.06, 0.86) | move(0, {0.025 * sc:.3f}, {1.60 * sc:.3f}) | {ga._m("hair", hair, roughness=0.66)}
{lhair_s}
{cape_s}
{crown_s}
{hat_s}
{glass_s}
{prop_s}
""" + ga._eyes(0.065 * sc, -0.158 * sc, 1.53 * sc, r=0.030 * sc, iris="#1E293B")


HERO_NPCS: Dict[str, callable] = {
    "rival_leo": lambda: _human_npc("rival_leo", 1.72, "#F6C89F", "#0284C7", "#F8FAFC", "#FACC15", "#1E293B", "#DC2626", "#1C1917", hat_c="#0284C7"),
    "gym_fern": lambda: _human_npc("gym_fern", 1.70, "#F5C6A5", "#16A34A", "#FEF3C7", "#F472B6", "#14532D", "#78350F", "#65A30D", long_hair=True, held_glow="#4ADE80"),
    "gym_forge": lambda: _human_npc("gym_forge", 1.88, "#D49B72", "#B91C1C", "#292524", "#FBBF24", "#1C1917", "#451A03", "#7C2D12", held_glow="#F97316"),
    "gym_marina": lambda: _human_npc("gym_marina", 1.72, "#F6C89F", "#0369A1", "#E0F2FE", "#7DD3FC", "#0F172A", "#0284C7", "#0EA5E9", cape=True, long_hair=True, held_glow="#38BDF8"),
    "gym_volta": lambda: _human_npc("gym_volta", 1.76, "#F1C29B", "#312E81", "#FACC15", "#38BDF8", "#0F172A", "#EAB308", "#FACC15", glasses=True, held_glow="#FDE047"),
    "elite_lyra": lambda: _human_npc("elite_lyra", 1.72, "#F8D5B8", "#9D174D", "#FDF2F8", "#FEF08A", "#4C1D95", "#EC4899", "#F472B6", cape=True, long_hair=True, crown=True, held_glow="#F472B6"),
    "elite_korg": lambda: _human_npc("elite_korg", 1.92, "#B9805B", "#78350F", "#451A03", "#F59E0B", "#1C1917", "#292524", "#44403C", held_glow="#FBBF24"),
    "elite_vesper": lambda: _human_npc("elite_vesper", 1.78, "#E2E8F0", "#3B0764", "#09090B", "#EC4899", "#18181B", "#312E81", "#581C87", cape=True, long_hair=True, held_glow="#A855F7"),
    "elite_nyx": lambda: _human_npc("elite_nyx", 1.76, "#F1F5F9", "#334155", "#E0F2FE", "#7DD3FC", "#0F172A", "#38BDF8", "#BAE6FD", cape=True, glasses=True, long_hair=True, held_glow="#7DD3FC"),
    "chairman_malakor": lambda: _human_npc("chairman_malakor", 1.90, "#E5C2A3", "#18181B", "#4C1D95", "#EC4899", "#09090B", "#1E1B2E", "#E2E8F0", cape=True, glasses=True, crown=True, held_glow="#EC4899"),
    "champion_aurelia": lambda: _human_npc("champion_aurelia", 1.78, "#F8D5B8", "#F8FAFC", "#4C1D95", "#FBBF24", "#312E81", "#D4AF37", "#FDE047", cape=True, crown=True, long_hair=True, held_glow="#FEF08A"),
}

MEGA_SPECIES = [
    "sylvanlord", "solarmonarch", "tidewarden", "bastionite", "magmacore",
    "astralseraph", "eclipsesovereign", "reaperwraith", "oraclefey",
    "cryoknight", "pyrodragon",
]

GMAX_SPECIES = [
    "sylvanlord", "solarmonarch", "tidewarden", "galehawk", "stormwyrm",
    "ironcoloss", "eclipsesovereign", "venomonarch", "quakewarden",
]


def _mega_addon(name: str, h: float) -> str:
    return f"""
# Mega Evolution upgraded crest, floating keystone halo & crystalline wing blades
mega_halo = torus({0.62 * h:.3f}, {0.036 * h:.3f}, segs=24) | rot(76, 0, 0) | move(0, {0.32 * h:.3f}, {1.05 * h:.3f}) | mat("mega_gold", color="#FDE047", metallic=0.88, roughness=0.14, emissive="#FBBF24", emission=2.4)
mega_wings = box({1.08 * h:.3f}, {0.06 * h:.3f}, {0.34 * h:.3f}) | rot(16, -28, 16) | move({0.78 * h:.3f}, {0.26 * h:.3f}, {0.96 * h:.3f}) | mirror(x) | mat("mega_blade", color="#7DD3FC", roughness=0.14, emissive="#38BDF8", emission=2.0)
mega_crest = cone({0.14 * h:.3f}, {0.015 * h:.3f}, {0.54 * h:.3f}, segs=6) | rot(-14, 0, 0) | move(0, {-0.12 * h:.3f}, {1.38 * h:.3f}) | mat("mega_crest", color="#FDE047", metallic=0.9, roughness=0.14, emissive="#F59E0B", emission=2.2)
"""


def _gmax_addon(name: str, h: float) -> str:
    return f"""
# Gigantamax colossal crown spires & orbiting crimson-violet Power Spot storm rings
gmax_ring_1 = torus({1.18 * h:.3f}, {0.09 * h:.3f}, segs=24) | rot(10, -8, 0) | move(0, 0, {1.48 * h:.3f}) | mat("gm_cloud1", color="#EC4899", roughness=0.22, emissive="#E11D48", emission=2.4)
gmax_ring_2 = torus({0.92 * h:.3f}, {0.07 * h:.3f}, segs=24) | rot(-14, 12, 0) | move(0, 0, {1.76 * h:.3f}) | mat("gm_cloud2", color="#A855F7", roughness=0.2, emissive="#9333EA", emission=2.2)
gmax_spires = cone({0.18 * h:.3f}, {0.02 * h:.3f}, {0.82 * h:.3f}, segs=6) | rot(-8, 22, 0) | move({0.36 * h:.3f}, {0.14 * h:.3f}, {1.42 * h:.3f}) | mirror(x) | mat("gm_spire", color="#F43F5E", roughness=0.16, emissive="#EC4899", emission=2.6)
gmax_armor = box({1.12 * h:.3f}, {0.14 * h:.3f}, {0.26 * h:.3f}) | move(0, {0.22 * h:.3f}, {1.12 * h:.3f}) | mat("gm_plate", color="#18181B", metallic=0.72, roughness=0.28, emissive="#A855F7", emission=0.8)
"""


# =============================================================================
# Anti-aliased PIL 2D Vector-Style Icon Generators
# =============================================================================

TYPE_HEX: Dict[str, str] = {
    "normal": "#A8A77A", "fire": "#EE8130", "water": "#6390F0", "electric": "#F7D02C",
    "grass": "#7AC74C", "ice": "#96D9D6", "fighting": "#C22E28", "poison": "#A33EA1",
    "ground": "#E2BF65", "flying": "#A98FF3", "psychic": "#F95587", "bug": "#A6B91A",
    "rock": "#B6A136", "ghost": "#735797", "dragon": "#6F35FC", "dark": "#705746",
    "steel": "#B7B7CE", "fairy": "#D685AD",
}


def _hex(h: str, a: int = 255) -> Tuple[int, int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def _new_canvas(size: int = 256) -> Tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def _save_icon(img: Image.Image, path: str, target: int = 128) -> None:
    out = img.resize((target, target), Image.Resampling.LANCZOS) if img.size[0] != target else img
    out.save(path, "PNG")


def _draw_type_glyph(d: ImageDraw.ImageDraw, t: str, c: int, r: int) -> None:
    w = (255, 255, 255, 245)
    if t == "normal":
        d.ellipse((c - r // 2, c - r // 2, c + r // 2, c + r // 2), outline=w, width=14)
        d.ellipse((c - 18, c - 18, c + 18, c + 18), fill=w)
    elif t == "fire":
        d.polygon([(c, c - r), (c + r // 2 + 12, c + r // 4), (c, c + r), (c - r // 2 - 12, c + r // 4)], fill=w)
        d.polygon([(c, c - 10), (c + 24, c + r // 2), (c - 24, c + r // 2)], fill=(255, 210, 120, 230))
    elif t == "water":
        d.polygon([(c, c - r), (c + r // 2 + 10, c + 12), (c - r // 2 - 10, c + 12)], fill=w)
        d.ellipse((c - r // 2 - 8, c - 18, c + r // 2 + 8, c + r), fill=w)
    elif t == "electric":
        d.polygon([(c + 10, c - r), (c - 28, c + 8), (c + 6, c + 8), (c - 12, c + r), (c + 34, c - 12), (c + 2, c - 12)], fill=w)
    elif t == "grass":
        d.polygon([(c, c - r), (c + r // 2 + 10, c - 6), (c, c + r), (c - r // 2 - 10, c - 6)], fill=w)
        d.line([(c, c - r + 14), (c, c + r - 10)], fill=(40, 90, 30, 180), width=10)
    elif t == "ice":
        for ang in (0, 60, 120):
            dx = int(math.cos(math.radians(ang)) * r)
            dy = int(math.sin(math.radians(ang)) * r)
            d.line([(c - dx, c - dy), (c + dx, c + dy)], fill=w, width=14)
        d.ellipse((c - 16, c - 16, c + 16, c + 16), fill=w)
    elif t == "fighting":
        d.rounded_rectangle((c - 44, c - 36, c + 44, c + 44), radius=18, fill=w)
        d.rectangle((c - 22, c - 50, c + 22, c - 24), fill=w)
    elif t == "poison":
        d.ellipse((c - 42, c - 48, c + 42, c + 28), fill=w)
        d.rectangle((c - 26, c + 18, c + 26, c + 48), fill=w)
    elif t == "ground":
        d.polygon([(c - r, c + 36), (c - 18, c - 44), (c + 22, c + 10), (c + 44, c - 26), (c + r, c + 36)], fill=w)
    elif t == "flying":
        d.polygon([(c - r, c + 18), (c + 18, c - r + 6), (c + r, c - r + 24), (c + 6, c + 24), (c + 40, c + 42)], fill=w)
    elif t == "psychic":
        d.ellipse((c - 50, c - 50, c + 50, c + 50), outline=w, width=12)
        d.ellipse((c - 24, c - 24, c + 24, c + 24), fill=w)
    elif t == "bug":
        d.ellipse((c - 38, c - 28, c + 38, c + 48), fill=w)
        d.ellipse((c - 22, c - 50, c + 22, c - 12), fill=w)
    elif t == "rock":
        pts = [(c + int(math.cos(math.radians(a)) * r), c + int(math.sin(math.radians(a)) * r)) for a in range(0, 360, 60)]
        d.polygon(pts, fill=w)
    elif t == "ghost":
        d.ellipse((c - 42, c - 48, c + 42, c + 28), fill=w)
        d.polygon([(c - 42, c - 8), (c - 42, c + 48), (c - 16, c + 32), (c, c + 48), (c + 16, c + 32), (c + 42, c + 48), (c + 42, c - 8)], fill=w)
    elif t == "dragon":
        d.polygon([(c - 48, c + 28), (c - 30, c - 42), (c, c - 10), (c + 30, c - 42), (c + 48, c + 28)], fill=w)
    elif t == "dark":
        d.ellipse((c - 46, c - 46, c + 46, c + 46), fill=w)
        d.ellipse((c - 20, c - 46, c + 58, c + 36), fill=_hex(TYPE_HEX["dark"]))
    elif t == "steel":
        pts = [(c + int(math.cos(math.radians(a)) * r), c + int(math.sin(math.radians(a)) * r)) for a in range(30, 390, 60)]
        d.polygon(pts, outline=w, width=14)
        d.ellipse((c - 20, c - 20, c + 20, c + 20), fill=w)
    elif t == "fairy":
        pts = []
        for i in range(8):
            rad = r if i % 2 == 0 else r // 3
            ang = math.radians(i * 45 - 90)
            pts.append((c + int(math.cos(ang) * rad), c + int(math.sin(ang) * rad)))
        d.polygon(pts, fill=w)


def generate_icons() -> List[str]:
    os.makedirs(ICONS_DIR, exist_ok=True)
    written: List[str] = []

    # 1. 18 Type icons
    for t, hx in TYPE_HEX.items():
        img, d = _new_canvas(256)
        d.ellipse((14, 14, 242, 242), fill=_hex(hx), outline=(255, 255, 255, 210), width=10)
        _draw_type_glyph(d, t, 128, 62)
        p = os.path.join(ICONS_DIR, f"type_{t}.png")
        _save_icon(img, p, 128)
        written.append(p)

    # 2. 6 Orb icons
    for oid, (top_c, bot_c, band_c, trim_c, core_c, _crest, _cr) in ORBS.items():
        img, d = _new_canvas(256)
        d.ellipse((20, 20, 236, 236), fill=_hex(bot_c), outline=_hex(band_c), width=14)
        d.pieslice((20, 20, 236, 236), 180, 360, fill=_hex(top_c), outline=_hex(band_c), width=10)
        d.rectangle((22, 114, 234, 142), fill=_hex(band_c))
        d.rectangle((24, 122, 232, 134), fill=_hex(core_c))
        d.ellipse((86, 86, 170, 170), fill=_hex(band_c), outline=_hex(trim_c), width=10)
        d.ellipse((104, 104, 152, 152), fill=_hex(core_c))
        p = os.path.join(ICONS_DIR, f"orb_{oid}.png")
        _save_icon(img, p, 128)
        written.append(p)

    # 3. 7 Key item icons
    item_specs = {
        "item_potion": ("#A855F7", "#F8FAFC"),
        "item_super_potion": ("#F43F5E", "#F8FAFC"),
        "item_hyper_potion": ("#EC4899", "#FDE047"),
        "item_revive": ("#FACC15", "#FEF08A"),
        "item_mega_stone": ("#38BDF8", "#F472B6"),
        "item_z_crystal": ("#F59E0B", "#FEF08A"),
        "item_key": ("#06B6D4", "#FBBF24"),
    }
    for iname, (c1, c2) in item_specs.items():
        img, d = _new_canvas(256)
        d.rounded_rectangle((18, 18, 238, 238), radius=48, fill=(15, 23, 42, 235), outline=_hex(c1), width=12)
        if "potion" in iname:
            d.rounded_rectangle((76, 86, 180, 206), radius=26, fill=_hex(c1), outline=_hex(c2), width=8)
            d.rectangle((100, 46, 156, 92), fill=_hex(c2))
            d.ellipse((98, 124, 132, 158), fill=(255, 255, 255, 190))
        elif iname == "item_revive":
            d.polygon([(128, 38), (192, 128), (128, 218), (64, 128)], fill=_hex(c1), outline=_hex(c2), width=10)
            d.polygon([(128, 70), (164, 128), (128, 186), (92, 128)], fill=(255, 255, 255, 220))
        elif iname == "item_mega_stone":
            d.ellipse((52, 52, 204, 204), fill=_hex(c1), outline=_hex(c2), width=12)
            d.polygon([(94, 72), (162, 184), (128, 196), (76, 112)], fill=_hex(c2))
        elif iname == "item_z_crystal":
            d.polygon([(128, 36), (196, 108), (164, 214), (92, 214), (60, 108)], fill=_hex(c1), outline=_hex(c2), width=10)
            d.polygon([(128, 66), (166, 128), (128, 190), (90, 128)], fill=_hex(c2))
        else:
            d.ellipse((68, 56, 148, 136), outline=_hex(c2), width=18)
            d.line([(132, 124), (198, 190)], fill=_hex(c1), width=18)
            d.line([(170, 162), (154, 178)], fill=_hex(c2), width=14)
        p = os.path.join(ICONS_DIR, f"{iname}.png")
        _save_icon(img, p, 128)
        written.append(p)

    # 4. 4 Gym Badge emblems
    badges = {
        "badge_verdant": ("#16A34A", "#4ADE80", "#FDE047"),
        "badge_crucible": ("#DC2626", "#F97316", "#FEF08A"),
        "badge_maelstrom": ("#0284C7", "#38BDF8", "#E0F2FE"),
        "badge_stormspire": ("#4F46E5", "#FACC15", "#38BDF8"),
    }
    for bname, (c_outer, c_mid, c_core) in badges.items():
        img, d = _new_canvas(256)
        pts = [(128, 18), (218, 68), (218, 168), (128, 238), (38, 168), (38, 68)]
        d.polygon(pts, fill=_hex(c_outer), outline=(255, 255, 255, 235), width=12)
        inner = [(128, 48), (190, 84), (190, 156), (128, 206), (66, 156), (66, 84)]
        d.polygon(inner, fill=_hex(c_mid))
        d.polygon([(128, 76), (166, 128), (128, 180), (90, 128)], fill=_hex(c_core))
        p = os.path.join(ICONS_DIR, f"{bname}.png")
        _save_icon(img, p, 128)
        written.append(p)

    # 5. App icon PNG (256x256) + multi-size Windows ICO
    app, d = _new_canvas(256)
    d.rounded_rectangle((10, 10, 246, 246), radius=56, fill=(15, 23, 42, 255), outline=_hex("#FBBF24"), width=12)
    # Stylized Crownhold Capture Orb emblem
    d.ellipse((44, 44, 212, 212), fill=_hex("#F1F5F9"), outline=_hex("#09090B"), width=12)
    d.pieslice((44, 44, 212, 212), 180, 360, fill=_hex("#DC2626"), outline=_hex("#09090B"), width=10)
    d.rectangle((46, 114, 210, 142), fill=_hex("#09090B"))
    d.rectangle((48, 122, 208, 134), fill=_hex("#38BDF8"))
    d.polygon([(128, 92), (160, 110), (160, 146), (128, 164), (96, 146), (96, 110)],
              fill=_hex("#0F172A"), outline=_hex("#FBBF24"), width=8)
    d.polygon([(128, 108), (146, 118), (146, 138), (128, 148), (110, 138), (110, 118)], fill=_hex("#7DD3FC"))
    png_path = os.path.join(ICONS_DIR, "creatrez_app.png")
    ico_path = os.path.join(ICONS_DIR, "creatrez_app.ico")
    app.save(png_path, "PNG")
    app.save(ico_path, format="ICO", sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    written.extend([png_path, ico_path])

    return written


def main() -> None:
    os.makedirs(ga.MODELS_DIR, exist_ok=True)
    os.makedirs(ICONS_DIR, exist_ok=True)

    print("1/4 Generating 6 per-tier Capture Orb GLBs...")
    for oid, spec in ORBS.items():
        glb = os.path.join(ga.MODELS_DIR, f"{oid}.glb")
        ga.export_model(_orb_pipe(oid, *spec), glb, oid)
        print(f"  [orb] {oid}.glb ({os.path.getsize(glb)} B)")

    print("2/4 Generating 11 Hero NPC GLBs...")
    for nid, fn in HERO_NPCS.items():
        glb = os.path.join(ga.MODELS_DIR, f"{nid}.glb")
        ga.export_model(fn(), glb, nid)
        print(f"  [npc] {nid}.glb ({os.path.getsize(glb)} B)")

    print("3/4 Generating 11 Mega + 9 G-Max creature GLBs...")
    for sid in MEGA_SPECIES:
        builder, h = ga.CREATURES[sid]
        glb = os.path.join(ga.MODELS_DIR, f"{sid}_mega.glb")
        ga.export_model(builder() + _mega_addon(sid, h), glb, f"{sid}_mega")
        print(f"  [mega] {sid}_mega.glb ({os.path.getsize(glb)} B)")
    for sid in GMAX_SPECIES:
        builder, h = ga.CREATURES[sid]
        glb = os.path.join(ga.MODELS_DIR, f"{sid}_gmax.glb")
        ga.export_model(builder() + _gmax_addon(sid, h), glb, f"{sid}_gmax")
        print(f"  [gmax] {sid}_gmax.glb ({os.path.getsize(glb)} B)")

    print("4/4 Generating 37 crisp 2D UI icons & app icon (.png/.ico)...")
    icons = generate_icons()
    print(f"  [icons] wrote {len(icons)} icon files in {ICONS_DIR}")
    print("Done Wave 4 assets!")


if __name__ == "__main__":
    main()
