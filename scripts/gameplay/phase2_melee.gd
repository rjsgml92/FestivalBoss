class_name Phase2Melee
extends RefCounted
## Geometry and timing model for the four Phase 2 melee patterns:
## 1) combo_slash      (#5: circling 3-hit combo with crisp gaps between slashes)
## 2) shadow_step      (#6: gone, "!", out and a cut, three times over; the last one is huge)
## 3) afterimage_rend  (#7: 2s player-tracking floor trajectory -> boss rockets like a projectile -> wide scar detonation)
## 4) leap_slam        (#9: 3s off-map homing fixed + cross -> heavy slam -> 3 crimson lightning waves -> 1.5s stun)

const LOW := RedShift.LOW
const HIGH := RedShift.HIGH

# Pattern #5: combo_slash (Golden parryable 3-hit combo with readable beat gaps)
const COMBO_BEAT_1_END := 0.16
const COMBO_BEAT_2_START := 0.76
const COMBO_BEAT_2_END := 0.92
const COMBO_BEAT_3_START := 1.60
const COMBO_BEAT_3_END := 1.80
const COMBO_BEATS: Array[float] = [0.0, COMBO_BEAT_2_START, COMBO_BEAT_3_START]
## One moment for everything: the step has arrived, the arm is out, the blade crosses the
## student and the parry circle closes exactly on the beat. So all of them set off before it.
const COMBO_STEP := 0.14
const COMBO_SWOOP := 0.24
const COMBO_LOCK := 0.16
const COMBO_SWING := 0.086
const SHADOW_SWING := 0.10
const BLADE := 185.0
const PAST := deg_to_rad(40.0)
## Held this much further out than the cut, clear of the student.
const WIND := deg_to_rad(34.0)
const BLADE_REACH := 285.0
const COMBO_SLASH_HALF_ARC := deg_to_rad(78.0)
const STAND_OFF := 100.0
const COMBO_THRUST_LEN := 660.0
const COMBO_THRUST_HALF_W := 60.0

# Pattern #6: shadow_step. Two quick cuts to walk away from, then the wide one.
const SHADOW_CUTS: Array[float] = [0.85, 1.70, 2.65]
## Out of the floor this long before each cut, and gone again this long after it.
const SHADOW_OUT: Array[float] = [0.22, 0.22, 0.34]
const SHADOW_LINGER := 0.22
## Shorter than a dash, so a dash straight through the blade works.
const SHADOW_HIT := 0.10
const SHADOW_REACH: Array[float] = [0.7, 0.7, 0.93]
const SHADOW_POWER: Array[float] = [0.6, 0.6, 1.0]
const SHADOW_HALF_ARC := deg_to_rad(125.0) # 250-degree wide sweep
const SHADOW_BEHIND_DIST := 165.0

# Pattern #7: afterimage_rend (2s homing trajectory -> blazing missile dash -> wide scar detonation)
const REND_DASH_TIME := 0.16
const REND_DETONATE_TIME := 0.78
const REND_DETONATE_END := 1.18
const REND_DIRECT_HALF_W := 62.0
const REND_BLAST_HALF_W := 128.0
const REND_MIN_DIST := 420.0
const REND_MAX_DIST := 1080.0
const REND_OVERSHOOT := 210.0
const REND_AIM_DEADZONE := 8.0
const REND_LOW := Vector2(220.0, 265.0)
const REND_HIGH := Vector2(1700.0, 910.0)

# Pattern #9: leap_slam (leap off-map -> 3s homing + cross -> heavy slam -> 3 fixed + ground blade waves)
const LEAP_VANISH_PROG := 0.16 # rises off-map in first ~0.48s, then completely invisible while tracking
const LEAP_LAND_TIME := 0.10
const LEAP_WAVE_1_START := 0.22
const LEAP_WAVE_1_END := 0.54
const LEAP_WAVE_2_START := 0.58
const LEAP_WAVE_2_END := 0.90
const LEAP_WAVE_3_START := 0.94
const LEAP_WAVE_3_END := 1.34
const LEAP_WAVE_LEN := 1040.0
const LEAP_WAVE_HALF_W := 66.0
const LEAP_WAVE_3_HALF_W := 78.0

var kind: StringName = &""
var age: float = 0.0
## Seconds since the warning ended; negative while it runs.
var clock := -10.0
var radius: float = 260.0
var start: Vector2 = Vector2.ZERO
var finish: Vector2 = Vector2.ZERO
var origin: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.DOWN
var stage: int = 0
## The ambush: how long before each cut the spot is fixed and marked with "!".
var lead := 0.45
var cut := 0
var full_radius := 430.0
## The combo running round the student.
var hub := Vector2.ZERO
var swoop_from := Vector2.ZERO
var swoop_at := 0.0
var swoop_turn := 0.0
var shadow_spot := Vector2.ZERO
## Ground waves after the leap; 0 leaves only the landing circle (Festival mode).
var waves := 3
## The leap: the share of the warning after which its mark stops following.
var lock := 0.90
var diagonal_cross: bool = false
var active_wave_index: int = 0 # 1, 2, or 3 for leap_slam
var visual_air_height: float = 0.0
var visual_alpha: float = 1.0
var events_fired: Dictionary = {}

static func make_combo(boss_pos: Vector2, player_pos: Vector2, reach: float) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"combo_slash"
	m.radius = reach
	m.origin = boss_pos
	m.start = boss_pos
	m.facing = _safe_dir(boss_pos, player_pos, Vector2.DOWN)
	m.finish = _lunge(boss_pos, player_pos, m.facing, 110.0)
	return m

## A step toward the student that stops an arm short: never through them, never hidden by them.
static func _lunge(from: Vector2, to: Vector2, dir: Vector2, most: float) -> Vector2:
	return (from + dir * clampf(from.distance_to(to) - STAND_OFF, 0.0, most)).clamp(LOW, HIGH)

static func make_shadow(boss_pos: Vector2, player_pos: Vector2, player_facing: Vector2, reach: float) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"shadow_step"
	m.full_radius = reach
	m.radius = reach * SHADOW_REACH[0]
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
	m.update_rend_trajectory(boss_pos, player_pos)
	return m

static func make_leap(boss_pos: Vector2, player_pos: Vector2, slam_radius: float, _use_diagonal: bool = false) -> Phase2Melee:
	var m := Phase2Melee.new()
	m.kind = &"leap_slam"
	m.radius = slam_radius
	m.start = boss_pos
	m.origin = boss_pos
	m.finish = player_pos.clamp(LOW, HIGH)
	m.facing = _safe_dir(boss_pos, m.finish, Vector2.DOWN)
	m.diagonal_cross = false # Always fixed + cross!
	return m

## Behind the student, but never where the last cut came from, and never so that they are pinned
## against a wall: whoever runs straight away from the mark must have the floor for it.
func update_shadow_target(player_pos: Vector2, player_facing: Vector2) -> void:
	var back := -player_facing.normalized() if player_facing.length_squared() > 0.01 else Vector2.UP
	var best := -INF
	for far: float in [SHADOW_BEHIND_DIST, SHADOW_BEHIND_DIST + 105.0]:
		for turn: float in [0.0, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.25, PI * 0.75, -PI * 0.75, PI]:
			var spot := (player_pos + back.rotated(turn) * far).clamp(LOW, HIGH)
			var gap := spot.distance_to(player_pos)
			if gap < 80.0:
				continue
			var end := RedShift._ray_to_box(player_pos, spot.direction_to(player_pos), 400.0, PlayerController.ARENA_MIN, PlayerController.ARENA_MAX)
			var spare := minf(0.0, player_pos.distance_to(end) - (radius - gap + 25.0))
			if spot.distance_to(start) < 200.0:
				spare -= 60.0
			if spare > best + 1.0:
				best = spare
				finish = spot
	facing = _safe_dir(finish, player_pos, Vector2.DOWN)

## Between two cuts of the combo: round the student to a new side, so no two come from one place.
func _circle(boss_pos: Vector2, player_pos: Vector2, turn: float, far: float) -> void:
	hub = player_pos
	swoop_from = boss_pos
	swoop_at = clock
	var away := _safe_dir(player_pos, boss_pos, Vector2.UP)
	# Someone who has got away stays away: the teacher goes round, not after them.
	far = maxf(far, player_pos.distance_to(boss_pos) - 40.0)
	turn *= minf(1.0, 330.0 / far)
	var best := -1.0
	for a: float in [turn, -turn, 0.6 * turn, -0.6 * turn]:
		var spot := (player_pos + away.rotated(a) * far).clamp(LOW, HIGH)
		var good := minf(spot.distance_to(player_pos), far * 0.8) + minf(spot.distance_to(boss_pos), 200.0)
		if good > best + 1.0:
			best = good
			start = spot
			swoop_turn = a
	facing = _safe_dir(start, player_pos, facing)

func _swoop(beat: float) -> Vector2:
	var u := smoothstep(0.0, COMBO_SWOOP, clock - swoop_at)
	if u >= 1.0:
		return _stepping(beat)
	var a := swoop_from - hub
	return (hub + a.normalized().rotated(swoop_turn * u) * lerpf(a.length(), start.distance_to(hub), u)).clamp(LOW, HIGH).lerp(start, u * u * u)

func update_rend_trajectory(boss_pos: Vector2, player_pos: Vector2) -> void:
	start = boss_pos
	origin = boss_pos
	var to_player := player_pos - boss_pos
	var player_dist := to_player.length()
	var aim := facing if facing.length_squared() > 0.01 else Vector2.DOWN
	if player_dist >= REND_AIM_DEADZONE:
		aim = to_player / player_dist
	# Guarantee a minimum dash distance even at point-blank range, and project along the exact ray
	# toward the player so the trajectory NEVER snaps sideways when close or near a wall.
	var desired_dist := clampf(player_dist + REND_OVERSHOOT, REND_MIN_DIST, REND_MAX_DIST)
	var ray_end := RedShift._ray_to_box(boss_pos, aim, desired_dist, REND_LOW, REND_HIGH)
	var ray_dist := boss_pos.distance_to(ray_end)
	if ray_dist >= minf(120.0, player_dist):
		finish = ray_end
	else:
		# Pinned flush against a wall with the player further along that wall: slide along the wall toward player.
		var slide := (boss_pos + aim * desired_dist).clamp(REND_LOW, REND_HIGH)
		finish = slide if boss_pos.distance_to(slide) > ray_dist else ray_end
	facing = _safe_dir(start, finish, aim)

func fire_once(key: StringName) -> bool:
	if events_fired.has(key):
		return false
	events_fired[key] = true
	return true

func step_telegraph(progress: float, boss_pos: Vector2, player_pos: Vector2, player_facing: Vector2) -> void:
	visual_air_height = 0.0
	visual_alpha = 1.0
	match kind:
		&"combo_slash":
			origin = _stepping(0.0)
		&"shadow_step":
			# Stands still for the short warning while red shards whirl round.
			visual_alpha = 1.0
			update_shadow_target(player_pos, player_facing)
		&"afterimage_rend":
			# Continuously track the player during the 2-second telegraph, locking just before launch.
			if progress < 0.94:
				update_rend_trajectory(boss_pos, player_pos)
		&"leap_slam":
			if progress < LEAP_VANISH_PROG:
				var rise := progress / LEAP_VANISH_PROG
				visual_air_height = 980.0 * rise * rise
				visual_alpha = 1.0 - smoothstep(0.65, 1.0, rise)
			else:
				# Completely vanished off the map while the fixed + cross homes on player's feet!
				visual_air_height = 980.0
				visual_alpha = 0.0
			if progress < lock:
				finish = player_pos.clamp(LOW, HIGH)
				facing = _safe_dir(start, finish, Vector2.DOWN)

func advance_active(new_age: float, boss_pos: Vector2, player_pos: Vector2, player_facing: Vector2) -> Dictionary:
	var result := {
		"boss_pos": boss_pos,
		"cue": &"",
		"impact_kind": &"",
		"impact_pos": boss_pos,
		"hit": false,
		"parryable": false,
		"action_offset": 0,
		"power": 1.0,
	}
	age = new_age
	visual_alpha = 1.0
	visual_air_height = 0.0

	match kind:
		&"combo_slash":
			if age < COMBO_BEAT_1_END:
				stage = 1
				result["action_offset"] = 0
				result["boss_pos"] = finish
				origin = result["boss_pos"]
				if fire_once(&"beat1"):
					result["cue"] = &"boss_rush_slice"
					result["impact_kind"] = &"combo_slash"
					result["impact_pos"] = origin
				if _in_arc(player_pos, origin, facing, radius, COMBO_SLASH_HALF_ARC):
					result["hit"] = true
					result["parryable"] = true
			elif age < COMBO_BEAT_2_START:
				# Crisp readable pause + Beat 2 golden preview (locks before the step)
				if fire_once(&"beat2_preview"):
					_circle(boss_pos, player_pos, PI * 0.8, 200.0)
					finish = _lunge(start, player_pos, facing, 120.0)
					result["cue"] = &"dash_step"
				stage = 2
				result["boss_pos"] = _swoop(COMBO_BEAT_2_START)
				origin = result["boss_pos"]
				if age < COMBO_BEAT_2_START - COMBO_LOCK:
					facing = _safe_dir(start, player_pos, facing)
					finish = _lunge(start, player_pos, facing, 120.0)
			elif age < COMBO_BEAT_2_END:
				stage = 3
				result["action_offset"] = 1
				result["boss_pos"] = finish
				origin = result["boss_pos"]
				if fire_once(&"beat2"):
					result["cue"] = &"boss_rush_slice"
					result["impact_kind"] = &"combo_slash"
					result["impact_pos"] = origin
				if _in_arc(player_pos, origin, facing, radius, COMBO_SLASH_HALF_ARC):
					result["hit"] = true
					result["parryable"] = true
			elif age < COMBO_BEAT_3_START:
				# Crisp thrust windup + golden corridor preview (locks before the step)
				if fire_once(&"beat3_windup"):
					_circle(boss_pos, player_pos, PI * 0.55, 330.0)
					finish = _lunge(start, player_pos, facing, 170.0)
					result["cue"] = &"boss_rush_plant"
				stage = 4
				result["boss_pos"] = _swoop(COMBO_BEAT_3_START)
				origin = result["boss_pos"]
				if age < COMBO_BEAT_3_START - COMBO_LOCK:
					facing = _safe_dir(start, player_pos, facing)
					finish = _lunge(start, player_pos, facing, 170.0)
			else:
				stage = 5
				result["action_offset"] = 2
				result["boss_pos"] = finish
				origin = result["boss_pos"]
				if fire_once(&"beat3"):
					result["cue"] = &"boss_rush_drive"
					result["impact_kind"] = &"combo_thrust"
					result["impact_pos"] = origin + facing * 180.0
				if age <= COMBO_BEAT_3_END:
					var tip := origin + facing * COMBO_THRUST_LEN
					if _point_seg_dist(player_pos, start, tip) <= COMBO_THRUST_HALF_W:
						result["hit"] = true
						result["parryable"] = true

		&"shadow_step":
			clock = age
			if beat_index() != cut:
				cut = beat_index()
				start = boss_pos
				radius = full_radius * SHADOW_REACH[cut]
			var q := beat_clock()
			result["action_offset"] = cut
			result["power"] = SHADOW_POWER[cut]
			if q < -SHADOW_OUT[cut]:
				stage = 0
				visual_alpha = 0.0
				origin = boss_pos
				if fire_once(StringName("vanish%d" % cut)):
					result["cue"] = &"pulse" if cut == 0 else &"dash_step"
					result["impact_kind"] = &"shadow_vanish"
					result["impact_pos"] = start
				# A red shadow crosses the floor after the student, then stops where the teacher will be.
				# The second time it is waiting on the side they run to.
				if q < -lead:
					update_shadow_target(player_pos, -player_facing if cut == 1 else player_facing)
					var gone := SHADOW_CUTS[cut - 1] + SHADOW_LINGER if cut > 0 else 0.0
					shadow_spot = start.lerp(finish, smoothstep(gone, SHADOW_CUTS[cut] - lead, age))
				else:
					if fire_once(StringName("mark%d" % cut)):
						if cut > 0:
							update_shadow_target(player_pos, -player_facing if cut == 1 else player_facing)
						result["cue"] = &"boss_error_arm"
					shadow_spot = finish
			else:
				visual_alpha = 1.0
				result["boss_pos"] = finish
				origin = finish
				stage = 1 if q < 0.0 else 2
				if fire_once(StringName("out%d" % cut)):
					result["cue"] = &"boss_rush_plant"
					result["impact_kind"] = &"shadow_appear"
					result["impact_pos"] = finish
				if q >= 0.0:
					if fire_once(StringName("cut%d" % cut)):
						result["cue"] = &"boss_rush_slice"
						result["impact_kind"] = &"shadow_step" if cut == SHADOW_CUTS.size() - 1 else &"combo_slash"
						result["impact_pos"] = finish
					if q <= SHADOW_HIT and _in_arc(player_pos, finish, facing, radius, SHADOW_HALF_ARC):
						result["hit"] = true

		&"afterimage_rend":
			if age <= REND_DASH_TIME:
				stage = 1
				var dash_t := smoothstep(0.0, REND_DASH_TIME, age)
				var pos := start.lerp(finish, dash_t)
				result["boss_pos"] = pos
				origin = pos
				if fire_once(&"rend_dash"):
					result["cue"] = &"boss_rush_drive"
					result["impact_kind"] = &"rend_launch"
					result["impact_pos"] = start
				if _point_seg_dist(player_pos, boss_pos, pos) <= REND_DIRECT_HALF_W:
					result["hit"] = true
					result["parryable"] = true
					result["action_offset"] = 0
			elif age < REND_DETONATE_TIME:
				stage = 2
				result["boss_pos"] = finish
				origin = finish
				if fire_once(&"rend_plant"):
					result["cue"] = &"boss_rush_plant"
					result["impact_kind"] = &"rend_land"
					result["impact_pos"] = finish
			else:
				stage = 3
				result["boss_pos"] = finish
				origin = finish
				if fire_once(&"rend_blast"):
					result["cue"] = &"boss_cross_ignite"
					result["impact_kind"] = &"afterimage_rend"
					result["impact_pos"] = start.lerp(finish, 0.5)
				if age <= REND_DETONATE_END and _point_seg_dist(player_pos, start, finish) <= REND_BLAST_HALF_W:
					result["hit"] = true
					result["action_offset"] = 1

		&"leap_slam":
			if age < LEAP_LAND_TIME:
				stage = 1
				active_wave_index = 0
				var drop_t := age / LEAP_LAND_TIME
				result["boss_pos"] = finish
				origin = finish
				visual_alpha = 1.0
				visual_air_height = 760.0 * (1.0 - drop_t * drop_t)
			else:
				result["boss_pos"] = finish
				origin = finish
				visual_alpha = 1.0
				visual_air_height = 0.0
				if fire_once(&"leap_land"):
					result["cue"] = &"boss_data_land"
					result["impact_kind"] = &"leap_land"
					result["impact_pos"] = finish
				if age <= LEAP_LAND_TIME + 0.16 and player_pos.distance_squared_to(finish) <= radius * radius:
					result["hit"] = true
					result["action_offset"] = 0
				if waves > 0 and age >= LEAP_WAVE_1_START and age < LEAP_WAVE_2_START:
					stage = 3
					active_wave_index = 1
					if fire_once(&"leap_wave_1"):
						result["cue"] = &"boss_cross_ignite"
						result["impact_kind"] = &"leap_wave"
						result["impact_pos"] = finish
					if age <= LEAP_WAVE_1_END and _check_wave_hit(player_pos, 1, age - LEAP_WAVE_1_START, LEAP_WAVE_HALF_W):
						result["hit"] = true
						result["action_offset"] = 1
				elif waves > 1 and age >= LEAP_WAVE_2_START and age < LEAP_WAVE_3_START:
					stage = 4
					active_wave_index = 2
					if fire_once(&"leap_wave_2"):
						result["cue"] = &"boss_cross_ignite"
						result["impact_kind"] = &"leap_wave"
						result["impact_pos"] = finish
					if age <= LEAP_WAVE_2_END and _check_wave_hit(player_pos, 2, age - LEAP_WAVE_2_START, LEAP_WAVE_HALF_W):
						result["hit"] = true
						result["action_offset"] = 2
				elif waves > 2 and age >= LEAP_WAVE_3_START:
					stage = 5
					active_wave_index = 3
					if fire_once(&"leap_wave_3"):
						result["cue"] = &"boss_mic_impact"
						result["impact_kind"] = &"leap_wave_final"
						result["impact_pos"] = finish
					if age <= LEAP_WAVE_3_END and _check_wave_hit(player_pos, 3, age - LEAP_WAVE_3_START, LEAP_WAVE_3_HALF_W):
						result["hit"] = true
						result["action_offset"] = 3
				else:
					stage = 2
					active_wave_index = 0

	return result

func _stepping(beat: float) -> Vector2:
	return start.lerp(finish, smoothstep(-COMBO_STEP, 0.0, clock - beat))

## The cut being wound up or just made.
func beat_index() -> int:
	if kind == &"shadow_step":
		for i in SHADOW_CUTS.size():
			if clock < SHADOW_CUTS[i] + SHADOW_LINGER:
				return i
		return SHADOW_CUTS.size() - 1
	for i in COMBO_BEATS.size():
		if clock < COMBO_BEATS[i] + 0.24:
			return i
	return COMBO_BEATS.size() - 1

## Seconds to (negative) or since the blow being drawn.
func beat_clock() -> float:
	return clock - (SHADOW_CUTS if kind == &"shadow_step" else COMBO_BEATS)[beat_index()]

## 0 to 1 while the blade goes round; it is halfway, over the student, on the beat.
func swing() -> float:
	var early := SHADOW_SWING if kind == &"shadow_step" else COMBO_SWING
	return smoothstep(-early, early, beat_clock())

## The red it leaves runs the whole way round.
func trail_angle() -> float:
	var half := SHADOW_HALF_ARC if kind == &"shadow_step" else COMBO_SLASH_HALF_ARC
	return facing.angle() + half * _turn() * lerpf(-1.0, 1.0, swing())

func _turn() -> float:
	return -1.0 if kind == &"combo_slash" and beat_index() == 1 else 1.0

## The blade itself stops a little past the student, where the arm still holds it.
func blade_angle() -> float:
	var way := facing.angle()
	var half := SHADOW_HALF_ARC if kind == &"shadow_step" else COMBO_SLASH_HALF_ARC
	var u := swing()
	var out := way + _turn() * (lerpf(-half - WIND, 0.0, u * 2.0) if u < 0.5 else lerpf(0.0, PAST, u * 2.0 - 1.0))
	if kind == &"shadow_step":
		return out
	var i := beat_index()
	var ready := smoothstep(-0.52, -0.28, beat_clock())
	if i == 0:
		return out if ready >= 1.0 else lerp_angle(PI * 0.5, out, ready)
	if i == 1:
		return lerpf(way + PAST, out, ready)
	return way - PAST * (1.0 - ready)

## The hand on the side the cut starts from. The way back starts where the first cut ended, so
## the other hand takes the blade there; the thrust comes from the first hand again.
func hand_right(i: int = beat_index()) -> bool:
	if kind == &"shadow_step":
		return facing.rotated(-SHADOW_HALF_ARC).x >= -0.01
	return (facing.rotated(-COMBO_SLASH_HALF_ARC).x >= -0.01) != (i == 1)

## Where the point of the blade is, given the hand holding it. During a cut it reaches out over the floor.
func blade_tip(grip: Vector2) -> Vector2:
	var way := Vector2.from_angle(blade_angle())
	var q := beat_clock()
	if kind == &"combo_slash" and beat_index() == 2:
		var far := finish + facing * COMBO_THRUST_LEN
		return (grip + way * BLADE).lerp(far, smoothstep(-0.05, 0.02, q) * (1.0 - smoothstep(0.18, 0.24, q)))
	var target := origin + way * radius * 0.92
	var most := grip + grip.direction_to(target) * minf(BLADE_REACH, grip.distance_to(target))
	return (grip + way * BLADE).lerp(most, smoothstep(-0.12, -0.03, q) * (1.0 - smoothstep(0.12, 0.22, q)))

## The student can wait for the mark: nothing in the ambush moves after it.
func marked() -> bool:
	return kind == &"shadow_step" and stage == 0 and events_fired.has(StringName("mark%d" % cut))

## Exact active-slash contact check for Wild Mode direct combo parrying.
func can_parry_combo(player_pos: Vector2, margin: float = 16.0) -> bool:
	if kind != &"combo_slash":
		return false
	if stage in [1, 3]:
		return _in_arc(player_pos, origin, facing, radius + margin, COMBO_SLASH_HALF_ARC + 0.14)
	if stage == 5 and age <= COMBO_BEAT_3_END:
		var tip := origin + facing * COMBO_THRUST_LEN
		return _point_seg_dist(player_pos, start, tip) <= COMBO_THRUST_HALF_W + margin
	return false

## Seconds until the next golden blow reaches someone standing at foot. wait is what is left of
## the warning, now the seconds since it ended.
func contact_time(foot: Vector2, wait: float, now: float) -> float:
	if kind == &"afterimage_rend":
		if now > REND_DASH_TIME:
			return INF
		var along := (foot - start).dot(start.direction_to(finish))
		var length := maxf(1.0, start.distance_to(finish))
		if _point_seg_dist(foot, start, finish) > REND_DIRECT_HALF_W or along < 0.0:
			return INF
		# smoothstep run backwards.
		var u := clampf(along / length, 0.0, 1.0)
		var t := 0.5 - sin(asin(1.0 - 2.0 * u) / 3.0)
		return maxf(0.0, wait + t * REND_DASH_TIME - now)
	if kind != &"combo_slash":
		return INF
	for beat: Array in [[0.0, 1], [COMBO_BEAT_2_START, 3], [COMBO_BEAT_3_START, 5]]:
		var due: float = wait + beat[0] - now
		if due < 0.0:
			continue
		if int(beat[1]) == 5:
			return due if _point_seg_dist(foot, start, finish + facing * COMBO_THRUST_LEN) <= COMBO_THRUST_HALF_W else INF
		return due if _in_arc(foot, finish, facing, radius, COMBO_SLASH_HALF_ARC) else INF
	return INF

func _check_wave_hit(player_pos: Vector2, wave_idx: int, local_age: float, half_w: float) -> bool:
	var wave_reach := LEAP_WAVE_LEN * smoothstep(0.0, 0.20, local_age)
	for dir in get_cross_dirs_for_wave(wave_idx):
		if _point_seg_dist(player_pos, finish, finish + dir * wave_reach) <= half_w:
			return true
	return false

func get_cross_dirs_for_wave(_wave_idx: int) -> Array[Vector2]:
	return [
		Vector2.RIGHT,
		Vector2.DOWN,
		Vector2.LEFT,
		Vector2.UP,
	]

func get_cross_dirs() -> Array[Vector2]:
	if waves == 0:
		return []
	return get_cross_dirs_for_wave(1)

static func arc_polygon(center: Vector2, dir: Vector2, r: float, half_arc: float) -> PackedVector2Array:
	var pts := PackedVector2Array([center])
	var steps := 36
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
