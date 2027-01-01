class_name BattleVFX
extends Node3D

## Procedural 3D battle VFX controller using GL Compatibility-safe meshes,
## additive StandardMaterial3D glows, CPUParticles3D, and Tweens.
## Covers Mega Evolution, Z-Move beams, Dynamax/Gigantamax storm halos,
## attack impacts, faint effects, and Capture Orb 3-shake animations.

signal screen_flash_requested(color: Color, duration: float)

const CreatrezTypes = preload("res://scripts/data/types.gd")

var _dynamax_halos: Dictionary = {}
var _weather_node: CPUParticles3D = null
var _weather_name: String = ""
var _terrain_node: MeshInstance3D = null
var _terrain_name: String = ""


func _make_emissive_mat(color: Color, energy: float = 1.55, alpha: float = 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = minf(energy, 2.2)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _spawn_ring(pos: Vector3, color: Color, start_radius: float, end_radius: float, duration: float, height_offset: float = 0.08) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = max(0.05, start_radius * 0.72)
	torus.outer_radius = start_radius
	torus.rings = 24
	torus.ring_segments = 12
	ring.mesh = torus
	var mat := _make_emissive_mat(color, 3.0, 0.88)
	ring.material_override = mat
	ring.position = pos + Vector3(0.0, height_offset, 0.0)
	add_child(ring)

	var scale_mult: float = end_radius / maxf(0.1, start_radius)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(scale_mult, 1.0, scale_mult), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration)
	tw.chain().tween_callback(ring.queue_free)


func _spawn_burst_particles(pos: Vector3, color: Color, amount: int = 24, speed: float = 6.0, lifetime: float = 0.65) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.45
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -3.5, 0.0)

	var sphere := SphereMesh.new()
	sphere.radius = 0.08
	sphere.height = 0.16
	sphere.radial_segments = 6
	sphere.rings = 4
	p.mesh = sphere
	p.material_override = _make_emissive_mat(color, 2.8, 0.95)
	add_child(p)

	var tw := create_tween()
	tw.tween_interval(lifetime + 0.35)
	tw.tween_callback(func():
		if is_instance_valid(p):
			p.queue_free()
	)


func _exit_tree() -> void:
	cleanup_all()


func cleanup_all() -> void:
	clear_weather()
	clear_terrain()
	for key in _dynamax_halos.keys():
		var halo: Variant = _dynamax_halos[key]
		if is_instance_valid(halo):
			halo.queue_free()
	_dynamax_halos.clear()
	for child in get_children():
		if is_instance_valid(child):
			child.queue_free()


func clear_weather() -> void:
	_weather_name = ""
	if _weather_node != null and is_instance_valid(_weather_node):
		_weather_node.queue_free()
	_weather_node = null


func set_weather(weather_name: String) -> void:
	var w := weather_name.strip_edges().to_lower()
	if w == _weather_name:
		return
	clear_weather()
	if w == "":
		return
	_weather_name = w

	var p := CPUParticles3D.new()
	p.name = "WeatherVFX_" + w
	p.emitting = true
	p.one_shot = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(11.0, 1.0, 11.0)
	p.position = Vector3(0.0, 7.5, 0.0)

	var mesh := BoxMesh.new()
	var col := Color.WHITE
	match w:
		"rain":
			p.amount = 36
			p.lifetime = 0.85
			p.direction = Vector3(-0.15, -1.0, 0.0).normalized()
			p.spread = 4.0
			p.initial_velocity_min = 12.0
			p.initial_velocity_max = 16.0
			p.gravity = Vector3(0.0, -4.0, 0.0)
			mesh.size = Vector3(0.03, 0.55, 0.03)
			col = Color(0.55, 0.82, 1.0, 0.72)
		"sun":
			p.amount = 24
			p.lifetime = 2.6
			p.position = Vector3(0.0, 3.2, 0.0)
			p.emission_box_extents = Vector3(9.5, 2.5, 9.5)
			p.direction = Vector3(0.0, 1.0, 0.0)
			p.spread = 45.0
			p.initial_velocity_min = 0.35
			p.initial_velocity_max = 0.85
			p.gravity = Vector3(0.0, -0.05, 0.0)
			mesh.size = Vector3(0.11, 0.11, 0.11)
			col = Color(1.0, 0.86, 0.35, 0.65)
		"sand":
			p.amount = 32
			p.lifetime = 1.6
			p.position = Vector3(-9.0, 2.0, 0.0)
			p.emission_box_extents = Vector3(2.0, 2.2, 9.5)
			p.direction = Vector3(1.0, -0.1, 0.15).normalized()
			p.spread = 16.0
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 12.0
			p.gravity = Vector3(0.0, -1.2, 0.0)
			mesh.size = Vector3(0.12, 0.07, 0.12)
			col = Color(0.86, 0.68, 0.38, 0.65)
		"hail":
			p.amount = 32
			p.lifetime = 1.15
			p.direction = Vector3(0.18, -1.0, 0.0).normalized()
			p.spread = 8.0
			p.initial_velocity_min = 8.5
			p.initial_velocity_max = 12.0
			p.gravity = Vector3(0.0, -5.0, 0.0)
			mesh.size = Vector3(0.10, 0.10, 0.10)
			col = Color(0.75, 0.94, 1.0, 0.85)
		_:
			p.queue_free()
			return

	p.mesh = mesh
	p.material_override = _make_emissive_mat(col, 1.25, col.a)
	add_child(p)
	_weather_node = p


func clear_terrain() -> void:
	_terrain_name = ""
	if _terrain_node != null and is_instance_valid(_terrain_node):
		_terrain_node.queue_free()
	_terrain_node = null


func set_terrain(terrain_name: String) -> void:
	var t := terrain_name.strip_edges().to_lower()
	if t == _terrain_name:
		return
	clear_terrain()
	if t == "":
		return
	_terrain_name = t

	var col := Color(0.29, 0.87, 0.50, 0.55)
	match t:
		"grassy":
			col = Color(0.29, 0.87, 0.50, 0.55)
		"electric":
			col = Color(0.98, 0.82, 0.12, 0.58)
		"misty":
			col = Color(0.96, 0.45, 0.72, 0.55)
		"psychic":
			col = Color(0.75, 0.52, 0.98, 0.55)
		_:
			return

	var ring := MeshInstance3D.new()
	ring.name = "TerrainVFX_" + t
	var torus := TorusMesh.new()
	torus.inner_radius = 5.4
	torus.outer_radius = 6.2
	torus.rings = 32
	torus.ring_segments = 10
	ring.mesh = torus
	ring.material_override = _make_emissive_mat(col, 1.35, col.a)
	ring.position = Vector3(0.0, 0.08, 0.0)
	add_child(ring)
	_terrain_node = ring


func play_mega_evolution(target_node: Node3D, accent_color: Color = Color(1.0, 0.85, 0.25), target_scale: float = 1.18) -> void:
	if target_node == null or not is_instance_valid(target_node):
		return
	var base_pos := target_node.global_position
	var gold := Color(1.0, 0.84, 0.24)
	screen_flash_requested.emit(Color(1.0, 0.92, 0.55, 0.48), 0.35)

	# Expanding ground & mid-air golden rings
	_spawn_ring(base_pos, gold, 0.5, 4.2, 0.75, 0.12)
	_spawn_ring(base_pos, accent_color, 0.4, 3.0, 0.6, 0.9)
	_spawn_burst_particles(base_pos + Vector3(0, 1.0, 0), gold, 32, 6.5, 0.8)

	# Rising spiral DNA ring
	var spiral := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.85
	torus.outer_radius = 1.05
	spiral.mesh = torus
	var mat := _make_emissive_mat(gold, 3.5, 0.9)
	spiral.material_override = mat
	spiral.position = base_pos + Vector3(0, 0.15, 0)
	add_child(spiral)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(spiral, "position:y", base_pos.y + 3.2, 0.85).set_trans(Tween.TRANS_SINE)
	tw.tween_property(spiral, "rotation:y", TAU * 2.0, 0.85)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.85)
	tw.chain().tween_callback(spiral.queue_free)

	# Heroic scale bump on the creature
	var base_s := target_node.scale
	var goal_s := base_s * target_scale
	var s_tw := create_tween()
	s_tw.tween_property(target_node, "scale", goal_s * 1.15, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	s_tw.tween_property(target_node, "scale", goal_s, 0.25).set_ease(Tween.EASE_IN_OUT)


func play_z_move(attacker_node: Node3D, defender_node: Node3D, move_type: String = "Normal") -> void:
	if attacker_node == null or defender_node == null:
		return
	var color := CreatrezTypes.get_color(move_type)
	var start_pos := attacker_node.global_position + Vector3(0, 1.3, 0)
	var end_pos := defender_node.global_position + Vector3(0, 1.1, 0)

	screen_flash_requested.emit(Color(color.r, color.g, color.b, 0.55), 0.32)

	# Charging orb above attacker
	var orb := MeshInstance3D.new()
	var s_mesh := SphereMesh.new()
	s_mesh.radius = 0.55
	s_mesh.height = 1.1
	orb.mesh = s_mesh
	var orb_mat := _make_emissive_mat(color, 4.2, 0.92)
	orb.material_override = orb_mat
	orb.position = start_pos + Vector3(0, 0.6, 0)
	add_child(orb)

	var charge_tw := create_tween().set_parallel(true)
	charge_tw.tween_property(orb, "scale", Vector3(2.2, 2.2, 2.2), 0.35).set_trans(Tween.TRANS_CUBIC)
	charge_tw.chain().tween_callback(func():
		if is_instance_valid(orb):
			orb.queue_free()
	)

	# Energy beam connecting attacker -> defender
	var diff := end_pos - start_pos
	var dist: float = maxf(0.5, diff.length())
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.38
	cyl.bottom_radius = 0.52
	cyl.height = dist
	beam.mesh = cyl
	var beam_mat := _make_emissive_mat(color, 2.2, 0.92)
	beam.material_override = beam_mat
	beam.position = start_pos.lerp(end_pos, 0.5)
	add_child(beam)
	if diff.length_squared() > 0.001 and absf(diff.normalized().dot(Vector3.UP)) < 0.99:
		beam.look_at(end_pos, Vector3.UP)
	beam.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	beam.scale = Vector3(0.05, 1.0, 0.05)

	var b_tw := create_tween()
	b_tw.tween_property(beam, "scale", Vector3(1.5, 1.0, 1.5), 0.14).set_ease(Tween.EASE_OUT)
	b_tw.tween_interval(0.28)
	b_tw.tween_property(beam, "scale", Vector3(0.01, 1.0, 0.01), 0.22)
	b_tw.tween_callback(func():
		if is_instance_valid(beam):
			beam.queue_free()
	)

	# Massive impact burst & double shockwave at target
	_spawn_ring(defender_node.global_position, color, 0.6, 5.8, 0.72, 0.2)
	_spawn_ring(defender_node.global_position, Color.WHITE, 0.4, 3.8, 0.5, 0.9)
	_spawn_burst_particles(end_pos, color, 32, 9.5, 0.85)


func play_dynamax(target_node: Node3D, side_key: String, is_gmax: bool = false, tint_color: Color = Color(0.93, 0.28, 0.60), target_scale: float = 2.8) -> void:
	if target_node == null or not is_instance_valid(target_node):
		return
	var base_pos := target_node.global_position
	var storm_pink := Color(0.96, 0.24, 0.58)
	var storm_violet := Color(0.55, 0.18, 0.92)
	screen_flash_requested.emit(Color(storm_pink.r, storm_pink.g, storm_pink.b, 0.5), 0.42)

	# Ground storm shockwaves
	_spawn_ring(base_pos, storm_pink, 0.8, 7.2, 0.95, 0.14)
	_spawn_ring(base_pos, storm_violet, 0.6, 5.6, 0.8, 0.45)
	_spawn_burst_particles(base_pos + Vector3(0, 1.4, 0), tint_color if is_gmax else storm_pink, 36, 8.0, 0.95)

	# Towering scale-up lerp
	var tw := create_tween()
	tw.tween_property(target_node, "scale", Vector3.ONE * target_scale, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	# Persistent crimson-violet cloud halo orbiting above the Dynamax creature
	remove_dynamax_halo(side_key)
	var halo_root := Node3D.new()
	halo_root.name = "DynamaxHalo_" + side_key
	halo_root.position = Vector3(0, 2.35, 0)
	target_node.add_child(halo_root)

	for i in range(3):
		var cloud := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.75 + i * 0.22
		torus.outer_radius = 1.05 + i * 0.25
		torus.rings = 24
		cloud.mesh = torus
		var c := storm_pink if i % 2 == 0 else storm_violet
		cloud.material_override = _make_emissive_mat(c, 2.4, 0.55)
		cloud.position.y = float(i) * 0.16
		cloud.rotation.x = deg_to_rad(6.0 * (i - 1))
		halo_root.add_child(cloud)

	_dynamax_halos[side_key] = halo_root


func remove_dynamax_halo(side_key: String) -> void:
	if _dynamax_halos.has(side_key):
		var node: Variant = _dynamax_halos[side_key]
		if is_instance_valid(node):
			node.queue_free()
		_dynamax_halos.erase(side_key)


func play_dynamax_revert(target_node: Node3D, side_key: String, base_scale: float = 1.0) -> void:
	remove_dynamax_halo(side_key)
	if target_node == null or not is_instance_valid(target_node):
		return
	_spawn_ring(target_node.global_position, Color(0.95, 0.35, 0.65), 3.6, 0.6, 0.55, 0.15)
	var tw := create_tween()
	tw.tween_property(target_node, "scale", Vector3.ONE * base_scale, 0.5).set_ease(Tween.EASE_IN_OUT)


func play_attack_impact(defender_node: Node3D, move_type: String, effectiveness: float = 1.0, is_crit: bool = false) -> void:
	if defender_node == null or not is_instance_valid(defender_node):
		return
	var color := CreatrezTypes.get_color(move_type)
	var pos := defender_node.global_position + Vector3(0, 0.9, 0)
	var heavy := is_crit or effectiveness >= 2.0
	var count := 30 if heavy else (10 if effectiveness < 1.0 else 18)
	_spawn_burst_particles(pos, color, count, 7.2 if heavy else 4.4, 0.58)
	_spawn_ring(defender_node.global_position, color, 0.35, 3.2 if heavy else 1.9, 0.40, 0.3)
	if heavy:
		screen_flash_requested.emit(Color(color.r, color.g, color.b, 0.28 if is_crit else 0.18), 0.16)

	# Hit recoil shake + quick squash/stretch knockback
	var orig := defender_node.position
	var base_scale := defender_node.scale
	var amp := 0.38 if heavy else 0.24
	var tw := create_tween()
	tw.tween_property(defender_node, "position", orig + Vector3(amp, 0.0, 0.0), 0.045)
	tw.tween_property(defender_node, "position", orig - Vector3(amp, 0.0, 0.0), 0.055)
	tw.tween_property(defender_node, "position", orig + Vector3(amp * 0.5, 0.0, 0.0), 0.045)
	tw.tween_property(defender_node, "position", orig, 0.06)

	var s_tw := create_tween()
	s_tw.tween_property(defender_node, "scale", Vector3(base_scale.x * 1.18, base_scale.y * 0.82, base_scale.z * 1.18), 0.06)
	s_tw.tween_property(defender_node, "scale", base_scale, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func play_faint(target_node: Node3D) -> void:
	if target_node == null or not is_instance_valid(target_node):
		return
	_spawn_burst_particles(target_node.global_position + Vector3(0, 0.6, 0), Color(0.85, 0.85, 0.95), 18, 3.2, 0.55)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(target_node, "scale", Vector3(0.05, 0.05, 0.05), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(target_node, "position:y", target_node.position.y - 0.8, 0.45)


func play_capture_orb(
	origin_pos: Vector3,
	target_node: Node3D,
	ball_color: Color,
	shakes: int,
	caught: bool,
	orb_model: Node3D = null
) -> void:
	if target_node == null or not is_instance_valid(target_node):
		if orb_model != null and is_instance_valid(orb_model):
			orb_model.queue_free()
		return
	var target_pos := target_node.global_position
	var orb_root := Node3D.new()
	orb_root.position = origin_pos
	add_child(orb_root)

	if orb_model != null and is_instance_valid(orb_model):
		orb_model.scale = Vector3.ONE * 0.85
		orb_root.add_child(orb_model)
	else:
		# Stylized two-tone Capture Orb fallback
		var body := MeshInstance3D.new()
		var s_mesh := SphereMesh.new()
		s_mesh.radius = 0.24
		s_mesh.height = 0.48
		body.mesh = s_mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = ball_color
		mat.metallic = 0.45
		mat.roughness = 0.22
		mat.emission_enabled = true
		mat.emission = ball_color * 0.35
		body.material_override = mat
		orb_root.add_child(body)

		var band := MeshInstance3D.new()
		var t_mesh := TorusMesh.new()
		t_mesh.inner_radius = 0.21
		t_mesh.outer_radius = 0.255
		band.mesh = t_mesh
		band.material_override = _make_emissive_mat(Color.WHITE, 1.5, 1.0)
		orb_root.add_child(band)

	var tw := create_tween()
	var mid := origin_pos.lerp(target_pos, 0.5) + Vector3(0, 3.6, 0)
	var land_pos := Vector3(target_pos.x, 0.28, target_pos.z)

	# Arc throw to target
	tw.tween_property(orb_root, "position", mid, 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(orb_root, "position", target_pos + Vector3(0, 0.9, 0), 0.24).set_ease(Tween.EASE_IN)

	# Shrink creature into orb
	tw.tween_callback(func():
		_spawn_burst_particles(target_pos + Vector3(0, 0.9, 0), Color.WHITE, 20, 4.5, 0.4)
		if is_instance_valid(target_node):
			var shrink := create_tween()
			shrink.tween_property(target_node, "scale", Vector3(0.02, 0.02, 0.02), 0.22)
	)
	tw.tween_property(orb_root, "position", land_pos, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)

	# 3-shake suspense sequence
	for _i in range(max(1, shakes)):
		tw.tween_interval(0.22)
		tw.tween_property(orb_root, "rotation:z", deg_to_rad(28.0), 0.11)
		tw.tween_property(orb_root, "rotation:z", deg_to_rad(-28.0), 0.16)
		tw.tween_property(orb_root, "rotation:z", 0.0, 0.10)
		tw.tween_callback(func():
			_spawn_burst_particles(land_pos + Vector3(0, 0.25, 0), Color(1.0, 0.95, 0.65), 8, 2.8, 0.35)
		)

	tw.tween_interval(0.25)
	if caught:
		tw.tween_callback(func():
			_spawn_ring(land_pos, Color(1.0, 0.85, 0.2), 0.3, 3.6, 0.6, 0.08)
			_spawn_burst_particles(land_pos + Vector3(0, 0.3, 0), Color(1.0, 0.88, 0.25), 32, 6.0, 0.85)
		)
		tw.tween_interval(0.9)
		tw.tween_callback(func():
			if is_instance_valid(orb_root):
				orb_root.queue_free()
		)
	else:
		tw.tween_callback(func():
			_spawn_burst_particles(land_pos + Vector3(0, 0.4, 0), ball_color, 20, 5.0, 0.5)
			if is_instance_valid(target_node):
				var pop := create_tween()
				pop.tween_property(target_node, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK)
			if is_instance_valid(orb_root):
				orb_root.queue_free()
		)


func _process(delta: float) -> void:
	for key in _dynamax_halos.keys():
		var halo: Variant = _dynamax_halos[key]
		if is_instance_valid(halo):
			halo.rotation.y += delta * 1.1
