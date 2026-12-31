class_name CreatrezItems
extends RefCounted

## Complete item catalog: Capture Orbs, Healing/Battle items, Mega Stones, Z-Crystals, Key Items.

const ITEMS: Dictionary = {
	# === CAPTURE ORBS ===
	"aero_ball": {
		"id": "aero_ball",
		"name": "Aero Ball",
		"category": "orb",
		"catch_mult": 1.0,
		"price": 200,
		"color": "#E5484D",
		"description": "A standard lightweight capture orb used by Crownhold challengers."
	},
	"great_orb": {
		"id": "great_orb",
		"name": "Great Orb",
		"category": "orb",
		"catch_mult": 1.5,
		"price": 600,
		"color": "#3B82F6",
		"description": "A refined orb with stronger magnetic stasis than an Aero Ball."
	},
	"ultra_orb": {
		"id": "ultra_orb",
		"name": "Ultra Orb",
		"category": "orb",
		"catch_mult": 2.0,
		"price": 1200,
		"color": "#FACC15",
		"description": "A high-performance Stadium-grade orb with double capture strength."
	},
	"dusk_orb": {
		"id": "dusk_orb",
		"name": "Dusk Orb",
		"category": "orb",
		"catch_mult": 3.0,
		"condition": "dark_or_den",
		"price": 1000,
		"color": "#5B21B6",
		"description": "Excels at catching creatures in caverns, dusk, or the Darkest Day."
	},
	"den_orb": {
		"id": "den_orb",
		"name": "Den Orb",
		"category": "orb",
		"catch_mult": 3.5,
		"condition": "dynamax",
		"price": 1500,
		"color": "#EC4899",
		"description": "Engineered with Wishing Star shards to lock down Dynamax creatures."
	},
	"master_crown": {
		"id": "master_crown",
		"name": "Master Crown",
		"category": "orb",
		"catch_mult": 255.0,
		"price": 0,
		"color": "#A855F7",
		"description": "A priceless royal orb that captures any creature without fail."
	},

	# === HEALING & STATUS ===
	"potion": {
		"id": "potion",
		"name": "Potion",
		"category": "healing",
		"heal_amount": 40,
		"price": 300,
		"color": "#A78BFA",
		"description": "A soothing mist that restores 40 HP to one creature."
	},
	"super_potion": {
		"id": "super_potion",
		"name": "Super Potion",
		"category": "healing",
		"heal_amount": 100,
		"price": 700,
		"color": "#FB923C",
		"description": "An upgraded tonic that restores 100 HP to one creature."
	},
	"hyper_potion": {
		"id": "hyper_potion",
		"name": "Hyper Potion",
		"category": "healing",
		"heal_amount": 220,
		"price": 1500,
		"color": "#F472B6",
		"description": "A Stadium-grade remedy that restores 220 HP to one creature."
	},
	"max_potion": {
		"id": "max_potion",
		"name": "Max Potion",
		"category": "healing",
		"heal_percent": 1.0,
		"price": 2500,
		"color": "#38BDF8",
		"description": "Completely restores the HP of a single creature."
	},
	"revive": {
		"id": "revive",
		"name": "Revive",
		"category": "healing",
		"revive": true,
		"heal_percent": 0.5,
		"price": 2000,
		"color": "#FDE047",
		"description": "Brings a fainted creature back with half of its max HP."
	},
	"max_revive": {
		"id": "max_revive",
		"name": "Max Revive",
		"category": "healing",
		"revive": true,
		"heal_percent": 1.0,
		"price": 4000,
		"color": "#F59E0B",
		"description": "Brings a fainted creature back with completely full HP."
	},
	"full_heal": {
		"id": "full_heal",
		"name": "Full Heal",
		"category": "healing",
		"cure_status": true,
		"price": 600,
		"color": "#4ADE80",
		"description": "Cures burn, paralysis, poison, freeze, or sleep on one creature."
	},
	"ether": {
		"id": "ether",
		"name": "Ether",
		"category": "healing",
		"pp_restore": 10,
		"price": 1000,
		"color": "#818CF8",
		"description": "Restores 10 PP to a creature's battle moves."
	},
	"rare_candy": {
		"id": "rare_candy",
		"name": "Rare Candy",
		"category": "healing",
		"level_up": 1,
		"price": 0,
		"color": "#60A5FA",
		"description": "An energy-packed treat that immediately raises a creature by 1 level."
	},
	"hype_elixir": {
		"id": "hype_elixir",
		"name": "Hype Elixir",
		"category": "battle",
		"boost_stat": "all",
		"boost_stages": 1,
		"price": 1800,
		"color": "#FB7185",
		"description": "Channels stadium adrenaline to raise a creature's stats by 1 stage."
	},

	# === MEGA STONES ===
	"sylvanite": {
		"id": "sylvanite",
		"name": "Sylvanite",
		"category": "mega_stone",
		"species_id": "sylvanlord",
		"color": "#4ADE80",
		"description": "A radiant stone that unlocks Sylvanlord's Mega Evolution."
	},
	"solarmonarchite": {
		"id": "solarmonarchite",
		"name": "Solarmonarchite",
		"category": "mega_stone",
		"species_id": "solarmonarch",
		"color": "#F97316",
		"description": "A blazing core stone that unlocks Solarmonarch's Mega Evolution."
	},
	"tidewardenite": {
		"id": "tidewardenite",
		"name": "Tidewardenite",
		"category": "mega_stone",
		"species_id": "tidewarden",
		"color": "#38BDF8",
		"description": "A sapphire prism that unlocks Tidewarden's Mega Evolution."
	},
	"bastionite_stone": {
		"id": "bastionite_stone",
		"name": "Bastionite",
		"category": "mega_stone",
		"species_id": "bastionite",
		"color": "#94A3B8",
		"description": "A fortress shard that unlocks Bastionite's Mega Evolution."
	},
	"magmacorite": {
		"id": "magmacorite",
		"name": "Magmacorite",
		"category": "mega_stone",
		"species_id": "magmacore",
		"color": "#EF4444",
		"description": "A volcanic jewel that unlocks Magmacore's Mega Evolution."
	},
	"seraphite": {
		"id": "seraphite",
		"name": "Seraphite",
		"category": "mega_stone",
		"species_id": "astralseraph",
		"color": "#F472B6",
		"description": "A celestial gem that unlocks Astralseraph's Mega Evolution."
	},
	"eclipsite": {
		"id": "eclipsite",
		"name": "Eclipsite",
		"category": "mega_stone",
		"species_id": "eclipsesovereign",
		"color": "#7C3AED",
		"description": "A forbidden twilight stone that resonates with Eclipse Sovereign."
	},
	"reaperite": {
		"id": "reaperite",
		"name": "Reaperite",
		"category": "mega_stone",
		"species_id": "reaperwraith",
		"color": "#6D28D9",
		"description": "A shadowy scythe-stone that unlocks Reaperwraith's Mega Evolution."
	},
	"oracleite": {
		"id": "oracleite",
		"name": "Oracleite",
		"category": "mega_stone",
		"species_id": "oraclefey",
		"color": "#EC4899",
		"description": "A starlight prism that unlocks Oraclefey's Mega Evolution."
	},
	"cryonite": {
		"id": "cryonite",
		"name": "Cryonite",
		"category": "mega_stone",
		"species_id": "cryoknight",
		"color": "#7DD3FC",
		"description": "A glacial steel core that unlocks Cryoknight's Mega Evolution."
	},
	"pyrodragonite": {
		"id": "pyrodragonite",
		"name": "Pyrodragonite",
		"category": "mega_stone",
		"species_id": "pyrodragon",
		"color": "#DC2626",
		"description": "A molten scale gem that unlocks Pyrodragon's Mega Evolution."
	},

	# === TYPE Z-CRYSTALS (18) ===
	"normalium_z": {"id": "normalium_z", "name": "Normalium Z", "category": "z_crystal", "element": "Normal", "color": "#A8A77A", "description": "Converts Normal moves into Breakneck Blitz."},
	"firium_z": {"id": "firium_z", "name": "Firium Z", "category": "z_crystal", "element": "Fire", "color": "#EE8130", "description": "Converts Fire moves into Inferno Overdrive."},
	"waterium_z": {"id": "waterium_z", "name": "Waterium Z", "category": "z_crystal", "element": "Water", "color": "#6390F0", "description": "Converts Water moves into Hydro Vortex."},
	"electrium_z": {"id": "electrium_z", "name": "Electrium Z", "category": "z_crystal", "element": "Electric", "color": "#F7D02C", "description": "Converts Electric moves into Gigavolt Havoc."},
	"grassium_z": {"id": "grassium_z", "name": "Grassium Z", "category": "z_crystal", "element": "Grass", "color": "#7AC74C", "description": "Converts Grass moves into Bloom Doom."},
	"icium_z": {"id": "icium_z", "name": "Icium Z", "category": "z_crystal", "element": "Ice", "color": "#96D9D6", "description": "Converts Ice moves into Subzero Slammer."},
	"fightinium_z": {"id": "fightinium_z", "name": "Fightinium Z", "category": "z_crystal", "element": "Fighting", "color": "#C22E28", "description": "Converts Fighting moves into All-Out Pummeling."},
	"poisonium_z": {"id": "poisonium_z", "name": "Poisonium Z", "category": "z_crystal", "element": "Poison", "color": "#A33EA1", "description": "Converts Poison moves into Acid Downpour."},
	"groundium_z": {"id": "groundium_z", "name": "Groundium Z", "category": "z_crystal", "element": "Ground", "color": "#E2BF65", "description": "Converts Ground moves into Tectonic Rage."},
	"flyinium_z": {"id": "flyinium_z", "name": "Flyinium Z", "category": "z_crystal", "element": "Flying", "color": "#A98FF3", "description": "Converts Flying moves into Supersonic Skystrike."},
	"psychium_z": {"id": "psychium_z", "name": "Psychium Z", "category": "z_crystal", "element": "Psychic", "color": "#F95587", "description": "Converts Psychic moves into Shattered Psyche."},
	"buginium_z": {"id": "buginium_z", "name": "Buginium Z", "category": "z_crystal", "element": "Bug", "color": "#A6B91A", "description": "Converts Bug moves into Savage Spin-Out."},
	"rockium_z": {"id": "rockium_z", "name": "Rockium Z", "category": "z_crystal", "element": "Rock", "color": "#B6A136", "description": "Converts Rock moves into Continental Crush."},
	"ghostium_z": {"id": "ghostium_z", "name": "Ghostium Z", "category": "z_crystal", "element": "Ghost", "color": "#735797", "description": "Converts Ghost moves into Never-Ending Nightmare."},
	"dragonium_z": {"id": "dragonium_z", "name": "Dragonium Z", "category": "z_crystal", "element": "Dragon", "color": "#6F35FC", "description": "Converts Dragon moves into Devastating Drake."},
	"darkinium_z": {"id": "darkinium_z", "name": "Darkinium Z", "category": "z_crystal", "element": "Dark", "color": "#705746", "description": "Converts Dark moves into Black Hole Eclipse."},
	"steelium_z": {"id": "steelium_z", "name": "Steelium Z", "category": "z_crystal", "element": "Steel", "color": "#B7B7CE", "description": "Converts Steel moves into Corkscrew Crash."},
	"fairium_z": {"id": "fairium_z", "name": "Fairium Z", "category": "z_crystal", "element": "Fairy", "color": "#D685AD", "description": "Converts Fairy moves into Twinkle Tackle."},

	# === SIGNATURE Z-CRYSTALS (6) ===
	"sylvanium_z": {"id": "sylvanium_z", "name": "Sylvanium Z", "category": "z_crystal", "species_id": "sylvanlord", "element": "Grass", "color": "#22C55E", "description": "Unlocks Sylvanlord's signature Z-Move: Verdant Cataclysm."},
	"solarium_z": {"id": "solarium_z", "name": "Solarium Z", "category": "z_crystal", "species_id": "solarmonarch", "element": "Fire", "color": "#EA580C", "description": "Unlocks Solarmonarch's signature Z-Move: Solar Inferno Strike."},
	"tidarium_z": {"id": "tidarium_z", "name": "Tidarium Z", "category": "z_crystal", "species_id": "tidewarden", "element": "Water", "color": "#0284C7", "description": "Unlocks Tidewarden's signature Z-Move: Abyssal Maelstrom."},
	"stormium_z": {"id": "stormium_z", "name": "Stormium Z", "category": "z_crystal", "species_id": "stormwyrm", "element": "Electric", "color": "#EAB308", "description": "Unlocks Stormwyrm's signature Z-Move: Tempest Sovereign Bolt."},
	"seraphium_z": {"id": "seraphium_z", "name": "Seraphium Z", "category": "z_crystal", "species_id": "astralseraph", "element": "Fairy", "color": "#EC4899", "description": "Unlocks Astralseraph's signature Z-Move: Celestial Judgment."},
	"eclipsium_z": {"id": "eclipsium_z", "name": "Eclipsium Z", "category": "z_crystal", "species_id": "eclipsesovereign", "element": "Dark", "color": "#6D28D9", "description": "Unlocks Eclipse Sovereign's signature Z-Move: Umbral Eclipse Ruin."},

	# === KEY ITEMS & GIMMICK GEAR ===
	"dynamax_band": {
		"id": "dynamax_band",
		"name": "Dynamax Band",
		"category": "key",
		"color": "#EC4899",
		"description": "A wrist band forged from Wishing Stars. Enables Dynamax and Gigantamax in stadiums and dens."
	},
	"mega_ring": {
		"id": "mega_ring",
		"name": "Mega Ring",
		"category": "key",
		"color": "#38BDF8",
		"description": "A gleaming keystone band that resonates with Mega Stones in battle."
	},
	"z_ring": {
		"id": "z_ring",
		"name": "Z-Ring",
		"category": "key",
		"color": "#FACC15",
		"description": "A resonant band that channels Z-Crystals into once-per-battle Z-Moves."
	},
	"wishing_star": {
		"id": "wishing_star",
		"name": "Wishing Star",
		"category": "key",
		"color": "#F472B6",
		"description": "A meteoric shard pulsing with pink Dynamax energy."
	},
	"endorsement_letter": {
		"id": "endorsement_letter",
		"name": "Endorsement Letter",
		"category": "key",
		"color": "#FDE68A",
		"description": "Official sponsorship granting entry to the Crownhold Gym Challenge."
	},
	"crownhold_map": {
		"id": "crownhold_map",
		"name": "Crownhold Map",
		"category": "key",
		"color": "#6EE7B7",
		"description": "Shows Oakhaven Village, the Wild Area, all 4 Stadiums, and Crownhold Arena."
	},
	"gym_pass": {
		"id": "gym_pass",
		"name": "Challenger Pass",
		"category": "key",
		"color": "#F87171",
		"description": "Official stadium league credential tracking your Gym Badges."
	},
	"verdant_badge": {
		"id": "verdant_badge",
		"name": "Verdant Badge",
		"category": "badge",
		"color": "#4ADE80",
		"description": "Proof of victory over Gym Leader Fern at Verdant Stadium."
	},
	"crucible_badge": {
		"id": "crucible_badge",
		"name": "Crucible Badge",
		"category": "badge",
		"color": "#F97316",
		"description": "Proof of victory over Gym Leader Forge at Crucible Stadium."
	},
	"maelstrom_badge": {
		"id": "maelstrom_badge",
		"name": "Maelstrom Badge",
		"category": "badge",
		"color": "#38BDF8",
		"description": "Proof of victory over Gym Leader Marina at Maelstrom Stadium."
	},
	"stormspire_badge": {
		"id": "stormspire_badge",
		"name": "Stormspire Badge",
		"category": "badge",
		"color": "#FACC15",
		"description": "Proof of victory over Gym Leader Volta at Stormspire Stadium."
	},
	"eclipse_shard": {
		"id": "eclipse_shard",
		"name": "Eclipse Shard",
		"category": "key",
		"color": "#6D28D9",
		"description": "A dark Wishing Star fragment left behind by Chairman Malakor's reactor."
	},
	"champion_trophy": {
		"id": "champion_trophy",
		"name": "Champion's Crown Cup",
		"category": "key",
		"color": "#F59E0B",
		"description": "Awarded to the reigning Champion of the Crownhold Region."
	}
}


static func get_item(item_id: String) -> Dictionary:
	if ITEMS.has(item_id):
		return ITEMS[item_id].duplicate(true)
	return {}


static func get_all_items() -> Array:
	var result: Array = []
	for key in ITEMS.keys():
		result.append(ITEMS[key].duplicate(true))
	return result


static func get_items_by_category(category: String) -> Array:
	var result: Array = []
	for key in ITEMS.keys():
		var item: Dictionary = ITEMS[key]
		if item.get("category", "") == category:
			result.append(item.duplicate(true))
	return result
