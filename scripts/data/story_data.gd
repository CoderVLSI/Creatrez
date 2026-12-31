class_name CreatrezStory
extends RefCounted

## Full 4-Act Sword & Shield-inspired campaign for the Crownhold Region:
## Act 1: Oakhaven Village — Starter pick, Rival Leo duel, Endorsement
## Act 2: Wild Area — Dynamax Den discovery, Mega Ring, Z-Ring & Dynamax Band
## Act 3: Gym Challenge — 4 Stadiums (Verdant, Crucible, Maelstrom, Stormspire)
## Act 4: Champion Cup & The Darkest Day Finale vs Chairman Malakor & Champion Aurelia

const QUESTS: Array = [
	{
		"id": "q1_starter",
		"act": 1,
		"title": "A Challenger's First Partner",
		"objective": "Meet Professor Alder in Oakhaven Village and choose your first partner creature.",
		"zone": "oakhaven_village",
		"required_flag": "",
		"completed_flag": "has_starter"
	},
	{
		"id": "q2_rival_1",
		"act": 1,
		"title": "Oakhaven Opening Match",
		"objective": "Defeat Rival Leo to earn your Gym Challenge Endorsement.",
		"zone": "oakhaven_village",
		"required_flag": "has_starter",
		"completed_flag": "beat_rival_1"
	},
	{
		"id": "q3_wild_den",
		"act": 2,
		"title": "The Glowing Wishing Star",
		"objective": "Explore the Wild Area Dynamax Den, repel the Eclipse Scout, and unlock your gimmick gear.",
		"zone": "dynamax_den",
		"required_flag": "beat_rival_1",
		"completed_flag": "unlocked_gimmicks"
	},
	{
		"id": "q4_verdant_gym",
		"act": 3,
		"title": "Verdant Stadium Challenge",
		"objective": "Defeat Gym Leader Fern to claim the Verdant Badge.",
		"zone": "verdant_stadium",
		"required_flag": "unlocked_gimmicks",
		"completed_flag": "badge_verdant"
	},
	{
		"id": "q5_crucible_gym",
		"act": 3,
		"title": "Crucible Stadium Challenge",
		"objective": "Defeat Gym Leader Forge and his Mega Magmacore for the Crucible Badge.",
		"zone": "crucible_stadium",
		"required_flag": "badge_verdant",
		"completed_flag": "badge_crucible"
	},
	{
		"id": "q6_maelstrom_gym",
		"act": 3,
		"title": "Maelstrom Stadium Challenge",
		"objective": "Overcome Gym Leader Marina's Z-Power to win the Maelstrom Badge.",
		"zone": "maelstrom_stadium",
		"required_flag": "badge_crucible",
		"completed_flag": "badge_maelstrom"
	},
	{
		"id": "q7_stormspire_gym",
		"act": 3,
		"title": "Stormspire Stadium Challenge",
		"objective": "Defeat Gym Leader Volta and Gigantamax Stormwyrm for the Stormspire Badge.",
		"zone": "stormspire_stadium",
		"required_flag": "badge_maelstrom",
		"completed_flag": "badge_stormspire"
	},
	{
		"id": "q8_cup_semifinal",
		"act": 4,
		"title": "Champion Cup Semifinals",
		"objective": "Face Rival Leo inside Crownhold Arena.",
		"zone": "crownhold_arena",
		"required_flag": "badge_stormspire",
		"completed_flag": "beat_rival_3"
	},
	{
		"id": "q9_darkest_day",
		"act": 4,
		"title": "The Darkest Day",
		"objective": "Confront Chairman Malakor and calm Gigantamax Eclipse Sovereign beneath the arena.",
		"zone": "eclipse_sanctum",
		"required_flag": "beat_rival_3",
		"completed_flag": "beat_malakor"
	},
	{
		"id": "q10_champion_finals",
		"act": 4,
		"title": "Crownhold Grand Finals",
		"objective": "Challenge Champion Aurelia and claim the Champion's Crown Cup!",
		"zone": "crownhold_arena",
		"required_flag": "beat_malakor",
		"completed_flag": "is_champion"
	}
]

const STORY_NODES: Dictionary = {
	# =========================================================
	# ACT 1 — OAKHAVEN VILLAGE
	# =========================================================
	"act1_intro": {
		"id": "act1_intro",
		"act": 1,
		"title": "Welcome to Crownhold",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "oakhaven_village",
		"mood": "warm",
		"crowd_hype": 1,
		"text": "Welcome to the Crownhold Region! Where roaring stadiums meet ancient Wishing Stars—and today, your journey begins right here in Oakhaven Village.",
		"choices": [],
		"next_id": "act1_starter_pick",
		"triggers": [{"type": "give_item", "item_id": "crownhold_map", "qty": 1}]
	},
	"act1_starter_pick": {
		"id": "act1_starter_pick",
		"act": 1,
		"title": "Choose Your First Partner",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "oakhaven_village",
		"mood": "excited",
		"crowd_hype": 1,
		"text": "Three remarkable companions stepped forward for this season's Gym Challenge. Who will stand beside you beneath the stadium lights?",
		"choices": [
			{"label": "Sproutling (Grass — Emerald Knight)", "next_id": "act1_picked_sproutling", "action": "pick_starter_sproutling"},
			{"label": "Cindercub (Fire — Cinder King)", "next_id": "act1_picked_cindercub", "action": "pick_starter_cindercub"},
			{"label": "Droplett (Water — Bastion Admiral)", "next_id": "act1_picked_droplett", "action": "pick_starter_droplett"}
		],
		"next_id": "",
		"triggers": []
	},
	"act1_picked_sproutling": {
		"id": "act1_picked_sproutling",
		"act": 1,
		"title": "Sproutling Joins You!",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "oakhaven_village",
		"mood": "happy",
		"crowd_hype": 1,
		"text": "Sproutling leaps straight onto your shoulder! Raised in Oakhaven's groves, it evolves into a fearless Grass/Fighting knight.",
		"choices": [],
		"next_id": "act1_leo_challenge",
		"triggers": [
			{"type": "give_starter", "species_id": "sproutling", "level": 5},
			{"type": "give_item", "item_id": "aero_ball", "qty": 10},
			{"type": "give_item", "item_id": "potion", "qty": 5},
			{"type": "set_flag", "flag": "has_starter", "value": true}
		]
	},
	"act1_picked_cindercub": {
		"id": "act1_picked_cindercub",
		"act": 1,
		"title": "Cindercub Joins You!",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "oakhaven_village",
		"mood": "happy",
		"crowd_hype": 1,
		"text": "Cindercub barks with blazing sparks! Its fearless fire spirit will carry you through the fiercest stadium roars.",
		"choices": [],
		"next_id": "act1_leo_challenge",
		"triggers": [
			{"type": "give_starter", "species_id": "cindercub", "level": 5},
			{"type": "give_item", "item_id": "aero_ball", "qty": 10},
			{"type": "give_item", "item_id": "potion", "qty": 5},
			{"type": "set_flag", "flag": "has_starter", "value": true}
		]
	},
	"act1_picked_droplett": {
		"id": "act1_picked_droplett",
		"act": 1,
		"title": "Droplett Joins You!",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "oakhaven_village",
		"mood": "happy",
		"crowd_hype": 1,
		"text": "Droplett salutes you proudly! With resolve like tempered steel, it grows into an unbreakable tidal guardian.",
		"choices": [],
		"next_id": "act1_leo_challenge",
		"triggers": [
			{"type": "give_starter", "species_id": "droplett", "level": 5},
			{"type": "give_item", "item_id": "aero_ball", "qty": 10},
			{"type": "give_item", "item_id": "potion", "qty": 5},
			{"type": "set_flag", "flag": "has_starter", "value": true}
		]
	},
	"act1_leo_challenge": {
		"id": "act1_leo_challenge",
		"act": 1,
		"title": "Rival Leo Appears!",
		"speaker": "Leo",
		"speaker_role": "rival",
		"zone": "oakhaven_village",
		"mood": "hyped",
		"crowd_hype": 2,
		"text": "Hey! You finally picked your partner! I've been waiting all morning—Champion Aurelia's courier only endorses one duo if we put on a real show. Let's battle!",
		"choices": [
			{"label": "Bring it on, Leo!", "next_id": "act1_post_rival", "action": "battle_rival_1"},
			{"label": "Let's warm up first (heal & battle)", "next_id": "act1_post_rival", "action": "heal_then_rival_1"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "rival_leo_1"}]
	},
	"act1_post_rival": {
		"id": "act1_post_rival",
		"act": 1,
		"title": "Official Gym Endorsement",
		"speaker": "Leo",
		"speaker_role": "rival",
		"zone": "oakhaven_village",
		"mood": "proud",
		"crowd_hype": 2,
		"text": "That was awesome! Here—our official Endorsement Letters and Challenger Passes just arrived! Next stop: the Wild Area to reach the stadiums!",
		"choices": [],
		"next_id": "act2_wild_area_entry",
		"triggers": [
			{"type": "set_flag", "flag": "beat_rival_1", "value": true},
			{"type": "give_item", "item_id": "endorsement_letter", "qty": 1},
			{"type": "give_item", "item_id": "gym_pass", "qty": 1},
			{"type": "heal_party"}
		]
	},

	# =========================================================
	# ACT 2 — WILD AREA & DYNAMAX DEN
	# =========================================================
	"act2_wild_area_entry": {
		"id": "act2_wild_area_entry",
		"act": 2,
		"title": "The Sprawling Wild Area",
		"speaker": "Leo",
		"speaker_role": "rival",
		"zone": "wild_area_south",
		"mood": "awestruck",
		"crowd_hype": 2,
		"text": "Whoa, look at that pink pillar of light shooting out of the Dynamax Den! Wild creatures roam free everywhere out here—and wait, who's blocking that crater?",
		"choices": [],
		"next_id": "act2_den_scout",
		"triggers": [{"type": "change_zone", "zone": "wild_area_south"}]
	},
	"act2_den_scout": {
		"id": "act2_den_scout",
		"act": 2,
		"title": "Eclipse Syndicate Sighting",
		"speaker": "Eclipse Scout",
		"speaker_role": "villain",
		"zone": "dynamax_den",
		"mood": "tense",
		"crowd_hype": 2,
		"text": "Hands off the Wishing Star shards, kids! Chairman Malakor is harvesting this Dynamax beam to secure Crownhold's future—stand down or get flattened!",
		"choices": [
			{"label": "Defend the Dynamax Den!", "next_id": "act2_unlock_gimmicks", "action": "battle_scout_1"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "grunt_eclipse_1"}]
	},
	"act2_unlock_gimmicks": {
		"id": "act2_unlock_gimmicks",
		"act": 2,
		"title": "Three Bands of Legend",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "dynamax_den",
		"mood": "excited",
		"crowd_hype": 3,
		"text": "Marvelous timing! The scout dropped a glowing Wishing Star—and with my research, your bond can now harness Dynamax, Mega Evolution, and Z-Power! Take all three bands!",
		"choices": [],
		"next_id": "act2_rival_2_optional",
		"triggers": [
			{"type": "give_item", "item_id": "wishing_star", "qty": 1},
			{"type": "give_item", "item_id": "dynamax_band", "qty": 1},
			{"type": "give_item", "item_id": "mega_ring", "qty": 1},
			{"type": "give_item", "item_id": "z_ring", "qty": 1},
			{"type": "give_item", "item_id": "den_orb", "qty": 5},
			{"type": "give_item", "item_id": "super_potion", "qty": 5},
			{"type": "unlock_gimmick", "gimmick": "dynamax"},
			{"type": "unlock_gimmick", "gimmick": "mega"},
			{"type": "unlock_gimmick", "gimmick": "z_move"},
			{"type": "set_flag", "flag": "unlocked_gimmicks", "value": true},
			{"type": "heal_party"}
		]
	},
	"act2_rival_2_optional": {
		"id": "act2_rival_2_optional",
		"act": 2,
		"title": "Test Your Power",
		"speaker": "Leo",
		"speaker_role": "rival",
		"zone": "wild_area_north",
		"mood": "hyped",
		"crowd_hype": 3,
		"text": "We both have Dynamax Bands now! Want a quick sparring match before heading to Verdant Stadium?",
		"choices": [
			{"label": "Spar with Leo now!", "next_id": "act3_verdant_intro", "action": "battle_rival_2"},
			{"label": "Head straight to Verdant Stadium", "next_id": "act3_verdant_intro"}
		],
		"next_id": "",
		"triggers": []
	},

	# =========================================================
	# ACT 3 — THE 4 STADIUM GYM CHALLENGES
	# =========================================================
	"act3_verdant_intro": {
		"id": "act3_verdant_intro",
		"act": 3,
		"title": "Gym 1: Verdant Stadium",
		"speaker": "Fern",
		"speaker_role": "gym_leader",
		"zone": "verdant_stadium",
		"mood": "determined",
		"crowd_hype": 3,
		"text": "Forty thousand spectators are roaring for our match! Show me how fiercely your partner blooms when I Dynamax Thornmaiden!",
		"choices": [
			{"label": "Start the Verdant Stadium Match!", "next_id": "act3_verdant_win", "action": "battle_gym_fern"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "gym_fern"}]
	},
	"act3_verdant_win": {
		"id": "act3_verdant_win",
		"act": 3,
		"title": "Verdant Badge Earned!",
		"speaker": "Fern",
		"speaker_role": "gym_leader",
		"zone": "verdant_stadium",
		"mood": "proud",
		"crowd_hype": 4,
		"text": "What a debut! Take the Verdant Badge—and a Grassium Z crystal to match your growing spirit. Crucible Stadium awaits to the east!",
		"choices": [],
		"next_id": "act3_crucible_intro",
		"triggers": [
			{"type": "set_flag", "flag": "badge_verdant", "value": true},
			{"type": "give_item", "item_id": "verdant_badge", "qty": 1},
			{"type": "give_item", "item_id": "grassium_z", "qty": 1},
			{"type": "give_item", "item_id": "great_orb", "qty": 10},
			{"type": "heal_party"}
		]
	},
	"act3_crucible_intro": {
		"id": "act3_crucible_intro",
		"act": 3,
		"title": "Gym 2: Crucible Stadium",
		"speaker": "Forge",
		"speaker_role": "gym_leader",
		"zone": "crucible_stadium",
		"mood": "fiery",
		"crowd_hype": 4,
		"text": "Step into the heat! My Mega Magmacore is white-hot today—let's see if your team can survive the Crucible!",
		"choices": [
			{"label": "Challenge Gym Leader Forge!", "next_id": "act3_crucible_win", "action": "battle_gym_forge"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "gym_forge"}]
	},
	"act3_crucible_win": {
		"id": "act3_crucible_win",
		"act": 3,
		"title": "Crucible Badge Earned!",
		"speaker": "Forge",
		"speaker_role": "gym_leader",
		"zone": "crucible_stadium",
		"mood": "boisterous",
		"crowd_hype": 4,
		"text": "HA! Forged like true steel! Here's the Crucible Badge, a Firium Z, and a starter Mega Stone bundle. Go chill off at Maelstrom Stadium!",
		"choices": [],
		"next_id": "act3_maelstrom_intro",
		"triggers": [
			{"type": "set_flag", "flag": "badge_crucible", "value": true},
			{"type": "give_item", "item_id": "crucible_badge", "qty": 1},
			{"type": "give_item", "item_id": "firium_z", "qty": 1},
			{"type": "give_item", "item_id": "sylvanite", "qty": 1},
			{"type": "give_item", "item_id": "solarmonarchite", "qty": 1},
			{"type": "give_item", "item_id": "tidewardenite", "qty": 1},
			{"type": "heal_party"}
		]
	},
	"act3_maelstrom_intro": {
		"id": "act3_maelstrom_intro",
		"act": 3,
		"title": "Gym 3: Maelstrom Stadium",
		"speaker": "Marina",
		"speaker_role": "gym_leader",
		"zone": "maelstrom_stadium",
		"mood": "calm",
		"crowd_hype": 4,
		"text": "The stadium floor turns to glass and sea-mist. Face the crashing Z-Power of Glacialis and claim your third badge!",
		"choices": [
			{"label": "Dive into battle vs Marina!", "next_id": "act3_maelstrom_win", "action": "battle_gym_marina"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "gym_marina"}]
	},
	"act3_maelstrom_win": {
		"id": "act3_maelstrom_win",
		"act": 3,
		"title": "Maelstrom Badge Earned!",
		"speaker": "Marina",
		"speaker_role": "gym_leader",
		"zone": "maelstrom_stadium",
		"mood": "serene",
		"crowd_hype": 4,
		"text": "Graceful as a tidal wave! Take the Maelstrom Badge and Waterium Z. Only Stormspire Stadium stands between you and the Champion Cup.",
		"choices": [],
		"next_id": "act3_stormspire_intro",
		"triggers": [
			{"type": "set_flag", "flag": "badge_maelstrom", "value": true},
			{"type": "give_item", "item_id": "maelstrom_badge", "qty": 1},
			{"type": "give_item", "item_id": "waterium_z", "qty": 1},
			{"type": "give_item", "item_id": "ultra_orb", "qty": 10},
			{"type": "give_item", "item_id": "hyper_potion", "qty": 5},
			{"type": "heal_party"}
		]
	},
	"act3_stormspire_intro": {
		"id": "act3_stormspire_intro",
		"act": 3,
		"title": "Gym 4: Stormspire Stadium",
		"speaker": "Volta",
		"speaker_role": "gym_leader",
		"zone": "stormspire_stadium",
		"mood": "electric",
		"crowd_hype": 5,
		"text": "LIGHTNING! THUNDER! GIGANTAMAX! Welcome to Stormspire—defeat my Stormwyrm and earn your ticket to Crownhold Arena!",
		"choices": [
			{"label": "Unleash everything vs Volta!", "next_id": "act3_stormspire_win", "action": "battle_gym_volta"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "gym_volta"}]
	},
	"act3_stormspire_win": {
		"id": "act3_stormspire_win",
		"act": 3,
		"title": "All 4 Gym Badges Collected!",
		"speaker": "Volta",
		"speaker_role": "gym_leader",
		"zone": "stormspire_stadium",
		"mood": "hyped",
		"crowd_hype": 5,
		"text": "UNBELIEVABLE! The crowd's going wild! Take the Stormspire Badge and Electrium Z—Crownhold Arena awaits for the Champion Cup!",
		"choices": [],
		"next_id": "act4_semifinal_intro",
		"triggers": [
			{"type": "set_flag", "flag": "badge_stormspire", "value": true},
			{"type": "give_item", "item_id": "stormspire_badge", "qty": 1},
			{"type": "give_item", "item_id": "electrium_z", "qty": 1},
			{"type": "give_item", "item_id": "revive", "qty": 5},
			{"type": "heal_party"}
		]
	},

	# =========================================================
	# ACT 4 — CHAMPION CUP & THE DARKEST DAY FINALE
	# =========================================================
	"act4_semifinal_intro": {
		"id": "act4_semifinal_intro",
		"act": 4,
		"title": "Champion Cup Semifinal",
		"speaker": "Leo",
		"speaker_role": "rival",
		"zone": "crownhold_arena",
		"mood": "determined",
		"crowd_hype": 5,
		"text": "We promised back in Oakhaven we'd meet under the brightest lights in Crownhold. Ready to decide who faces Champion Aurelia?",
		"choices": [
			{"label": "Let's finish this, Leo!", "next_id": "act4_darkest_day_alarm", "action": "battle_rival_3"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "rival_leo_3"}]
	},
	"act4_darkest_day_alarm": {
		"id": "act4_darkest_day_alarm",
		"act": 4,
		"title": "The Sky Fractures!",
		"speaker": "Champion Aurelia",
		"speaker_role": "champion",
		"zone": "crownhold_arena",
		"mood": "urgent",
		"crowd_hype": 5,
		"text": "Wait—the stadium roof! Magenta lightning is tearing across the clouds! Chairman Malakor just overloaded the reactor beneath Crownhold Arena. He's awakened Eclipse Sovereign!",
		"choices": [],
		"next_id": "act4_malakor_confront",
		"triggers": [
			{"type": "set_flag", "flag": "beat_rival_3", "value": true},
			{"type": "set_flag", "flag": "darkest_day_active", "value": true},
			{"type": "give_item", "item_id": "master_crown", "qty": 1},
			{"type": "give_item", "item_id": "dusk_orb", "qty": 5},
			{"type": "heal_party"}
		]
	},
	"act4_malakor_confront": {
		"id": "act4_malakor_confront",
		"act": 4,
		"title": "Chairman Malakor & The Darkest Day",
		"speaker": "Chairman Malakor",
		"speaker_role": "villain_boss",
		"zone": "eclipse_sanctum",
		"mood": "dramatic",
		"crowd_hype": 5,
		"text": "Witness eternity! Crownhold's energy will fade in a thousand years—unless I claim the Darkest Day's infinite power right now! Eclipse Sovereign, RISE!",
		"choices": [
			{"label": "Stop Malakor & save Crownhold!", "next_id": "act4_post_malakor", "action": "battle_malakor"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "chairman_malakor"}]
	},
	"act4_post_malakor": {
		"id": "act4_post_malakor",
		"act": 4,
		"title": "Dawn Over Crownhold",
		"speaker": "Professor Alder",
		"speaker_role": "mentor",
		"zone": "eclipse_sanctum",
		"mood": "relieved",
		"crowd_hype": 5,
		"text": "You calmed the Eclipse Sovereign and saved the entire region! The clouds are parting above Crownhold Arena—now the Grand Finals can truly begin!",
		"choices": [],
		"next_id": "act4_champion_intro",
		"triggers": [
			{"type": "set_flag", "flag": "beat_malakor", "value": true},
			{"type": "set_flag", "flag": "darkest_day_active", "value": false},
			{"type": "give_item", "item_id": "eclipse_shard", "qty": 1},
			{"type": "give_item", "item_id": "eclipsium_z", "qty": 1},
			{"type": "heal_party"}
		]
	},
	"act4_champion_intro": {
		"id": "act4_champion_intro",
		"act": 4,
		"title": "Grand Finals: Champion Aurelia",
		"speaker": "Champion Aurelia",
		"speaker_role": "champion",
		"zone": "crownhold_arena",
		"mood": "legendary",
		"crowd_hype": 5,
		"text": "The whole region is watching! Mega Evolution, Z-Power, Gigantamax—bring every ounce of heart you have and face Astralseraph!",
		"choices": [
			{"label": "Claim the Crownhold Championship!", "next_id": "act4_epilogue", "action": "battle_champion"}
		],
		"next_id": "",
		"triggers": [{"type": "start_battle", "trainer_id": "champion_aurelia"}]
	},
	"act4_epilogue": {
		"id": "act4_epilogue",
		"act": 4,
		"title": "Hail the New Champion!",
		"speaker": "Champion Aurelia",
		"speaker_role": "champion",
		"zone": "crownhold_arena",
		"mood": "celebratory",
		"crowd_hype": 5,
		"text": "Confetti fills the sky as the stadium chants your name! You are the new Champion of the Crownhold Region—your legend has only just begun!",
		"choices": [
			{"label": "Continue Exploring Crownhold (Post-Game)", "next_id": "", "action": "enter_postgame"}
		],
		"next_id": "",
		"triggers": [
			{"type": "set_flag", "flag": "is_champion", "value": true},
			{"type": "give_item", "item_id": "champion_trophy", "qty": 1},
			{"type": "give_item", "item_id": "seraphium_z", "qty": 1},
			{"type": "heal_party"}
		]
	},

	# =========================================================
	# ELITE FOUR GAUNTLET NODES (CROWNOLD ARENA)
	# =========================================================
	"act4_elite_lyra": {
		"id": "act4_elite_lyra",
		"act": 4,
		"title": "Elite Four 1: Lyra",
		"speaker": "Lyra",
		"speaker_role": "elite_four",
		"zone": "crownhold_arena",
		"mood": "serene",
		"crowd_hype": 4,
		"text": "The constellations foretold your arrival beneath Crownhold's dome. Face my Mega Oraclefey and prove your starlight burns bright!",
		"choices": [
			{"label": "Challenge Elite Four Lyra!", "next_id": "act4_elite_korg", "action": "battle_elite_lyra"}
		],
		"next_id": "",
		"triggers": [
			{"type": "start_battle", "trainer_id": "elite_lyra"},
			{"type": "set_flag", "flag": "beat_elite_lyra", "value": true}
		]
	},
	"act4_elite_korg": {
		"id": "act4_elite_korg",
		"act": 4,
		"title": "Elite Four 2: Korg",
		"speaker": "Korg",
		"speaker_role": "elite_four",
		"zone": "crownhold_arena",
		"mood": "determined",
		"crowd_hype": 4,
		"text": "You got past Lyra? Solid! Now stand firm against Gigantamax Quakewarden—let's shake the whole arena!",
		"choices": [
			{"label": "Challenge Elite Four Korg!", "next_id": "act4_elite_vesper", "action": "battle_elite_korg"}
		],
		"next_id": "",
		"triggers": [
			{"type": "start_battle", "trainer_id": "elite_korg"},
			{"type": "set_flag", "flag": "beat_elite_korg", "value": true}
		]
	},
	"act4_elite_vesper": {
		"id": "act4_elite_vesper",
		"act": 4,
		"title": "Elite Four 3: Vesper",
		"speaker": "Vesper",
		"speaker_role": "elite_four",
		"zone": "crownhold_arena",
		"mood": "tense",
		"crowd_hype": 5,
		"text": "Half the Elite Four have fallen... yet twilight always claims the careless. Meet Mega Reaperwraith!",
		"choices": [
			{"label": "Challenge Elite Four Vesper!", "next_id": "act4_elite_nyx", "action": "battle_elite_vesper"}
		],
		"next_id": "",
		"triggers": [
			{"type": "start_battle", "trainer_id": "elite_vesper"},
			{"type": "set_flag", "flag": "beat_elite_vesper", "value": true}
		]
	},
	"act4_elite_nyx": {
		"id": "act4_elite_nyx",
		"act": 4,
		"title": "Elite Four 4: Nyx",
		"speaker": "Nyx",
		"speaker_role": "elite_four",
		"zone": "crownhold_arena",
		"mood": "calm",
		"crowd_hype": 5,
		"text": "Only one final frost stands between you and the summit. Show me if your resolve can shatter Mega Cryoknight.",
		"choices": [
			{"label": "Challenge Elite Four Nyx!", "next_id": "act4_champion_intro", "action": "battle_elite_nyx"}
		],
		"next_id": "",
		"triggers": [
			{"type": "start_battle", "trainer_id": "elite_nyx"},
			{"type": "set_flag", "flag": "beat_elite_nyx", "value": true}
		]
	}
}


static func get_story_node(node_id: String) -> Dictionary:
	if STORY_NODES.has(node_id):
		return STORY_NODES[node_id].duplicate(true)
	return {}


static func get_all_story_nodes() -> Dictionary:
	return STORY_NODES.duplicate(true)


static func get_quests() -> Array:
	return QUESTS.duplicate(true)


static func get_quest(quest_id: String) -> Dictionary:
	for q in QUESTS:
		if q.get("id", "") == quest_id:
			return q.duplicate(true)
	return {}


static func get_quests_for_act(act_number: int) -> Array:
	var result: Array = []
	for q in QUESTS:
		if int(q.get("act", 0)) == act_number:
			result.append(q.duplicate(true))
	return result
