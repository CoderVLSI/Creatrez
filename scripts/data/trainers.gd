class_name CreatrezTrainers
extends RefCounted

## Major story trainers, 4 themed Stadium Gym Leaders, Rival Leo, Champion Aurelia,
## Chairman Malakor, Eclipse Syndicate, and Wild Area encounter tables per zone.

const TRAINERS: Dictionary = {
	"prof_alder": {
		"id": "prof_alder",
		"name": "Professor Alder",
		"title": "Crownhold Researcher",
		"role": "mentor",
		"zone": "oakhaven_village",
		"color": "#10B981",
		"reward_money": 0,
		"is_stadium": false,
		"party": []
	},

	# === RIVAL LEO (3 encounters) ===
	"rival_leo_1": {
		"id": "rival_leo_1",
		"name": "Leo",
		"title": "Rival Challenger",
		"role": "rival",
		"zone": "oakhaven_village",
		"color": "#F59E0B",
		"reward_money": 600,
		"is_stadium": false,
		"intro_line": "No holding back! Our very first battle as Crownhold Challengers starts right now!",
		"defeat_line": "Whoa, you're already reading my moves! Just wait till we hit the Stadiums!",
		"party": [
			{"species_id": "gustwing", "level": 4, "moves": ["tackle", "gust_slash"]},
			{"species_id": "voltpip", "level": 5, "moves": ["tackle", "spark_nip"]}
		]
	},
	"rival_leo_2": {
		"id": "rival_leo_2",
		"name": "Leo",
		"title": "Rival Challenger",
		"role": "rival",
		"zone": "wild_area_north",
		"color": "#F59E0B",
		"reward_money": 1800,
		"is_stadium": false,
		"gimmick": "dynamax",
		"intro_line": "My Wishing Star is pulsing like crazy—let's see who's mastered the Wild Area!",
		"defeat_line": "You crushed it! Go show those Gym Leaders what Oakhaven Challengers are made of!",
		"party": [
			{"species_id": "sparklynx", "level": 22, "moves": ["spark_nip", "quick_dash", "storm_pounce"]},
			{"species_id": "galehawk", "level": 23, "moves": ["gust_slash", "steel_bash", "aero_cutter"]},
			{"species_id": "brierknave", "level": 25, "moves": ["vine_lance", "brawler_jab", "iron_bulk"], "can_dynamax": true}
		]
	},
	"rival_leo_3": {
		"id": "rival_leo_3",
		"name": "Leo",
		"title": "Cup Semifinalist",
		"role": "rival",
		"zone": "crownhold_arena",
		"color": "#F59E0B",
		"reward_money": 5200,
		"is_stadium": true,
		"crowd_hype_start": 4,
		"gimmick": "gmax",
		"intro_line": "This is it—the Crownhold Arena roar! Let's give the crowd the battle they'll never forget!",
		"defeat_line": "Heh... guess the crown's yours to claim. Go beat Champion Aurelia for both of us!",
		"party": [
			{"species_id": "sparklynx", "level": 41, "moves": ["volt_lance", "storm_pounce", "hyper_pulse", "quick_dash"]},
			{"species_id": "galehawk", "level": 42, "moves": ["aero_cutter", "sky_sovereign", "iron_citadel", "guard_stance"]},
			{"species_id": "sylvanlord", "level": 43, "moves": ["sylvan_blade", "valor_strike", "bloom_ward", "iron_bulk"]},
			{"species_id": "ironcoloss", "level": 45, "moves": ["iron_citadel", "valor_strike", "titan_breaker", "tectonic_slam"], "can_gmax": true}
		]
	},

	# === ECLIPSE SYNDICATE ===
	"grunt_eclipse_1": {
		"id": "grunt_eclipse_1",
		"name": "Eclipse Scout",
		"title": "Crownhold Energy Operative",
		"role": "villain",
		"zone": "dynamax_den",
		"color": "#7C3AED",
		"reward_money": 1200,
		"is_stadium": false,
		"intro_line": "Step away from the Wishing Star crater! Chairman Malakor ordered this den secured!",
		"defeat_line": "Gah! You don't understand—Crownhold needs infinite energy before the sky burns dry!",
		"party": [
			{"species_id": "pebblo", "level": 16, "moves": ["stone_toss", "dust_kick", "iron_bulk"]},
			{"species_id": "pyrehound", "level": 18, "moves": ["ember_snap", "snarl_bite", "quick_dash"]}
		]
	},

	# === 4 STADIUM GYM LEADERS ===
	"gym_fern": {
		"id": "gym_fern",
		"name": "Fern",
		"title": "Verdant Stadium Leader",
		"role": "gym_leader",
		"gym_index": 1,
		"specialty": "Grass",
		"badge_id": "verdant_badge",
		"badge_name": "Verdant Badge",
		"zone": "verdant_stadium",
		"color": "#4ADE80",
		"reward_money": 2400,
		"is_stadium": true,
		"crowd_hype_start": 2,
		"gimmick": "dynamax",
		"intro_line": "Welcome to Verdant Stadium! Grow steady roots—my blooming squad never bends!",
		"defeat_line": "Splendid growth! You've earned the Verdant Badge and the roar of this crowd!",
		"party": [
			{"species_id": "brierknave", "level": 19, "moves": ["leaf_dart", "vine_lance", "brawler_jab"]},
			{"species_id": "sproutling", "level": 18, "moves": ["leaf_dart", "rally_cry", "giga_sap"]},
			{"species_id": "thornmaiden", "level": 21, "moves": ["giga_sap", "star_chime", "bloom_ward", "moonlit_gleam"], "can_dynamax": true}
		]
	},
	"gym_forge": {
		"id": "gym_forge",
		"name": "Forge",
		"title": "Crucible Stadium Leader",
		"role": "gym_leader",
		"gym_index": 2,
		"specialty": "Fire",
		"badge_id": "crucible_badge",
		"badge_name": "Crucible Badge",
		"zone": "crucible_stadium",
		"color": "#F97316",
		"reward_money": 3200,
		"is_stadium": true,
		"crowd_hype_start": 3,
		"gimmick": "mega",
		"intro_line": "Hear the furnace roar! In Crucible Stadium, only steel tempered by flame survives!",
		"defeat_line": "Blazing brilliant! Take the Crucible Badge—your Mega spark burns fierce!",
		"party": [
			{"species_id": "pyrehound", "level": 26, "moves": ["flare_slash", "snarl_bite", "night_slash"]},
			{"species_id": "bastionite", "level": 27, "moves": ["bastion_rock", "steel_bash", "iron_bulk"]},
			{"species_id": "magmacore", "level": 29, "moves": ["crown_flare", "bastion_rock", "earth_pulse", "flare_slash"], "held_item": "magmacorite", "can_mega": true}
		]
	},
	"gym_marina": {
		"id": "gym_marina",
		"name": "Marina",
		"title": "Maelstrom Stadium Leader",
		"role": "gym_leader",
		"gym_index": 3,
		"specialty": "Water",
		"badge_id": "maelstrom_badge",
		"badge_name": "Maelstrom Badge",
		"zone": "maelstrom_stadium",
		"color": "#38BDF8",
		"reward_money": 4000,
		"is_stadium": true,
		"crowd_hype_start": 3,
		"gimmick": "z_move",
		"intro_line": "Ride the crest or sink beneath the frost! Let's unveil the Z-Power of the tides!",
		"defeat_line": "Magnificent poise! The Maelstrom Badge shines brighter in your hands!",
		"party": [
			{"species_id": "crestknight", "level": 33, "moves": ["abyss_lance", "steel_bash", "aqua_jet"]},
			{"species_id": "tidewarden", "level": 34, "moves": ["abyss_lance", "iron_citadel", "silver_flash", "guard_stance"]},
			{"species_id": "glacialis", "level": 36, "moves": ["glacier_beam", "tide_burst", "hydro_cannonade", "blizzard_howl"], "held_item": "waterium_z", "can_z_move": true}
		]
	},
	"gym_volta": {
		"id": "gym_volta",
		"name": "Volta",
		"title": "Stormspire Stadium Leader",
		"role": "gym_leader",
		"gym_index": 4,
		"specialty": "Electric",
		"badge_id": "stormspire_badge",
		"badge_name": "Stormspire Badge",
		"zone": "stormspire_stadium",
		"color": "#FACC15",
		"reward_money": 4800,
		"is_stadium": true,
		"crowd_hype_start": 4,
		"gimmick": "gmax",
		"intro_line": "Crank the speakers to maximum! Let's shake Stormspire with Gigantamax thunder!",
		"defeat_line": "Electrifying finale! You've got all four badges—the Champion Cup awaits you!",
		"party": [
			{"species_id": "sparklynx", "level": 39, "moves": ["volt_lance", "storm_pounce", "hyper_pulse", "quick_dash"]},
			{"species_id": "galehawk", "level": 40, "moves": ["sky_sovereign", "aero_cutter", "iron_citadel", "guard_stance"]},
			{"species_id": "bastionite", "level": 40, "moves": ["tectonic_slam", "iron_citadel", "meteor_crash", "iron_bulk"]},
			{"species_id": "stormwyrm", "level": 42, "moves": ["thunder_surge", "drake_pulse", "volt_lance", "sovereign_rend"], "can_gmax": true}
		]
	},

	# === ELITE FOUR ===
	"elite_lyra": {
		"id": "elite_lyra",
		"name": "Lyra",
		"title": "Elite Four — Starlight",
		"role": "elite_four",
		"elite_index": 1,
		"specialty": "Fairy",
		"zone": "crownhold_arena",
		"color": "#EC4899",
		"reward_money": 6200,
		"is_stadium": true,
		"crowd_hype_start": 4,
		"gimmick": "mega",
		"intro_line": "The constellations foretold your arrival. Let us weave a radiant battle beneath the arena dome!",
		"defeat_line": "Dazzling! Your bond shines even brighter than Oraclefey's starlight.",
		"party": [
			{"species_id": "sagepaca", "level": 44, "moves": ["astral_ray", "calm_aura", "hyper_pulse", "mind_spark"]},
			{"species_id": "starfey", "level": 44, "moves": ["astral_ray", "star_chime", "calm_aura", "moonlit_gleam"]},
			{"species_id": "thornmaiden", "level": 45, "moves": ["moonlit_gleam", "royal_grace", "giga_sap", "bloom_ward"]},
			{"species_id": "oraclefey", "level": 47, "moves": ["moonlit_gleam", "astral_ray", "royal_grace", "calm_aura"], "held_item": "oracleite", "can_mega": true}
		]
	},
	"elite_korg": {
		"id": "elite_korg",
		"name": "Korg",
		"title": "Elite Four — Faultline",
		"role": "elite_four",
		"elite_index": 2,
		"specialty": "Ground",
		"zone": "crownhold_arena",
		"color": "#D97706",
		"reward_money": 6400,
		"is_stadium": true,
		"crowd_hype_start": 4,
		"gimmick": "gmax",
		"intro_line": "Feel the stadium floor rumble! My Faultline giants never take a single step back!",
		"defeat_line": "Ha! Solid as bedrock, Challenger! You've got what it takes to shake the summit!",
		"party": [
			{"species_id": "sandbrawler", "level": 45, "moves": ["valor_strike", "tectonic_slam", "iron_bulk", "dust_kick"]},
			{"species_id": "voltgolem", "level": 46, "moves": ["volt_lance", "meteor_crash", "thunder_surge", "bastion_rock"]},
			{"species_id": "pyrodragon", "level": 47, "moves": ["crown_flare", "drake_pulse", "sovereign_rend", "flare_slash"]},
			{"species_id": "quakewarden", "level": 48, "moves": ["tectonic_slam", "titan_breaker", "earth_pulse", "iron_bulk"], "can_gmax": true}
		]
	},
	"elite_vesper": {
		"id": "elite_vesper",
		"name": "Vesper",
		"title": "Elite Four — Twilight",
		"role": "elite_four",
		"elite_index": 3,
		"specialty": "Ghost",
		"zone": "crownhold_arena",
		"color": "#7C3AED",
		"reward_money": 6600,
		"is_stadium": true,
		"crowd_hype_start": 5,
		"gimmick": "mega",
		"intro_line": "Shadows lengthen beneath the floodlights... can your resolve outlast the twilight?",
		"defeat_line": "Remarkable... you pierced every mirage and stood unshaken in the dark.",
		"party": [
			{"species_id": "blightwisp", "level": 46, "moves": ["toxic_wave", "spectral_flare", "phantom_claw", "shadow_sneak"]},
			{"species_id": "venomonarch", "level": 46, "moves": ["toxic_wave", "aero_cutter", "swarm_scythe", "calm_aura"]},
			{"species_id": "dreadknight", "level": 47, "moves": ["night_slash", "iron_citadel", "eclipse_beam", "valor_strike"]},
			{"species_id": "reaperwraith", "level": 49, "moves": ["spectral_flare", "eclipse_beam", "phantom_claw", "night_slash"], "held_item": "reaperite", "can_mega": true}
		]
	},
	"elite_nyx": {
		"id": "elite_nyx",
		"name": "Nyx",
		"title": "Elite Four — Permafrost",
		"role": "elite_four",
		"elite_index": 4,
		"specialty": "Ice",
		"zone": "crownhold_arena",
		"color": "#38BDF8",
		"reward_money": 6800,
		"is_stadium": true,
		"crowd_hype_start": 5,
		"gimmick": "mega",
		"intro_line": "Only those who endure subzero steel earn the right to face Champion Aurelia.",
		"defeat_line": "Cold perfection melted by fierce heart. Go—the Grand Finals await you.",
		"party": [
			{"species_id": "frostfang", "level": 47, "moves": ["glacier_beam", "steel_bash", "frost_shard", "iron_bulk"]},
			{"species_id": "lotusleviathan", "level": 47, "moves": ["hydro_cannonade", "giga_sap", "bloom_ward", "sylvan_blade"]},
			{"species_id": "glacialis", "level": 48, "moves": ["blizzard_howl", "glacier_beam", "hydro_cannonade", "tide_burst"]},
			{"species_id": "cryoknight", "level": 50, "moves": ["iron_citadel", "blizzard_howl", "glacier_beam", "frost_shard"], "held_item": "cryonite", "can_mega": true}
		]
	},

	# === DARKEST DAY CLIMAX ===
	"chairman_malakor": {
		"id": "chairman_malakor",
		"name": "Chairman Malakor",
		"title": "Architect of the Darkest Day",
		"role": "villain_boss",
		"zone": "eclipse_sanctum",
		"color": "#9333EA",
		"reward_money": 8000,
		"is_stadium": true,
		"crowd_hype_start": 5,
		"gimmick": "gmax",
		"intro_line": "A thousand years from now, Crownhold's energy would fade! I alone will command Eclipse Sovereign!",
		"defeat_line": "Impossible... the Eclipse halo shattered! Its power refuses to bow to fear...",
		"party": [
			{"species_id": "bastionite", "level": 46, "moves": ["meteor_crash", "iron_citadel", "tectonic_slam", "guard_stance"]},
			{"species_id": "dreadknight", "level": 47, "moves": ["iron_citadel", "eclipse_beam", "night_slash", "valor_strike"]},
			{"species_id": "solarmonarch", "level": 48, "moves": ["crown_flare", "eclipse_beam", "blaze_charge", "night_slash"]},
			{"species_id": "eclipsesovereign", "level": 50, "moves": ["eclipse_beam", "sovereign_rend", "drake_pulse", "toxic_wave"], "held_item": "eclipsite", "can_gmax": true}
		]
	},

	# === CHAMPION CUP GRAND FINALS ===
	"champion_aurelia": {
		"id": "champion_aurelia",
		"name": "Champion Aurelia",
		"title": "Undefeated Monarch",
		"role": "champion",
		"zone": "crownhold_arena",
		"color": "#EC4899",
		"reward_money": 15000,
		"is_stadium": true,
		"crowd_hype_start": 5,
		"gimmick": "mega",
		"intro_line": "You saved Crownhold from the Darkest Day—now let's have a champion battle for the ages!",
		"defeat_line": "Incredible! The stadium has a new monarch! Long live the Champion of Crownhold!",
		"party": [
			{"species_id": "phoenixal", "level": 49, "moves": ["crown_flare", "sky_sovereign", "aero_cutter", "blaze_charge"]},
			{"species_id": "glacialis", "level": 49, "moves": ["glacier_beam", "blizzard_howl", "hydro_cannonade", "tide_burst"]},
			{"species_id": "stormwyrm", "level": 50, "moves": ["thunder_surge", "drake_pulse", "sovereign_rend", "volt_lance"]},
			{"species_id": "pyrodragon", "level": 50, "moves": ["sovereign_rend", "crown_flare", "drake_pulse", "blaze_charge"]},
			{"species_id": "astralseraph", "level": 52, "moves": ["moonlit_gleam", "astral_ray", "calm_aura", "royal_grace"], "held_item": "seraphite", "can_mega": true}
		]
	}
}

## Wild encounter tables per zone. Each entry has species_id, min_level, max_level, weight, optional is_dynamax / is_gmax.
const ENCOUNTERS: Dictionary = {
	"oakhaven_meadow": [
		{"species_id": "voltpip", "min_level": 3, "max_level": 5, "weight": 14},
		{"species_id": "fluffkin", "min_level": 3, "max_level": 5, "weight": 14},
		{"species_id": "pebblo", "min_level": 3, "max_level": 5, "weight": 12},
		{"species_id": "grubmite", "min_level": 3, "max_level": 5, "weight": 12},
		{"species_id": "claypup", "min_level": 3, "max_level": 6, "weight": 10},
		{"species_id": "gustwing", "min_level": 3, "max_level": 5, "weight": 10},
		{"species_id": "wisplet", "min_level": 3, "max_level": 5, "weight": 10},
		{"species_id": "lunapix", "min_level": 3, "max_level": 5, "weight": 9},
		{"species_id": "kelpling", "min_level": 4, "max_level": 6, "weight": 9}
	],
	"route_1": [
		{"species_id": "gustwing", "min_level": 5, "max_level": 8, "weight": 25},
		{"species_id": "voltpip", "min_level": 5, "max_level": 8, "weight": 25},
		{"species_id": "fluffkin", "min_level": 5, "max_level": 8, "weight": 20},
		{"species_id": "pebblo", "min_level": 6, "max_level": 9, "weight": 15},
		{"species_id": "grubmite", "min_level": 5, "max_level": 8, "weight": 15}
	],
	"wild_area_south": [
		{"species_id": "voltpip", "min_level": 3, "max_level": 6, "weight": 14},
		{"species_id": "fluffkin", "min_level": 3, "max_level": 5, "weight": 12},
		{"species_id": "pebblo", "min_level": 4, "max_level": 6, "weight": 12},
		{"species_id": "grubmite", "min_level": 3, "max_level": 5, "weight": 11},
		{"species_id": "claypup", "min_level": 3, "max_level": 6, "weight": 11},
		{"species_id": "gustwing", "min_level": 3, "max_level": 5, "weight": 10},
		{"species_id": "wisplet", "min_level": 4, "max_level": 6, "weight": 8},
		{"species_id": "lunapix", "min_level": 4, "max_level": 6, "weight": 8},
		{"species_id": "drakember", "min_level": 4, "max_level": 6, "weight": 7},
		{"species_id": "rimekit", "min_level": 4, "max_level": 6, "weight": 7}
	],
	"wild_area_north": [
		{"species_id": "sparklynx", "min_level": 20, "max_level": 26, "weight": 14},
		{"species_id": "galehawk", "min_level": 22, "max_level": 27, "weight": 12},
		{"species_id": "bastionite", "min_level": 24, "max_level": 28, "weight": 10},
		{"species_id": "sagepaca", "min_level": 20, "max_level": 25, "weight": 10},
		{"species_id": "duskveil", "min_level": 22, "max_level": 27, "weight": 10},
		{"species_id": "starfey", "min_level": 22, "max_level": 26, "weight": 10},
		{"species_id": "sandbrawler", "min_level": 22, "max_level": 27, "weight": 10},
		{"species_id": "fulgurite", "min_level": 22, "max_level": 26, "weight": 10},
		{"species_id": "smoglet", "min_level": 20, "max_level": 24, "weight": 8},
		{"species_id": "thornmaiden", "min_level": 23, "max_level": 27, "weight": 3},
		{"species_id": "magmacore", "min_level": 25, "max_level": 29, "weight": 3}
	],
	"dynamax_den": [
		{"species_id": "galehawk", "min_level": 24, "max_level": 28, "weight": 22, "is_dynamax": true, "is_gmax": true},
		{"species_id": "venomonarch", "min_level": 26, "max_level": 30, "weight": 20, "is_dynamax": true, "is_gmax": true},
		{"species_id": "quakewarden", "min_level": 30, "max_level": 34, "weight": 18, "is_dynamax": true, "is_gmax": true},
		{"species_id": "bastionite", "min_level": 26, "max_level": 30, "weight": 15, "is_dynamax": true, "is_gmax": false},
		{"species_id": "stormwyrm", "min_level": 32, "max_level": 36, "weight": 15, "is_dynamax": true, "is_gmax": true},
		{"species_id": "ironcoloss", "min_level": 34, "max_level": 38, "weight": 10, "is_dynamax": true, "is_gmax": true}
	],
	"verdant_grove": [
		{"species_id": "sproutling", "min_level": 14, "max_level": 17, "weight": 18},
		{"species_id": "thornmaiden", "min_level": 16, "max_level": 20, "weight": 16},
		{"species_id": "toxispawn", "min_level": 15, "max_level": 19, "weight": 18},
		{"species_id": "venomonarch", "min_level": 26, "max_level": 29, "weight": 10},
		{"species_id": "lunapix", "min_level": 14, "max_level": 18, "weight": 16},
		{"species_id": "kelpling", "min_level": 15, "max_level": 19, "weight": 12},
		{"species_id": "gustwing", "min_level": 14, "max_level": 18, "weight": 10}
	],
	"crucible_ridge": [
		{"species_id": "cindercub", "min_level": 20, "max_level": 24, "weight": 14},
		{"species_id": "claypup", "min_level": 19, "max_level": 23, "weight": 14},
		{"species_id": "sandbrawler", "min_level": 22, "max_level": 26, "weight": 14},
		{"species_id": "drakember", "min_level": 20, "max_level": 24, "weight": 16},
		{"species_id": "cinderwyrm", "min_level": 24, "max_level": 29, "weight": 12},
		{"species_id": "magmacore", "min_level": 24, "max_level": 28, "weight": 15},
		{"species_id": "pebblo", "min_level": 20, "max_level": 24, "weight": 8},
		{"species_id": "bastionite", "min_level": 24, "max_level": 27, "weight": 7}
	],
	"maelstrom_coast": [
		{"species_id": "droplett", "min_level": 24, "max_level": 28, "weight": 14},
		{"species_id": "crestknight", "min_level": 26, "max_level": 30, "weight": 14},
		{"species_id": "rimekit", "min_level": 22, "max_level": 26, "weight": 16},
		{"species_id": "frostfang", "min_level": 26, "max_level": 30, "weight": 14},
		{"species_id": "lotusleviathan", "min_level": 26, "max_level": 31, "weight": 14},
		{"species_id": "glacialis", "min_level": 28, "max_level": 33, "weight": 16},
		{"species_id": "galehawk", "min_level": 27, "max_level": 31, "weight": 12}
	],
	"stormspire_peak": [
		{"species_id": "sparklynx", "min_level": 32, "max_level": 36, "weight": 14},
		{"species_id": "voltgolem", "min_level": 32, "max_level": 36, "weight": 16},
		{"species_id": "cryoknight", "min_level": 35, "max_level": 39, "weight": 12},
		{"species_id": "pyrodragon", "min_level": 38, "max_level": 42, "weight": 10},
		{"species_id": "phoenixal", "min_level": 38, "max_level": 42, "weight": 10},
		{"species_id": "stormwyrm", "min_level": 36, "max_level": 40, "weight": 16},
		{"species_id": "galehawk", "min_level": 32, "max_level": 36, "weight": 12},
		{"species_id": "ironcoloss", "min_level": 37, "max_level": 41, "weight": 10}
	],
	"eclipse_sanctum": [
		{"species_id": "duskveil", "min_level": 38, "max_level": 42, "weight": 12},
		{"species_id": "reaperwraith", "min_level": 42, "max_level": 46, "weight": 12},
		{"species_id": "blightwisp", "min_level": 40, "max_level": 44, "weight": 14},
		{"species_id": "dreadknight", "min_level": 42, "max_level": 46, "weight": 14},
		{"species_id": "oraclefey", "min_level": 42, "max_level": 46, "weight": 10},
		{"species_id": "quakewarden", "min_level": 42, "max_level": 46, "weight": 10},
		{"species_id": "solarmonarch", "min_level": 42, "max_level": 46, "weight": 10},
		{"species_id": "ironcoloss", "min_level": 42, "max_level": 46, "weight": 8},
		{"species_id": "eclipsesovereign", "min_level": 50, "max_level": 50, "weight": 10, "is_dynamax": true, "is_gmax": true}
	]
}


static func get_trainer(trainer_id: String) -> Dictionary:
	if TRAINERS.has(trainer_id):
		return TRAINERS[trainer_id].duplicate(true)
	return {}


static func get_all_trainers() -> Array:
	var result: Array = []
	for key in TRAINERS.keys():
		result.append(TRAINERS[key].duplicate(true))
	return result


static func get_gym_leaders() -> Array:
	var leaders: Array = []
	for key in TRAINERS.keys():
		var t: Dictionary = TRAINERS[key]
		if t.get("role", "") == "gym_leader":
			leaders.append(t.duplicate(true))
	leaders.sort_custom(func(a, b): return int(a.get("gym_index", 0)) < int(b.get("gym_index", 0)))
	return leaders


static func get_elite_four() -> Array:
	var elites: Array = []
	for key in TRAINERS.keys():
		var t: Dictionary = TRAINERS[key]
		if t.get("role", "") == "elite_four":
			elites.append(t.duplicate(true))
	elites.sort_custom(func(a, b): return int(a.get("elite_index", 0)) < int(b.get("elite_index", 0)))
	return elites


static func get_encounters(zone_id: String) -> Array:
	if ENCOUNTERS.has(zone_id):
		return ENCOUNTERS[zone_id].duplicate(true)
	return []
