class_name OverworldZone
extends Node3D
## Builds navigable 3D zones for the Crownhold Region using assets/models/*.glb
## when available, with stylized procedural PBR fallback geometry, lighting, sky,
## NPC trainers, heal beacons, signposts, tall grass, roaming wild creatures, and portals.

static var _glb_cache: Dictionary = {}

var zone_id: String = "oakhaven_village"
var zone_display_name: String = "Oakhaven Village"
var spawn_points: Dictionary = {"default": Vector3(0.0, 0.5, 8.0)}
var roaming_creatures: Array[Dictionary] = []
var floating_props: Array[Node3D] = []
var npc_nodes: Array[Node3D] = []
var grass_patches: Array[AABB] = []
var grass_tufts: Array[Node3D] = []
var is_interior: bool = false
var has_wild_encounters: bool = false
var encounter_zone_id: String = ""

var _arena_radius: float = 28.0


func build_zone(target_zone_id: String) -> void:
	zone_id = target_zone_id
	spawn_points = {"default": Vector3(0.0, 0.5, 8.0)}
	roaming_creatures.clear()
	floating_props.clear()
	npc_nodes.clear()
	grass_patches.clear()
	grass_tufts.clear()
	is_interior = false
	has_wild_encounters = false
	encounter_zone_id = target_zone_id

	match zone_id:
		"player_house", "player_bedroom":
			zone_id = "player_house"
			_build_player_house()
		"oakhaven_village":
			_build_oakhaven_village()
		"wild_area_south":
			_build_wild_area_south()
		"wild_area_north":
			_build_wild_area_north()
		"dynamax_den":
			_build_dynamax_den()
		"verdant_stadium":
			_build_stadium("Verdant Stadium", Color("#22C55E"), Color("#166534"), Color("#86EFAC"), "gym_fern", "Gym Leader Fern", "Challenge Fern [E]", "wild_area_south", "from_verdant")
		"crucible_stadium":
			_build_stadium("Crucible Stadium", Color("#F97316"), Color("#431407"), Color("#FDBA74"), "gym_forge", "Gym Leader Forge", "Challenge Forge [E]", "wild_area_north", "from_crucible")
		"maelstrom_stadium":
			_build_stadium("Maelstrom Stadium", Color("#0EA5E9"), Color("#0C4A6E"), Color("#7DD3FC"), "gym_marina", "Gym Leader Marina", "Challenge Marina [E]", "wild_area_north", "from_maelstrom")
		"stormspire_stadium":
			_build_stadium("Stormspire Stadium", Color("#EAB308"), Color("#312E81"), Color("#FEF08A"), "gym_volta", "Gym Leader Volta", "Challenge Volta [E]", "wild_area_north", "from_stormspire")
		"crownhold_arena":
			_build_crownhold_arena()
		"eclipse_sanctum":
			_build_eclipse_sanctum()
		_:
			zone_id = "player_house"
			_build_player_house()
	_add_weather_particles(zone_id)


func get_spawn_position(spawn_point: String = "default") -> Vector3:
	if spawn_points.has(spawn_point):
		return spawn_points[spawn_point]
	return spawn_points.get("default", Vector3(0.0, 0.5, 8.0))


func is_in_tall_grass(world_pos: Vector3) -> bool:
	for box in grass_patches:
		if box.has_point(world_pos):
			return true
	return false


# ==============================================================================
# ZONE BUILDERS
# ==============================================================================

func _build_player_house() -> void:
	zone_display_name = "Home — Your Bedroom"
	is_interior = true
	_arena_radius = 6.2
	spawn_points = {
		"default": Vector3(-2.6, 0.5, -1.6), # Right next to the bed!
		"from_village": Vector3(0.0, 0.5, 3.6),
	}
	_setup_sky_and_light(
		Color("#3B82F6"), Color("#93C5FD"), Color("#1E293B"),
		Color("#FFEBD2"), 0.65, -52.0, 28.0, Color("#241F1B"), 0.001, 0.28
	)
	_build_ground(Vector2(13.0, 12.0), Color("#6F472B"), 0.84)
	_build_boundary_walls(6.0)

	# Cozy sage-cream wallpaper walls (never blown-out white)
	_add_box(Vector3(12.4, 4.8, 0.35), Vector3(0.0, 2.4, -5.6), Color("#CFC9B8"), 0.94)
	_add_box(Vector3(0.35, 4.8, 11.6), Vector3(-6.0, 2.4, 0.0), Color("#C2C7BA"), 0.94)
	_add_box(Vector3(0.35, 4.8, 11.6), Vector3(6.0, 2.4, 0.0), Color("#C2C7BA"), 0.94)
	_add_box(Vector3(4.5, 4.8, 0.35), Vector3(-3.8, 2.4, 5.6), Color("#C6BFAD"), 0.94)
	_add_box(Vector3(4.5, 4.8, 0.35), Vector3(3.8, 2.4, 5.6), Color("#C6BFAD"), 0.94)
	_add_box(Vector3(3.4, 1.9, 0.35), Vector3(0.0, 3.85, 5.6), Color("#C6BFAD"), 0.94)

	# Ceiling cap & warm wood crown molding so there is NO black band above the walls
	_add_box(Vector3(12.8, 0.35, 11.8), Vector3(0.0, 4.85, 0.0), Color("#D8CFC0"), 0.95)
	_add_box(Vector3(12.2, 0.22, 0.42), Vector3(0.0, 4.58, -5.5), Color("#5C3A21"), 0.86)
	_add_box(Vector3(0.42, 0.22, 11.2), Vector3(-5.9, 4.58, 0.0), Color("#5C3A21"), 0.86)
	_add_box(Vector3(0.42, 0.22, 11.2), Vector3(5.9, 4.58, 0.0), Color("#5C3A21"), 0.86)

	# Baseboards & wainscoting trim
	_add_box(Vector3(12.2, 0.32, 0.42), Vector3(0.0, 0.16, -5.52), Color("#5C3A21"), 0.85)
	_add_box(Vector3(0.42, 0.32, 11.2), Vector3(-5.92, 0.16, 0.0), Color("#5C3A21"), 0.85)
	_add_box(Vector3(0.42, 0.32, 11.2), Vector3(5.92, 0.16, 0.0), Color("#5C3A21"), 0.85)

	# Woven centerpiece rug
	_add_box(Vector3(5.8, 0.04, 4.4), Vector3(0.0, 0.02, 0.4), Color("#991B1B"), 0.95)
	_add_box(Vector3(5.0, 0.045, 3.6), Vector3(0.0, 0.024, 0.4), Color("#D9A84E"), 0.95)
	_add_box(Vector3(4.4, 0.05, 3.0), Vector3(0.0, 0.028, 0.4), Color("#1E3A5F"), 0.95)

	# 3D Bed (interactive rest/heal spot, player spawns right next to it)
	var bed_node := Node3D.new()
	bed_node.name = "Bed"
	bed_node.position = Vector3(-4.2, 0.0, -3.2)
	bed_node.add_to_group("interactable")
	bed_node.set_meta("interactable_type", "heal")
	bed_node.set_meta("interactable_id", "home_bed")
	bed_node.set_meta("prompt_text", "Rest in Bed (Heal) [E]")
	bed_node.set_meta("interact_radius", 3.1)
	add_child(bed_node)
	_add_box(Vector3(2.5, 0.36, 3.4), Vector3(-4.2, 0.18, -3.2), Color("#5C3A21"), 0.78) # frame
	_add_box(Vector3(2.6, 1.45, 0.24), Vector3(-4.2, 0.72, -4.85), Color("#4A2E19"), 0.75) # headboard
	_add_box(Vector3(2.3, 0.34, 3.2), Vector3(-4.2, 0.48, -3.2), Color("#E8E4DC"), 0.92) # mattress
	_add_box(Vector3(1.5, 0.22, 0.72), Vector3(-4.2, 0.72, -4.2), Color("#F1ECE4"), 0.9) # pillow
	_add_box(Vector3(2.34, 0.2, 2.2), Vector3(-4.2, 0.68, -2.58), Color("#0284C7"), 0.88) # blanket
	_add_box(Vector3(2.36, 0.21, 0.4), Vector3(-4.2, 0.69, -3.55), Color("#BAE6FD"), 0.88) # blanket fold

	# Nightstand + glowing bedside lamp
	_add_box(Vector3(0.9, 0.72, 0.85), Vector3(-2.3, 0.36, -4.4), Color("#6B4423"), 0.78)
	_add_cylinder(0.18, 0.22, 0.42, Vector3(-2.3, 0.94, -4.4), Color("#334155"), 0.4, 0.3)
	_add_cylinder(0.22, 0.34, 0.38, Vector3(-2.3, 1.28, -4.4), Color("#F3DFA2"), 0.45, 0.0, true, Color("#F5C451"), 1.05)
	var bedside_light := OmniLight3D.new()
	bedside_light.light_color = Color("#FFDFA0")
	bedside_light.light_energy = 1.05
	bedside_light.omni_range = 6.5
	bedside_light.shadow_enabled = false
	bedside_light.position = Vector3(-2.3, 1.75, -4.2)
	add_child(bedside_light)

	# Warm ceiling fill light
	var ceiling_light := OmniLight3D.new()
	ceiling_light.light_color = Color("#FFF0D4")
	ceiling_light.light_energy = 0.95
	ceiling_light.omni_range = 14.0
	ceiling_light.shadow_enabled = false
	ceiling_light.position = Vector3(0.0, 3.9, 0.0)
	add_child(ceiling_light)

	# Study desk & PC monitor (north-east corner)
	_add_box(Vector3(2.8, 0.14, 1.3), Vector3(3.4, 0.92, -4.6), Color("#6B4423"), 0.75)
	_add_box(Vector3(0.16, 0.9, 1.15), Vector3(2.15, 0.45, -4.6), Color("#5C3A21"), 0.8)
	_add_box(Vector3(0.16, 0.9, 1.15), Vector3(4.65, 0.45, -4.6), Color("#5C3A21"), 0.8)
	_add_box(Vector3(1.1, 0.72, 0.1), Vector3(3.4, 1.48, -4.85), Color("#0F172A"), 0.3, 0.2)
	_add_box(Vector3(0.98, 0.6, 0.06), Vector3(3.4, 1.48, -4.78), Color("#06B6D4"), 0.2, 0.0, true, Color("#06B6D4"), 1.0)
	_add_box(Vector3(0.18, 0.24, 0.18), Vector3(3.4, 1.06, -4.85), Color("#334155"), 0.4, 0.4)

	# Sunlit window on back wall
	_add_box(Vector3(2.6, 1.6, 0.14), Vector3(0.3, 2.35, -5.42), Color("#38BDF8"), 0.25, 0.0, true, Color("#7DD3FC"), 0.85)
	_add_box(Vector3(2.85, 0.14, 0.22), Vector3(0.3, 1.5, -5.36), Color("#5C3A21"), 0.8)
	_add_box(Vector3(2.85, 0.14, 0.22), Vector3(0.3, 3.2, -5.36), Color("#5C3A21"), 0.8)
	_add_box(Vector3(0.12, 1.7, 0.2), Vector3(0.3, 2.35, -5.36), Color("#5C3A21"), 0.8)

	# Framed Stadium Poster on right wall
	_add_box(Vector3(0.12, 1.65, 1.2), Vector3(5.82, 2.25, -0.6), Color("#D9A84E"), 0.4, 0.3)
	_add_box(Vector3(0.14, 1.45, 1.0), Vector3(5.80, 2.25, -0.6), Color("#BE123C"), 0.5)

	# Bookshelf on left wall
	_add_box(Vector3(0.8, 2.4, 2.2), Vector3(-5.45, 1.2, 1.5), Color("#5C3A21"), 0.85)
	_add_box(Vector3(0.5, 0.32, 1.8), Vector3(-5.25, 1.9, 1.5), Color("#15803D"), 0.8)
	_add_box(Vector3(0.5, 0.32, 1.8), Vector3(-5.25, 1.3, 1.5), Color("#1D4ED8"), 0.8)
	_add_box(Vector3(0.5, 0.32, 1.8), Vector3(-5.25, 0.7, 1.5), Color("#B45309"), 0.8)

	# Mom greets the player inside the house!
	_add_npc("mom", "Mom", Vector3(0.8, 0.0, 0.5), Color("#E11D48"), Color("#14B8A6"), "Talk to Mom [E]")
	var mom_marker := _add_torus(1.15, 0.06, Vector3(0.8, 0.06, 0.5), Color("#F472B6"), 0.25, 0.1, true, Color("#F472B6"), 1.1)
	floating_props.append(mom_marker)

	# Door Portal leading outside to Oakhaven Village
	_add_portal(Vector3(0.0, 0.0, 4.9), "oakhaven_village", "from_house", "Oakhaven Village", Color("#10B981"))


func _build_oakhaven_village() -> void:
	zone_display_name = "Oakhaven Village"
	_arena_radius = 28.0
	spawn_points = {
		"default": Vector3(0.0, 0.5, 10.0),
		"from_house": Vector3(8.5, 0.5, 10.5),
		"from_wild": Vector3(0.0, 0.5, -16.0),
	}
	_setup_sky_and_light(
		Color("#2563EB"), Color("#93C5FD"), Color("#166534"),
		Color("#FFFBEB"), 0.72, -48.0, 32.0, Color("#93C5FD"), 0.004, 0.22
	)
	_build_ground(Vector2(60, 60), Color("#1E6B40"), 0.94)
	_build_boundary_walls(28.0)

	# Cobblestone plaza
	_add_box(Vector3(16.0, 0.08, 16.0), Vector3(0.0, 0.04, 2.0), Color("#64748B"), 0.88)
	_add_box(Vector3(4.5, 0.09, 20.0), Vector3(0.0, 0.045, -11.0), Color("#64748B"), 0.88)

	# Professor Alder's Lab (North-West)
	_build_building(Vector3(-11.0, 0.0, 0.0), Vector3(8.5, 4.4, 7.0), Color("#E2E8F0"), Color("#0EA5E9"), "Alder Lab")
	# Cozy Challenger House (South-East) + portal back inside
	_build_building(Vector3(11.5, 0.0, 6.5), Vector3(7.0, 3.8, 6.0), Color("#FEF3C7"), Color("#E11D48"), "Home")
	_add_portal(Vector3(8.0, 0.0, 8.2), "player_house", "from_village", "Enter Bedroom", Color("#F59E0B"))

	# Ring of trees
	for pos in [
		Vector3(-20, 0, -14), Vector3(-16, 0, -18), Vector3(16, 0, -18), Vector3(21, 0, -12),
		Vector3(-21, 0, 10), Vector3(20, 0, 14), Vector3(-15, 0, 18), Vector3(12, 0, 20),
	]:
		_build_tree(pos)

	# Decorative streetlamps
	for pos in [Vector3(-4.5, 0, -6.5), Vector3(4.5, 0, -6.5), Vector3(-6.5, 0, 6.5), Vector3(6.5, 0, 6.5)]:
		_build_lamp(pos, Color("#FEF08A"))

	# Optional GLB decoration
	_try_spawn_glb("res://assets/models/oakhaven_village.glb", Vector3.ZERO, 1.0)

	# Starter pedestal (if player hasn't chosen yet)
	_add_starter_pedestal(Vector3(-4.2, 0.0, 2.0))

	# NPCs
	_add_npc("prof_alder", "Professor Alder", Vector3(-3.0, 0.0, -0.5), Color("#10B981"), Color("#F8FAFC"), "Talk to Professor Alder [E]")
	_add_npc("rival_leo", "Leo", Vector3(4.2, 0.0, -1.5), Color("#F59E0B"), Color("#0F172A"), "Talk to Leo [E]")
	_add_npc("mart_clerk", "Poké Mart", Vector3(-5.8, 0.0, 6.2), Color("#0EA5E9"), Color("#F8FAFC"), "Shop Poké Mart [E]")

	# Heal Beacon
	_add_heal_beacon(Vector3(5.5, 0.0, 6.5))

	# Signpost
	_add_signpost(Vector3(-3.0, 0.0, -11.0), "NORTH: Wild Area & Dynamax Den\nEAST: Verdant Stadium")

	# Portal to Wild Area South
	_add_portal(Vector3(0.0, 0.0, -21.0), "wild_area_south", "default", "Wild Area South", Color("#22C55E"))

	# A small patch of meadow grass at the village edge for early catches
	has_wild_encounters = true
	encounter_zone_id = "oakhaven_meadow"
	_add_tall_grass_patch(Vector3(-10.5, 0.0, -14.0), Vector2(7.0, 6.0))
	_add_tall_grass_patch(Vector3(10.5, 0.0, -14.0), Vector2(7.0, 6.0))


func _build_wild_area_south() -> void:
	zone_display_name = "Wild Area South"
	_arena_radius = 40.0
	spawn_points = {
		"default": Vector3(0.0, 0.5, 24.0),
		"from_north": Vector3(0.0, 0.5, -26.0),
		"from_den": Vector3(-22.0, 0.5, -4.0),
		"from_verdant": Vector3(22.0, 0.5, -4.0),
	}
	_setup_sky_and_light(
		Color("#0284C7"), Color("#7DD3FC"), Color("#166534"),
		Color("#FEF9C3"), 0.74, -42.0, 48.0, Color("#93C5FD"), 0.005, 0.22
	)
	_build_ground(Vector2(86, 86), Color("#1B7A43"), 0.95)
	_build_boundary_walls(40.0)

	# Winding dirt path
	_add_box(Vector3(5.5, 0.07, 64.0), Vector3(0.0, 0.035, 0.0), Color("#9C7E54"), 0.96)
	_add_box(Vector3(54.0, 0.07, 5.0), Vector3(0.0, 0.035, -4.0), Color("#9C7E54"), 0.96)

	# Lake accent
	_add_box(Vector3(14.0, 0.12, 11.0), Vector3(14.0, 0.02, 12.0), Color("#0369A1"), 0.18, 0.15)
	_add_box(Vector3(15.6, 0.06, 12.6), Vector3(14.0, 0.01, 12.0), Color("#B89B6A"), 0.92)

	# Distant glowing pink beam marker pointing toward Dynamax Den
	var beam := _add_cylinder(0.65, 0.95, 42.0, Vector3(-31.0, 21.0, -4.0), Color("#F43F5E"), 0.2, 0.0, true, Color("#EC4899"), 2.4)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Trees & boulders
	for pos in [
		Vector3(-28, 0, 18), Vector3(-22, 0, 22), Vector3(-16, 0, 16), Vector3(26, 0, 20),
		Vector3(28, 0, 8), Vector3(-26, 0, -24), Vector3(26, 0, -22), Vector3(-14, 0, -24),
	]:
		_build_tree(pos)
	for pos in [Vector3(-12, 0, 6), Vector3(11, 0, -16), Vector3(22, 0, -15)]:
		_build_rock(pos, randf_range(1.2, 2.2))

	_try_spawn_glb("res://assets/models/wild_area.glb", Vector3.ZERO, 1.0)

	# Tall grass patches
	has_wild_encounters = true
	encounter_zone_id = "wild_area_south"
	_add_tall_grass_patch(Vector3(-11.0, 0.0, 12.0), Vector2(10.0, 8.0))
	_add_tall_grass_patch(Vector3(-13.0, 0.0, -14.0), Vector2(11.0, 9.0))
	_add_tall_grass_patch(Vector3(12.0, 0.0, -12.0), Vector2(10.0, 8.0))

	# 6 diverse roaming visible wild creatures (Lv.3-6)
	_add_roaming_creature("voltpip", 4, Vector3(-8.0, 0.0, 12.0), Color("#FACC15"))
	_add_roaming_creature("fluffkin", 3, Vector3(7.0, 0.0, 14.0), Color("#FDE68A"))
	_add_roaming_creature("pebblo", 5, Vector3(-11.0, 0.0, -13.0), Color("#94A3B8"))
	_add_roaming_creature("grubmite", 4, Vector3(9.0, 0.0, -11.0), Color("#84CC16"))
	_add_roaming_creature("drakember", 5, Vector3(-5.0, 0.0, 4.0), Color("#FB923C"))
	_add_roaming_creature("rimekit", 6, Vector3(6.0, 0.0, 5.0), Color("#BAE6FD"))

	_add_heal_beacon(Vector3(4.5, 0.0, 20.0))
	_add_signpost(Vector3(-3.8, 0.0, 19.0), "WEST: Dynamax Den\nEAST: Verdant Stadium (Gym 1)\nNORTH: Wild Area North")

	# Portals
	_add_portal(Vector3(0.0, 0.0, 31.0), "oakhaven_village", "from_wild", "Oakhaven Village", Color("#10B981"))
	_add_portal(Vector3(-31.0, 0.0, -4.0), "dynamax_den", "default", "Dynamax Den", Color("#EC4899"))
	_add_portal(Vector3(31.0, 0.0, -4.0), "verdant_stadium", "default", "Verdant Stadium (Gym 1)", Color("#4ADE80"))
	_add_portal(Vector3(0.0, 0.0, -32.0), "wild_area_north", "default", "Wild Area North", Color("#06B6D4"))


func _build_wild_area_north() -> void:
	zone_display_name = "Wild Area North"
	_arena_radius = 40.0
	spawn_points = {
		"default": Vector3(0.0, 0.5, 25.0),
		"from_crucible": Vector3(-22.0, 0.5, 0.0),
		"from_maelstrom": Vector3(22.0, 0.5, 0.0),
		"from_stormspire": Vector3(14.0, 0.5, -20.0),
		"from_crownhold": Vector3(0.0, 0.5, -25.0),
	}
	_setup_sky_and_light(
		Color("#1D4ED8"), Color("#93C5FD"), Color("#64748B"),
		Color("#E0F2FE"), 1.25, -50.0, -25.0, Color("#93C5FD"), 0.006
	)
	_build_ground(Vector2(86, 86), Color("#15803D"), 0.92)
	_build_boundary_walls(40.0)

	_add_box(Vector3(5.5, 0.07, 64.0), Vector3(0.0, 0.035, 0.0), Color("#94A3B8"), 0.9)
	_add_box(Vector3(62.0, 0.07, 5.0), Vector3(0.0, 0.035, 0.0), Color("#94A3B8"), 0.9)

	for pos in [
		Vector3(-24, 0, -18), Vector3(-18, 0, -24), Vector3(24, 0, -18),
		Vector3(-26, 0, 18), Vector3(24, 0, 18), Vector3(18, 0, 24),
	]:
		_build_rock(pos, randf_range(1.6, 3.0))

	has_wild_encounters = true
	encounter_zone_id = "wild_area_north"
	_add_tall_grass_patch(Vector3(-12.0, 0.0, 12.0), Vector2(10.0, 8.0))
	_add_tall_grass_patch(Vector3(12.0, 0.0, 12.0), Vector2(10.0, 8.0))
	_add_tall_grass_patch(Vector3(-12.0, 0.0, -12.0), Vector2(10.0, 8.0))

	_add_roaming_creature("sparklynx", 22, Vector3(-11.0, 0.0, 11.0), Color("#FACC15"))
	_add_roaming_creature("galehawk", 23, Vector3(11.0, 0.0, 11.0), Color("#38BDF8"))
	_add_roaming_creature("bastionite", 25, Vector3(-11.0, 0.0, -12.0), Color("#94A3B8"))
	_add_roaming_creature("magmacore", 26, Vector3(10.0, 0.0, -10.0), Color("#F97316"))

	_add_npc("rival_leo", "Leo", Vector3(4.0, 0.0, 14.0), Color("#F59E0B"), Color("#0F172A"), "Spar with Leo [E]")
	_add_heal_beacon(Vector3(-4.5, 0.0, 20.0))

	# Portals to South, Gyms 2-4, and Crownhold Arena
	_add_portal(Vector3(0.0, 0.0, 31.0), "wild_area_south", "from_north", "Wild Area South", Color("#22C55E"))
	_add_portal(Vector3(-31.0, 0.0, 0.0), "crucible_stadium", "default", "Crucible Stadium (Gym 2)", Color("#F97316"))
	_add_portal(Vector3(31.0, 0.0, 0.0), "maelstrom_stadium", "default", "Maelstrom Stadium (Gym 3)", Color("#0EA5E9"))
	_add_portal(Vector3(19.0, 0.0, -28.0), "stormspire_stadium", "default", "Stormspire Stadium (Gym 4)", Color("#EAB308"))
	_add_portal(Vector3(-4.0, 0.0, -32.0), "crownhold_arena", "default", "Crownhold Arena (Cup)", Color("#FBBF24"))


func _build_dynamax_den() -> void:
	zone_display_name = "Dynamax Den"
	_arena_radius = 22.0
	spawn_points = {"default": Vector3(0.0, 0.5, 13.0)}
	_setup_sky_and_light(
		Color("#4C1D95"), Color("#C026D3"), Color("#1E1B4B"),
		Color("#F5D0FE"), 1.2, -55.0, 20.0, Color("#581C87"), 0.012
	)
	_build_ground(Vector2(50, 50), Color("#3B0764"), 0.88)
	_build_boundary_walls(22.0)

	# Crater rim rocks
	for i in range(12):
		var ang := (TAU / 12.0) * i
		_build_rock(Vector3(cos(ang) * 16.5, 0.0, sin(ang) * 16.5), randf_range(1.8, 3.2))

	# Wishing Star Power Spot pedestal & soaring magenta pillar
	var crystal_anchor := Node3D.new()
	crystal_anchor.name = "DynamaxCrystal"
	crystal_anchor.position = Vector3(0.0, 0.0, -2.0)
	crystal_anchor.set_meta("interactable_type", "npc")
	crystal_anchor.set_meta("interactable_id", "dynamax_crystal")
	crystal_anchor.set_meta("prompt_text", "Inspect Power Spot Crystal [E]")
	crystal_anchor.set_meta("interact_radius", 5.2)
	crystal_anchor.add_to_group("interactable")
	add_child(crystal_anchor)

	if not _try_spawn_glb_child(crystal_anchor, "res://assets/models/power_spot_crystal.glb", Vector3.ZERO, 1.65):
		_add_cylinder(3.6, 4.4, 0.7, Vector3(0.0, 0.35, -2.0), Color("#1E1B4B"), 0.4, 0.3)
		var ring := _add_torus(3.9, 0.25, Vector3(0.0, 0.8, -2.0), Color("#F43F5E"), 0.2, 0.0, true, Color("#EC4899"), 3.0)
		ring.rotation.x = 0.0
		_add_cylinder(0.95, 0.25, 3.6, Vector3(0.0, 2.5, -2.0), Color("#F472B6"), 0.15, 0.2, true, Color("#EC4899"), 3.8)

	var sky_beam := _add_cylinder(0.55, 1.35, 60.0, Vector3(0.0, 32.0, -2.0), Color("#F43F5E"), 0.1, 0.0, true, Color("#EC4899"), 4.2)
	sky_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var spot := OmniLight3D.new()
	spot.light_color = Color("#EC4899")
	spot.light_energy = 3.2
	spot.omni_range = 24.0
	spot.shadow_enabled = false
	spot.position = Vector3(0.0, 3.5, -2.0)
	add_child(spot)

	_try_spawn_glb("res://assets/models/dynamax_den.glb", Vector3.ZERO, 1.0)

	_add_npc("eclipse_scout", "Eclipse Scout", Vector3(-4.2, 0.0, 3.5), Color("#7C3AED"), Color("#0F172A"), "Confront Eclipse Scout [E]")
	_add_npc("prof_alder", "Professor Alder", Vector3(4.5, 0.0, 4.5), Color("#10B981"), Color("#F8FAFC"), "Talk to Professor Alder [E]")
	_add_heal_beacon(Vector3(7.0, 0.0, 10.5))
	_add_portal(Vector3(0.0, 0.0, 17.5), "wild_area_south", "from_den", "Wild Area South", Color("#22C55E"))


func _build_stadium(
	display_name: String,
	accent: Color,
	pitch_dark: Color,
	sky_tint: Color,
	leader_id: String,
	leader_name: String,
	leader_prompt: String,
	return_zone: String,
	return_spawn: String
) -> void:
	zone_display_name = display_name
	is_interior = true
	_arena_radius = 24.0
	spawn_points = {"default": Vector3(0.0, 0.5, 5.0)}
	_setup_sky_and_light(
		sky_tint.darkened(0.55), sky_tint.darkened(0.15), pitch_dark,
		Color("#FFFFFF"), 0.85, -52.0, 35.0, sky_tint.darkened(0.4), 0.004, 0.25
	)
	_build_ground(Vector2(54, 54), pitch_dark, 0.78)
	_build_boundary_walls(23.5)

	# Iconic stadium pitch lines & center circle
	_add_box(Vector3(24.0, 0.08, 30.0), Vector3(0.0, 0.04, 0.0), pitch_dark.lightened(0.18), 0.72)
	_add_box(Vector3(24.0, 0.09, 0.45), Vector3(0.0, 0.045, 0.0), Color.WHITE, 0.5)
	_add_torus(4.2, 0.16, Vector3(0.0, 0.09, 0.0), accent, 0.25, 0.2, true, accent, 2.2)

	# Grandstand ring walls & floodlight towers
	for i in range(8):
		var ang := (TAU / 8.0) * i
		var stand_pos := Vector3(cos(ang) * 23.0, 3.0, sin(ang) * 23.0)
		var stand := _add_box(Vector3(16.0, 6.0, 3.2), stand_pos, Color("#1E293B"), 0.7, 0.25)
		stand.rotation.y = -ang + PI * 0.5
		var trim := _add_box(Vector3(16.2, 0.65, 3.4), Vector3(stand_pos.x, 6.2, stand_pos.z), accent, 0.25, 0.3, true, accent, 1.8)
		trim.rotation.y = -ang + PI * 0.5

	for corner in [Vector3(-18, 0, -18), Vector3(18, 0, -18), Vector3(-18, 0, 18), Vector3(18, 0, 18)]:
		_build_lamp(corner, accent)

	_try_spawn_glb("res://assets/models/stadium_arena.glb", Vector3(0.0, 0.0, -2.0), 0.85)
	_decorate_gym_theme(zone_id, accent)

	_add_npc(leader_id, leader_name, Vector3(0.0, 0.0, -5.5), accent, Color("#0F172A"), leader_prompt)
	_add_npc("mart_clerk", "Poké Mart", Vector3(-8.5, 0.0, 11.0), Color("#0EA5E9"), Color("#F8FAFC"), "Shop Poké Mart [E]")
	_add_heal_beacon(Vector3(8.5, 0.0, 11.0))
	_add_portal(Vector3(0.0, 0.0, 17.5), return_zone, return_spawn, "Exit Stadium", Color("#06B6D4"))


func _decorate_gym_theme(gym_zone_id: String, accent: Color) -> void:
	match gym_zone_id:
		"verdant_stadium":
			# Glowing leaf arch pillars, moss turf rings, warm emerald lantern sconces
			for ring_r in [7.2, 11.2]:
				_add_torus(ring_r, 0.22, Vector3(0.0, 0.08, 0.0), Color("#15803D"), 0.85, 0.0)
			for x in [-10.5, 10.5]:
				for z in [-8.0, 0.0, 8.0]:
					_add_cylinder(0.42, 0.55, 5.8, Vector3(x, 2.9, z), Color("#14532D"), 0.82)
					_add_sphere(0.85, Vector3(x, 6.2, z), Color("#22C55E"), 0.5, 0.0, true, Color("#4ADE80"), 1.35)
					_build_lamp(Vector3(x * 0.82, 0.0, z), Color("#86EFAC"))
			var leaf_arch := _add_torus(10.8, 0.45, Vector3(0.0, 7.6, -8.0), Color("#22C55E"), 0.35, 0.1, true, Color("#4ADE80"), 1.4)
			leaf_arch.rotation.x = PI * 0.5
		"crucible_stadium":
			# Dark basalt monoliths, glowing amber magma rings/channels, forge braziers
			_add_torus(8.5, 0.48, Vector3(0.0, 0.08, 0.0), Color("#EA580C"), 0.25, 0.1, true, Color("#F97316"), 1.8)
			for x in [-9.0, 9.0]:
				_add_box(Vector3(0.65, 0.1, 24.0), Vector3(x, 0.06, 0.0), Color("#F97316"), 0.2, 0.0, true, Color("#FB923C"), 1.6)
			for i in range(6):
				var ang := (TAU / 6.0) * i + 0.52
				var mx := cos(ang) * 14.5
				var mz := sin(ang) * 14.5
				_add_box(Vector3(1.8, 6.4, 1.8), Vector3(mx, 3.2, mz), Color("#1C1917"), 0.75, 0.25)
				_add_cylinder(0.95, 0.65, 1.2, Vector3(mx * 0.78, 0.6, mz * 0.78), Color("#292524"), 0.6, 0.4)
				_add_sphere(0.55, Vector3(mx * 0.78, 1.45, mz * 0.78), Color("#FDBA74"), 0.15, 0.0, true, Color("#F97316"), 2.0)
			var forge_light := OmniLight3D.new()
			forge_light.light_color = Color("#FB923C")
			forge_light.light_energy = 1.6
			forge_light.omni_range = 22.0
			forge_light.shadow_enabled = false
			forge_light.position = Vector3(0.0, 4.0, -3.0)
			add_child(forge_light)
		"maelstrom_stadium":
			# Gleaming sapphire moat ring, twin fountain pillars, cyan reflective disc
			_add_torus(11.8, 1.15, Vector3(0.0, 0.07, 0.0), Color("#0284C7"), 0.12, 0.25, true, Color("#38BDF8"), 1.15)
			_add_cylinder(3.9, 3.9, 0.05, Vector3(0.0, 0.06, 0.0), Color("#0EA5E9"), 0.08, 0.3, true, Color("#7DD3FC"), 0.75)
			for side in [-1.0, 1.0]:
				var px: float = side * 10.5
				_add_cylinder(0.75, 1.0, 6.5, Vector3(px, 3.25, -8.5), Color("#0C4A6E"), 0.22, 0.35)
				_add_torus(1.25, 0.14, Vector3(px, 4.6, -8.5), Color("#38BDF8"), 0.15, 0.2, true, Color("#7DD3FC"), 1.8)
				_add_cylinder(0.32, 0.8, 3.6, Vector3(px, 6.6, -8.5), Color("#BAE6FD"), 0.1, 0.0, true, Color("#38BDF8"), 1.5)
		"stormspire_stadium":
			# Metallic tesla pylons, glowing gold lightning arcs/rings, elevated cloud rim
			for i in range(6):
				var ang := (TAU / 6.0) * i + 0.25
				var px := cos(ang) * 14.0
				var pz := sin(ang) * 14.0
				_add_cylinder(0.28, 0.68, 8.8, Vector3(px, 4.4, pz), Color("#475569"), 0.32, 0.78)
				_add_torus(1.15, 0.12, Vector3(px, 6.4, pz), Color("#FACC15"), 0.2, 0.4, true, Color("#FDE047"), 2.1)
				_add_torus(0.85, 0.10, Vector3(px, 7.6, pz), Color("#38BDF8"), 0.2, 0.4, true, Color("#7DD3FC"), 2.0)
				_add_sphere(0.45, Vector3(px, 9.0, pz), Color("#FEF08A"), 0.1, 0.0, true, Color("#FACC15"), 2.4)
			var cloud_rim := _add_torus(16.0, 1.35, Vector3(0.0, 11.5, 0.0), Color("#312E81"), 0.6, 0.1, true, accent, 0.9)
			floating_props.append(cloud_rim)


func _build_crownhold_arena() -> void:
	zone_display_name = "Crownhold Arena"
	_arena_radius = 26.0
	spawn_points = {
		"default": Vector3(0.0, 0.5, 16.0),
		"from_sanctum": Vector3(0.0, 0.5, -14.0),
	}
	_setup_sky_and_light(
		Color("#0F172A"), Color("#FBBF24"), Color("#1E293B"),
		Color("#FEF3C7"), 1.5, -55.0, 20.0, Color("#1E293B"), 0.004
	)
	_build_ground(Vector2(60, 60), Color("#0F172A"), 0.65, 0.2)
	_build_boundary_walls(26.0)

	# Royal gold championship pitch
	_add_box(Vector3(26.0, 0.08, 34.0), Vector3(0.0, 0.04, 0.0), Color("#1E293B"), 0.55, 0.15)
	_add_torus(5.0, 0.22, Vector3(0.0, 0.1, 0.0), Color("#FBBF24"), 0.2, 0.5, true, Color("#FBBF24"), 2.4)
	_add_box(Vector3(26.0, 0.1, 0.5), Vector3(0.0, 0.05, 0.0), Color("#F43F5E"), 0.3, 0.2, true, Color("#F43F5E"), 1.6)

	for i in range(10):
		var ang := (TAU / 10.0) * i
		var pos := Vector3(cos(ang) * 25.0, 4.0, sin(ang) * 25.0)
		var wall := _add_box(Vector3(15.0, 8.0, 3.0), pos, Color("#0F172A"), 0.6, 0.3)
		wall.rotation.y = -ang + PI * 0.5
		var neon := _add_box(Vector3(15.2, 0.55, 3.2), Vector3(pos.x, 8.2, pos.z), Color("#FBBF24"), 0.2, 0.4, true, Color("#FBBF24"), 2.2)
		neon.rotation.y = -ang + PI * 0.5

	_add_npc("rival_leo", "Leo (Semifinal)", Vector3(-4.5, 0.0, -3.5), Color("#F59E0B"), Color("#0F172A"), "Challenge Leo (Semifinal) [E]")
	_add_npc("champion_aurelia", "Champion Aurelia", Vector3(4.5, 0.0, -6.5), Color("#EC4899"), Color("#FBBF24"), "Challenge Champion Aurelia [E]")
	_add_heal_beacon(Vector3(9.5, 0.0, 11.5))
	_add_portal(Vector3(0.0, 0.0, 20.0), "wild_area_north", "from_crownhold", "Wild Area North", Color("#06B6D4"))
	_add_portal(Vector3(0.0, 0.0, -19.5), "eclipse_sanctum", "default", "Eclipse Sanctum (Finale)", Color("#9333EA"))


func _build_eclipse_sanctum() -> void:
	zone_display_name = "Eclipse Sanctum"
	_arena_radius = 24.0
	spawn_points = {"default": Vector3(0.0, 0.5, 14.0)}
	_setup_sky_and_light(
		Color("#1E1B4B"), Color("#9333EA"), Color("#090D16"),
		Color("#E879F9"), 1.35, -60.0, -10.0, Color("#2E1065"), 0.014
	)
	_build_ground(Vector2(54, 54), Color("#111827"), 0.72, 0.25)
	_build_boundary_walls(23.5)

	# Darkest Day floating storm halo & crimson-violet sky beam
	var halo := _add_torus(11.0, 0.55, Vector3(0.0, 15.0, -4.0), Color("#F43F5E"), 0.15, 0.2, true, Color("#EC4899"), 3.6)
	halo.rotation.x = 0.18
	_add_cylinder(0.9, 2.2, 46.0, Vector3(0.0, 23.0, -4.0), Color("#9333EA"), 0.1, 0.0, true, Color("#C026D3"), 3.8)

	# Dark monolith ring
	for i in range(6):
		var ang := (TAU / 6.0) * i + 0.25
		_add_box(Vector3(2.2, 9.5, 2.2), Vector3(cos(ang) * 16.0, 4.75, sin(ang) * 16.0), Color("#1E1B4B"), 0.5, 0.4)

	# Eclipse Sovereign hovering above the altar
	var boss_anchor := Node3D.new()
	boss_anchor.name = "EclipseSovereignStatue"
	boss_anchor.position = Vector3(0.0, 2.2, -8.5)
	floating_props.append(boss_anchor)
	add_child(boss_anchor)
	if not _try_spawn_glb_child(boss_anchor, "res://assets/models/eclipsesovereign.glb", Vector3.ZERO, 2.2):
		var boss_orb := _add_sphere(2.1, Vector3(0.0, 6.2, -7.5), Color("#581C87"), 0.2, 0.4, true, Color("#F43F5E"), 2.8)
		floating_props.append(boss_orb)

	_add_npc("chairman_malakor", "Chairman Malakor", Vector3(0.0, 0.0, -4.5), Color("#9333EA"), Color("#F43F5E"), "Confront Chairman Malakor [E]")
	_add_heal_beacon(Vector3(8.5, 0.0, 10.5))
	_add_portal(Vector3(0.0, 0.0, 17.5), "crownhold_arena", "from_sanctum", "Crownhold Arena", Color("#FBBF24"))


# ==============================================================================
# HELPERS & PROPS
# ==============================================================================

func _setup_sky_and_light(
	top_color: Color,
	horizon_color: Color,
	ground_color: Color,
	sun_color: Color,
	sun_energy: float,
	sun_pitch_deg: float,
	sun_yaw_deg: float,
	fog_color: Color,
	fog_density: float,
	ambient_override: float = 0.34
) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = top_color
	sky_mat.sky_horizon_color = horizon_color
	sky_mat.ground_horizon_color = horizon_color.darkened(0.15)
	sky_mat.ground_bottom_color = ground_color
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient_override
	env.fog_enabled = true
	env.fog_light_color = fog_color
	env.fog_density = fog_density
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92
	env.glow_enabled = true
	env.glow_intensity = 0.30
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.35

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = sun_color
	sun.light_energy = clampf(sun_energy, 0.55, 1.15)
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(sun_pitch_deg, sun_yaw_deg, 0.0)
	add_child(sun)


func _build_ground(size: Vector2, color: Color, roughness: float = 0.9, metallic: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size.x, 1.0, size.y)
	col.shape = box_shape
	col.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, 1.0, size.y)
	mi.mesh = mesh
	mi.material_override = _make_mat(color, roughness, metallic)
	mi.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(mi)
	add_child(body)


func _build_boundary_walls(radius: float) -> void:
	var wall_data := [
		[Vector3(0.0, 2.0, -radius), Vector3(radius * 2.1, 4.0, 1.0)],
		[Vector3(0.0, 2.0, radius), Vector3(radius * 2.1, 4.0, 1.0)],
		[Vector3(-radius, 2.0, 0.0), Vector3(1.0, 4.0, radius * 2.1)],
		[Vector3(radius, 2.0, 0.0), Vector3(1.0, 4.0, radius * 2.1)],
	]
	for wd in wall_data:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = wd[1]
		col.shape = shape
		col.position = wd[0]
		body.add_child(col)
		add_child(body)


func _build_building(pos: Vector3, size: Vector3, wall_color: Color, roof_color: Color, label_text: String) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = Vector3(0.0, size.y * 0.5, 0.0)
	body.add_child(col)

	if _try_spawn_glb_child(body, "res://assets/models/village_house.glb", Vector3.ZERO, maxf(1.0, size.x / 6.0)):
		var glb_lbl := _make_label3d(label_text, Vector3(0.0, size.y + 1.8, size.z * 0.3), Color.WHITE, 42)
		body.add_child(glb_lbl)
		add_child(body)
		return

	var walls := _make_mesh(BoxMesh.new(), _make_mat(wall_color, 0.8), Vector3(0.0, size.y * 0.5, 0.0))
	(walls.mesh as BoxMesh).size = size
	body.add_child(walls)

	var roof := _make_mesh(BoxMesh.new(), _make_mat(roof_color, 0.45, 0.15), Vector3(0.0, size.y + 0.35, 0.0))
	(roof.mesh as BoxMesh).size = Vector3(size.x + 0.9, 0.7, size.z + 0.9)
	body.add_child(roof)

	var door := _make_mesh(BoxMesh.new(), _make_mat(Color("#1E293B"), 0.5), Vector3(0.0, 1.15, size.z * 0.5 + 0.04))
	(door.mesh as BoxMesh).size = Vector3(1.6, 2.3, 0.12)
	body.add_child(door)

	var lbl := _make_label3d(label_text, Vector3(0.0, size.y + 1.35, size.z * 0.3), Color.WHITE, 42)
	body.add_child(lbl)
	add_child(body)


func _build_tree(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	if _try_spawn_glb_child(root, "res://assets/models/pine_tree.glb", Vector3.ZERO, randf_range(0.95, 1.35)):
		add_child(root)
		return
	var trunk := _make_mesh(CylinderMesh.new(), _make_mat(Color("#78350F"), 0.92), Vector3(0.0, 1.3, 0.0))
	(trunk.mesh as CylinderMesh).top_radius = 0.25
	(trunk.mesh as CylinderMesh).bottom_radius = 0.4
	(trunk.mesh as CylinderMesh).height = 2.6
	root.add_child(trunk)

	var crown1 := _make_mesh(SphereMesh.new(), _make_mat(Color("#15803D"), 0.88), Vector3(0.0, 3.2, 0.0))
	(crown1.mesh as SphereMesh).radius = 1.65
	(crown1.mesh as SphereMesh).height = 2.8
	root.add_child(crown1)
	var crown2 := _make_mesh(SphereMesh.new(), _make_mat(Color("#22C55E"), 0.85), Vector3(0.4, 4.1, -0.3))
	(crown2.mesh as SphereMesh).radius = 1.15
	(crown2.mesh as SphereMesh).height = 2.0
	root.add_child(crown2)
	add_child(root)


func _build_rock(pos: Vector3, scale_val: float) -> void:
	if _try_spawn_glb("res://assets/models/rock_cluster.glb", pos, scale_val * 0.85):
		return
	var rock := _make_mesh(SphereMesh.new(), _make_mat(Color("#64748B"), 0.92), pos + Vector3(0.0, scale_val * 0.45, 0.0))
	rock.scale = Vector3(scale_val, scale_val * 0.72, scale_val * 0.88)
	(rock.mesh as SphereMesh).radius = 1.0
	(rock.mesh as SphereMesh).height = 2.0
	add_child(rock)


func _build_lamp(pos: Vector3, glow_color: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	var pole := _make_mesh(CylinderMesh.new(), _make_mat(Color("#334155"), 0.4, 0.6), Vector3(0.0, 1.8, 0.0))
	(pole.mesh as CylinderMesh).top_radius = 0.08
	(pole.mesh as CylinderMesh).bottom_radius = 0.12
	(pole.mesh as CylinderMesh).height = 3.6
	root.add_child(pole)
	var bulb := _make_mesh(SphereMesh.new(), _make_mat(glow_color, 0.2, 0.0, true, glow_color, 2.8), Vector3(0.0, 3.7, 0.0))
	(bulb.mesh as SphereMesh).radius = 0.28
	(bulb.mesh as SphereMesh).height = 0.56
	root.add_child(bulb)
	add_child(root)


func _add_npc(npc_id: String, npc_name: String, pos: Vector3, body_color: Color, accent_color: Color, prompt: String) -> void:
	var npc := Node3D.new()
	npc.name = "NPC_" + npc_id
	npc.position = pos
	npc.add_to_group("interactable")
	npc.set_meta("interactable_type", "npc")
	npc.set_meta("interactable_id", npc_id)
	npc.set_meta("prompt_text", prompt)
	npc.set_meta("interact_radius", 3.1)

	var model_key := npc_id
	if model_key.begins_with("rival_leo"):
		model_key = "rival_leo"
	var glb_path := "res://assets/models/%s.glb" % model_key
	if not _try_spawn_glb_child(npc, glb_path, Vector3.ZERO, 1.0):
		# Multi-part stylized human fallback (shoes, legs, torso/coat, arms, head, hair/eyes)
		var pants_mat := _make_mat(Color("#1E293B"), 0.7)
		var shoe_mat := _make_mat(Color("#5C3A21"), 0.65)
		var skin_mat := _make_mat(Color("#EBC09A"), 0.72)
		var hair_mat := _make_mat(Color("#CBD5E1") if npc_id == "prof_alder" else Color("#5C3A21"), 0.68)

		for side in [-1.0, 1.0]:
			var shoe := _make_mesh(BoxMesh.new(), shoe_mat, Vector3(side * 0.14, 0.08, 0.05))
			(shoe.mesh as BoxMesh).size = Vector3(0.16, 0.12, 0.26)
			npc.add_child(shoe)
			var leg := _make_mesh(CapsuleMesh.new(), pants_mat, Vector3(side * 0.14, 0.42, 0.0))
			(leg.mesh as CapsuleMesh).radius = 0.095
			(leg.mesh as CapsuleMesh).height = 0.62
			npc.add_child(leg)
			var arm := _make_mesh(CapsuleMesh.new(), _make_mat(body_color, 0.58), Vector3(side * 0.34, 1.06, 0.0))
			(arm.mesh as CapsuleMesh).radius = 0.075
			(arm.mesh as CapsuleMesh).height = 0.5
			npc.add_child(arm)
			var hand := _make_mesh(SphereMesh.new(), skin_mat, Vector3(side * 0.34, 0.79, 0.02))
			(hand.mesh as SphereMesh).radius = 0.068
			(hand.mesh as SphereMesh).height = 0.136
			npc.add_child(hand)

		var torso := _make_mesh(CapsuleMesh.new(), _make_mat(body_color, 0.55), Vector3(0.0, 1.04, 0.0))
		(torso.mesh as CapsuleMesh).radius = 0.26
		(torso.mesh as CapsuleMesh).height = 0.74
		npc.add_child(torso)
		var collar := _make_mesh(CylinderMesh.new(), _make_mat(accent_color, 0.4, 0.15), Vector3(0.0, 1.35, 0.0))
		(collar.mesh as CylinderMesh).top_radius = 0.21
		(collar.mesh as CylinderMesh).bottom_radius = 0.24
		(collar.mesh as CylinderMesh).height = 0.1
		npc.add_child(collar)

		var head := _make_mesh(SphereMesh.new(), skin_mat, Vector3(0.0, 1.62, 0.0))
		(head.mesh as SphereMesh).radius = 0.22
		(head.mesh as SphereMesh).height = 0.44
		npc.add_child(head)
		var hair := _make_mesh(SphereMesh.new(), hair_mat, Vector3(0.0, 1.71, -0.02))
		(hair.mesh as SphereMesh).radius = 0.23
		(hair.mesh as SphereMesh).height = 0.34
		npc.add_child(hair)
		var eye_mat := _make_mat(Color("#0F172A"), 0.2)
		for side in [-1.0, 1.0]:
			var eye := _make_mesh(SphereMesh.new(), eye_mat, Vector3(side * 0.075, 1.63, 0.195))
			(eye.mesh as SphereMesh).radius = 0.026
			(eye.mesh as SphereMesh).height = 0.052
			npc.add_child(eye)

	# Ground indicator ring
	var ring := _add_torus(0.95, 0.05, Vector3(0.0, 0.06, 0.0), body_color, 0.25, 0.0, true, body_color, 1.2)
	remove_child(ring)
	npc.add_child(ring)

	var lbl := _make_label3d(npc_name, Vector3(0.0, 2.38, 0.0), Color.WHITE, 36)
	npc.add_child(lbl)
	add_child(npc)
	npc_nodes.append(npc)


func _add_starter_pedestal(pos: Vector3) -> void:
	var table_root := Node3D.new()
	table_root.name = "StarterLabTable"
	table_root.position = pos
	add_child(table_root)

	# Polished lab table base & dark slate top
	var leg_mat := _make_mat(Color("#5C3A21"), 0.8)
	var base := _make_mesh(BoxMesh.new(), _make_mat(Color("#334155"), 0.55, 0.25), Vector3(0.0, 0.45, 0.0))
	(base.mesh as BoxMesh).size = Vector3(3.3, 0.9, 1.2)
	table_root.add_child(base)
	var tabletop := _make_mesh(BoxMesh.new(), _make_mat(Color("#1E293B"), 0.42, 0.3), Vector3(0.0, 0.95, 0.0))
	(tabletop.mesh as BoxMesh).size = Vector3(3.6, 0.12, 1.45)
	table_root.add_child(tabletop)
	var trim := _make_mesh(BoxMesh.new(), leg_mat, Vector3(0.0, 0.05, 0.0))
	(trim.mesh as BoxMesh).size = Vector3(3.5, 0.1, 1.35)
	table_root.add_child(trim)

	# 3 Physical 3D Starter Capture Orbs on glowing type-colored pedestals
	var starters := [
		{"id": "sproutling", "label": "Sproutling (Grass)", "x": -1.1, "color": Color("#22C55E")},
		{"id": "cindercub", "label": "Cindercub (Fire)", "x": 0.0, "color": Color("#EF4444")},
		{"id": "droplett", "label": "Droplett (Water)", "x": 1.1, "color": Color("#0EA5E9")},
	]
	for st in starters:
		var sp_id: String = st["id"]
		var col: Color = st["color"]
		var sx: float = st["x"]

		var pad := _make_mesh(CylinderMesh.new(), _make_mat(col, 0.28, 0.2, true, col, 1.4), Vector3(sx, 1.05, 0.0))
		(pad.mesh as CylinderMesh).top_radius = 0.26
		(pad.mesh as CylinderMesh).bottom_radius = 0.30
		(pad.mesh as CylinderMesh).height = 0.08
		table_root.add_child(pad)

		# Skip placing the orb if the player already claimed this starter
		if GameState.has_flag("has_starter") and GameState.starter_id == sp_id:
			continue

		var orb_node := Node3D.new()
		orb_node.name = "StarterOrb_" + sp_id
		orb_node.position = Vector3(sx, 1.12, 0.0)
		orb_node.add_to_group("interactable")
		orb_node.set_meta("interactable_type", "npc")
		orb_node.set_meta("interactable_id", "starter_orb_" + sp_id)
		orb_node.set_meta("prompt_text", "Inspect %s [E]" % str(st["label"]))
		orb_node.set_meta("interact_radius", 2.8)
		table_root.add_child(orb_node)

		if not _try_spawn_glb_child(orb_node, "res://assets/models/capture_orb.glb", Vector3.ZERO, 0.72):
			var ball := _make_mesh(SphereMesh.new(), _make_mat(col, 0.22, 0.25, true, col, 0.8), Vector3(0.0, 0.18, 0.0))
			(ball.mesh as SphereMesh).radius = 0.19
			(ball.mesh as SphereMesh).height = 0.38
			orb_node.add_child(ball)
		floating_props.append(orb_node)

		var orb_lbl := _make_label3d(str(st["label"]).split(" ")[0], Vector3(0.0, 0.62, 0.0), col.lightened(0.4), 24)
		orb_node.add_child(orb_lbl)

	table_root.add_child(_make_label3d("Starter Capture Orbs", Vector3(0.0, 2.08, 0.0), Color("#FDE047"), 30))


func _add_heal_beacon(pos: Vector3) -> void:
	var beacon := Node3D.new()
	beacon.name = "HealBeacon"
	beacon.position = pos
	beacon.add_to_group("interactable")
	beacon.set_meta("interactable_type", "heal")
	beacon.set_meta("interactable_id", "heal_beacon_" + zone_id)
	beacon.set_meta("prompt_text", "Heal Team [E]")
	beacon.set_meta("interact_radius", 3.0)

	if not _try_spawn_glb_child(beacon, "res://assets/models/heal_beacon.glb", Vector3.ZERO, 1.15):
		var base := _make_mesh(CylinderMesh.new(), _make_mat(Color("#F8FAFC"), 0.35), Vector3(0.0, 0.35, 0.0))
		(base.mesh as CylinderMesh).top_radius = 0.65
		(base.mesh as CylinderMesh).bottom_radius = 0.8
		(base.mesh as CylinderMesh).height = 0.7
		beacon.add_child(base)

		var orb := _make_mesh(SphereMesh.new(), _make_mat(Color("#22C55E"), 0.2, 0.1, true, Color("#4ADE80"), 2.4), Vector3(0.0, 1.25, 0.0))
		(orb.mesh as SphereMesh).radius = 0.32
		(orb.mesh as SphereMesh).height = 0.64
		orb.add_to_group("floating_prop")
		beacon.add_child(orb)

	beacon.add_child(_make_label3d("Heal Station", Vector3(0.0, 2.35, 0.0), Color("#86EFAC"), 30))
	add_child(beacon)


func _add_signpost(pos: Vector3, message: String) -> void:
	var sign := Node3D.new()
	sign.position = pos
	sign.add_to_group("interactable")
	sign.set_meta("interactable_type", "signpost")
	sign.set_meta("prompt_text", "Read Sign [E]")
	sign.set_meta("sign_text", message)
	sign.set_meta("interact_radius", 2.8)

	var post := _make_mesh(CylinderMesh.new(), _make_mat(Color("#78350F"), 0.85), Vector3(0.0, 0.8, 0.0))
	(post.mesh as CylinderMesh).top_radius = 0.09
	(post.mesh as CylinderMesh).bottom_radius = 0.1
	(post.mesh as CylinderMesh).height = 1.6
	sign.add_child(post)
	var board := _make_mesh(BoxMesh.new(), _make_mat(Color("#D97706"), 0.8), Vector3(0.0, 1.35, 0.0))
	(board.mesh as BoxMesh).size = Vector3(1.5, 0.85, 0.14)
	sign.add_child(board)
	add_child(sign)


func _add_portal(pos: Vector3, target_zone: String, spawn_point: String, label_text: String, color: Color) -> void:
	var portal := Node3D.new()
	portal.name = "Portal_" + target_zone
	portal.position = pos
	portal.add_to_group("interactable")
	portal.set_meta("interactable_type", "portal")
	portal.set_meta("target_zone", target_zone)
	portal.set_meta("spawn_point", spawn_point)
	portal.set_meta("prompt_text", "Enter %s [E]" % label_text)
	portal.set_meta("interact_radius", 3.6)

	var ring := _add_torus(2.2, 0.18, Vector3(0.0, 0.15, 0.0), color, 0.2, 0.2, true, color, 2.5)
	remove_child(ring)
	portal.add_child(ring)

	var arch := _add_torus(2.1, 0.14, Vector3(0.0, 2.1, 0.0), color, 0.25, 0.2, true, color, 1.9)
	arch.rotation.x = PI * 0.5
	remove_child(arch)
	portal.add_child(arch)

	portal.add_child(_make_label3d("-> " + label_text, Vector3(0.0, 3.1, 0.0), color.lightened(0.45), 34))
	add_child(portal)


func _add_tall_grass_patch(center: Vector3, size: Vector2) -> void:
	var box := AABB(
		Vector3(center.x - size.x * 0.5, -1.0, center.z - size.y * 0.5),
		Vector3(size.x, 4.0, size.y)
	)
	grass_patches.append(box)
	_add_box(Vector3(size.x, 0.14, size.y), Vector3(center.x, 0.07, center.z), Color("#15803D"), 0.95)
	# Tufts
	var count := int(clampf(size.x * size.y * 0.25, 6.0, 18.0))
	for i in range(count):
		var tx := center.x + randf_range(-size.x * 0.44, size.x * 0.44)
		var tz := center.z + randf_range(-size.y * 0.44, size.y * 0.44)
		var tuft := _make_mesh(CylinderMesh.new(), _make_mat(Color("#166534"), 0.9), Vector3(tx, 0.42, tz))
		(tuft.mesh as CylinderMesh).top_radius = 0.08
		(tuft.mesh as CylinderMesh).bottom_radius = 0.34
		(tuft.mesh as CylinderMesh).height = 0.85
		add_child(tuft)


func _add_roaming_creature(species_id: String, level: int, home_pos: Vector3, fallback_color: Color) -> void:
	var node := Node3D.new()
	node.name = "Roamer_" + species_id
	node.position = home_pos
	node.add_to_group("roaming_creature")
	node.set_meta("species_id", species_id)
	node.set_meta("level", level)
	node.set_meta("interactable_type", "wild_creature")
	node.set_meta("prompt_text", "Battle wild %s (Lv.%d) [E]" % [species_id.capitalize(), level])
	node.set_meta("interact_radius", 2.8)
	node.add_to_group("interactable")

	var model_path := "res://assets/models/%s.glb" % species_id
	if not _try_spawn_glb_child(node, model_path, Vector3.ZERO, 0.95):
		var body := _make_mesh(SphereMesh.new(), _make_mat(fallback_color, 0.45), Vector3(0.0, 0.72, 0.0))
		(body.mesh as SphereMesh).radius = 0.56
		(body.mesh as SphereMesh).height = 1.12
		node.add_child(body)
		var ear_l := _make_mesh(CylinderMesh.new(), _make_mat(fallback_color.lightened(0.25), 0.5), Vector3(-0.28, 1.32, 0.0))
		(ear_l.mesh as CylinderMesh).top_radius = 0.03
		(ear_l.mesh as CylinderMesh).bottom_radius = 0.14
		(ear_l.mesh as CylinderMesh).height = 0.4
		node.add_child(ear_l)
		var ear_r := _make_mesh(CylinderMesh.new(), _make_mat(fallback_color.lightened(0.25), 0.5), Vector3(0.28, 1.32, 0.0))
		(ear_r.mesh as CylinderMesh).top_radius = 0.03
		(ear_r.mesh as CylinderMesh).bottom_radius = 0.14
		(ear_r.mesh as CylinderMesh).height = 0.4
		node.add_child(ear_r)

	node.add_child(_make_label3d("%s Lv.%d" % [species_id.capitalize(), level], Vector3(0.0, 1.85, 0.0), Color("#FEF08A"), 28))
	add_child(node)

	roaming_creatures.append({
		"node": node,
		"home": home_pos,
		"target": home_pos,
		"wait_timer": randf_range(0.5, 2.5),
		"species_id": species_id,
		"level": level,
		"cooldown": 0.0,
	})


func _try_spawn_glb(path: String, pos: Vector3, scale_val: float) -> bool:
	return _try_spawn_glb_child(self, path, pos, scale_val)


func _try_spawn_glb_child(parent: Node, path: String, pos: Vector3, scale_val: float) -> bool:
	var packed: Variant = _glb_cache.get(path, null)
	if packed == null:
		if not ResourceLoader.exists(path):
			_glb_cache[path] = false
			return false
		packed = load(path)
		_glb_cache[path] = packed if packed is PackedScene else false
	if packed is PackedScene:
		var inst: Node = (packed as PackedScene).instantiate()
		if inst is Node3D:
			(inst as Node3D).position = pos
			(inst as Node3D).scale = Vector3.ONE * scale_val
		parent.add_child(inst)
		return true
	return false


func _make_mat(
	color: Color,
	roughness: float = 0.7,
	metallic: float = 0.0,
	emissive: bool = false,
	emission_color: Color = Color.BLACK,
	emission_energy: float = 1.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emissive:
		m.emission_enabled = true
		m.emission = emission_color
		m.emission_energy_multiplier = emission_energy
	return m


func _make_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi


func _add_box(size: Vector3, pos: Vector3, color: Color, roughness: float = 0.8, metallic: float = 0.0, emissive: bool = false, emission_color: Color = Color.BLACK, emission_energy: float = 1.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := _make_mesh(mesh, _make_mat(color, roughness, metallic, emissive, emission_color, emission_energy), pos)
	add_child(mi)
	return mi


func _add_cylinder(top_r: float, bottom_r: float, height: float, pos: Vector3, color: Color, roughness: float = 0.6, metallic: float = 0.0, emissive: bool = false, emission_color: Color = Color.BLACK, emission_energy: float = 1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = height
	var mi := _make_mesh(mesh, _make_mat(color, roughness, metallic, emissive, emission_color, emission_energy), pos)
	add_child(mi)
	return mi


func _add_sphere(radius: float, pos: Vector3, color: Color, roughness: float = 0.5, metallic: float = 0.0, emissive: bool = false, emission_color: Color = Color.BLACK, emission_energy: float = 1.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var mi := _make_mesh(mesh, _make_mat(color, roughness, metallic, emissive, emission_color, emission_energy), pos)
	add_child(mi)
	return mi


func _add_torus(outer_r: float, inner_r: float, pos: Vector3, color: Color, roughness: float = 0.35, metallic: float = 0.2, emissive: bool = false, emission_color: Color = Color.BLACK, emission_energy: float = 1.0) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.outer_radius = outer_r
	mesh.inner_radius = maxf(0.05, outer_r - inner_r)
	var mi := _make_mesh(mesh, _make_mat(color, roughness, metallic, emissive, emission_color, emission_energy), pos)
	add_child(mi)
	return mi


func _make_label3d(text: String, pos: Vector3, color: Color, font_size: int = 32) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos
	lbl.modulate = color
	lbl.font_size = font_size
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	return lbl


func _add_weather_particles(for_zone_id: String) -> void:
	if for_zone_id == "player_house" or for_zone_id == "player_bedroom":
		return

	var color := Color("#FEF08A")
	var amount := 24
	var lifetime := 4.5
	var gravity_vec := Vector3(0.15, -0.35, 0.08)
	var mesh_size := Vector3(0.16, 0.16, 0.16)
	var box_extents := Vector3(26.0, 5.0, 26.0)
	var spawn_y := 6.0

	match for_zone_id:
		"oakhaven_village", "verdant_stadium":
			color = Color("#BEF264")
			amount = 24
			lifetime = 5.0
			gravity_vec = Vector3(0.25, -0.18, 0.1)
			mesh_size = Vector3(0.15, 0.15, 0.15)
		"wild_area_south":
			color = Color("#FEF08A")
			amount = 28
			lifetime = 4.6
			gravity_vec = Vector3(0.18, -0.42, 0.12)
			mesh_size = Vector3(0.16, 0.16, 0.16)
			box_extents = Vector3(34.0, 5.5, 34.0)
		"wild_area_north":
			# Light rain/wind streaks
			color = Color("#BAE6FD")
			amount = 36
			lifetime = 1.6
			gravity_vec = Vector3(-1.2, -16.0, 0.4)
			mesh_size = Vector3(0.06, 0.72, 0.06)
			box_extents = Vector3(34.0, 3.0, 34.0)
			spawn_y = 14.0
		"crucible_stadium":
			# Rising ash embers
			color = Color("#FB923C")
			amount = 28
			lifetime = 3.8
			gravity_vec = Vector3(0.35, 0.95, 0.15)
			mesh_size = Vector3(0.14, 0.14, 0.14)
			spawn_y = 2.0
		"maelstrom_stadium":
			color = Color("#7DD3FC")
			amount = 24
			lifetime = 3.4
			gravity_vec = Vector3(0.1, -1.6, 0.1)
			mesh_size = Vector3(0.12, 0.18, 0.12)
			spawn_y = 9.0
		"stormspire_stadium":
			color = Color("#FDE047")
			amount = 26
			lifetime = 2.4
			gravity_vec = Vector3(0.5, -0.4, -0.4)
			mesh_size = Vector3(0.14, 0.22, 0.14)
			spawn_y = 7.5
		"dynamax_den", "eclipse_sanctum":
			color = Color("#E879F9")
			amount = 32
			lifetime = 4.2
			gravity_vec = Vector3(0.0, 0.65, 0.0)
			mesh_size = Vector3(0.18, 0.18, 0.18)
			box_extents = Vector3(20.0, 6.0, 20.0)
			spawn_y = 3.5
		"crownhold_arena":
			color = Color("#FBBF24")
			amount = 26
			lifetime = 4.5
			gravity_vec = Vector3(0.2, -0.5, 0.15)
			mesh_size = Vector3(0.16, 0.16, 0.16)
			spawn_y = 9.0
		_:
			return

	var p := CPUParticles3D.new()
	p.name = "WeatherParticles"
	p.position = Vector3(0.0, spawn_y, 0.0)
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = 1.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box_extents
	p.gravity = gravity_vec
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25

	var quad := BoxMesh.new()
	quad.size = mesh_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.25
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.72
	quad.material = mat
	p.mesh = quad
	add_child(p)
