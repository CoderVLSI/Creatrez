class_name BattleScene
extends Node3D

## 3D Stadium Battle Arena Controller for Creatrez.
## Orchestrates BattleEngine, BattleAI, BattleVFX, GLB/procedural arena & creatures,
## dynamic camera choreography, audio playback, EventBus sync, and UI signals.

signal battle_finished(result: Dictionary)
signal ui_state_updated(state: Dictionary)
signal log_message(text: String)
signal damage_popup(side: String, amount: int, is_crit: bool, effectiveness: float)
signal gimmick_banner(title: String, subtitle: String, color: Color)
signal screen_flash(color: Color, duration: float)

const BattleEngine = preload("res://scripts/battle/battle_engine.gd")
const BattleAI = preload("res://scripts/battle/battle_ai.gd")
const BattleVFX = preload("res://scripts/battle/battle_vfx.gd")
const DataRegistry = preload("res://scripts/data/data_registry.gd")
const CreatrezTypes = preload("res://scripts/data/types.gd")

const PLAYER_SPAWN := Vector3(-2.7, 0.0, 1.8)
const ENEMY_SPAWN := Vector3(2.8, 0.0, -1.6)

const CAM_IDLE_POS := Vector3(-5.8, 3.8, 6.2)
const CAM_IDLE_TARGET := Vector3(0.3, 0.65, -0.1)

@onready var camera: Camera3D = get_node_or_null("Camera3D")
@onready var arena_root: Node3D = get_node_or_null("ArenaRoot")
@onready var player_anchor: Node3D = get_node_or_null("PlayerAnchor")
@onready var enemy_anchor: Node3D = get_node_or_null("EnemyAnchor")
@onready var vfx: BattleVFX = get_node_or_null("BattleVFX")
@onready var sfx_player: AudioStreamPlayer = get_node_or_null("SfxPlayer")
@onready var bgm_player: AudioStreamPlayer = get_node_or_null("BgmPlayer")

var engine: BattleEngine = BattleEngine.new()
var ai: BattleAI = BattleAI.new()

static var _glb_cache: Dictionary = {}
static var _audio_cache: Dictionary = {}

var _busy: bool = false
var _is_exiting: bool = false
var _cam_mode: String = "idle"
var _cam_timer: float = 0.0
var _cam_target_pos: Vector3 = CAM_IDLE_POS
var _cam_target_look: Vector3 = CAM_IDLE_TARGET
var _cam_focus_point: Vector3 = CAM_IDLE_TARGET

var _player_model: Node3D = null
var _enemy_model: Node3D = null
var _player_base_scale: float = 1.0
var _enemy_base_scale: float = 1.0
var _elapsed: float = 0.0
var _shake_time: float = 0.0
var _shake_intensity: float = 0.0


func _ready() -> void:
	_is_exiting = false
	_ensure_scene_nodes()
	if vfx != null and not vfx.screen_flash_requested.is_connected(_on_vfx_flash):
		vfx.screen_flash_requested.connect(_on_vfx_flash)

	# Auto-start if GameState has a pending battle
	if not GameState.pending_battle.is_empty():
		var ctx := GameState.pending_battle.duplicate(true)
		GameState.pending_battle.clear()
		setup_battle(ctx)


func _exit_tree() -> void:
	_is_exiting = true
	if vfx != null and is_instance_valid(vfx):
		if vfx.screen_flash_requested.is_connected(_on_vfx_flash):
			vfx.screen_flash_requested.disconnect(_on_vfx_flash)
		vfx.cleanup_all()
	if sfx_player != null and is_instance_valid(sfx_player):
		sfx_player.stop()
	if bgm_player != null and is_instance_valid(bgm_player):
		bgm_player.stop()


func _wait_sec(duration: float) -> bool:
	if _is_exiting or not is_instance_valid(self) or not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null:
		return false
	await tree.create_timer(duration).timeout
	return is_instance_valid(self) and is_inside_tree() and not _is_exiting


func _ensure_scene_nodes() -> void:
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		camera.position = CAM_IDLE_POS
		camera.current = true
		add_child(camera)
	if arena_root == null:
		arena_root = Node3D.new()
		arena_root.name = "ArenaRoot"
		add_child(arena_root)
	if player_anchor == null:
		player_anchor = Node3D.new()
		player_anchor.name = "PlayerAnchor"
		player_anchor.position = PLAYER_SPAWN
		add_child(player_anchor)
	if enemy_anchor == null:
		enemy_anchor = Node3D.new()
		enemy_anchor.name = "EnemyAnchor"
		enemy_anchor.position = ENEMY_SPAWN
		add_child(enemy_anchor)
	if vfx == null:
		vfx = BattleVFX.new()
		vfx.name = "BattleVFX"
		add_child(vfx)
	if sfx_player == null:
		sfx_player = AudioStreamPlayer.new()
		sfx_player.name = "SfxPlayer"
		add_child(sfx_player)
	if bgm_player == null:
		bgm_player = AudioStreamPlayer.new()
		bgm_player.name = "BgmPlayer"
		add_child(bgm_player)


func setup_battle(context: Dictionary) -> void:
	_busy = true
	var p_party := GameState.party.duplicate(true)
	if p_party.is_empty():
		# Fallback starter so battle scene can be tested standalone
		p_party.append(DataRegistry.create_creature_instance("cindercub", 5))

	var e_party: Array = context.get("enemy_party", [])
	if e_party.is_empty():
		var t_id := str(context.get("trainer_id", ""))
		if t_id != "":
			e_party = DataRegistry.build_trainer_party(t_id)
		else:
			var sp_id := str(context.get("wild_species_id", "gustwing"))
			var lv := int(context.get("wild_level", 5))
			e_party = [DataRegistry.create_creature_instance(sp_id, lv)]

	_build_arena(str(context.get("arena_model", "res://assets/models/stadium_arena.glb")), str(context.get("kind", "wild")))

	# Strictly read gimmick unlocks from GameState so locked gimmicks stay unusable
	var strict_gimmicks := {
		"mega_ring": GameState.has_gimmick("mega_ring") or GameState.has_gimmick("mega"),
		"z_ring": GameState.has_gimmick("z_ring") or GameState.has_gimmick("z_move"),
		"dynamax_band": GameState.has_gimmick("dynamax_band") or GameState.has_gimmick("dynamax"),
	}
	# BattleScene emits log_message once per timed event; avoid double-printing via EventBus.
	engine.emit_message_to_bus = false
	var start_res := engine.start_battle(context, p_party, e_party, strict_gimmicks)
	if vfx != null:
		vfx.set_weather(engine.weather)
		vfx.set_terrain(engine.terrain)
	_spawn_active_models()
	_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)
	_play_bgm_for_context(context)

	for ev in start_res.get("events", []):
		await _play_event(ev)
		if _is_exiting or not is_instance_valid(self) or not is_inside_tree():
			return

	_busy = false
	_emit_ui_state()


func _build_arena(model_path: String, kind: String) -> void:
	for child in arena_root.get_children():
		child.queue_free()

	var loaded := _try_load_glb(model_path)
	if loaded != null:
		_tone_down_arena_materials(loaded, kind)
		arena_root.add_child(loaded)
		return

	# Rich procedural stylized Stadium Arena fallback
	var floor_mesh := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 16.0
	cyl.bottom_radius = 17.5
	cyl.height = 0.6
	cyl.radial_segments = 32
	floor_mesh.mesh = cyl
	var f_mat := StandardMaterial3D.new()
	f_mat.albedo_color = Color(0.09, 0.36, 0.24) if kind == "wild" else Color(0.11, 0.16, 0.26)
	f_mat.roughness = 0.72
	floor_mesh.material_override = f_mat
	floor_mesh.position = Vector3(0, -0.3, 0)
	arena_root.add_child(floor_mesh)

	# Glowing center battle ring
	var center_ring := MeshInstance3D.new()
	var c_torus := TorusMesh.new()
	c_torus.inner_radius = 2.6
	c_torus.outer_radius = 2.85
	center_ring.mesh = c_torus
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.02, 0.71, 0.83) if kind != "boss" else Color(0.96, 0.24, 0.58)
	r_mat.emission_enabled = true
	r_mat.emission = r_mat.albedo_color
	r_mat.emission_energy_multiplier = 2.2
	center_ring.material_override = r_mat
	center_ring.position = Vector3(0, 0.04, 0)
	arena_root.add_child(center_ring)

	# Outer stadium wall rim & floodlight pillars
	var wall := MeshInstance3D.new()
	var w_torus := TorusMesh.new()
	w_torus.inner_radius = 14.5
	w_torus.outer_radius = 16.8
	w_torus.rings = 32
	wall.mesh = w_torus
	var w_mat := StandardMaterial3D.new()
	w_mat.albedo_color = Color(0.08, 0.11, 0.18)
	w_mat.roughness = 0.45
	w_mat.metallic = 0.3
	wall.material_override = w_mat
	wall.position = Vector3(0, 1.1, 0)
	arena_root.add_child(wall)

	for i in range(8):
		var angle := (TAU / 8.0) * float(i)
		var pillar := MeshInstance3D.new()
		var p_box := BoxMesh.new()
		p_box.size = Vector3(0.7, 9.5, 0.7)
		pillar.mesh = p_box
		var p_mat := StandardMaterial3D.new()
		p_mat.albedo_color = Color(0.16, 0.20, 0.30)
		p_mat.metallic = 0.5
		p_mat.roughness = 0.35
		pillar.material_override = p_mat
		pillar.position = Vector3(cos(angle) * 16.2, 4.7, sin(angle) * 16.2)
		arena_root.add_child(pillar)

		var lamp := MeshInstance3D.new()
		var l_sphere := SphereMesh.new()
		l_sphere.radius = 0.55
		lamp.mesh = l_sphere
		var l_mat := StandardMaterial3D.new()
		var l_col := Color(0.06, 0.78, 0.96) if i % 2 == 0 else Color(0.96, 0.25, 0.52)
		l_mat.albedo_color = l_col
		l_mat.emission_enabled = true
		l_mat.emission = l_col
		l_mat.emission_energy_multiplier = 3.0
		lamp.material_override = l_mat
		lamp.position = Vector3(cos(angle) * 15.6, 9.8, sin(angle) * 15.6)
		arena_root.add_child(lamp)


func _tone_down_arena_materials(root: Node, kind: String) -> void:
	for child in root.get_children():
		if child is Light3D:
			var l := child as Light3D
			l.light_energy = minf(l.light_energy, 0.85)
		elif child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mesh_name := mi.name.to_lower()
			var surface_count := mi.mesh.get_surface_count() if mi.mesh != null else 0
			for s in range(surface_count):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var dup := mat.duplicate() as StandardMaterial3D
					var col := dup.albedo_color
					# Prevent blinding white turf/walls under GL Compatibility
					if mesh_name.contains("turf") or mesh_name.contains("field") or mesh_name.contains("grass") or mesh_name.contains("pitch"):
						dup.albedo_color = Color(0.10, 0.36, 0.22) if kind == "wild" else Color(0.11, 0.34, 0.24)
						dup.roughness = 0.86
						dup.metallic = 0.0
						dup.emission_enabled = false
					elif mesh_name.contains("wall") or mesh_name.contains("stand") or mesh_name.contains("seat") or mesh_name.contains("rim"):
						dup.albedo_color = Color(0.10, 0.14, 0.24)
						dup.roughness = 0.62
						dup.emission_enabled = false
					elif dup.emission_enabled:
						dup.emission_energy_multiplier = minf(dup.emission_energy_multiplier, 1.35)
						if col.r > 0.85 and col.g > 0.85 and col.b > 0.85:
							dup.albedo_color = Color(0.12, 0.72, 0.88)
							dup.emission = Color(0.10, 0.62, 0.82)
					elif col.get_luminance() > 0.78:
						dup.albedo_color = col.darkened(0.45)
					mi.set_surface_override_material(s, dup)
		_tone_down_arena_materials(child, kind)


func _compute_visual_height(node: Node3D) -> float:
	var min_y: float = INF
	var max_y: float = -INF
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var corners := [
					mi.global_transform * aabb.position,
					mi.global_transform * (aabb.position + aabb.size),
				]
				for pt in corners:
					min_y = minf(min_y, pt.y)
					max_y = maxf(max_y, pt.y)
		for ch in cur.get_children():
			stack.append(ch)
	if min_y == INF or max_y == -INF:
		return 1.2
	return maxf(0.35, max_y - min_y)


func _spawn_active_models() -> void:
	_replace_creature_model("player", engine.get_active("player"))
	_replace_creature_model("enemy", engine.get_active("enemy"))


func _replace_creature_model(side: String, creature: Dictionary, form_suffix: String = "") -> void:
	var anchor := player_anchor if side == "player" else enemy_anchor
	for child in anchor.get_children():
		child.queue_free()
	vfx.remove_dynamax_halo(side)

	if creature.is_empty():
		return

	var sp_id := str(creature.get("species_id", ""))
	var model_id := str(creature.get("model_id", sp_id))
	var model: Node3D = null
	if form_suffix != "":
		model = _try_load_glb("res://assets/models/%s_%s.glb" % [model_id, form_suffix])
	elif bool(creature.get("is_gmax", false)):
		model = _try_load_glb("res://assets/models/%s_gmax.glb" % model_id)
	elif bool(creature.get("is_mega", false)):
		model = _try_load_glb("res://assets/models/%s_mega.glb" % model_id)

	if model == null:
		model = _try_load_glb("res://assets/models/%s.glb" % model_id)
	if model == null:
		model = _build_procedural_creature(creature)

	anchor.add_child(model)
	# Face opponent across the arena
	var target_pos := ENEMY_SPAWN if side == "player" else PLAYER_SPAWN
	if model.global_position.distance_squared_to(Vector3(target_pos.x, model.global_position.y, target_pos.z)) > 0.01:
		model.look_at(Vector3(target_pos.x, model.global_position.y, target_pos.z), Vector3.UP)
		model.rotate_y(PI)

	# Normalize small starters up to heroic stadium size
	var raw_h := _compute_visual_height(model)
	var heroic_scale: float = clampf(2.15 / raw_h, 1.35, 2.55)
	var display_scale := heroic_scale
	if bool(creature.get("is_dynamax", false)):
		display_scale = heroic_scale * 2.8
	elif bool(creature.get("is_mega", false)):
		display_scale = heroic_scale * 1.18
	model.scale = Vector3.ONE * display_scale

	if side == "player":
		_player_model = model
		_player_base_scale = heroic_scale
	else:
		_enemy_model = model
		_enemy_base_scale = heroic_scale


func _build_procedural_creature(creature: Dictionary) -> Node3D:
	var root := Node3D.new()
	var sp := DataRegistry.get_species(str(creature.get("species_id", "")))
	var colors: Dictionary = creature.get("colors", sp.get("colors", {}))
	var primary := Color.from_string(str(colors.get("primary", "#38BDF8")), Color(0.22, 0.74, 0.97))
	var secondary := Color.from_string(str(colors.get("secondary", "#1E293B")), Color(0.12, 0.16, 0.23))
	var accent := Color.from_string(str(colors.get("accent", "#FACC15")), Color(0.98, 0.8, 0.08))

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = primary
	body_mat.roughness = 0.42
	body_mat.metallic = 0.12

	var sec_mat := StandardMaterial3D.new()
	sec_mat.albedo_color = secondary
	sec_mat.roughness = 0.55

	var acc_mat := StandardMaterial3D.new()
	acc_mat.albedo_color = accent
	acc_mat.emission_enabled = true
	acc_mat.emission = accent
	acc_mat.emission_energy_multiplier = 1.4

	# Glowing base pedestal ring
	var base_ring := MeshInstance3D.new()
	var t_mesh := TorusMesh.new()
	t_mesh.inner_radius = 0.72
	t_mesh.outer_radius = 0.86
	base_ring.mesh = t_mesh
	base_ring.material_override = acc_mat
	base_ring.position = Vector3(0, 0.06, 0)
	root.add_child(base_ring)

	# Stylized body
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.48
	cap.height = 1.25
	body.mesh = cap
	body.material_override = body_mat
	body.position = Vector3(0, 0.78, 0)
	root.add_child(body)

	# Head
	var head := MeshInstance3D.new()
	var h_sph := SphereMesh.new()
	h_sph.radius = 0.40
	h_sph.height = 0.76
	head.mesh = h_sph
	head.material_override = body_mat
	head.position = Vector3(0, 1.45, 0.16)
	root.add_child(head)

	# Crest / ears
	for s in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.02
		c_mesh.bottom_radius = 0.13
		c_mesh.height = 0.42
		horn.mesh = c_mesh
		horn.material_override = acc_mat if s > 0 else sec_mat
		horn.position = Vector3(0.24 * s, 1.82, 0.08)
		horn.rotation.z = deg_to_rad(-18.0 * s)
		root.add_child(horn)

		var eye := MeshInstance3D.new()
		var e_sph := SphereMesh.new()
		e_sph.radius = 0.07
		e_sph.height = 0.14
		eye.mesh = e_sph
		var e_mat := StandardMaterial3D.new()
		e_mat.albedo_color = Color.WHITE
		e_mat.emission_enabled = true
		e_mat.emission = Color.WHITE
		eye.material_override = e_mat
		eye.position = Vector3(0.16 * s, 1.50, 0.48)
		root.add_child(eye)

	# Stylized tail
	var tail := MeshInstance3D.new()
	var t_cap := CylinderMesh.new()
	t_cap.top_radius = 0.04
	t_cap.bottom_radius = 0.2
	t_cap.height = 0.85
	tail.mesh = t_cap
	tail.material_override = sec_mat
	tail.position = Vector3(0, 0.75, -0.58)
	tail.rotation.x = deg_to_rad(-55.0)
	root.add_child(tail)

	return root


func _try_load_glb(res_path: String) -> Node3D:
	if res_path.is_empty():
		return null
	if _glb_cache.has(res_path):
		var cached: Variant = _glb_cache[res_path]
		if cached is PackedScene:
			var inst: Node = cached.instantiate()
			if inst is Node3D:
				return inst as Node3D
		return null
	if not ResourceLoader.exists(res_path):
		_glb_cache[res_path] = null
		return null
	var res := ResourceLoader.load(res_path)
	_glb_cache[res_path] = res
	if res is PackedScene:
		var inst: Node = res.instantiate()
		if inst is Node3D:
			return inst as Node3D
	return null


# --- Player Action Entry Point ---

func submit_player_action(action: Dictionary) -> void:
	if _busy or _is_exiting or engine.is_over:
		return
	_busy = true

	# Consume item from GameState inventory if using ball/item
	var a_type := str(action.get("type", "move"))
	if a_type == "ball":
		var b_id := str(action.get("ball_id", "aero_ball"))
		GameState.remove_item(b_id, 1)
	elif a_type == "item":
		var i_id := str(action.get("item_id", ""))
		GameState.remove_item(i_id, 1)

	var enemy_action := ai.choose_action(engine, "enemy")
	var turn_res := engine.execute_turn(action, enemy_action)

	for ev in turn_res.get("events", []):
		await _play_event(ev)
		if _is_exiting or not is_instance_valid(self) or not is_inside_tree():
			return

	if vfx != null:
		vfx.set_weather(engine.weather)
		vfx.set_terrain(engine.terrain)
	_emit_ui_state()
	_busy = false

	if bool(turn_res.get("is_over", false)):
		var result: Dictionary = turn_res.get("result", {})
		_sync_result_to_gamestate(result)
		battle_finished.emit(result)


func _sync_result_to_gamestate(result: Dictionary) -> void:
	var updated_party: Array = result.get("player_party", [])
	if not updated_party.is_empty():
		GameState.party.clear()
		for c in updated_party:
			if c is Dictionary:
				GameState.party.append(c.duplicate(true))
		EventBus.party_changed.emit()

	var money := int(result.get("money_earned", 0))
	if money > 0:
		GameState.add_money(money)

	var caught: Dictionary = result.get("caught_creature", {})
	if not caught.is_empty():
		GameState.add_creature_to_party(caught)

	var ctx: Dictionary = result.get("context", {})
	var badge := str(ctx.get("badge_reward", ""))
	if str(result.get("outcome", "")) == "win" and badge != "":
		GameState.add_badge(badge)


func get_ui_snapshot(preview_dynamax: bool = false, preview_z: bool = false) -> Dictionary:
	return engine.get_snapshot(preview_dynamax, preview_z)


func can_run() -> bool:
	return bool(engine.battle_context.get("can_run", engine.battle_context.get("kind", "wild") == "wild"))


func can_catch() -> bool:
	return bool(engine.battle_context.get("can_catch", engine.battle_context.get("kind", "wild") == "wild"))


func _emit_ui_state() -> void:
	ui_state_updated.emit(engine.get_snapshot())


# --- Event Choreography ---

func _play_event(ev: Dictionary) -> void:
	var kind := str(ev.get("kind", ""))
	match kind:
		"message":
			log_message.emit(str(ev.get("text", "")))
			if not await _wait_sec(0.32):
				return
		"mega":
			var side := str(ev.get("side", "player"))
			var cr: Dictionary = ev.get("creature", engine.get_active(side))
			var sp_id := str(cr.get("species_id", ""))
			var m_id := str(cr.get("model_id", sp_id))
			var mega_check := _try_load_glb("res://assets/models/%s_mega.glb" % m_id)
			if mega_check != null:
				mega_check.queue_free()
				_replace_creature_model(side, cr, "mega")
			var node := _player_model if side == "player" else _enemy_model
			var accent := Color.from_string(str(ev.get("accent_color", "#FDE047")), Color(1.0, 0.85, 0.25))
			gimmick_banner.emit("MEGA EVOLUTION!", str(ev.get("form_name", "")), accent)
			_play_sfx("res://assets/audio/mega_evolve.wav")
			if node != null:
				_set_camera_mode("mega_closeup", node.global_position + Vector3(0, 1.2, 0), 1.15)
				vfx.play_mega_evolution(node, accent, float(ev.get("scale", 1.18)))
			if not await _wait_sec(0.95):
				return
			_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)
			_emit_ui_state()
		"z_move":
			var side := str(ev.get("side", "player"))
			var atk_node := _player_model if side == "player" else _enemy_model
			var def_node := _enemy_model if side == "player" else _player_model
			var m_type := str(ev.get("move_type", "Normal"))
			var col := CreatrezTypes.get_color(m_type)
			gimmick_banner.emit("Z-POWER UNLEASHED!", str(ev.get("move_name", "")), col)
			_play_sfx("res://assets/audio/z_move.wav")
			if atk_node != null and def_node != null:
				_set_camera_mode("z_move_sweep", atk_node.global_position.lerp(def_node.global_position, 0.5) + Vector3(0, 1.4, 0), 1.05)
				vfx.play_z_move(atk_node, def_node, m_type)
			if not await _wait_sec(0.92):
				return
			_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)
		"dynamax":
			var side := str(ev.get("side", "player"))
			var is_gmax := bool(ev.get("is_gmax", false))
			if is_gmax:
				var cr: Dictionary = ev.get("creature", engine.get_active(side))
				var sp_id := str(cr.get("species_id", ""))
				var m_id := str(cr.get("model_id", sp_id))
				var gmax_check := _try_load_glb("res://assets/models/%s_gmax.glb" % m_id)
				if gmax_check != null:
					gmax_check.queue_free()
					_replace_creature_model(side, cr, "gmax")
			var node := _player_model if side == "player" else _enemy_model
			var base_s := _player_base_scale if side == "player" else _enemy_base_scale
			var col := Color.from_string(str(ev.get("tint_color", "#EC4899")), Color(0.93, 0.28, 0.6))
			gimmick_banner.emit("GIGANTAMAX!" if is_gmax else "DYNAMAX!", str(ev.get("display_name", "")), col)
			_play_sfx("res://assets/audio/dynamax_roar.wav")
			if node != null:
				_set_camera_mode("dynamax_tilt", node.global_position + Vector3(0, 2.2, 0), 1.25)
				vfx.play_dynamax(node, side, is_gmax, col, base_s * float(ev.get("scale", 2.8)))
			if not await _wait_sec(1.05):
				return
			_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)
			_emit_ui_state()
		"dynamax_end":
			var side := str(ev.get("side", "player"))
			var node := _player_model if side == "player" else _enemy_model
			var base_s := _player_base_scale if side == "player" else _enemy_base_scale
			vfx.play_dynamax_revert(node, side, base_s)
			if not await _wait_sec(0.55):
				return
			var cr: Dictionary = ev.get("creature", engine.get_active(side))
			if not cr.is_empty():
				_replace_creature_model(side, cr)
			_emit_ui_state()
		"attack":
			var side := str(ev.get("side", "player"))
			var atk_node := _player_model if side == "player" else _enemy_model
			if atk_node != null and not bool(ev.get("is_z_move", false)):
				_set_camera_mode("attack_lunge", atk_node.global_position + Vector3(0, 1.0, 0), 0.45)
				var start_p := atk_node.position
				var dir := (ENEMY_SPAWN - PLAYER_SPAWN).normalized() if side == "player" else (PLAYER_SPAWN - ENEMY_SPAWN).normalized()
				var tw := create_tween()
				tw.tween_property(atk_node, "position", start_p + dir * 1.1, 0.14)
				tw.tween_property(atk_node, "position", start_p, 0.16)
			if not await _wait_sec(0.28):
				return
		"weather":
			if vfx != null:
				vfx.set_weather(str(ev.get("weather", "")))
			if not await _wait_sec(0.25):
				return
		"terrain":
			if vfx != null:
				vfx.set_terrain(str(ev.get("terrain", "")))
			if not await _wait_sec(0.25):
				return
		"damage":
			var side := str(ev.get("side", "enemy"))
			var def_node := _player_model if side == "player" else _enemy_model
			var amt := int(ev.get("amount", 0))
			var eff := float(ev.get("effectiveness", 1.0))
			var crit := bool(ev.get("is_crit", false))
			var m_type := str(ev.get("move_type", "Normal"))
			var hit_sfx := "res://assets/audio/hit_super.wav" if eff > 1.0 else ("res://assets/audio/hit_resist.wav" if eff < 1.0 else "res://assets/audio/hit_normal.wav")
			_play_sfx(hit_sfx)
			vfx.play_attack_impact(def_node, m_type, eff, crit)
			if crit:
				_trigger_camera_shake(0.26, 0.22)
			elif eff >= 2.0:
				_trigger_camera_shake(0.18, 0.16)
			damage_popup.emit(side, amt, crit, eff)
			_emit_ui_state()
			if not await _wait_sec(0.36):
				return
		"faint":
			var side := str(ev.get("side", "enemy"))
			var node := _player_model if side == "player" else _enemy_model
			_play_sfx("res://assets/audio/capture_fail.wav")
			vfx.play_faint(node)
			if not await _wait_sec(0.55):
				return
		"switch":
			var side := str(ev.get("side", "player"))
			var c: Dictionary = ev.get("creature", {})
			_replace_creature_model(side, c)
			_emit_ui_state()
			if not await _wait_sec(0.35):
				return
		"capture_attempt":
			var shakes := int(ev.get("shakes", 0))
			var caught := bool(ev.get("caught", false))
			var ball_id := str(ev.get("ball_id", "capture_orb"))
			var b_col := Color.from_string(str(ev.get("ball_color", "#E5484D")), Color(0.9, 0.28, 0.3))
			var orb_model := _try_load_glb("res://assets/models/%s.glb" % ball_id)
			if orb_model == null:
				orb_model = _try_load_glb("res://assets/models/capture_orb.glb")
			_play_sfx("res://assets/audio/orb_throw.wav")
			vfx.play_capture_orb(PLAYER_SPAWN + Vector3(0, 1.5, 0), _enemy_model, b_col, shakes, caught, orb_model)
			if not await _wait_sec(1.2 + float(shakes) * 0.6):
				return
		"capture_success":
			_play_sfx("res://assets/audio/capture_success.wav")
			if not await _wait_sec(0.4):
				return
		"battle_end":
			_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)
			if not await _wait_sec(0.35):
				return
		_:
			if not await _wait_sec(0.1):
				return


# --- Camera Choreography ---

func _trigger_camera_shake(intensity: float, duration: float) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_time = maxf(_shake_time, duration)


func _set_camera_mode(mode: String, focus: Vector3, duration: float) -> void:
	_cam_mode = mode
	_cam_focus_point = focus
	_cam_timer = duration
	match mode:
		"mega_closeup":
			_cam_target_pos = focus + Vector3(-2.6, 1.4, 3.8)
			_cam_target_look = focus
		"z_move_sweep":
			_cam_target_pos = Vector3(0.0, 6.4, 11.2)
			_cam_target_look = focus
		"dynamax_tilt":
			_cam_target_pos = focus + Vector3(-5.8, -0.6, 7.6)
			_cam_target_look = focus + Vector3(0, 2.2, 0)
		"attack_lunge":
			_cam_target_pos = focus + Vector3(-4.2, 2.5, 5.4)
			_cam_target_look = focus
		_:
			_cam_target_pos = CAM_IDLE_POS
			_cam_target_look = CAM_IDLE_TARGET


func _process(delta: float) -> void:
	_elapsed += delta
	# Subtle lively procedural idle breathing/hover sway on active creatures (zero allocs)
	if _player_model != null and is_instance_valid(_player_model):
		_player_model.position.y = sin(_elapsed * 2.4) * 0.045
	if _enemy_model != null and is_instance_valid(_enemy_model):
		_enemy_model.position.y = sin(_elapsed * 2.1 + 1.4) * 0.055

	if camera == null:
		return
	if _cam_timer > 0.0:
		_cam_timer -= delta
		if _cam_timer <= 0.0:
			_set_camera_mode("idle", CAM_IDLE_TARGET, 0.0)

	var desired_pos := _cam_target_pos
	if _cam_mode == "idle":
		desired_pos += Vector3(sin(_elapsed * 0.45) * 0.9, sin(_elapsed * 0.3) * 0.25, cos(_elapsed * 0.4) * 0.5)

	var shake_offset := Vector3.ZERO
	if _shake_time > 0.0:
		_shake_time = maxf(0.0, _shake_time - delta)
		var mag := _shake_intensity * clampf(_shake_time * 5.0, 0.0, 1.0)
		shake_offset = Vector3(sin(_elapsed * 65.0) * mag, cos(_elapsed * 78.0) * mag * 0.7, 0.0)
		if _shake_time <= 0.0:
			_shake_intensity = 0.0

	camera.position = camera.position.lerp(desired_pos, clampf(delta * 4.2, 0.0, 1.0)) + shake_offset
	if camera.position.distance_squared_to(_cam_target_look) > 0.01:
		camera.look_at(_cam_target_look, Vector3.UP)


func _on_vfx_flash(color: Color, duration: float) -> void:
	screen_flash.emit(color, duration)


func _load_audio_cached(res_path: String) -> AudioStream:
	if res_path.is_empty():
		return null
	if _audio_cache.has(res_path):
		return _audio_cache[res_path] as AudioStream
	if not ResourceLoader.exists(res_path):
		_audio_cache[res_path] = null
		return null
	var stream := ResourceLoader.load(res_path) as AudioStream
	_audio_cache[res_path] = stream
	return stream


func _get_volume_db(is_bgm: bool) -> float:
	var muted := false
	var master_v := 1.0
	var track_v := 0.8 if is_bgm else 1.0
	var ss := get_node_or_null("/root/SaveSystem")
	if ss != null:
		var s: Variant = ss.call("get_settings") if ss.has_method("get_settings") else ss.get("settings")
		if s is Dictionary:
			muted = bool(s.get("muted", false))
			master_v = float(s.get("master_volume", 1.0))
			track_v = float(s.get("bgm_volume" if is_bgm else "sfx_volume", track_v))
	if muted or master_v * track_v <= 0.001:
		return -80.0
	return linear_to_db(clampf(master_v * track_v, 0.001, 1.0)) + (-6.0 if is_bgm else 0.0)


func _play_sfx(res_path: String) -> void:
	if sfx_player == null or not is_instance_valid(sfx_player):
		return
	var stream := _load_audio_cached(res_path)
	if stream != null:
		sfx_player.volume_db = _get_volume_db(false)
		sfx_player.stream = stream
		sfx_player.play()


func _play_bgm_for_context(context: Dictionary) -> void:
	if bgm_player == null or not is_instance_valid(bgm_player):
		return
	var kind := str(context.get("kind", "wild")).to_lower()
	var zone_id := str(context.get("zone_id", "")).to_lower()
	var path := "res://assets/audio/bgm_battle_wild.wav"
	if kind == "champion" or kind == "villain_boss" or zone_id == "eclipse_sanctum" or zone_id == "crownhold_arena":
		path = "res://assets/audio/bgm_battle_finale.wav"
	elif kind == "gym" or kind == "gym_leader" or kind == "rival" or kind == "elite_four":
		path = "res://assets/audio/bgm_battle_gym.wav"
	var stream := _load_audio_cached(path)
	if stream != null:
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bgm_player.volume_db = _get_volume_db(true)
		bgm_player.stream = stream
		bgm_player.play()
