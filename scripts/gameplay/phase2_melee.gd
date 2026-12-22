class_name Phase2Melee
extends RefCounted
## Geometry and timing model for the four Phase 2 melee patterns:
## 1) combo_slash      (#5: left cleave -> right cleave -> long forward thrust)
## 2) shadow_step      (#6: glitch vanish -> reappear behind player -> quick slash)
## 3) afterimage_rend  (#7: fast slash dash -> glowing scar -> delayed wide detonation)
## 4) leap_slam        (#9: high leap -> ground slam circle -> 4-way cross blade waves)

const LOW := RedShift.LOW
const HIGH := RedShift.HIGH

# Pattern #5: combo_slash
const COMBO_BEAT_2 := 0.34
const COMBO_BEAT_3_WINDUP := 0.70
const COMBO_BEAT_3_STRIKE := 0.90
const COMBO_SLASH_HALF_ARC := deg_to_rad(75.0)
const COMBO_THRUST_LEN := 640.0
const COMBO_THRUST_HALF_W := 58.0

# Pattern #6: shadow_step
const SHADOW_SLASH_TIME := 0.44
const SHADOW_HALF_ARC := deg_to_rad(95.0)
const SHADOW_BEHIND_DIST := 155.0

# Pattern #7: afterimage_rend
const REND_DASH_TIME := 0.24
const REND_DETONATE_TIME := 0.82
const REND_DIRECT_HALF_W := 56.0
const REND_BLAST_HALF_W := 118.0

# Pattern #9: leap_slam
const LEAP_LAND_TIME := 0.34
const LEAP_WAVE_TIME := 0.42
const LEAP_WAVE_END := 0.88
const LEAP_WAVE_LEN := 960.0
const LEAP_WAVE_HALF_W := 62.0

var kind: StringName = &""
var age: float = 0.0
var radius: float = 260.0
var start: Vector2 = Vector2.ZERO
var finish: Vector2 = Vector2.ZERO
var origin: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.DOWN
var stage: int = 0
var diagonal_cross: bool = false
var visual_air_height: float = 0.0
var visual_alpha: float = 1.0
var beat_hit_id_offset: int = 0
var events_fired: Dictionary = {}

static func make_combo(boss_pos: Vector2, player_pos: Vector2, reach: float) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"combo_slash"
	m.radius = reach
	m.origin = boss_pos
	m.start = boss_pos
	m.facing = _safe_dir(boss_pos, player_pos, Vector2.DOWN)
	m.finish = (boss_pos + m.facing * 110.0).clamp(LOW, HIGH)
	return m

static func make_shadow(boss_pos: Vector2, player_pos: Vector2, player_facing: Vector2, reach: float) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"shadow_step"
	m.radius = reach
	m.start = boss_pos
	m.origin = boss_pos
	m.update_shadow_target(player_pos, player_facing)
	return m

static func make_rend(boss_pos: Vector2, player_pos: Vector2, blast_half_w: float) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"afterimage_rend"
	m.radius = blast_half_w
	m.start = boss_pos
	m.origin = boss_pos
	var aim := _safe_dir(boss_pos, player_pos, Vector2.RIGHT)
	var dist := clampf(boss_pos.distance_to(player_pos) + 170.0, 520.0, 960.0)
	m.finish = (boss_pos + aim * dist).clamp(LOW, HIGH)
	if m.finish.distance_to(m.start) < 280.0:
		var side := aim.orthogonal()
		var left := (boss_pos + side * 460.0).clamp(LOW, HIGH)
		var right := (boss_pos - side * 460.0).clamp(LOW, HIGH)
		m.finish = left if left.distance_to(m.start) > right.distance_to(m.start) else right
	m.facing = _safe_dir(m.start, m.finish, aim)
	return m

static func make_leap(boss_pos: Vector2, player_pos: Vector2, slam_radius: float, use_diagonal: bool) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"leap_slam"
	m.radius = slam_radius
	m.start = boss_pos
	m.origin = boss_pos
	m.finish = player_pos.clamp(LOW, HIGH)
	m.facing = _safe_dir(boss_pos, m.finish, Vector2.DOWN)
	m.diagonal_cross = use_diagonal
	return m

func update_shadow_target(player_pos: Vector2, player_facing: Vector2) -> void:
	var back_dir := -player_facing.normalized() if player_facing.length_squared() > 0.01 else Vector2.UP
	var spot := (player_pos + back_dir * SHADOW_BEHIND_DIST).clamp(LOW, HIGH)
	if spot.distance_to(player_pos) < 80.0:
		spot = (player_pos - back_dir * SHADOW_BEHIND_DIST).clamp(LOW, HIGH)
	finish = spot
	facing = _safe_dir(finish, player_pos, Vector2.DOWN)

func fire_once(key: StringName) -> bool:
	if events_fired.has(key):
		return false
	events_fired[key] = true
	return true

func step_telegraph(progress: float, player_pos: Vector2, player_facing: Vector2) -> void:
	visual_air_height = 0.0
	visual_alpha = 1.0
	match kind:
		&"shadow_step":
			visual_alpha = lerpf(1.0, 0.12, smoothstep(0.15, 0.95, progress))
			if progress < 0.85:
				update_shadow_target(player_pos, player_facing)
		&"leap_slam":
			visual_air_height = 360.0 * smoothstep(0.25, 1.0, progress)
			if progress < 0.72:
				finish = player_pos.clamp(LOW, HIGH)
				facing = _safe_dir(start, finish, Vector2.DOWN)

func advance_active(new_age: float, boss_pos: Vector2, player_pos: Vector2) -> Dictionary:
	var result := {
		"boss_pos": boss_pos,
		"cue": &"",
		"cut_fx": false,
		"hit": false,
		"action_offset": 0,
	}
	age = new_age
	visual_alpha = 1.0
	visual_air_height = 0.0

	match kind:
		&"combo_slash":
			if age < COMBO_BEAT_2:
				stage = 1
				var step_t := smoothstep(0.0, 0.14, age)
				result["boss_pos"] = start.lerp(finish, step_t)
				origin = result["boss_pos"]
				if fire_once(&"beat1"):
					result["cue"] = &"boss_rush_slice"
					result["cut_fx"] = true
				if age <= 0.16 and _in_arc(player_pos, origin, facing, radius, COMBO_SLASH_HALF_ARC):
					result["hit"] = true
					result["action_offset"] = 0
			elif age < COMBO_BEAT_3_WINDUP:
				if fire_once(&"beat2_setup"):
					start = boss_pos
					facing = _safe_dir(boss_pos, player_pos, facing)
					finish = (boss_pos + facing * 115.0).clamp(LOW, HIGH)
				stage = 2
				var local_t := age - COMBO_BEAT_2
				result["boss_pos"] = start.lerp(finish, smoothstep(0.0, 0.14, local_t))
				origin = result["boss_pos"]
				if fire_once(&"beat2"):
					result["cue"] = &"boss_rush_slice"
					result["cut_fx"] = true
				if local_t <= 0.16 and _in_arc(player_pos, origin, facing, radius, COMBO_SLASH_HALF_ARC):
					result["hit"] = true
					result["action_offset"] = 1
			elif age < COMBO_BEAT_3_STRIKE:
				if fire_once(&"beat3_windup"):
					start = boss_pos
					facing = _safe_dir(boss_pos, player_pos, facing)
					finish = (boss_pos + facing * 165.0).clamp(LOW, HIGH)
					result["cue"] = &"boss_rush_plant"
				stage = 3
				origin = boss_pos
			else:
				stage = 4
				var local_t := age - COMBO_BEAT_3_STRIKE
				result["boss_pos"] = start.lerp(finish, smoothstep(0.0, 0.14, local_t))
				origin = result["boss_pos"]
				if fire_once(&"beat3"):
					result["cue"] = &"boss_rush_drive"
					result["cut_fx"] = true
				if local_t <= 0.22:
					var tip := origin + facing * COMBO_THRUST_LEN
					if _point_seg_dist(player_pos, origin, tip) <= COMBO_THRUST_HALF_W:
						result["hit"] = true
						result["action_offset"] = 2

		&"shadow_step":
			if fire_once(&"reappear"):
				result["boss_pos"] = finish
				origin = finish
				result["cue"] = &"boss_rush_plant"
			else:
				result["boss_pos"] = finish
				origin = finish
			if age < SHADOW_SLASH_TIME:
				stage = 1
				visual_alpha = lerpf(0.25, 1.0, smoothstep(0.0, 0.16, age))
			else:
				stage = 2
				if fire_once(&"shadow_cut"):
					result["cue"] = &"boss_rush_slice"
					result["cut_fx"] = true
				if age <= SHADOW_SLASH_TIME + 0.20 and _in_arc(player_pos, finish, facing, radius, SHADOW_HALF_ARC):
					result["hit"] = true
					result["action_offset"] = 0

		&"afterimage_rend":
			if age <= REND_DASH_TIME:
				stage = 1
				var dash_t := smoothstep(0.0, REND_DASH_TIME, age)
				var pos := start.lerp(finish, dash_t)
				result["boss_pos"] = pos
				origin = pos
				if fire_once(&"rend_dash"):
					result["cue"] = &"boss_rush_drive"
				if _point_seg_dist(player_pos, start, pos) <= REND_DIRECT_HALF_W:
					result["hit"] = true
					result["action_offset"] = 0
			elif age < REND_DETONATE_TIME:
				stage = 2
				result["boss_pos"] = finish
				origin = finish
				if fire_once(&"rend_plant"):
					result["cue"] = &"boss_rush_plant"
			else:
				stage = 3
				result["boss_pos"] = finish
				origin = finish
				if fire_once(&"rend_blast"):
					result["cue"] = &"boss_cross_ignite"
					result["cut_fx"] = true
				if age <= REND_DETONATE_TIME + 0.32 and _point_seg_dist(player_pos, start, finish) <= REND_BLAST_HALF_W:
					result["hit"] = true
					result["action_offset"] = 1

		&"leap_slam":
			if age < LEAP_LAND_TIME:
				stage = 1
				var drop_t := age / LEAP_LAND_TIME
				var ground_p := start.lerp(finish, smoothstep(0.0, 1.0, drop_t))
				result["boss_pos"] = ground_p
				origin = ground_p
				visual_air_height = 360.0 * (1.0 - drop_t * drop_t)
			else:
				result["boss_pos"] = finish
				origin = finish
				visual_air_height = 0.0
				if fire_once(&"leap_land"):
					result["cue"] = &"boss_data_land"
					result["cut_fx"] = true
				if age < LEAP_WAVE_TIME:
					stage = 2
				else:
					stage = 3
					if fire_once(&"leap_waves"):
						result["cue"] = &"boss_cross_ignite"
				if age <= LEAP_LAND_TIME + 0.18 and player_pos.distance_squared_to(finish) <= radius * radius:
					result["hit"] = true
					result["action_offset"] = 0
				elif age >= LEAP_WAVE_TIME and age <= LEAP_WAVE_END:
					var wave_reach := LEAP_WAVE_LEN * smoothstep(LEAP_WAVE_TIME, LEAP_WAVE_TIME + 0.24, age)
					for dir in get_cross_dirs():
						if _point_seg_dist(player_pos, finish, finish + dir * wave_reach) <= LEAP_WAVE_HALF_W:
							result["hit"] = true
							result["action_offset"] = 1
							break

	return result

func get_cross_dirs() -> Array[Vector2]:
	var base := PI * 0.25 if diagonal_cross else 0.0
	return [
		Vector2.from_angle(base),
		Vector2.from_angle(base + PI * 0.5),
		Vector2.from_angle(base + PI),
		Vector2.from_angle(base + PI * 1.5),
	]

static func arc_polygon(center: Vector2, dir: Vector2, r: float, half_arc: float) -> PackedVector2Array:
	var pts := PackedVector2Array([center])
	var steps := 28
	for i in steps + 1:
		var a := -half_arc + (2.0 * half_arc * float(i) / float(steps))
		pts.append(center + dir.rotated(a) * r)
	pts.append(center)
	return pts

static func _in_arc(point: Vector2, center: Vector2, dir: Vector2, r: float, half_arc: float) -> bool:
	var v := point - center
	if v.length_squared() > r * r:
		return false
	if v.is_zero_approx():
		return true
	return absf(dir.angle_to(v)) <= half_arc

static func _point_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var lsq := ab.length_squared()
	if lsq <= 0.0001:
		return p.distance_to(a)
	var u := clampf((p - a).dot(ab) / lsq, 0.0, 1.0)
	return p.distance_to(a + ab * u)

static func _safe_dir(a: Vector2, b: Vector2, fallback: Vector2) -> Vector2:
	var d := a.direction_to(b)
	return fallback if d.is_zero_approx() else d
