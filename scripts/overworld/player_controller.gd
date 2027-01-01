class_name PlayerController
extends CharacterBody3D
## Third-person 3D player controller for Creatrez overworld exploration.
## Supports WASD/Arrows movement, Shift sprint, camera-relative direction,
## smooth orbit/follow SpringArm3D camera, and [E/Space/Enter] interaction.

signal interaction_prompt_changed(prompt_text: String)
signal interacted_with(interactable: Node)
signal step_taken(world_position: Vector3)

@export var walk_speed: float = 6.8
@export var sprint_speed: float = 11.6
@export var acceleration: float = 18.0
@export var deceleration: float = 16.0
@export var rotation_speed: float = 14.0
@export var jump_velocity: float = 10.5
@export var gravity: float = 28.0
@export var camera_sensitivity: float = 0.0045
@export var camera_key_turn_speed: float = 2.0

const COYOTE_TIME: float = 0.12
const JUMP_BUFFER_TIME: float = 0.12

var controls_enabled: bool = true
var camera_yaw: float = 0.0
var camera_pitch: float = -0.34
var _orbit_dragging: bool = false
var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _step_distance: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _squash_scale: Vector3 = Vector3.ONE
var _current_interactable: Node = null
var _last_prompt: String = ""
var _interact_scan_timer: float = 0.0

var _visual_root: Node3D
var _left_leg: Node3D
var _right_leg: Node3D
var _left_arm: Node3D
var _right_arm: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _interact_area: Area3D
var _dust_particles: CPUParticles3D
var _dust_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("player")
	_build_collision()
	_build_visuals()
	_build_camera()
	_build_interact_area()
	_build_dust_particles()


func _build_collision() -> void:
	if has_node("CollisionShape3D"):
		return
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.65
	col.shape = shape
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var glb_path := "res://assets/models/player_trainer.glb"
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path)
		if packed is PackedScene:
			var inst: Node = packed.instantiate()
			# Bob 1.4 GLB models face +Z; rotate once to face -Z (Godot forward).
			if inst is Node3D:
				(inst as Node3D).rotation.y = PI
			_visual_root.add_child(inst)
			return

	# Stylized Sword & Shield challenger avatar fallback
	var skin_mat := _make_mat(Color("#F6CBA8"), 0.72)
	var jacket_mat := _make_mat(Color("#E11D48"), 0.55)
	var trim_mat := _make_mat(Color("#FBBF24"), 0.35, 0.3)
	var pants_mat := _make_mat(Color("#1E293B"), 0.65)
	var cap_mat := _make_mat(Color("#0F172A"), 0.5)
	var pack_mat := _make_mat(Color("#06B6D4"), 0.45)
	var shoe_mat := _make_mat(Color("#F8FAFC"), 0.5)

	# Torso (jacket)
	var torso := _make_mesh(CapsuleMesh.new(), jacket_mat, Vector3(0.0, 1.05, 0.0))
	(torso.mesh as CapsuleMesh).radius = 0.28
	(torso.mesh as CapsuleMesh).height = 0.72
	_visual_root.add_child(torso)

	# Gold zipper/collar accent
	var collar := _make_mesh(CylinderMesh.new(), trim_mat, Vector3(0.0, 1.32, 0.0))
	(collar.mesh as CylinderMesh).top_radius = 0.22
	(collar.mesh as CylinderMesh).bottom_radius = 0.25
	(collar.mesh as CylinderMesh).height = 0.1
	_visual_root.add_child(collar)

	# Head
	var head := _make_mesh(SphereMesh.new(), skin_mat, Vector3(0.0, 1.56, 0.0))
	(head.mesh as SphereMesh).radius = 0.24
	(head.mesh as SphereMesh).height = 0.48
	_visual_root.add_child(head)

	# Eyes (facing -Z forward in Godot)
	var eye_mat := _make_mat(Color("#0F172A"), 0.2)
	for side in [-1.0, 1.0]:
		var eye := _make_mesh(SphereMesh.new(), eye_mat, Vector3(side * 0.085, 1.57, -0.21))
		(eye.mesh as SphereMesh).radius = 0.032
		(eye.mesh as SphereMesh).height = 0.064
		_visual_root.add_child(eye)

	# Cap dome + visor
	var cap := _make_mesh(SphereMesh.new(), cap_mat, Vector3(0.0, 1.66, 0.0))
	(cap.mesh as SphereMesh).radius = 0.255
	(cap.mesh as SphereMesh).height = 0.34
	_visual_root.add_child(cap)
	var visor := _make_mesh(BoxMesh.new(), trim_mat, Vector3(0.0, 1.61, -0.24))
	(visor.mesh as BoxMesh).size = Vector3(0.32, 0.04, 0.22)
	_visual_root.add_child(visor)

	# Backpack
	var pack := _make_mesh(BoxMesh.new(), pack_mat, Vector3(0.0, 1.1, 0.26))
	(pack.mesh as BoxMesh).size = Vector3(0.38, 0.46, 0.18)
	_visual_root.add_child(pack)

	# Legs
	_left_leg = Node3D.new()
	_left_leg.position = Vector3(-0.14, 0.72, 0.0)
	_visual_root.add_child(_left_leg)
	var l_leg_mesh := _make_mesh(CapsuleMesh.new(), pants_mat, Vector3(0.0, -0.32, 0.0))
	(l_leg_mesh.mesh as CapsuleMesh).radius = 0.11
	(l_leg_mesh.mesh as CapsuleMesh).height = 0.62
	_left_leg.add_child(l_leg_mesh)
	var l_shoe := _make_mesh(BoxMesh.new(), shoe_mat, Vector3(0.0, -0.62, -0.05))
	(l_shoe.mesh as BoxMesh).size = Vector3(0.18, 0.12, 0.28)
	_left_leg.add_child(l_shoe)

	_right_leg = Node3D.new()
	_right_leg.position = Vector3(0.14, 0.72, 0.0)
	_visual_root.add_child(_right_leg)
	var r_leg_mesh := _make_mesh(CapsuleMesh.new(), pants_mat, Vector3(0.0, -0.32, 0.0))
	(r_leg_mesh.mesh as CapsuleMesh).radius = 0.11
	(r_leg_mesh.mesh as CapsuleMesh).height = 0.62
	_right_leg.add_child(r_leg_mesh)
	var r_shoe := _make_mesh(BoxMesh.new(), shoe_mat, Vector3(0.0, -0.62, -0.05))
	(r_shoe.mesh as BoxMesh).size = Vector3(0.18, 0.12, 0.28)
	_right_leg.add_child(r_shoe)

	# Arms
	_left_arm = Node3D.new()
	_left_arm.position = Vector3(-0.34, 1.24, 0.0)
	_visual_root.add_child(_left_arm)
	var l_arm_mesh := _make_mesh(CapsuleMesh.new(), jacket_mat, Vector3(0.0, -0.22, 0.0))
	(l_arm_mesh.mesh as CapsuleMesh).radius = 0.08
	(l_arm_mesh.mesh as CapsuleMesh).height = 0.48
	_left_arm.add_child(l_arm_mesh)

	_right_arm = Node3D.new()
	_right_arm.position = Vector3(0.34, 1.24, 0.0)
	_visual_root.add_child(_right_arm)
	var r_arm_mesh := _make_mesh(CapsuleMesh.new(), jacket_mat, Vector3(0.0, -0.22, 0.0))
	(r_arm_mesh.mesh as CapsuleMesh).radius = 0.08
	(r_arm_mesh.mesh as CapsuleMesh).height = 0.48
	_right_arm.add_child(r_arm_mesh)


func _build_camera() -> void:
	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "CameraSpringArm"
	_spring_arm.position = Vector3(0.0, 2.0, 0.0)
	_spring_arm.spring_length = 8.2
	_spring_arm.margin = 0.35
	_spring_arm.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "FollowCamera"
	_camera.fov = 56.0
	_camera.near = 0.15
	_camera.far = 260.0
	_camera.current = true
	_spring_arm.add_child(_camera)


func _build_interact_area() -> void:
	_interact_area = Area3D.new()
	_interact_area.name = "InteractArea"
	_interact_area.monitoring = true
	_interact_area.monitorable = false
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 2.9
	col.shape = sphere
	col.position = Vector3(0.0, 1.0, 0.0)
	_interact_area.add_child(col)
	add_child(_interact_area)


func set_camera_active(active: bool) -> void:
	if _camera:
		_camera.current = active


func set_interior_mode(enabled: bool) -> void:
	if _spring_arm:
		_spring_arm.spring_length = 4.4 if enabled else 8.2
		_spring_arm.position = Vector3(0.0, 1.85 if enabled else 2.0, 0.0)
	camera_pitch = -0.32 if enabled else -0.34
	if _spring_arm:
		_spring_arm.rotation = Vector3(camera_pitch, camera_yaw, 0.0)


func set_facing_yaw(yaw: float) -> void:
	if _visual_root:
		_visual_root.rotation.y = yaw
	GameState.player_facing_yaw = yaw


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_orbit_dragging = mb.pressed
	elif event is InputEventMouseMotion and _orbit_dragging:
		var mm := event as InputEventMouseMotion
		camera_yaw -= mm.relative.x * camera_sensitivity
		camera_pitch = clampf(camera_pitch - mm.relative.y * camera_sensitivity, -0.78, -0.10)
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_SPACE:
		if _current_interactable != null and is_instance_valid(_current_interactable):
			interacted_with.emit(_current_interactable)
		else:
			_jump_buffer_timer = JUMP_BUFFER_TIME
	elif event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
		_jump_buffer_timer = JUMP_BUFFER_TIME
	elif event.is_action_pressed("interact"):
		if _current_interactable != null and is_instance_valid(_current_interactable):
			interacted_with.emit(_current_interactable)


func _physics_process(delta: float) -> void:
	if _spring_arm:
		if controls_enabled:
			if Input.is_key_pressed(KEY_Q):
				camera_yaw += camera_key_turn_speed * delta
			if Input.is_key_pressed(KEY_C):
				camera_yaw -= camera_key_turn_speed * delta
		_spring_arm.rotation = Vector3(camera_pitch, camera_yaw, 0.0)

	if not controls_enabled:
		velocity.x = lerpf(velocity.x, 0.0, deceleration * delta)
		velocity.z = lerpf(velocity.z, 0.0, deceleration * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		_animate_walk(0.0, false, delta)
		_set_prompt("")
		return

	# Track coyote time & jump buffer
	var on_floor_now := is_on_floor()
	if _dust_cooldown > 0.0:
		_dust_cooldown = maxf(0.0, _dust_cooldown - delta)
	if on_floor_now:
		_coyote_timer = COYOTE_TIME
		if not _was_on_floor and velocity.y <= 0.1:
			_squash_scale = Vector3(1.20, 0.80, 1.20)
			_emit_dust()
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	# Execute buffered jump if grounded or inside coyote window
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		on_floor_now = false
		_squash_scale = Vector3(0.86, 1.22, 0.86)
		_emit_dust()

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis := Basis(Vector3.UP, camera_yaw)
	var move_dir := (basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length() > 0.001:
		move_dir = move_dir.normalized()

	var is_sprinting := Input.is_action_pressed("sprint")
	var target_speed := sprint_speed if is_sprinting else walk_speed
	var target_vel := move_dir * target_speed
	var accel := (acceleration if move_dir.length() > 0.05 else deceleration) * (1.0 if on_floor_now else 0.65)

	velocity.x = lerpf(velocity.x, target_vel.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target_vel.z, clampf(accel * delta, 0.0, 1.0))

	if not on_floor_now:
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	_was_on_floor = on_floor_now
	move_and_slide()

	var h_speed := Vector2(velocity.x, velocity.z).length()
	if move_dir.length() > 0.05 and _visual_root:
		var desired_yaw := atan2(-move_dir.x, -move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, desired_yaw, clampf(rotation_speed * delta, 0.0, 1.0))
		GameState.player_facing_yaw = _visual_root.rotation.y

	_animate_walk(h_speed, is_sprinting, delta)

	if h_speed > 0.3 and on_floor_now:
		if is_sprinting and h_speed > 7.0 and _dust_cooldown <= 0.0:
			_dust_cooldown = 0.24
			_emit_dust()
		GameState.player_position = global_position
		_step_distance += h_speed * delta
		if _step_distance >= 1.8:
			_step_distance = 0.0
			step_taken.emit(global_position)
			EventBus.player_moved.emit(global_position)

	_interact_scan_timer -= delta
	if _interact_scan_timer <= 0.0:
		_interact_scan_timer = 0.1
		_update_nearest_interactable()


func _animate_walk(speed: float, is_sprinting: bool, delta: float) -> void:
	if _visual_root == null:
		return

	_squash_scale = _squash_scale.lerp(Vector3.ONE, clampf(12.0 * delta, 0.0, 1.0))
	var on_floor_now := is_on_floor()

	if not on_floor_now:
		# Mid-air jump tuck pose
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.10, clampf(10.0 * delta, 0.0, 1.0))
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		var air_tilt := -0.18 if velocity.y > 0.0 else 0.10
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, air_tilt, clampf(8.0 * delta, 0.0, 1.0))
		_visual_root.scale = _squash_scale
		if _left_leg:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.45, clampf(10.0 * delta, 0.0, 1.0))
		if _right_leg:
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, -0.30, clampf(10.0 * delta, 0.0, 1.0))
		if _left_arm:
			_left_arm.rotation.x = lerpf(_left_arm.rotation.x, -0.65, clampf(10.0 * delta, 0.0, 1.0))
		if _right_arm:
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, -0.65, clampf(10.0 * delta, 0.0, 1.0))
		return

	if speed > 0.35:
		_walk_phase += delta * clampf(speed * 1.95, 7.0, 17.5)
		var norm := clampf(speed / sprint_speed, 0.35, 1.0)
		var bob_amp := 0.22 if is_sprinting else 0.14
		var target_bob := absf(sin(_walk_phase)) * bob_amp * norm
		_visual_root.position.y = lerpf(_visual_root.position.y, target_bob, clampf(18.0 * delta, 0.0, 1.0))
		_visual_root.rotation.z = sin(_walk_phase) * 0.08 * norm
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.16 * norm if is_sprinting else -0.07 * norm, clampf(12.0 * delta, 0.0, 1.0))
		_visual_root.scale = _squash_scale

		var swing := sin(_walk_phase) * norm * 0.68
		if _left_leg:
			_left_leg.rotation.x = swing
		if _right_leg:
			_right_leg.rotation.x = -swing
		if _left_arm:
			_left_arm.rotation.x = -swing * 0.85
		if _right_arm:
			_right_arm.rotation.x = swing * 0.85
	else:
		_idle_phase += delta * 2.4
		var breath := 1.0 + sin(_idle_phase) * 0.022
		_visual_root.position.y = lerpf(_visual_root.position.y, 0.0, clampf(12.0 * delta, 0.0, 1.0))
		_visual_root.rotation.z = lerpf(_visual_root.rotation.z, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		_visual_root.scale = Vector3(_squash_scale.x, _squash_scale.y * breath, _squash_scale.z)
		if _left_leg:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if _right_leg:
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if _left_arm:
			_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))
		if _right_arm:
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, clampf(10.0 * delta, 0.0, 1.0))


func _update_nearest_interactable() -> void:
	if not is_inside_tree():
		return
	var candidates := get_tree().get_nodes_in_group("interactable")
	var best: Node = null
	var best_dist_sq: float = 3.2 * 3.2

	for node in candidates:
		if not is_instance_valid(node) or not (node is Node3D):
			continue
		var n3 := node as Node3D
		if not n3.is_visible_in_tree():
			continue
		var radius := float(node.get_meta("interact_radius", 2.9))
		var d_sq := global_position.distance_squared_to(n3.global_position)
		if d_sq <= radius * radius and d_sq < best_dist_sq:
			best = node
			best_dist_sq = d_sq

	_current_interactable = best
	if best != null:
		var prompt := str(best.get_meta("prompt_text", "Press [E] to Interact"))
		_set_prompt(prompt)
	else:
		_set_prompt("")


func _set_prompt(text: String) -> void:
	if text == _last_prompt:
		return
	_last_prompt = text
	interaction_prompt_changed.emit(text)


func _make_mat(color: Color, roughness: float = 0.65, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


func _make_mesh(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi


func _build_dust_particles() -> void:
	_dust_particles = CPUParticles3D.new()
	_dust_particles.name = "DustParticles"
	_dust_particles.position = Vector3(0.0, 0.12, 0.0)
	_dust_particles.emitting = false
	_dust_particles.one_shot = true
	_dust_particles.explosiveness = 0.85
	_dust_particles.amount = 10
	_dust_particles.lifetime = 0.42
	_dust_particles.direction = Vector3(0.0, 0.65, 0.0)
	_dust_particles.spread = 75.0
	_dust_particles.initial_velocity_min = 0.9
	_dust_particles.initial_velocity_max = 2.2
	_dust_particles.gravity = Vector3(0.0, -2.5, 0.0)
	_dust_particles.scale_amount_min = 0.65
	_dust_particles.scale_amount_max = 1.2

	var puff := SphereMesh.new()
	puff.radius = 0.09
	puff.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.88, 0.78, 0.68)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff.material = mat
	_dust_particles.mesh = puff
	add_child(_dust_particles)


func _emit_dust() -> void:
	if _dust_particles != null and is_instance_valid(_dust_particles):
		_dust_particles.restart()
		_dust_particles.emitting = true
