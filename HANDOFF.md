# Creatrez: Crown of Dynas — Engineering Handoff

## 1. Project Identity & Live Artifacts
- **Repo (local):** `/home/antigravity/CoderVLSI/Creatrez`
- **GitHub:** `https://github.com/CoderVLSI/Creatrez` (`main` @ `5df7f2c`)
- **Latest Standalone Windows Build:** `/home/antigravity/CoderVLSI/Creatrez/build/windows/Creatrez.exe` (`117 MB`, PE32+ x86-64, `binary_format/embed_pck=true`)
- **Google Drive Download (updated in place):** `https://drive.google.com/file/d/1UBosA06HhqMC7932CaU-zverdIeIQM95/view?usp=drivesdk` (ID: `1UBosA06HhqMC7932CaU-zverdIeIQM95`)
- **Architecture Contract:** `ARCHITECTURE.md`

## 2. Toolchain & Environment
- **Engine:** Godot `4.4.1.stable.official.49a5bc7b6` at `/home/antigravity/.local/bin/godot4` (`godot4` on `PATH`)
- **Export Templates:** `~/.local/share/godot/export_templates/4.4.1.stable/` (`windows_release_x86_64.exe`, `windows_debug_x86_64.exe`)
- **3D Generator:** Bob 1.4 cloned at `tools/bob/` (nested `.git`, do **not** `git add tools/bob/`) with static binary `tools/bob/dist/bob-linux-x86_64` symlinked to `/home/antigravity/.local/bin/bob`.
  - **CRITICAL:** Bob 1.4 automatically converts Z-up scripts to **Y-up** glTF/Godot coordinates on export, grounded at `Y = 0` and facing `+Z`. **Never** apply a `-90°` X root rotation in Godot.
- **Asset Scripts:**
  - `tools/gen_assets.py` — generates `.glb` models & 256×256 `.png` portraits via `bob`.
  - `tools/gen_audio.py` — pure Python stdlib (`wave`/`math`/`struct`) 44.1 kHz 16-bit mono `.wav` SFX synth.

## 3. Current Inventory & State
| Category | Count | Location |
|---|---:|---|
| Species (18/18 types) | **50** | `scripts/data/species.gd` (45 wild-encounterable) |
| Mega Evolutions | **11** | `scripts/data/species.gd` + stones in `items.gd` |
| G-Max Forms & Moves | **9** | `scripts/data/species.gd` + `moves.gd` |
| Moves / Z-Moves / Max Moves | **60 / 24 / 19** | `scripts/data/moves.gd` (18 type + 6 sig Z-Moves) |
| Items (incl. 6 Capture Orbs) | **60** | `scripts/data/items.gd` |
| Trainers | **15** | 4 Gym Leaders, 4 Elite Four, Rival×3, Prof. Alder, Grunt, Malakor, Champion Aurelia |
| 3D `.glb` Models | **62** | `assets/models/` (50 creatures + 12 props/characters incl. `player_trainer.glb`, `prof_alder.glb`, `mom.glb`, `capture_orb.glb`) |
| Rendered Portraits | **50** | `assets/portraits/<model_id>.png` (256×256) |
| AI Key Art, Refs & Icons | **14** | `assets/art/` (incl. `title_key_art`, `stadium_arena_bg`, `eclipse_sovereign`, `starter_*`, `*_ref`, `icon_mega_watch`, `icon_z_ring`, `icon_dynamax_band`, `icon_bag_orb`) |
| Audio `.wav` SFX | **15** | `assets/audio/` |
| Navigable 3D Zones | **11** | `player_house`, `oakhaven_village`, `wild_area_south`, `wild_area_north`, `dynamax_den`, 4 Stadium Gyms, `crownhold_arena`, `eclipse_sanctum` |

## 4. Key Gameplay Flow & Recent Fixes
- **Opening Flow:**
  1. New Game spawns in **`player_house`** (cozy sage-cream wallpaper, ceiling cap, wood trim, bed heals/rests) with **empty party** (`[]`).
  2. **Mom** (`mom.glb`) greets you inside and directs you outside to **Oakhaven Village**.
  3. **`oakhaven_village`**: **Prof. Alder** (`prof_alder.glb`) stands beside a dark-slate lab table holding **3 physical 3D `capture_orb.glb` Poké Balls** (`scale = 0.72`) on glowing pedestals (**Sproutling / Grass**, **Cindercub / Fire**, **Droplett / Water**). Press `E` on an orb to confirm & claim that starter.
- **Staggered Gimmick Unlocks:** All 3 start `false` in `GameState.unlocked_gimmicks`.
  - **Dynamax Band:** Act 2 (`dynamax_den`)
  - **Mega Ring:** Act 3 Gym 1 (`verdant_stadium` win)
  - **Z-Power Ring:** Act 3 Gym 3 (`maelstrom_stadium` win)
- **Early Level Balance:** `wild_area_south` roamers are Lv.4–5, `rival_leo_1` is `gustwing` Lv.4 / `voltpip` Lv.5, `battle_scene.gd` fallback `wild_level` is `5`.
- **Lighting & Framing:** `TONE_MAPPER_ACES` (`exposure = 0.92`, `ambient = 0.32–0.34`, subtle glow) in both battle and overworld; `battle_scene.gd` camera framed at `(-5.8, 3.8, 6.2)` looking at `(0.3, 0.65, -0.1)` with creature height normalized (`target 2.15m`, Dynamax `2.8×` on top).
- **UI & Stability:**
  - Icon-first HUD using `icon_mega_watch.png`, `icon_z_ring.png`, `icon_dynamax_band.png`, `icon_bag_orb.png`, plus 54×54 creature portraits on battle HP plates and 68×68 gear icons on gimmick banners.
  - High-contrast `#F8FAFC` move button text with `#050A14` outline; deduplicated battle logs (`engine.emit_message_to_bus = false` inside `BattleScene`).
  - Static `.glb`/`.wav`/scene caches (`_glb_cache`, `_audio_cache`, `_scene_cache`), 10 Hz throttled interactable scan, `_wait_sec()` / `is_instance_valid()` guards on all `await`s, `orb_root` leak fixed, `cleanup_all()` & `_exit_tree()` signal disconnects, `shadow_enabled = false` on all `OmniLight3D`s.

## 5. Essential Commands
```bash
# Run headless automated test suite (679 assertions in Wave 3)
godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez -s res://tests/run_tests.gd

# Validate assets, GLB/PNG/WAV headers & res:// references
python3 /home/antigravity/CoderVLSI/Creatrez/tests/check_project.py

# Quick headless boot check (expect exit 0, 0 errors, 0 warnings)
godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez --quit

# Export standalone Windows .exe (embedded PCK)
godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez \
  --export-release "Windows Desktop" \
  /home/antigravity/CoderVLSI/Creatrez/build/windows/Creatrez.exe

# Update Google Drive .exe in place (keeps existing share link)
gdrive mutate update 1UBosA06HhqMC7932CaU-zverdIeIQM95 \
  /home/antigravity/CoderVLSI/Creatrez/build/windows/Creatrez.exe \
  --mime-type "application/vnd.microsoft.portable-executable"
```

## 6. Known Limitations / Next Gaps
- `assets/audio/` has SFX only — **no background music (BGM)** tracks yet (`battle_scene.gd` guards `bgm_battle_*.wav` negatively in cache).
- Remaining NPCs (`rival_leo`, Gym Leaders, Elite Four, Champion Aurelia, Chairman Malakor) still use upgraded multi-part procedural human fallbacks rather than dedicated Bob `.glb` character models.
- All 6 Capture Orbs share a single `capture_orb.glb` & `icon_bag_orb.png` rather than distinct models/icons per orb tier (`aero_ball`, `great_orb`, `ultra_orb`, `dusk_orb`, `den_orb`, `master_crown`).
- Creature `.glb` meshes are static posed meshes (procedural bob/lunge/scale animation in Godot) — no skeletal rigs or idle/attack clips yet.
- `uploads.github.com` returned HTTP 401 in the remote sandbox proxy, so binary `.exe` distribution goes via **Google Drive** rather than GitHub Releases.

## 7. Prioritized Next 10 Features
1. **Per-tier Capture Orb 3D models & icons** (`aero_ball`, `great_orb`, `ultra_orb`, `dusk_orb`, `den_orb`, `master_crown`).
2. **Hero NPC Bob 3D models** (`rival_leo.glb`, 4 Gym Leaders, Elite Four, Champion Aurelia, Chairman Malakor).
3. **18 Type badge icons + Item/Potion/Mega Stone/Z-Crystal icons** replacing text chips in Battle HUD, Bag & Dex.
4. **Skeletal/idle animations & Mega/G-Max distinct 3D models** (currently tint/aura/scale morphs on base mesh).
5. **Procedural / synthesized BGM tracks** (Title, Oakhaven, Wild Area, Gym Stadium, Battle, Finale) + mute/volume slider.
6. **Distinct Gym Stadium interior themes** (Verdant turf, Crucible lava, Maelstrom pool, Stormspire electric).
7. **Evolution cinematic scene & Move-learning prompt UI** when leveling up in battle.
8. **Poké Mart / Shop NPC + Trainer Card** in Oakhaven & Stadium lobbies.
9. **Controller/gamepad support, Settings menu** (window mode, FPS cap, volume, keybinds) & Windows `.exe` icon/version metadata.
10. **Save slot selector (3 slots) & auto-save indicator** + full playtest QA pass through Act 4 finale.
