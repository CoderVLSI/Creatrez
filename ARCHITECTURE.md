# Creatrez Architecture

A 3D Pokémon Sword & Shield-inspired creature collector and battler built with **Godot 4.4.1** and **Bob 1.4** (`https://github.com/bndrwe/bob`).

---

## 1. Environment & Toolchain

| Tool | Exact Path | Version |
|---|---|---|
| Godot 4 CLI | `/home/antigravity/.local/bin/godot4` (`godot4` on `PATH`) | `4.4.1.stable.official.49a5bc7b6` |
| Bob CLI | `/home/antigravity/CoderVLSI/Creatrez/tools/bob/dist/bob-linux-x86_64` (symlinked to `/home/antigravity/.local/bin/bob`) | `bob 1.4` |
| Python 3 | `/opt/pyenv/versions/3.12.16/bin/python3` | `3.12.16` (`PIL` installed; `numpy` & `scipy` **not** installed) |

### Renderer
`project.godot` uses `gl_compatibility` so the project runs cleanly across desktop GPUs and headless/software renderers (`xvfb` / `llvmpipe`).

---

## 2. Directory Ownership

| Directory / File | Owner | Notes |
|---|---|---|
| `tools/bob/` | `@architect` | Vendored `bndrwe/bob` repo + static Linux binary `dist/bob-linux-x86_64` |
| `project.godot` | `@architect` | Main scene `res://scenes/main.tscn`, autoloads `EventBus`, `GameState`, `SaveSystem`, input map |
| `.gitignore` | `@architect` | Godot 4 ignores; keeps `tools/bob/` tracked |
| `scripts/core/` | `@architect` | `event_bus.gd`, `game_state.gd`, `save_system.gd` |
| `ARCHITECTURE.md` | `@architect` | This contract document |
| `assets/` | Wave 2 (`assets`) | Bob `.pipe` scripts + exported `.glb` models, textures, optional preview `.png` |
| `scripts/data/` | Wave 2 (`data`/`battle`) | Species, moves, items, trainers, type chart, encounter tables (`DataRegistry`) |
| `scripts/battle/` | Wave 2 (`battle`) | Turn-based battle engine, damage/type calc, capture math, Mega/Z-Move/Dynamax hooks, battle scene controller |
| `scripts/overworld/` | Wave 2 (`world`) | Third-person player controller, camera, zones, wild grass/roamers, NPCs, gym triggers |
| `scripts/story/` | Wave 2 (`world`/`story`) | Quest progression, dialogue scripts, starter selection, gym & rival events |
| `scripts/ui/` | Wave 2 (`ui`) | HUD, dialogue box, battle menu, party/PC/bag/pokedex/pause menus |
| `scenes/` | Wave 2 (co-owned by scene area) | `main.tscn` entry scene + battle, overworld, UI sub-scenes |
| `tests/` | Wave 2 (`verifier`) | Headless GDScript test runner scripts |

> **Do not** cross-edit another worker's directory unless coordinated on the board.

---

## 3. Bob 1.4 Modeling & Export Pipeline

Bob is a **single static binary** (1.23 MB, zero dependencies) using the **Bob-Pipe** (Sculta-Pipe compatible) DSL:
- Coordinate system: **Z up**, **metres**, **degrees**, `#` comments.
- Built-in shapes: `box`, `cyl`, `cone`, `sphere`, `icosphere`, `torus`, `pipe`, `polygon`, `plane`, `extrude2d`, `revolve`, `tube`, `arc_tube`, `sweep`, `loft`, `sheet`, `mesh`, `bezier`, `nurbs`, `terrain`, `text3d`, `gear`, `thread`.
- Boolean & modeling ops: `add`/`+`, `cut`/`-`, `intersect`/`*`, `smooth_add`, `smooth_cut`, `smooth_intersect`, `bevel`, `fillet`, `shell`, `offset`, `subsurf`, `mirror`, `array`, `radial`, `deform`, `unwrap`, `join`, `group`, `inst`, `rig`/skeletons, `drop` physics.
- Materials: `mat("preset"|color=(r,g,b), metallic=, roughness=)` with sRGB colors (e.g. `"#cc2222"` or `(0.8, 0.1, 0.1)`).
  - Presets: `steel`, `brushed_steel`, `chrome`, `aluminum`, `gold`, `brass`, `copper`, `glass`, `water`, `plastic`, `rubber`, `ceramic`, `wood`, `walnut`, `marble`, `concrete`, `fabric`, `neon`, `leather`, `skin`, `brick`, `clay`, `leaf` (color-prefixed names like `red_plastic` work too).
  - **One material per part:** keep differently colored limbs/accents as separate named parts (do not boolean-`add()` parts with different colors if you want distinct colors, or use `--merge`).
- Export formats supported by `bob eval --out`:
  - **`glb`** (primary for Godot 4 — carries meshes, PBR materials, lights, camera, skeletons & animation clips, UVs from `unwrap()`)
  - `obj`, `stl`, `3mf`, `step`, `usdz`, `usda`, `ply`, `off`, `amf`, `dae`, `x3d`, `wrl`, `svg` (`--draw`)
- Render outputs: `.png`, `.gif`, `.y4m` (`--fast` for rasterized draft without ray tracing; `--preview` for 400px 8spp check).

### Essential CLI Commands

```bash
# Quick language reference
bob spec
bob spec materials    # or: rig | anim | scene | cli | all

# Export single model or rigged character to GLB
bob eval --out assets/models/creature.glb assets/bob/creature.pipe

# Export multi-part scene (all named parts, keeping individual materials/colors)
bob eval --scene --out assets/models/arena.glb assets/bob/arena.pipe

# Export multi-part scene merged into one mesh + atlas material (fewer draw calls)
bob eval --merge --out assets/models/prop.glb assets/bob/prop.pipe

# Headless JSON mesh validation (watertight, bbox, volume, warnings)
bob eval --json assets/bob/creature.pipe

# Fast preview render (no path tracing)
bob eval -q --fast --preview --render /tmp/preview.png assets/bob/creature.pipe

# Batch export multiple .pipe scripts into an existing directory
bob eval --scene --out-dir assets/models --ext glb assets/bob/*.pipe
```

### Godot 4 GLB Notes
- Bob exports **GLB in metres**. Note that Bob scripts author in **Z-up**; Godot's glTF importer treats GLB as **Y-up** (check orientation on first import or rotate root node `-90°` on X if authored Z-up without rig conversion). Verify with `bob inspect --json <file.glb>`.
- Prefix helper-only variables with `_` (e.g. `_leg = cyl(...)`) so they are not exported.
- Always pass `--scene` when a `.pipe` file has multiple colored parts not bound to a skeleton; otherwise `--out` only exports the **last** part.
- Python helper scripts in `tools/bob/tools/`: `glb_merge.py`, `glb_uv.py`, `glb_shapes.py`, `glb_atlas.py`, `glb_bake.py` (note `glb_bake.py` needs `numpy`, which is currently not installed — prefer `bob eval --merge` or plain PBR materials).

---

## 4. Autoload Contracts

All three autoloads are registered in `project.godot`:

### `EventBus` (`res://scripts/core/event_bus.gd`)
Global signal hub. Never call scene nodes directly across subsystems—emit and connect via `EventBus`.

- **Battle:** `battle_requested(context)`, `battle_started(context)`, `battle_ended(result)`, `battle_turn_started(turn_number)`, `battle_action_selected(action)`, `battle_message(text)`, `battle_hp_changed(side, creature_uid, current_hp, max_hp)`, `battle_fainted(side, creature)`, `battle_xp_gained(creature_uid, amount)`, `battle_level_up(creature_uid, new_level)`, `battle_move_learned(creature_uid, move_id)`
- **Capture:** `capture_attempted(ball_id, target)`, `capture_succeeded(ball_id, creature)`, `capture_failed(ball_id, target, shakes)`, `creature_caught(creature)`, `creature_sent_to_pc(creature)`
- **Gimmicks:** `gimmick_unlocked(gimmick_id)`, `gimmick_triggered(gimmick_id, side, creature)`, `mega_evolved(side, creature, form_id)`, `z_move_used(side, creature, move_id)`, `dynamaxed(side, creature, duration_turns)`, `dynamax_ended(side, creature)`
- **Story / Dialogue:** `story_flag_changed(flag_name, value)`, `quest_step_changed(quest_step)`, `dialogue_requested(lines, speaker, metadata)`, `dialogue_started(speaker)`, `dialogue_ended(metadata)`, `choice_selected(choice_id, choice_index)`, `cutscene_started(cutscene_id)`, `cutscene_ended(cutscene_id)`, `gym_badge_earned(badge_id)`, `starter_chosen(species_id)`
- **Overworld:** `zone_change_requested(zone_id, spawn_point)`, `zone_changed(zone_id, spawn_pos)`, `player_moved(world_position)`, `wild_encounter_triggered(species_id, level, zone_id)`, `trainer_battle_triggered(trainer_id)`, `healing_station_used(station_id)`, `npc_interacted(npc_id)`, `item_picked_up(item_id, count)`
- **Party / Inventory / Pokédex:** `party_changed()`, `pc_box_changed()`, `inventory_changed(item_id, new_count)`, `pokedex_updated(species_id, seen, caught)`, `money_changed(new_amount)`
- **UI / Persistence:** `hud_update_requested()`, `hud_message(text, duration_sec)`, `menu_opened(menu_id)`, `menu_closed(menu_id)`, `save_completed(path, success)`, `load_completed(path, success)`, `game_reset()`

### `GameState` (`res://scripts/core/game_state.gd`)
Authoritative mutable run state:
- Fields: `player_name`, `rival_name`, `starter_id`, `money`, `party` (`Array[Dictionary]`, max 6), `pc_box` (`Array[Dictionary]`), `inventory` (`Dictionary[String, int]`), `badges` (`Array[String]`), `story_flags` (`Dictionary`), `unlocked_gimmicks` (`{"mega_ring": bool, "z_ring": bool, "dynamax_band": bool}`), `pokedex_seen` (`Array[String]`), `pokedex_caught` (`Array[String]`), `active_zone` (`String`), `player_position` (`Vector3`), `player_facing_yaw` (`float`), `current_quest_step` (`String`), `play_time_seconds` (`float`), `pending_battle` (`Dictionary`).
- Key helpers: `reset_new_game()`, `next_creature_uid()`, `add_creature_to_party(creature) -> bool`, `heal_all_party()`, `get_first_alive_creature()`, `get_alive_party_count()`, `get_creature_by_uid(uid)`, `swap_party_slots(a, b)`, `move_party_to_pc(idx)`, `move_pc_to_party(idx)`, `add_item(id, n)`, `remove_item(id, n)`, `has_item(id, n)`, `get_item_count(id)`, `add_money(n)`, `spend_money(n)`, `add_badge(id)`, `has_badge(id)`, `set_flag(k, v)`, `get_flag(k, default)`, `has_flag(k)`, `set_quest_step(step)`, `unlock_gimmick(id)`, `has_gimmick(id)`, `mark_seen(species_id)`, `mark_caught(species_id)`, `set_active_zone(zone_id, spawn_pos)`, `to_dict()`, `from_dict(data)`.

### `SaveSystem` (`res://scripts/core/save_system.gd`)
JSON persistence to `user://save.json` (configurable path for tests):
- `has_save(path := "user://save.json") -> bool`
- `save_game(path := "user://save.json") -> bool` (atomic `.tmp` + rename with fallback)
- `load_game(path := "user://save.json") -> bool`
- `delete_save(path := "user://save.json") -> bool`

---

## 5. Data Dictionary Schemas

All data models use plain GDScript `Dictionary` so they serialize cleanly to/from JSON in `SaveSystem`.

### `SpeciesDef`
```gdscript
{
	"id": "emberfox",                    # unique snake_case key
	"dex_num": 1,
	"name": "Emberfox",
	"types": ["fire"],                   # 1 or 2 type strings (lowercase)
	"base_stats": {
		"hp": 52, "atk": 60, "def": 45,
		"spa": 65, "spd": 50, "spe": 68,
	},
	"catch_rate": 45,                    # 1..255
	"base_xp": 62,
	"learnset": [                        # Array of {"level": int, "move_id": String}
		{"level": 1, "move_id": "scratch"},
		{"level": 5, "move_id": "ember"},
	],
	"evolutions": [                      # Optional
		{"level": 16, "into": "pyrovulp"},
	],
	"mega_form": {                       # Optional
		"id": "emberfox_mega",
		"name": "Mega Emberfox",
		"types": ["fire", "fairy"],
		"stat_deltas": {"hp": 0, "atk": 20, "def": 15, "spa": 40, "spd": 15, "spe": 10},
		"model_path": "res://assets/models/emberfox_mega.glb",
	},
	"model_path": "res://assets/models/emberfox.glb",
	"model_scale": 1.0,
	"description": "A nimble fox whose tail flickers with ember sparks.",
}
```

### `MoveDef`
```gdscript
{
	"id": "ember",
	"name": "Ember",
	"type": "fire",
	"category": "special",               # "physical" | "special" | "status"
	"power": 40,                         # 0 for status moves
	"accuracy": 100,                     # 1..100, or 0 for always-hit
	"max_pp": 25,
	"priority": 0,
	"effect": {                          # Optional effect payload
		"kind": "burn",                  # "burn" | "paralyze" | "sleep" | "poison" | "heal" | "buff" | "debuff" | "none"
		"chance": 10,                    # percent 0..100
		"stat": "",                      # optional for buff/debuff
		"stages": 0,
	},
	"z_move_power": 100,                 # Optional Z-Move conversion power
	"max_move_power": 90,                # Optional Dynamax Max Move power
	"description": "A weak fire attack that may inflict a burn.",
}
```

### `CreatureInstance`
```gdscript
{
	"uid": "cr_000001",                  # Assigned by GameState.next_creature_uid()
	"species_id": "emberfox",
	"nickname": "",                      # Empty = use SpeciesDef.name
	"level": 5,
	"xp": 0,
	"xp_to_next": 125,
	"types": ["fire"],
	"stats": {                           # Computed for current level (+ IV/EV if used)
		"hp": 22, "atk": 12, "def": 10,
		"spa": 13, "spd": 11, "spe": 14,
	},
	"max_hp": 22,
	"current_hp": 22,
	"status": "",                        # "" | "brn" | "par" | "slp" | "psn" | "frz"
	"moves": [                           # Max 4 moves
		{"id": "scratch", "pp": 35, "max_pp": 35},
		{"id": "ember", "pp": 25, "max_pp": 25},
	],
	"held_item": "",                     # e.g. "mega_stone" | "z_crystal_fire" | ""
	"is_shiny": false,
	"is_mega": false,                    # Transient battle state (reset on battle end)
	"is_dynamax": false,                 # Transient battle state
	"dynamax_turns": 0,
}
```

### `BattleContext`
Passed via `GameState.pending_battle` and `EventBus.battle_requested(context)`.
```gdscript
{
	"kind": "wild",                      # "wild" | "trainer" | "gym" | "rival"
	"zone_id": "whisper_woods",
	"can_run": true,
	"can_catch": true,
	"trainer_id": "",                    # Non-empty for trainer/gym/rival
	"trainer_name": "",
	"badge_reward": "",                  # Optional badge_id on gym win
	"money_reward": 0,
	"enemy_party": [],                   # Array[CreatureInstance]
	"arena_model": "res://assets/models/arena_grass.glb",
	"allow_mega": true,
	"allow_z_move": true,
	"allow_dynamax": true,
}
```

### `BattleResult`
Emitted in `EventBus.battle_ended(result)`.
```gdscript
{
	"outcome": "win",                    # "win" | "loss" | "ran" | "caught"
	"context": {},                       # Original BattleContext
	"xp_awards": {},                     # uid -> int
	"money_earned": 0,
	"caught_creature": {},               # Non-empty if outcome == "caught"
}
```

---

## 6. Input Map Actions (`project.godot`)

- `move_forward`: `W` / `Up`
- `move_back`: `S` / `Down`
- `move_left`: `A` / `Left`
- `move_right`: `D` / `Right`
- `interact`: `E` / `Enter` / `Space`
- `sprint`: `Shift`
- `pause`: `Esc` / `M`

---

## 7. Headless Verification Commands

```bash
# Parse/syntax check all scripts without a display (once scenes/main.tscn exists)
godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez --quit

# Run a headless test runner scene/script
godot4 --headless --path /home/antigravity/CoderVLSI/Creatrez -s res://tests/run_tests.gd
```
