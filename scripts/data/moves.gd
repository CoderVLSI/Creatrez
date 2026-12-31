class_name CreatrezMoves
extends RefCounted

## 58+ diverse moves across all 18 types, plus all 18 Z-Moves, 6 signature Z-Moves,
## all 18 Max Moves, and 7 Gigantamax (G-Max) Moves.

const MOVES: Dictionary = {
	# === NORMAL ===
	"tackle": {
		"id": "tackle", "name": "Tackle", "type": "Normal", "category": "physical",
		"power": 40, "accuracy": 100, "pp": 35, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "A brisk full-body charge at the target."
	},
	"quick_dash": {
		"id": "quick_dash", "name": "Quick Dash", "type": "Normal", "category": "physical",
		"power": 40, "accuracy": 100, "pp": 30, "priority": 1, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "A blinding sprint that almost always strikes first."
	},
	"hyper_pulse": {
		"id": "hyper_pulse", "name": "Hyper Pulse", "type": "Normal", "category": "special",
		"power": 90, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 175,
		"description": "Unleashes a shockwave of pure kinetic force."
	},
	"guard_stance": {
		"id": "guard_stance", "name": "Guard Stance", "type": "Normal", "category": "status",
		"power": 0, "accuracy": 0, "pp": 10, "priority": 4, "crit_stage": 0,
		"target": "self", "effect": {"protect": true}, "z_power": 0,
		"description": "Brace behind a barrier to block incoming attacks this turn."
	},
	"rally_cry": {
		"id": "rally_cry", "name": "Rally Cry", "type": "Normal", "category": "status",
		"power": 0, "accuracy": 0, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "self", "effect": {"stat_changes": {"atk": 1, "spa": 1}, "stat_target": "self"},
		"z_power": 0, "description": "Rouses the stadium crowd, boosting Attack and Sp. Atk."
	},

	# === GRASS ===
	"leaf_dart": {
		"id": "leaf_dart", "name": "Leaf Dart", "type": "Grass", "category": "physical",
		"power": 45, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Launches razor-tipped foliage at the foe."
	},
	"vine_lance": {
		"id": "vine_lance", "name": "Vine Lance", "type": "Grass", "category": "physical",
		"power": 75, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 140,
		"description": "A sharpened thorn spear with a high critical-hit ratio."
	},
	"sylvan_blade": {
		"id": "sylvan_blade", "name": "Sylvan Blade", "type": "Grass", "category": "physical",
		"power": 95, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 175,
		"description": "Slashes with an emerald greatsword forged of living timber."
	},
	"giga_sap": {
		"id": "giga_sap", "name": "Giga Sap", "type": "Grass", "category": "special",
		"power": 75, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"drain_ratio": 0.5}, "z_power": 140,
		"description": "Drains vitality from the foe, restoring half the damage dealt."
	},
	"bloom_ward": {
		"id": "bloom_ward", "name": "Bloom Ward", "type": "Grass", "category": "status",
		"power": 0, "accuracy": 0, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "self", "effect": {"heal_ratio": 0.5}, "z_power": 0,
		"description": "Basks in emerald pollen to recover half of max HP."
	},

	# === FIRE ===
	"ember_snap": {
		"id": "ember_snap", "name": "Ember Snap", "type": "Fire", "category": "special",
		"power": 45, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "burn", "status_chance": 0.1}, "z_power": 100,
		"description": "Spits a sparking ember that may burn the target."
	},
	"flare_slash": {
		"id": "flare_slash", "name": "Flare Slash", "type": "Fire", "category": "physical",
		"power": 80, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {"status": "burn", "status_chance": 0.15}, "z_power": 160,
		"description": "A superheated claw slash with high crit chance and burn risk."
	},
	"crown_flare": {
		"id": "crown_flare", "name": "Crown Flare", "type": "Fire", "category": "special",
		"power": 95, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "burn", "status_chance": 0.2}, "z_power": 175,
		"description": "Engulfs the foe in royal crimson flames."
	},
	"blaze_charge": {
		"id": "blaze_charge", "name": "Blaze Charge", "type": "Fire", "category": "physical",
		"power": 120, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"recoil_ratio": 0.25, "status": "burn", "status_chance": 0.1}, "z_power": 190,
		"description": "A fearless inferno tackle that causes slight recoil."
	},

	# === WATER ===
	"aqua_jet": {
		"id": "aqua_jet", "name": "Aqua Jet", "type": "Water", "category": "physical",
		"power": 40, "accuracy": 100, "pp": 20, "priority": 1, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Rushes the foe atop a surging wave. Always strikes first."
	},
	"tide_burst": {
		"id": "tide_burst", "name": "Tide Burst", "type": "Water", "category": "special",
		"power": 65, "accuracy": 100, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spe": -1}, "stat_target": "enemy", "stat_chance": 0.2},
		"z_power": 120, "description": "A pressurized blast of foam that may slow the foe."
	},
	"abyss_lance": {
		"id": "abyss_lance", "name": "Abyss Lance", "type": "Water", "category": "physical",
		"power": 90, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 175,
		"description": "Thrusts a crushing spear of deep-sea pressure."
	},
	"hydro_cannonade": {
		"id": "hydro_cannonade", "name": "Hydro Cannonade", "type": "Water", "category": "special",
		"power": 110, "accuracy": 85, "pp": 5, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 185,
		"description": "Fires an enormous torrent capable of shattering stone."
	},

	# === ELECTRIC ===
	"spark_nip": {
		"id": "spark_nip", "name": "Spark Nip", "type": "Electric", "category": "physical",
		"power": 45, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "paralyze", "status_chance": 0.15}, "z_power": 100,
		"description": "A zippy bite brimming with static electricity."
	},
	"volt_lance": {
		"id": "volt_lance", "name": "Volt Lance", "type": "Electric", "category": "special",
		"power": 90, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "paralyze", "status_chance": 0.15}, "z_power": 175,
		"description": "Hurls a jagged bolt of lightning straight at the target."
	},
	"storm_pounce": {
		"id": "storm_pounce", "name": "Storm Pounce", "type": "Electric", "category": "physical",
		"power": 85, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"flinch_chance": 0.2}, "z_power": 160,
		"description": "Leaps with thunderous force; may cause the foe to flinch."
	},
	"thunder_surge": {
		"id": "thunder_surge", "name": "Thunder Surge", "type": "Electric", "category": "special",
		"power": 110, "accuracy": 75, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "paralyze", "status_chance": 0.3}, "z_power": 185,
		"description": "Calls down a roaring sky-bolt with high paralysis chance."
	},

	# === ICE ===
	"frost_shard": {
		"id": "frost_shard", "name": "Frost Shard", "type": "Ice", "category": "physical",
		"power": 40, "accuracy": 100, "pp": 30, "priority": 1, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Hurls a sliver of razor ice before the foe can react."
	},
	"glacier_beam": {
		"id": "glacier_beam", "name": "Glacier Beam", "type": "Ice", "category": "special",
		"power": 90, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "freeze", "status_chance": 0.1}, "z_power": 175,
		"description": "A chilling crystalline ray that may freeze the foe solid."
	},
	"blizzard_howl": {
		"id": "blizzard_howl", "name": "Blizzard Howl", "type": "Ice", "category": "special",
		"power": 110, "accuracy": 75, "pp": 5, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "freeze", "status_chance": 0.15}, "z_power": 185,
		"description": "Sweeps the arena in a violent subzero gale."
	},

	# === FIGHTING ===
	"brawler_jab": {
		"id": "brawler_jab", "name": "Brawler Jab", "type": "Fighting", "category": "physical",
		"power": 50, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"def": -1}, "stat_target": "enemy", "stat_chance": 0.2},
		"z_power": 100, "description": "A crisp straight punch aimed at weak points."
	},
	"valor_strike": {
		"id": "valor_strike", "name": "Valor Strike", "type": "Fighting", "category": "physical",
		"power": 95, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 175,
		"description": "A heroic martial arts combo full of stadium spirit."
	},
	"iron_bulk": {
		"id": "iron_bulk", "name": "Iron Bulk", "type": "Fighting", "category": "status",
		"power": 0, "accuracy": 0, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "self", "effect": {"stat_changes": {"atk": 1, "def": 1}, "stat_target": "self"},
		"z_power": 0, "description": "Hardens posture to boost Attack and Defense."
	},
	"titan_breaker": {
		"id": "titan_breaker", "name": "Titan Breaker", "type": "Fighting", "category": "physical",
		"power": 120, "accuracy": 95, "pp": 5, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"def": -1, "spd": -1}, "stat_target": "self"},
		"z_power": 190, "description": "Goes all-out with devastating force at the cost of defenses."
	},

	# === POISON ===
	"venom_fang": {
		"id": "venom_fang", "name": "Venom Fang", "type": "Poison", "category": "physical",
		"power": 65, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "poison", "status_chance": 0.35}, "z_power": 120,
		"description": "Sinks toxic fangs into the target, often causing poison."
	},
	"toxic_wave": {
		"id": "toxic_wave", "name": "Toxic Wave", "type": "Poison", "category": "special",
		"power": 90, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"status": "poison", "status_chance": 0.3}, "z_power": 175,
		"description": "Crashes a corrosive sludge wave over the target."
	},

	# === GROUND ===
	"dust_kick": {
		"id": "dust_kick", "name": "Dust Kick", "type": "Ground", "category": "physical",
		"power": 45, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spe": -1}, "stat_target": "enemy", "stat_chance": 0.25},
		"z_power": 100, "description": "Kicks up shifting grit that slows the foe."
	},
	"tectonic_slam": {
		"id": "tectonic_slam", "name": "Tectonic Slam", "type": "Ground", "category": "physical",
		"power": 100, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 180,
		"description": "Shatters the arena floor with a seismic shockwave."
	},
	"earth_pulse": {
		"id": "earth_pulse", "name": "Earth Pulse", "type": "Ground", "category": "special",
		"power": 85, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spd": -1}, "stat_target": "enemy", "stat_chance": 0.15},
		"z_power": 160, "description": "Erupts molten tremors beneath the opposing creature."
	},

	# === FLYING ===
	"gust_slash": {
		"id": "gust_slash", "name": "Gust Slash", "type": "Flying", "category": "physical",
		"power": 50, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Slices through the air with razor-sharp wingtips."
	},
	"aero_cutter": {
		"id": "aero_cutter", "name": "Aero Cutter", "type": "Flying", "category": "special",
		"power": 75, "accuracy": 95, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {"flinch_chance": 0.2}, "z_power": 140,
		"description": "Launches vacuum blades that can make the target flinch."
	},
	"sky_sovereign": {
		"id": "sky_sovereign", "name": "Sky Sovereign", "type": "Flying", "category": "physical",
		"power": 110, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"recoil_ratio": 0.2}, "z_power": 185,
		"description": "A meteoric dive from stadium rafters with slight recoil."
	},

	# === PSYCHIC ===
	"mind_spark": {
		"id": "mind_spark", "name": "Mind Spark", "type": "Psychic", "category": "special",
		"power": 55, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 110,
		"description": "Projects a sudden psychic needle into the target."
	},
	"astral_ray": {
		"id": "astral_ray", "name": "Astral Ray", "type": "Psychic", "category": "special",
		"power": 90, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spd": -1}, "stat_target": "enemy", "stat_chance": 0.15},
		"z_power": 175, "description": "Fires a starlight beam that may lower Sp. Def."
	},
	"calm_aura": {
		"id": "calm_aura", "name": "Calm Aura", "type": "Psychic", "category": "status",
		"power": 0, "accuracy": 0, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "self", "effect": {"stat_changes": {"spa": 1, "spd": 1}, "stat_target": "self"},
		"z_power": 0, "description": "Focuses the mind to raise Sp. Atk and Sp. Def."
	},

	# === BUG ===
	"chitin_rush": {
		"id": "chitin_rush", "name": "Chitin Rush", "type": "Bug", "category": "physical",
		"power": 60, "accuracy": 100, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 120,
		"description": "Rams swiftly with hardened carapace plates."
	},
	"swarm_scythe": {
		"id": "swarm_scythe", "name": "Swarm Scythe", "type": "Bug", "category": "physical",
		"power": 85, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 160,
		"description": "Crosses twin razor limbs with a sharp crit ratio."
	},

	# === ROCK ===
	"stone_toss": {
		"id": "stone_toss", "name": "Stone Toss", "type": "Rock", "category": "physical",
		"power": 50, "accuracy": 95, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Hurls jagged gravel from the ground."
	},
	"bastion_rock": {
		"id": "bastion_rock", "name": "Bastion Rock", "type": "Rock", "category": "physical",
		"power": 85, "accuracy": 90, "pp": 10, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {"flinch_chance": 0.2}, "z_power": 160,
		"description": "Summons pointed monoliths to crush the foe."
	},
	"meteor_crash": {
		"id": "meteor_crash", "name": "Meteor Crash", "type": "Rock", "category": "physical",
		"power": 105, "accuracy": 85, "pp": 5, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 180,
		"description": "Drops a glowing boulder like a fallen star."
	},

	# === GHOST ===
	"shadow_sneak": {
		"id": "shadow_sneak", "name": "Shadow Sneak", "type": "Ghost", "category": "physical",
		"power": 40, "accuracy": 100, "pp": 30, "priority": 1, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Extends a creeping shadow to strike first."
	},
	"phantom_claw": {
		"id": "phantom_claw", "name": "Phantom Claw", "type": "Ghost", "category": "physical",
		"power": 75, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 140,
		"description": "Slashes with ethereal claws that bypass ordinary defenses."
	},
	"spectral_flare": {
		"id": "spectral_flare", "name": "Spectral Flare", "type": "Ghost", "category": "special",
		"power": 85, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spd": -1}, "stat_target": "enemy", "stat_chance": 0.2},
		"z_power": 160, "description": "Fires an eerie lantern bolt that may lower Sp. Def."
	},

	# === DRAGON ===
	"wyrm_fang": {
		"id": "wyrm_fang", "name": "Wyrm Fang", "type": "Dragon", "category": "physical",
		"power": 65, "accuracy": 100, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 120,
		"description": "Draconic jaws snap down with ancient vigor."
	},
	"drake_pulse": {
		"id": "drake_pulse", "name": "Drake Pulse", "type": "Dragon", "category": "special",
		"power": 90, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 175,
		"description": "Releases a violet shockwave of dragon energy."
	},
	"sovereign_rend": {
		"id": "sovereign_rend", "name": "Sovereign Rend", "type": "Dragon", "category": "physical",
		"power": 110, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 185,
		"description": "Tears across the battlefield with royal draconic fury."
	},

	# === DARK ===
	"snarl_bite": {
		"id": "snarl_bite", "name": "Snarl Bite", "type": "Dark", "category": "physical",
		"power": 60, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"flinch_chance": 0.25}, "z_power": 120,
		"description": "A ferocious ambush bite that may make the target flinch."
	},
	"night_slash": {
		"id": "night_slash", "name": "Night Slash", "type": "Dark", "category": "physical",
		"power": 75, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 1,
		"target": "enemy", "effect": {}, "z_power": 140,
		"description": "Strikes the instant an opening appears in shadow."
	},
	"eclipse_beam": {
		"id": "eclipse_beam", "name": "Eclipse Beam", "type": "Dark", "category": "special",
		"power": 95, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"flinch_chance": 0.2}, "z_power": 175,
		"description": "Drains light around the foe with a dark aurora pulse."
	},

	# === STEEL ===
	"steel_bash": {
		"id": "steel_bash", "name": "Steel Bash", "type": "Steel", "category": "physical",
		"power": 55, "accuracy": 100, "pp": 20, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"def": 1}, "stat_target": "self", "stat_chance": 0.2},
		"z_power": 100, "description": "Strikes with an armored plate and may boost Defense."
	},
	"iron_citadel": {
		"id": "iron_citadel", "name": "Iron Citadel", "type": "Steel", "category": "physical",
		"power": 90, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"def": -1}, "stat_target": "enemy", "stat_chance": 0.2},
		"z_power": 175, "description": "An unstoppable gauntlet slam that can crack armor."
	},
	"silver_flash": {
		"id": "silver_flash", "name": "Silver Flash", "type": "Steel", "category": "special",
		"power": 85, "accuracy": 100, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spd": -1}, "stat_target": "enemy", "stat_chance": 0.15},
		"z_power": 160, "description": "Focuses mirror-bright energy into a piercing steel beam."
	},

	# === FAIRY ===
	"star_chime": {
		"id": "star_chime", "name": "Star Chime", "type": "Fairy", "category": "special",
		"power": 50, "accuracy": 100, "pp": 25, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {}, "z_power": 100,
		"description": "Rings a shimmering chord of twilight starlight."
	},
	"moonlit_gleam": {
		"id": "moonlit_gleam", "name": "Moonlit Gleam", "type": "Fairy", "category": "special",
		"power": 95, "accuracy": 100, "pp": 15, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"spa": -1}, "stat_target": "enemy", "stat_chance": 0.3},
		"z_power": 175, "description": "Calls down lunar radiance that may lower the foe's Sp. Atk."
	},
	"royal_grace": {
		"id": "royal_grace", "name": "Royal Grace", "type": "Fairy", "category": "physical",
		"power": 90, "accuracy": 95, "pp": 10, "priority": 0, "crit_stage": 0,
		"target": "enemy", "effect": {"stat_changes": {"atk": -1}, "stat_target": "enemy", "stat_chance": 0.15},
		"z_power": 175, "description": "A dazzling ribbon strike imbued with fairy majesty."
	}
}

## Z-Moves for all 18 elemental types
const Z_MOVES: Dictionary = {
	"Normal": {"id": "z_normal", "name": "Breakneck Blitz", "type": "Normal", "crystal_id": "normalium_z", "base_power": 160, "description": "Builds colossal momentum and rams the foe at full speed."},
	"Fire": {"id": "z_fire", "name": "Inferno Overdrive", "type": "Fire", "crystal_id": "firium_z", "base_power": 160, "description": "Unleashes an intense firestorm that incinerates the arena."},
	"Water": {"id": "z_water", "name": "Hydro Vortex", "type": "Water", "crystal_id": "waterium_z", "base_power": 160, "description": "Spins a towering whirlpool that engulfs the target."},
	"Electric": {"id": "z_electric", "name": "Gigavolt Havoc", "type": "Electric", "crystal_id": "electrium_z", "base_power": 160, "description": "Discharges an arena-shaking bolt of concentrated voltage."},
	"Grass": {"id": "z_grass", "name": "Bloom Doom", "type": "Grass", "crystal_id": "grassium_z", "base_power": 160, "description": "Erupts a radiant floral tempest fueled by Z-Power."},
	"Ice": {"id": "z_ice", "name": "Subzero Slammer", "type": "Ice", "crystal_id": "icium_z", "base_power": 160, "description": "Flash-freezes the sky and crashes glacial peaks onto the foe."},
	"Fighting": {"id": "z_fighting", "name": "All-Out Pummeling", "type": "Fighting", "crystal_id": "fightinium_z", "base_power": 160, "description": "Delivers a blinding barrage of championship-grade blows."},
	"Poison": {"id": "z_poison", "name": "Acid Downpour", "type": "Poison", "crystal_id": "poisonium_z", "base_power": 160, "description": "Summons a venomous swamp cloud over the opposing creature."},
	"Ground": {"id": "z_ground", "name": "Tectonic Rage", "type": "Ground", "crystal_id": "groundium_z", "base_power": 160, "description": "Burrows beneath the stadium and triggers a volcanic quake."},
	"Flying": {"id": "z_flying", "name": "Supersonic Skystrike", "type": "Flying", "crystal_id": "flyinium_z", "base_power": 160, "description": "Soars into the clouds and plunges faster than sound."},
	"Psychic": {"id": "z_psychic", "name": "Shattered Psyche", "type": "Psychic", "crystal_id": "psychium_z", "base_power": 160, "description": "Shatters gravity around the foe with concentrated mind-power."},
	"Bug": {"id": "z_bug", "name": "Savage Spin-Out", "type": "Bug", "crystal_id": "buginium_z", "base_power": 160, "description": "Wraps the foe in golden silk and hurls them sky-high."},
	"Rock": {"id": "z_rock", "name": "Continental Crush", "type": "Rock", "crystal_id": "rockium_z", "base_power": 160, "description": "Calls down a mountain-sized monolith to flatten the foe."},
	"Ghost": {"id": "z_ghost", "name": "Never-Ending Nightmare", "type": "Ghost", "crystal_id": "ghostium_z", "base_power": 160, "description": "Pulls the target into a swirling spectral mirage."},
	"Dragon": {"id": "z_dragon", "name": "Devastating Drake", "type": "Dragon", "crystal_id": "dragonium_z", "base_power": 160, "description": "Projects a colossal draconic aura that obliterates all foes."},
	"Dark": {"id": "z_dark", "name": "Black Hole Eclipse", "type": "Dark", "crystal_id": "darkinium_z", "base_power": 160, "description": "Opens a crushing gravitational void fed by Z-Power."},
	"Steel": {"id": "z_steel", "name": "Corkscrew Crash", "type": "Steel", "crystal_id": "steelium_z", "base_power": 160, "description": "Spins at terrifying speed like a steel drill through armor."},
	"Fairy": {"id": "z_fairy", "name": "Twinkle Tackle", "type": "Fairy", "crystal_id": "fairium_z", "base_power": 160, "description": "Encases the stadium in rainbow light before a joyous slam."}
}

## 6 Signature Z-Moves for hero/rival/champion/box-art aces
const SIGNATURE_Z_MOVES: Dictionary = {
	"sylvanlord": {
		"id": "sig_z_sylvanlord",
		"name": "Verdant Cataclysm",
		"type": "Grass",
		"category": "physical",
		"power": 195,
		"crystal_id": "sylvanium_z",
		"effect": {"stat_changes": {"atk": 1}, "stat_target": "self"},
		"description": "Sylvanlord summons an ancient royal forest to crush the foe and boost Attack."
	},
	"solarmonarch": {
		"id": "sig_z_solarmonarch",
		"name": "Solar Inferno Strike",
		"type": "Fire",
		"category": "special",
		"power": 195,
		"crystal_id": "solarium_z",
		"effect": {"status": "burn", "status_chance": 1.0},
		"description": "Solarmonarch ignites a miniature sun that guarantees a burn."
	},
	"tidewarden": {
		"id": "sig_z_tidewarden",
		"name": "Abyssal Maelstrom",
		"type": "Water",
		"category": "physical",
		"power": 195,
		"crystal_id": "tidarium_z",
		"effect": {"stat_changes": {"def": 1}, "stat_target": "self"},
		"description": "Tidewarden parts a tidal fortress, crashing down while raising Defense."
	},
	"stormwyrm": {
		"id": "sig_z_stormwyrm",
		"name": "Tempest Sovereign Bolt",
		"type": "Electric",
		"category": "special",
		"power": 200,
		"crystal_id": "stormium_z",
		"effect": {"status": "paralyze", "status_chance": 1.0},
		"description": "Stormwyrm splits the storm clouds with a paralytic thunderbolt."
	},
	"astralseraph": {
		"id": "sig_z_astralseraph",
		"name": "Celestial Judgment",
		"type": "Fairy",
		"category": "special",
		"power": 200,
		"crystal_id": "seraphium_z",
		"effect": {"heal_ratio": 0.25},
		"description": "Champion Aurelia's signature beam of dawn light that heals the user."
	},
	"eclipsesovereign": {
		"id": "sig_z_eclipsesovereign",
		"name": "Umbral Eclipse Ruin",
		"type": "Dark",
		"category": "special",
		"power": 210,
		"crystal_id": "eclipsium_z",
		"effect": {"stat_changes": {"spa": 1, "spe": 1}, "stat_target": "self"},
		"description": "Eclipse Sovereign blots out the stadium sky and surges in power."
	}
}

## Max Moves for all 18 types + Max Guard for status moves
const MAX_MOVES: Dictionary = {
	"Normal": {"id": "max_strike", "name": "Max Strike", "type": "Normal", "effect": {"stat_changes": {"spe": -1}, "stat_target": "enemy"}},
	"Fire": {"id": "max_flare", "name": "Max Flare", "type": "Fire", "effect": {"weather": "sun"}},
	"Water": {"id": "max_geyser", "name": "Max Geyser", "type": "Water", "effect": {"weather": "rain"}},
	"Electric": {"id": "max_lightning", "name": "Max Lightning", "type": "Electric", "effect": {"terrain": "electric"}},
	"Grass": {"id": "max_overgrowth", "name": "Max Overgrowth", "type": "Grass", "effect": {"terrain": "grassy"}},
	"Ice": {"id": "max_hailstorm", "name": "Max Hailstorm", "type": "Ice", "effect": {"weather": "hail"}},
	"Fighting": {"id": "max_knuckle", "name": "Max Knuckle", "type": "Fighting", "effect": {"stat_changes": {"atk": 1}, "stat_target": "self"}},
	"Poison": {"id": "max_ooze", "name": "Max Ooze", "type": "Poison", "effect": {"stat_changes": {"spa": 1}, "stat_target": "self"}},
	"Ground": {"id": "max_quake", "name": "Max Quake", "type": "Ground", "effect": {"stat_changes": {"spd": 1}, "stat_target": "self"}},
	"Flying": {"id": "max_airstream", "name": "Max Airstream", "type": "Flying", "effect": {"stat_changes": {"spe": 1}, "stat_target": "self"}},
	"Psychic": {"id": "max_mindstorm", "name": "Max Mindstorm", "type": "Psychic", "effect": {"terrain": "psychic"}},
	"Bug": {"id": "max_flutterby", "name": "Max Flutterby", "type": "Bug", "effect": {"stat_changes": {"spa": -1}, "stat_target": "enemy"}},
	"Rock": {"id": "max_rockfall", "name": "Max Rockfall", "type": "Rock", "effect": {"weather": "sand"}},
	"Ghost": {"id": "max_phantasm", "name": "Max Phantasm", "type": "Ghost", "effect": {"stat_changes": {"def": -1}, "stat_target": "enemy"}},
	"Dragon": {"id": "max_wyrmwind", "name": "Max Wyrmwind", "type": "Dragon", "effect": {"stat_changes": {"atk": -1}, "stat_target": "enemy"}},
	"Dark": {"id": "max_darkness", "name": "Max Darkness", "type": "Dark", "effect": {"stat_changes": {"spd": -1}, "stat_target": "enemy"}},
	"Steel": {"id": "max_steelspike", "name": "Max Steelspike", "type": "Steel", "effect": {"stat_changes": {"def": 1}, "stat_target": "self"}},
	"Fairy": {"id": "max_starfall", "name": "Max Starfall", "type": "Fairy", "effect": {"terrain": "misty"}}
}

## 7 Signature Gigantamax (G-Max) Moves
const GMAX_MOVES: Dictionary = {
	"sylvanlord": {
		"id": "gmax_thornbound",
		"name": "G-Max Thornbound",
		"type": "Grass",
		"power": 160,
		"effect": {"terrain": "grassy", "stat_changes": {"spe": -1}, "stat_target": "enemy"},
		"description": "Colossal briars wrap the stadium floor, trapping and slowing the foe."
	},
	"solarmonarch": {
		"id": "gmax_crownflame",
		"name": "G-Max Crownflame",
		"type": "Fire",
		"power": 160,
		"effect": {"weather": "sun", "status": "burn", "status_chance": 0.5},
		"description": "A towering royal bonfire rains cinders and scorches the foe."
	},
	"tidewarden": {
		"id": "gmax_tidal_bastion",
		"name": "G-Max Tidal Bastion",
		"type": "Water",
		"power": 160,
		"effect": {"weather": "rain", "stat_changes": {"def": 1}, "stat_target": "self"},
		"description": "A colossal fortress wave crashes down while shielding the user."
	},
	"galehawk": {
		"id": "gmax_cyclone_roar",
		"name": "G-Max Cyclone Roar",
		"type": "Flying",
		"power": 150,
		"effect": {"stat_changes": {"spe": 1}, "stat_target": "self"},
		"description": "A roaring armored vortex blasts the arena and boosts Speed."
	},
	"ironcoloss": {
		"id": "gmax_citadel_slam",
		"name": "G-Max Citadel Slam",
		"type": "Steel",
		"power": 160,
		"effect": {"stat_changes": {"def": -1}, "stat_target": "enemy"},
		"description": "Drops a titanic steel bastion that fractures enemy defenses."
	},
	"stormwyrm": {
		"id": "gmax_voltstrike",
		"name": "G-Max Voltstrike",
		"type": "Electric",
		"power": 160,
		"effect": {"terrain": "electric", "status": "paralyze", "status_chance": 0.5},
		"description": "Overloads the stadium spires with a massive crackling thunderstrike."
	},
	"eclipsesovereign": {
		"id": "gmax_eternal_umbra",
		"name": "G-Max Eternal Umbra",
		"type": "Dark",
		"power": 175,
		"effect": {"stat_changes": {"atk": 1, "spa": 1}, "stat_target": "self"},
		"description": "Engulfs the arena in the Darkest Day's twilight surge."
	},
	"venomonarch": {
		"id": "gmax_toxic_shroud",
		"name": "G-Max Toxic Shroud",
		"type": "Poison",
		"power": 155,
		"effect": {"status": "poison", "status_chance": 1.0},
		"description": "Blankets the stadium in glowing pollen that poisons the foe."
	},
	"quakewarden": {
		"id": "gmax_faultline",
		"name": "G-Max Faultline",
		"type": "Ground",
		"power": 165,
		"effect": {"stat_changes": {"spd": -1, "def": -1}, "stat_target": "enemy"},
		"description": "Splits the arena floor with a tectonic shockwave that lowers foe defenses."
	}
}


static func get_move(move_id: String) -> Dictionary:
	if MOVES.has(move_id):
		return MOVES[move_id].duplicate(true)
	return {}


static func get_all_moves() -> Array:
	var result: Array = []
	for key in MOVES.keys():
		result.append(MOVES[key].duplicate(true))
	return result


static func get_z_move_for_type(type_name: String) -> Dictionary:
	if Z_MOVES.has(type_name):
		return Z_MOVES[type_name].duplicate(true)
	return Z_MOVES["Normal"].duplicate(true)


static func get_z_move(base_move_id: String, species_id: String = "") -> Dictionary:
	var base: Dictionary = get_move(base_move_id)
	if base.is_empty():
		return {}
	if species_id != "" and SIGNATURE_Z_MOVES.has(species_id):
		var sig: Dictionary = SIGNATURE_Z_MOVES[species_id]
		if sig.get("type", "") == base.get("type", ""):
			var copy: Dictionary = sig.duplicate(true)
			copy["is_z_move"] = true
			copy["is_signature"] = true
			copy["accuracy"] = 0
			copy["pp"] = 1
			return copy
	var t_name: String = str(base.get("type", "Normal"))
	var z_def: Dictionary = get_z_move_for_type(t_name)
	var power: int = int(base.get("z_power", z_def.get("base_power", 160)))
	if base.get("category", "") == "status":
		power = 0
	return {
		"id": z_def["id"],
		"name": z_def["name"],
		"type": t_name,
		"category": base.get("category", "special"),
		"power": max(power, 100) if base.get("category", "") != "status" else 0,
		"accuracy": 0,
		"pp": 1,
		"priority": int(base.get("priority", 0)),
		"crit_stage": int(base.get("crit_stage", 0)),
		"target": base.get("target", "enemy"),
		"effect": base.get("effect", {}).duplicate(true),
		"is_z_move": true,
		"is_signature": false,
		"crystal_id": z_def["crystal_id"],
		"description": z_def["description"]
	}


static func get_max_move(base_move_id: String, species_id: String = "", is_gmax: bool = false) -> Dictionary:
	var base: Dictionary = get_move(base_move_id)
	if base.is_empty():
		return {}
	if base.get("category", "") == "status":
		return {
			"id": "max_guard",
			"name": "Max Guard",
			"type": "Normal",
			"category": "status",
			"power": 0,
			"accuracy": 0,
			"pp": 1,
			"priority": 4,
			"target": "self",
			"effect": {"protect": true},
			"is_max_move": true,
			"is_gmax_move": false,
			"description": "Raises a colossal Dynamax barrier to nullify incoming moves."
		}
	var t_name: String = str(base.get("type", "Normal"))
	if is_gmax and species_id != "" and GMAX_MOVES.has(species_id):
		var gmax: Dictionary = GMAX_MOVES[species_id]
		if gmax.get("type", "") == t_name:
			return {
				"id": gmax["id"],
				"name": gmax["name"],
				"type": t_name,
				"category": base.get("category", "physical"),
				"power": int(gmax["power"]),
				"accuracy": 0,
				"pp": 1,
				"priority": 0,
				"target": "enemy",
				"effect": gmax["effect"].duplicate(true),
				"is_max_move": true,
				"is_gmax_move": true,
				"description": gmax["description"]
			}
	var m_def: Dictionary = MAX_MOVES.get(t_name, MAX_MOVES["Normal"])
	var base_pow: int = int(base.get("power", 60))
	var max_pow: int = 110
	if base_pow >= 100:
		max_pow = 140
	elif base_pow >= 80:
		max_pow = 130
	elif base_pow >= 60:
		max_pow = 120
	return {
		"id": m_def["id"],
		"name": m_def["name"],
		"type": t_name,
		"category": base.get("category", "physical"),
		"power": max_pow,
		"accuracy": 0,
		"pp": 1,
		"priority": 0,
		"target": "enemy",
		"effect": m_def["effect"].duplicate(true),
		"is_max_move": true,
		"is_gmax_move": false,
		"description": "A Dynamax-empowered strike of " + t_name + " energy."
	}
