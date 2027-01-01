extends SceneTree
## Real rendered playthrough screenshot capture script for Creatrez.
## Run via:
##   LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot4 --rendering-driver opengl3 --path /home/antigravity/CoderVLSI/Creatrez \
##     -s res://tests/playthrough_capture.gd

const _DataRegistry = preload("res://scripts/data/data_registry.gd")
const OUT_DIR: String = "res://tests/screenshots"

var _main: Node = null
var _shot_count: int = 0


func _init() -> void:
	call_deferred("_run_playthrough")


func _wait_frames(count: int = 8) -> void:
	for _i in range(count):
		await process_frame


func _capture(filename: String) -> void:
	await _wait_frames(12)
	var img: Image = root.get_viewport().get_texture().get_image()
	if img == null:
		print("  [CAPTURE FAIL] %s (null image)" % filename)
		return
	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var abs_path := abs_dir.path_join(filename)
	var err := img.save_png(abs_path)
	if err == OK:
		_shot_count += 1
		print("  [SAVED %02d] %s (%dx%d)" % [_shot_count, filename, img.get_width(), img.get_height()])
	else:
		print("  [CAPTURE FAIL] %s (save_png err=%d)" % [filename, err])


func _run_playthrough() -> void:
	print("=== Creatrez Frame-by-Frame Rendered Playthrough ===")
	var main_packed: PackedScene = load("res://scenes/main.tscn")
	if main_packed == null:
		print("FATAL: Cannot load res://scenes/main.tscn")
		quit(1)
		return

	_main = main_packed.instantiate()
	root.add_child(_main)
	await _wait_frames(15)

	var gs: Node = root.get_node_or_null("GameState")

	# 1. Title screen
	await _capture("01_title_screen.png")

	# 2. New Game -> Player bedroom with Mom, bed, empty party
	_main.call("_on_new_game_requested")
	await _wait_frames(14)
	# Dismiss any opening dialogue briefly so bedroom + Mom + bed read cleanly
	var dlg: Control = _main.get("_dialogue_ui")
	if dlg != null and dlg.has_method("close_dialogue"):
		dlg.call("close_dialogue")
	await _capture("02_bedroom_mom.png")

	# 3. Oakhaven Village -> Prof Alder + lab table w/ 3 physical Capture Orbs + Mart Clerk
	var world: Node = _main.get("_world")
	if world != null and world.has_method("load_zone"):
		world.call("load_zone", "oakhaven_village", "default")
	elif gs != null:
		gs.call("set_active_zone", "oakhaven_village", Vector3(0.0, 0.5, 4.0))
	await _wait_frames(10)
	var player: Node = world.get("player") if world != null else null
	if player is Node3D:
		(player as Node3D).global_position = Vector3(0.0, 0.5, 3.0)
	if dlg != null and dlg.has_method("close_dialogue"):
		dlg.call("close_dialogue")
	await _capture("03_oakhaven_prof_orbs.png")

	# 4. Starter Select overlay
	_main.call("_on_starter_selection_requested")
	await _capture("04_starter_select.png")

	# 5. Claim cindercub Lv.5 -> Wild Area South (follower + diverse roamers + radar)
	_main.call("_on_starter_confirmed", "cindercub")
	await _wait_frames(6)
	if dlg != null and dlg.has_method("close_dialogue"):
		dlg.call("close_dialogue")
	if world != null and world.has_method("load_zone"):
		world.call("load_zone", "wild_area_south", "default")
	elif gs != null:
		gs.call("set_active_zone", "wild_area_south", Vector3(0.0, 0.5, 3.0))
	await _wait_frames(10)
	player = world.get("player") if world != null else null
	if player is Node3D:
		(player as Node3D).global_position = Vector3(0.0, 0.5, 5.5)
	await _wait_frames(10)
	await _capture("05_wild_area_south.png")

	# 6. Wild Battle start (ACES lighting, heroic scale, locked gimmicks, high-contrast buttons, quick-orb)
	_main.call("_on_wild_battle_requested", "voltpip", 5, "wild_area_south", {})
	await _wait_frames(18)
	await _capture("06_wild_battle_start.png")

	# 7. Battle Bag drawer open showing aero_ball / great_orb icons & counts
	var bhud: Control = _main.get("_battle_hud")
	if bhud != null and bhud.has_method("_open_bag_drawer"):
		bhud.call("_open_bag_drawer")
	await _capture("07_battle_bag_orbs.png")

	# Close battle back to overworld
	_main.call("_clear_battle_scene")
	_main.call("_enter_overworld_mode")
	await _wait_frames(6)

	# 8. Verdant Stadium Gym interior w/ gym_fern.glb + leaf arches/lanterns
	if world != null and world.has_method("load_zone"):
		world.call("load_zone", "verdant_stadium", "default")
	elif gs != null:
		gs.call("set_active_zone", "verdant_stadium", Vector3(0.0, 0.5, 6.0))
	await _wait_frames(12)
	await _capture("08_gym_verdant.png")

	# 9. Pause Menu Trainer Card tab w/ badges, gear icons, Dex progress
	if gs != null:
		gs.call("add_badge", "badge_verdant")
		gs.call("unlock_gimmick", "dynamax_band")
		gs.call("mark_seen", "voltpip")
		gs.call("mark_seen", "fluffkin")
		gs.call("mark_caught", "cindercub")
	_main.call("_toggle_pause_menu")
	var pause_ui: Control = _main.get("_pause_ui")
	if pause_ui != null and pause_ui.has_method("open_menu"):
		pause_ui.call("open_menu", "trainer")
	await _capture("09_pause_trainer_card.png")
	_main.call("_close_pause_menu")
	await _wait_frames(6)

	# 10. Battle with Mega / Z-Move / Dynamax ALL unlocked & glowing
	if gs != null:
		gs.call("unlock_gimmick", "mega_ring")
		gs.call("unlock_gimmick", "z_ring")
		gs.call("unlock_gimmick", "dynamax_band")
		# Give player a solarmonarch holding solarmonarchite as lead so Mega glows
		var lead := _DataRegistry.create_creature_instance("solarmonarch", 50, "", false, "solarmonarchite")
		lead["current_hp"] = lead.get("max_hp", 100)
		gs.party.clear()
		gs.call("add_creature_to_party", lead)
	var foe := _DataRegistry.create_creature_instance("sylvanlord", 50)
	_main.call("_on_battle_requested", {
		"kind": "gym",
		"zone_id": "verdant_stadium",
		"can_run": false,
		"can_catch": false,
		"trainer_id": "gym_fern",
		"trainer_name": "Gym Leader Fern",
		"enemy_party": [foe],
		"allow_mega": true,
		"allow_z_move": true,
		"allow_dynamax": true,
		"is_stadium": true,
	})
	await _wait_frames(28)
	await _capture("10_battle_gimmicks.png")

	print("=== Playthrough Capture Complete: %d screenshots saved ===" % _shot_count)
	quit(0)
