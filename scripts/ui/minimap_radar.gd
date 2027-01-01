class_name CreatrezMinimapRadar
extends Control
## Compact circular/rounded corner minimap radar drawn cleanly via CanvasItem._draw().
## Shows player cyan chevron in center, plus portals, NPCs, heal beacons, and roamers.

const RADAR_RADIUS: float = 56.0
const WORLD_RANGE: float = 34.0

var player_pos: Vector3 = Vector3.ZERO
var player_yaw: float = 0.0
## Array of {"pos": Vector3, "kind": "portal"|"npc"|"heal"|"roamer"|"orb"}
var markers: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(124, 124)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_radar(p_pos: Vector3, p_yaw: float, p_markers: Array) -> void:
	player_pos = p_pos
	player_yaw = p_yaw
	markers = p_markers
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(RADAR_RADIUS, minf(size.x, size.y) * 0.5 - 4.0)

	# Dark slate radar backdrop
	draw_circle(c, r, Color(0.04, 0.07, 0.14, 0.86))
	# Range rings
	draw_arc(c, r * 0.5, 0.0, TAU, 36, Color(0.024, 0.714, 0.831, 0.18), 1.0, true)
	draw_line(c + Vector2(-r + 4.0, 0.0), c + Vector2(r - 4.0, 0.0), Color(0.024, 0.714, 0.831, 0.14), 1.0)
	draw_line(c + Vector2(0.0, -r + 4.0), c + Vector2(0.0, r - 4.0), Color(0.024, 0.714, 0.831, 0.14), 1.0)
	# Outer glowing cyan rim
	draw_arc(c, r, 0.0, TAU, 48, Color(0.024, 0.714, 0.831, 0.82), 2.2, true)
	draw_arc(c, r + 2.0, 0.0, TAU, 48, Color(0.984, 0.749, 0.141, 0.28), 1.0, true)

	# Markers (world-aligned north-up so landmarks stay stable)
	for entry in markers:
		if not (entry is Dictionary):
			continue
		var mpos: Vector3 = entry.get("pos", Vector3.ZERO)
		var delta := Vector2(mpos.x - player_pos.x, mpos.z - player_pos.z)
		var scaled := (delta / WORLD_RANGE) * (r - 8.0)
		var max_dist := r - 8.0
		if scaled.length() > max_dist:
			scaled = scaled.normalized() * max_dist
		var pt := c + scaled
		var kind := str(entry.get("kind", "npc"))
		match kind:
			"portal":
				draw_circle(pt, 4.5, Color("#10b981"))
				draw_arc(pt, 5.8, 0.0, TAU, 12, Color("#fbbf24"), 1.2, true)
			"heal":
				draw_rect(Rect2(pt - Vector2(4.0, 1.5), Vector2(8.0, 3.0)), Color("#4ade80"))
				draw_rect(Rect2(pt - Vector2(1.5, 4.0), Vector2(3.0, 8.0)), Color("#4ade80"))
			"roamer":
				draw_circle(pt, 3.8, Color("#f472b6"))
			"orb":
				draw_circle(pt, 3.6, Color("#38bdf8"))
				draw_arc(pt, 4.5, 0.0, TAU, 10, Color.WHITE, 1.0, true)
			_:
				draw_circle(pt, 3.6, Color("#fbbf24"))

	# Player cyan chevron in center pointing along facing yaw (-Z forward in Godot)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw)).normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector2(0.0, -1.0)
	var right := Vector2(-fwd.y, fwd.x)
	var tip := c + fwd * 7.5
	var left_pt := c - fwd * 5.0 - right * 5.0
	var right_pt := c - fwd * 5.0 + right * 5.0
	draw_colored_polygon(PackedVector2Array([tip, left_pt, right_pt]), Color("#06b6d4"))
	draw_polyline(PackedVector2Array([tip, left_pt, right_pt, tip]), Color.WHITE, 1.2, true)

	# North indicator
	var font := get_theme_default_font()
	if font != null:
		draw_string(font, c + Vector2(-4.0, -r + 12.0), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.984, 0.749, 0.141, 0.9))
