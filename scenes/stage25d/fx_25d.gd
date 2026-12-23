extends Node
## Presentation-only effects for the 2.5D view: light flashes, sparks, smoke, camera kicks,
## screen flashes and character tints, all driven by fight signals. It never writes to
## gameplay state, so rules and tests are unaffected.

const SPARK_SHADER := preload("res://scenes/stage25d/spark.gdshader")
const SMOKE_SHADER := preload("res://scenes/stage25d/smoke.gdshader")
const S := 0.01
const View := preload("res://scenes/stage25d/view_25d.gd")
const HEIGHT_ON_SCREEN := View.HEIGHT
const SHEAR := View.SHEAR

const RED := Color(1.0, 0.13, 0.2)
const HOT := Color(1.0, 0.55, 0.45)
const ORANGE := Color("ff8f3a")
const GOLD := Color(1.0, 0.78, 0.3)
const VIOLET := Color(0.7, 0.42, 1.0)
const MINT := Color(0.3, 1.0, 0.85)
const WHITE := Color(1.0, 0.96, 0.92)
const CYAN := Color("8ff0ff")
const ROOM := Rect2(-430.0, 226.0, 2780.0, 1400.0)

var stage: Node
var arena: Node2D
var boss: BossController
var player: PlayerController
var root: Node3D
var pool: Array[Dictionary] = []
var sparks: Array[GPUParticles3D] = []
var heavy: Array[GPUParticles3D] = []
var smokes: Array[GPUParticles3D] = []
var spark_i := 0
var heavy_i := 0
var smoke_i := 0
var beam_lights: Array[OmniLight3D] = []
var eye_light: OmniLight3D
var hand_light: OmniLight3D
var boss_fade := 1.0
var call_framed := false
var storm_tone := 0.0
var wall_hit: GPUParticles3D
var motes: GPUParticles3D
const FLASH_BUDGET := 3
var flash := 0.0
var flash_log: Array[float] = []
## "섬광 줄이기" in the settings.
var calm := false
var ripple := 0.05
var danger := 0.0
var dim := 0.0
var boss_red := 0.0
var player_red := 0.0
var player_white := 0.0
var player_heal := 0.0
var boss_white := 0.0
var beam_was_active := false
var intro_seen := -1.0
var domain_seen := -1.0
var core_light: OmniLight3D
var finale_seen := -1.0
var ember_clock := 0.0
var ring_lights: Array[OmniLight3D] = []

func setup(owner_stage: Node, view: SubViewport) -> void:
	stage = owner_stage
	arena = stage.arena
	boss = arena.boss
	player = arena.player
	root = Node3D.new()
	root.name = "FX"
	view.add_child(root)
	for i in 14:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_attenuation = 1.3
		l.visible = false
		root.add_child(l)
		pool.append({"light": l, "life": 0.0, "max": 1.0, "energy": 0.0})
	for i in 8:
		sparks.append(_burst_emitter(28, 0.42, 5.5, 9.0, 0.045, false))
	for i in 4:
		heavy.append(_burst_emitter(64, 0.7, 9.0, 7.0, 0.06, false))
	for i in 6:
		smokes.append(_burst_emitter(14, 1.3, 0.9, -0.6, 0.32, true))
	for i in 6:
		var b := OmniLight3D.new()
		b.light_color = RED
		b.omni_range = 2.6
		b.omni_attenuation = 1.2
		b.visible = false
		root.add_child(b)
		beam_lights.append(b)
	hand_light = OmniLight3D.new()
	hand_light.omni_range = 3.6
	hand_light.visible = false
	add_child(hand_light)
	eye_light = OmniLight3D.new()
	eye_light.light_color = RED
	eye_light.omni_range = 3.4
	eye_light.visible = false
	root.add_child(eye_light)
	wall_hit = _burst_emitter(40, 0.35, 6.5, 10.0, 0.045, false)
	wall_hit.one_shot = false
	wall_hit.explosiveness = 0.0
	motes = _mote_emitter()
	core_light = OmniLight3D.new()
	core_light.light_color = Color(1.0, 0.1, 0.3)
	core_light.visible = false
	core_light.shadow_enabled = true
	root.add_child(core_light)
	for i in 10:
		var r := OmniLight3D.new()
		r.light_color = Color(1.0, 0.25, 0.4)
		r.omni_range = 2.4
		r.visible = false
		root.add_child(r)
		ring_lights.append(r)
	_prewarm()
	boss.state_changed.connect(_on_boss_state)
	boss.attack_sound.connect(_on_attack_cue)
	boss.cut_started.connect(_on_cut)
	boss.melee_impact.connect(_on_melee_impact)
	boss.damaged.connect(_on_boss_damaged)
	boss.reflected_hit.connect(_on_reflected)
	boss.fix_applied.connect(_on_fix)
	player.damaged.connect(_on_player_damaged)
	player.adrenaline_activated.connect(_on_adrenaline_activated)
	arena.heavy_slam_resolved.connect(_on_heavy_slam_resolved)
	player.parry_succeeded.connect(_on_parry)
	player.knocked_down.connect(_on_knocked_down)
	player.healed.connect(_on_healed)
	player.skidded.connect(func(p: Vector2): puff(stage.to_3d(p, 0.04), 0.3))
	player.slammed.connect(func(p: Vector2): kick(0.3); puff(stage.to_3d(p, 0.1), 0.6))
	player.hit_floor.connect(_on_hit_floor)
	player.got_up.connect(func(p: Vector2): puff(stage.to_3d(p, 0.04), 0.25))

## Fire every emitter once out of sight so particle shaders compile during loading,
## not on the first hit.
func _prewarm() -> void:
	var hidden := Vector3(0, -20, 0)
	for p in sparks + heavy + smokes + [wall_hit, motes]:
		p.position = hidden
		p.restart()
	wall_hit.emitting = false
	motes.emitting = false

## Render-space direction for a room-space one (the room is drawn sheared, see stage_25d.gd).
func up3(v: Vector3) -> Vector3:
	return (SHEAR * v).normalized()

## A 3D point that is drawn at screen point `q` and stands above the floor row `ground_y`.
func at(q: Vector2, ground_y: float) -> Vector3:
	var h := maxf(0.0, (ground_y - q.y) * S / HEIGHT_ON_SCREEN)
	return stage.to_3d(Vector2(q.x, ground_y), h)

func _gradient(stops: Array) -> GradientTexture1D:
	var g := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for stop in stops:
		offsets.append(stop[0])
		colors.append(stop[1])
	g.offsets = offsets
	g.colors = colors
	var t := GradientTexture1D.new()
	t.gradient = g
	return t

func _burst_emitter(amount: int, life: float, speed: float, gravity: float, size: float, soft: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 6, 8))
	var pm := ParticleProcessMaterial.new()
	pm.direction = up3(Vector3.UP)
	pm.spread = 180.0
	pm.initial_velocity_min = speed * 0.35
	pm.initial_velocity_max = speed
	pm.gravity = SHEAR * Vector3(0, -gravity, 0)
	pm.damping_min = 1.5 if not soft else 0.4
	pm.damping_max = 4.0 if not soft else 0.8
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	if soft:
		var curve := CurveTexture.new()
		var c := Curve.new()
		c.add_point(Vector2(0, 0.4))
		c.add_point(Vector2(1, 1.6))
		curve.curve = c
		pm.scale_curve = curve
		pm.color_ramp = _gradient([[0.0, Color(0.16, 0.17, 0.24, 0.0)], [0.12, Color(0.16, 0.17, 0.24, 0.75)], [1.0, Color(0.1, 0.1, 0.16, 0.0)]])
	else:
		pm.color_ramp = _gradient([[0.0, Color(1, 1, 1, 1)], [0.35, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = SMOKE_SHADER if soft else SPARK_SHADER
	q.material = m
	p.draw_pass_1 = q
	root.add_child(p)
	return p

func _mote_emitter() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 48
	p.lifetime = 0.55
	p.emitting = false
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 5, 6))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	pm.emission_sphere_radius = 1.3
	pm.radial_accel_min = -9.0
	pm.radial_accel_max = -6.0
	pm.tangential_accel_min = 2.0
	pm.tangential_accel_max = 4.0
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	pm.color_ramp = _gradient([[0.0, Color(1, 0.2, 0.3, 0.0)], [0.3, Color(1, 0.25, 0.35, 1.0)], [1.0, Color(1, 0.9, 0.9, 1.0)]])
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := ShaderMaterial.new()
	m.shader = SPARK_SHADER
	q.material = m
	p.draw_pass_1 = q
	root.add_child(p)
	return p

func light(pos: Vector3, color: Color, energy: float, reach: float, life: float) -> void:
	var best: Dictionary = pool[0]
	for slot in pool:
		if slot.life <= 0.0:
			best = slot
			break
		if slot.life < best.life:
			best = slot
	var l: OmniLight3D = best.light
	l.position = pos
	l.light_color = color
	# Wild mode: wider and longer rather than much brighter, so lit rooms do not strobe.
	var more: float = 1.25 if arena.wild() else 1.0
	l.omni_range = reach * more
	l.visible = true
	best.life = life * more
	best.max = life * more
	# The white room is lit already: full gold would hide both fighters at every parry.
	if boss.phase == 2 and color == GOLD:
		energy *= 0.4
	best.energy = energy * more

func burst(pos: Vector3, color: Color, big: bool = false, up: Vector3 = Vector3.UP, spread: float = 180.0) -> void:
	var list := heavy if big else sparks
	var p: GPUParticles3D
	if big:
		p = list[heavy_i % list.size()]
		heavy_i += 1
	else:
		p = list[spark_i % list.size()]
		spark_i += 1
	p.position = pos
	p.draw_pass_1.material.set_shader_parameter("boost", 3.2)
	var pm: ParticleProcessMaterial = p.process_material
	pm.direction = up3(up)
	pm.spread = spread
	pm.color = color
	p.restart()
	# Wild mode: small sparks bring a big shower with them.
	if not big and arena.wild():
		burst(pos, color.lerp(HOT, 0.35), true, up, spread)

func puff(pos: Vector3, count_scale: float = 1.0) -> void:
	var p := smokes[smoke_i % smokes.size()]
	smoke_i += 1
	p.position = pos
	p.amount_ratio = clampf(count_scale, 0.1, 1.0)
	p.restart()

func kick(amount: float) -> void:
	stage.kick(amount * (1.35 if arena.wild() else 1.0) * (0.5 if calm else 1.0))

## Every full-screen flash goes through here. At most FLASH_BUDGET start within any second
## (WCAG 2.3.1); the last one is kept for the big moments. Returns whether it was shown.
## Only the big moments (white > 0: FIX, the domain wave, the kill) get full white frames.
func screen_flash(amount: float, white: int = 0) -> bool:
	var now: float = stage.time
	while not flash_log.is_empty() and now - flash_log[0] >= 1.0:
		flash_log.remove_at(0)
	# Two calls for one event are one flash.
	var same := not flash_log.is_empty() and now - flash_log[-1] < 0.05
	if not same:
		if flash_log.size() >= (FLASH_BUDGET if white > 0 else FLASH_BUDGET - 1):
			return false
		flash_log.append(now)
	flash = maxf(flash, amount * (0.3 if calm else 1.0))
	if white > 0 and not calm:
		stage.cut_flash(white)
	return true

## The kill: everything stops on a white frame, then the stamp lands (arena ending clock).
func final_blow() -> void:
	screen_flash(0.5, 2)
	kick(1.2)
	var pos := at(boss.get_body_center(), boss.position.y)
	light(pos, WHITE, 1.6, 8.0, 0.7)
	for i in 5:
		puff(stage.to_3d(boss.position + Vector2.from_angle(i * TAU / 5.0) * 70.0, 0.1), 0.8)
	boss_white = 1.0

## Glitch step: a red smear left behind, a cyan spark where the teacher lands.
func blink(from: Vector2) -> void:
	for p: Vector2 in [from, boss.position]:
		puff(stage.to_3d(p, 0.1), 0.9)
		burst(at(p + Vector2(0, -80), p.y), RED if p == from else MINT, p != from)
		light(at(p + Vector2(0, -80), p.y), RED if p == from else MINT, 7.0, 4.0, 0.35)
	boss_white = 1.0

## The third blow of a string: gold sparks through the teacher, dust driven along the cut.
func heavy_strike(dir: Vector2) -> void:
	var contact := boss.get_body_center().move_toward(player.get_body_center(), 48.0)
	var pos := at(contact, boss.position.y)
	var way := Vector3(dir.x, 0.35, dir.y)
	burst(pos, GOLD, true, way, 38.0)
	burst(pos, WHITE, true, way, 60.0)
	light(pos, GOLD, 8.0, 4.5, 0.32)
	kick(0.62)
	boss_white = 1.0
	for i in 3:
		puff(stage.to_3d(boss.position + dir * (50.0 + i * 34.0), 0.1), 0.45 + 0.1 * i)

## Lightning: the room jumps out of the dark around the place it hits.
func thunder(at_floor: Vector2) -> void:
	screen_flash(0.34)
	light(stage.to_3d(at_floor, 0.8), Color("a9dcff"), 7.0, 9.0, 0.4)
	burst(stage.to_3d(at_floor, 0.2), WHITE, true, Vector3.UP, 80.0)
	kick(0.7)

## A strike of the last question landing.
func _exam_strike(kind: StringName) -> void:
	kick(0.45 if kind in [&"bolt", &"chain"] else 0.8)
	if boss.exam == null:
		return
	for m in boss.exam.marks:
		if not m.fresh or m.kind != kind:
			continue
		for p: Vector2 in m.points:
			light(stage.to_3d(p, 0.7), Color("a9dcff"), 5.0, 5.0, 0.35)
			burst(stage.to_3d(p, 0.05), WHITE, true, Vector3.UP, 70.0)
			puff(stage.to_3d(p, 0.1), 0.6)
		for lane: Rect2 in m.lanes:
			var q := lane.get_center()
			light(stage.to_3d(q, 0.5), RED, 2.5, 4.0, 0.35)
			burst(stage.to_3d(q, 0.05), HOT, false, Vector3.UP, 60.0)
		for way: Vector2 in m.ways:
			var q: Vector2 = m.from + way * minf(_beam_end(m.from, way), 520.0)
			light(stage.to_3d(q, 0.4), RED, 2.5, 3.5, 0.3)
			burst(stage.to_3d(q, 0.1), HOT, false, Vector3.UP, 60.0)

## The storm's dusk stays for the white key and the last blow, and goes with the room.
func _dusk() -> float:
	if arena.storm_age >= 0.0:
		return smoothstep(0.0, 0.55, arena.storm_age)
	if boss.phase != 2 or not boss.final_fix():
		return 0.0
	var won: bool = arena.session.state == GameSession.State.VICTORY
	return 1.0 if boss.state in [BossController.State.FIX, BossController.State.IDLE, BossController.State.STUNNED] or (won and arena.ending_age < Finale.SHATTER) else 0.0

## The last question: the room goes red around the teacher.
func last_stand() -> void:
	screen_flash(0.3)
	kick(1.2)
	danger = 1.0
	boss_red = 1.0
	var pos := at(boss.get_body_center(), boss.position.y)
	burst(pos, RED, true)
	burst(pos, WHITE, true)
	light(pos, RED, 14.0, 9.0, 1.2)
	for i in 5:
		puff(stage.to_3d(boss.position + Vector2.from_angle(i * TAU / 5.0) * 90.0, 0.1), 0.7)

func _on_boss_state(new_state: int, _name: String, _hint: String) -> void:
	var id := boss.current_pattern.pattern_id if boss.current_pattern else &""
	if id == &"glasses_beam":
		var eyes := at(boss.get_glasses_pos(), boss.position.y)
		if new_state == BossController.State.ACTIVE:
			screen_flash(0.32)
			kick(0.75)
			burst(eyes, HOT, true)
			light(eyes, WHITE, 9.0, 6.0, 0.18)
		elif new_state == BossController.State.RECOVER:
			for i in 3:
				puff(eyes + SHEAR * Vector3(randf_range(-0.2, 0.2), 0.1 * i, 0.0), 0.6)
	if new_state == BossController.State.STUNNED and not (boss.current_pattern and boss.current_pattern.pattern_id == &"red_compile"):
		burst(at(boss.get_body_center(), boss.position.y), GOLD, true)
		light(at(boss.get_body_center(), boss.position.y), GOLD, 6.0, 4.0, 0.45)

func _on_attack_cue(cue: StringName) -> void:
	var foot := boss.position
	match cue:
		&"boss_exam_bolt": _exam_strike(&"bolt")
		&"boss_exam_lanes": _exam_strike(&"lanes")
		&"boss_exam_beam": _exam_strike(&"beam")
		&"boss_exam_chain": _exam_strike(&"chain")
		&"thunder":
			if boss.exam != null:
				for m in boss.exam.marks:
					if m.fresh and m.kind == &"sky":
						for p: Vector2 in m.points:
							thunder(p)
		&"boss_rush_plant":
			puff(stage.to_3d(foot, 0.1), 0.8)
			burst(stage.to_3d(foot, 0.05), Color(1, 0.4, 0.45), false, Vector3.UP, 70.0)
			kick(0.25)
		&"boss_mic_impact":
			kick(0.7)
			screen_flash(0.12)
			light(stage.to_3d(foot, 0.4), Color(1, 0.3, 0.5), 8.0, 7.0, 0.4)
			burst(stage.to_3d(foot, 0.1), Color(1, 0.5, 0.7), true, Vector3.UP, 85.0)
			for i in 4:
				puff(stage.to_3d(foot + Vector2.from_angle(i * TAU / 4.0) * 90.0, 0.1), 0.5)
		&"boss_data_land":
			kick(1.1)
			for i in boss.drop_points.size():
				var p := boss.drop_points[i]
				light(stage.to_3d(p, 0.6), Color(1, 0.4, 0.2), 5.0, 3.6, 0.55)
				burst(stage.to_3d(p, 0.05), HOT, i < 3, Vector3.UP, 65.0)
				puff(stage.to_3d(p, 0.1), 0.9)
		&"boss_lens_launch":
			# The way back of the AI room's double sweep.
			kick(0.75)
			burst(at(boss.get_glasses_pos(), foot.y), HOT, true)
			light(at(boss.get_glasses_pos(), foot.y), WHITE, 7.0, 5.0, 0.18)
		&"boss_cross_ignite":
			kick(0.6)
			screen_flash(0.18)
			_cross_blast()
		&"boss_error_ignite":
			kick(0.3 if boss.phase == 1 else 0.6)
			if boss.phase == 2:
				for z in boss.error_zones:
					if z["timer"] >= z["telegraph"] and z["timer"] < z["telegraph"] + 0.05:
						var c := Vector2.ZERO
						for r: Rect2 in z["rects"]:
							c += r.get_center() / z["rects"].size()
						burst(stage.to_3d(c, 0.05), HOT, true, Vector3.UP, 75.0)
						light(stage.to_3d(c, 0.6), RED, 5.0, 4.0, 0.35)
			for z in boss.error_zones if boss.phase == 1 else []:
				for r: Rect2 in z["rects"]:
					light(stage.to_3d(r.get_center(), 0.5), RED, 3.0, 2.4, 0.3)
					break
		&"boss_gold_launch":
			light(at(boss.get_body_center(), foot.y), GOLD, 5.0, 4.0, 0.3)
			burst(at(boss.get_body_center(), foot.y), GOLD, false)
		&"boss_compile_shot":
			kick(0.2)
			light(at(boss.get_body_center(), foot.y), RED, 4.0, 3.5, 0.2)
		&"boss_reflect_arrival":
			kick(0.8)
			screen_flash(0.2)
			burst(at(boss.get_body_center(), foot.y), GOLD, true)
			light(at(boss.get_body_center(), foot.y), GOLD, 9.0, 5.0, 0.5)
			boss_white = 1.0

## 교차 삭제: a star at the crossing, then lights and sparks strung along all four arms.
func _cross_blast() -> void:
	# The melee blasts borrow this sound; they have no lanes.
	if boss.cross_lanes.size() < 2:
		return
	var mid := CrossFX.crossing(boss.cross_lanes)
	kick(0.85)
	burst(stage.to_3d(mid, 0.1), WHITE, true, Vector3.UP, 75.0)
	burst(stage.to_3d(mid, 0.1), HOT, true, Vector3.UP, 85.0)
	light(stage.to_3d(mid, 0.7), HOT, 5.0, 4.5, 0.45)
	for arm: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		for i in 2:
			var p := mid + arm * (300.0 + i * 340.0)
			if not ROOM.has_point(p):
				continue
			light(stage.to_3d(p, 0.5), RED, 3.0, 3.4, 0.5)
			burst(stage.to_3d(p, 0.08), HOT if i == 0 else Color(1, 0.6, 0.35), false, Vector3.UP, 50.0)
			puff(stage.to_3d(p, 0.08), 0.35)

func _on_cut() -> void:
	if boss.rush == null:
		return
	var p := boss.rush.finish
	kick(0.9)
	screen_flash(0.16)
	light(stage.to_3d(p, 0.55), Color(1, 0.2, 0.3), 9.5, 6.5, 0.38)
	burst(stage.to_3d(p, 0.35), HOT, true, Vector3.UP, 140.0)
	for i in 4:
		puff(stage.to_3d(p + Vector2.from_angle(i * TAU / 4.0) * 110.0, 0.1), 0.55)

func _on_melee_impact(world_pos: Vector2, kind: StringName) -> void:
	match kind:
		&"melee_parry":
			kick(1.3)
			screen_flash(0.28)
			light(stage.to_3d(world_pos, 0.6), GOLD, 10.5, 6.5, 0.48)
			burst(stage.to_3d(world_pos, 0.45), GOLD, true)
			boss_white = 1.0
		&"combo_slash", &"combo_thrust":
			kick(0.75 if kind == &"combo_thrust" else 0.55)
			screen_flash(0.10 if kind == &"combo_thrust" else 0.05)
			light(stage.to_3d(world_pos, 0.5), GOLD, 7.5, 5.2, 0.26)
			burst(stage.to_3d(world_pos, 0.35), GOLD, kind == &"combo_thrust", Vector3.UP, 110.0)
		&"shadow_vanish":
			kick(0.45)
			light(stage.to_3d(world_pos, 0.4), RED, 5.5, 4.0, 0.25)
			burst(stage.to_3d(world_pos, 0.35), RED, false, Vector3.UP, 150.0)
		&"shadow_appear":
			kick(0.85)
			screen_flash(0.14)
			light(stage.to_3d(world_pos, 0.55), RED, 8.5, 5.8, 0.32)
			puff(stage.to_3d(world_pos, 0.1), 0.75)
		&"shadow_step":
			kick(1.35)
			screen_flash(0.20)
			light(stage.to_3d(world_pos, 0.55), Color(1, 0.18, 0.32), 10.0, 7.0, 0.40)
			burst(stage.to_3d(world_pos, 0.4), HOT, true, Vector3.UP, 160.0)
		&"rend_launch":
			kick(0.85)
			light(stage.to_3d(world_pos, 0.45), HOT, 8.0, 5.5, 0.26)
			puff(stage.to_3d(world_pos, 0.1), 0.7)
		&"rend_land":
			kick(0.95)
			light(stage.to_3d(world_pos, 0.4), RED, 7.0, 5.0, 0.28)
			puff(stage.to_3d(world_pos, 0.1), 0.8)
		&"afterimage_rend":
			kick(1.55)
			screen_flash(0.26)
			if boss.melee != null:
				for i in 5:
					var pt := boss.melee.start.lerp(boss.melee.finish, float(i) / 4.0)
					light(stage.to_3d(pt, 0.55), RED, 8.5, 5.5, 0.42)
					burst(stage.to_3d(pt, 0.3), HOT, i == 2, Vector3.UP, 130.0)
			else:
				light(stage.to_3d(world_pos, 0.55), RED, 9.5, 6.5, 0.42)
				burst(stage.to_3d(world_pos, 0.35), HOT, true, Vector3.UP, 140.0)
		&"leap_land":
			kick(2.0)
			screen_flash(0.28)
			light(stage.to_3d(world_pos, 0.5), HOT, 11.5, 8.0, 0.48)
			burst(stage.to_3d(world_pos, 0.25), HOT, true, Vector3.UP, 160.0)
			burst(stage.to_3d(world_pos, 0.25), WHITE, true, Vector3.UP, 90.0)
			for i in 3 if arena.wild() else 6:
				puff(stage.to_3d(world_pos + Vector2.from_angle(i * TAU / (3.0 if arena.wild() else 6.0)) * 145.0, 0.1), 0.9)
		&"leap_wave", &"leap_wave_final":
			var is_final := kind == &"leap_wave_final"
			kick(1.6 if is_final else 1.2)
			# Three waves in a second (wild mode): only the last one lights the whole picture.
			if is_final or boss.melee == null:
				screen_flash(0.20)
			light(stage.to_3d(world_pos, 0.6), GOLD if is_final else RED, 10.0 if is_final else 8.0, 7.0, 0.38)
			burst(stage.to_3d(world_pos, 0.3), GOLD if is_final else HOT, true, Vector3.UP, 140.0)
			# The wild mode has lightning of its own; more lights on top cost frames and hide the floor.
			if boss.melee != null and not arena.wild():
				var w_idx := maxi(1, boss.melee.active_wave_index)
				for dir in boss.melee.get_cross_dirs_for_wave(w_idx):
					var p_mid := world_pos + dir * 320.0
					light(stage.to_3d(p_mid, 0.45), RED, 6.5, 4.5, 0.30)
					puff(stage.to_3d(p_mid, 0.08), 0.5)
		_:
			kick(0.75)
			light(stage.to_3d(world_pos, 0.55), Color(1, 0.22, 0.34), 8.5, 6.0, 0.32)
			burst(stage.to_3d(world_pos, 0.35), HOT, true, Vector3.UP, 130.0)

func _on_boss_damaged(amount: int, _id: int) -> void:
	var contact := boss.get_body_center().move_toward(player.get_body_center(), 48.0)
	var pos := at(contact, boss.position.y)
	boss_white = 1.0
	var big := amount >= 100
	burst(pos, WHITE if not big else MINT, big)
	light(pos, CYAN if not big else MINT, 3.5 if not big else 8.0, 2.6 if not big else 5.0, 0.16 if not big else 0.4)
	kick(0.18 if not big else 0.7)

func _on_reflected() -> void:
	pass

func _on_fix(from: Vector2, _amount: int) -> void:
	# Light and dust, no sparkles: the picture belongs to the light that runs (Surge).
	var last := boss.state == BossController.State.DEFEATED
	var tone := WHITE if last else MINT
	screen_flash(0.45 if last else 0.3, 1)
	kick(1.6 if last else 1.1)
	light(stage.to_3d(from, 0.5), tone, 1.6 if last else 9.0, 6.0, 0.5)
	light(at(boss.get_body_center(), boss.position.y), tone, 1.8 if last else 8.0, 8.0 if last else 6.0, 1.0 if last else 0.7)
	for i in 6 if last else 4:
		puff(stage.to_3d(boss.position + Vector2.from_angle(i * TAU / (6.0 if last else 4.0) + 0.4) * 80.0, 0.1), 0.9 if last else 0.65)
	boss_white = 1.0

## Healing reads at a glance: a mint flash on the body, a light, and sparkles rising.
func _on_healed(_amount: int, _previous: int) -> void:
	var pos := at(player.get_body_center(), player.position.y)
	player_heal = 1.0
	if arena.burst_left > 0.0:
		return # healed by a FIX, which has its own light
	light(pos, MINT, 7.0, 4.0, 0.7)
	burst(pos, MINT, true, Vector3.UP, 35.0)
	burst(stage.to_3d(player.position, 0.05), Color(0.75, 1.0, 0.92), false, Vector3.UP, 20.0)

func _on_player_damaged(_amount: int, _id: int) -> void:
	var pos := at(player.get_body_center(), player.position.y)
	player_red = 1.0
	danger = 1.0
	kick(0.9)
	burst(pos, RED, true)
	light(pos, RED, 6.0, 3.5, 0.3)

## Knockdown beats (spec 4): two hard white frames on the impact, dust where the body lands.
func _on_knocked_down(_direction: Vector2) -> void:
	if player.down_mash:
		player_red = 1.0
		kick(0.3)

func _on_hit_floor(p: Vector2) -> void:
	kick(0.3)
	puff(stage.to_3d(p, 0.06), 0.7)
	burst(stage.to_3d(p, 0.05), Color(0.62, 0.66, 0.8), false, Vector3.UP, 70.0)

func _on_parry(world_pos: Vector2) -> void:
	var pos := at(world_pos, player.position.y)
	screen_flash(0.22)
	kick(0.45)
	burst(pos, GOLD, true)
	light(pos, GOLD, 9.0, 4.5, 0.4)
	player_white = 1.0

func _on_adrenaline_activated() -> void:
	var pos := at(player.get_body_center(), player.position.y)
	screen_flash(0.22)
	kick(0.75)
	light(pos, ORANGE, 9.5, 5.5, 0.55)
	burst(pos, ORANGE, true, Vector3.UP, 140.0)
	player_white = 1.0

func _on_heavy_slam_resolved(world_pos: Vector2, hit: bool, interrupted: bool) -> void:
	var pos3: Vector3 = stage.to_3d(world_pos, 0.35)
	if hit:
		# Massive "쿠궁!!" earthquake screen shake & impact explosion!
		kick(2.5 if interrupted else 2.25)
		screen_flash(0.24 if interrupted else 0.18)
		boss_white = 1.0
		var col := GOLD if interrupted else MINT
		light(pos3, col, 13.0, 9.0, 0.65)
		burst(pos3, col, true, Vector3.UP, 160.0)
		burst(pos3, WHITE, true, Vector3.UP, 120.0)
		for i in 6:
			puff(stage.to_3d(world_pos + Vector2.from_angle(i * TAU / 6.0) * 140.0, 0.12), 0.95)
	else:
		kick(1.35)
		screen_flash(0.14)
		light(pos3, CYAN, 7.5, 5.5, 0.35)
		burst(pos3, CYAN, false, Vector3.UP, 120.0)
		for i in 4:
			puff(stage.to_3d(world_pos + Vector2.from_angle(i * TAU / 4.0) * 105.0, 0.1), 0.7)

func _beam_end(origin: Vector2, dir: Vector2) -> float:
	var best := 1500.0
	if dir.x > 0.001: best = minf(best, (ROOM.end.x - origin.x) / dir.x)
	if dir.x < -0.001: best = minf(best, (ROOM.position.x - origin.x) / dir.x)
	if dir.y > 0.001: best = minf(best, (ROOM.end.y - origin.y) / dir.y)
	if dir.y < -0.001: best = minf(best, (ROOM.position.y - origin.y) / dir.y)
	return maxf(best, 60.0)

func _process(delta: float) -> void:
	if not boss:
		return
	for slot in pool:
		if slot.life > 0.0:
			slot.life -= delta
			var k: float = clampf(slot.life / slot.max, 0.0, 1.0)
			var l: OmniLight3D = slot.light
			l.light_energy = slot.energy * k * k
			if slot.life <= 0.0:
				l.visible = false
	# Fast shimmer stays within 5% (3 Hz and up is where flicker becomes a hazard).
	ripple = 0.0 if calm else 0.05
	_intro_beats()
	_finale_beats()
	var domain_dim := _domain(delta)
	var lens := boss.current_pattern != null and boss.current_pattern.pattern_id == &"glasses_beam"
	var charging := lens and boss.state == BossController.State.TELEGRAPH
	var recharging := lens and boss.state == BossController.State.ACTIVE and not boss.beam_lit
	var firing := lens and boss.state == BossController.State.ACTIVE and not recharging
	var charge := boss.get_state_progress() if charging else (1.0 if firing else 0.0)
	if recharging:
		charging = true
		charge = 0.5 + 0.5 * boss.beam_recharge()
	var eyes := at(boss.get_glasses_pos(), boss.position.y)
	eye_light.visible = charge > 0.0
	# On the floor in front: only the eyes themselves are red, never the face.
	eye_light.position = stage.to_3d(boss.position + Vector2(0, 90), 0.3)
	eye_light.light_energy = charge * charge * 1.6 if charging else 2.0
	if domain_seen < 0.0:
		motes.emitting = charging and charge < 0.92
		motes.position = eyes
	# The room goes dark under the crossing beams, so they are the brightest thing in it.
	var crossing := not boss.cross_lanes.is_empty()
	var target_dim := maxf(0.55 if charging or firing else (0.6 if crossing or not boss.drop_points.is_empty() else 0.0), domain_dim)
	if boss.armored:
		target_dim = maxf(target_dim, 0.66)
		danger = maxf(danger, 0.75)
		boss_red = maxf(boss_red, 0.6)
	if finale_seen >= 0.0 and finale_seen < Finale.SHATTER:
		target_dim = 0.8
	dim = move_toward(dim, target_dim, delta * (3.0 if target_dim > dim else 1.2))
	boss_red = move_toward(boss_red, 0.0, delta * 6.0)
	var origin := boss.get_glasses_pos()
	var dir := Vector2.from_angle(boss.beam_current_angle)
	var reach := _beam_end(origin, dir) if firing else 0.0
	for i in beam_lights.size():
		var b := beam_lights[i]
		b.visible = firing
		if firing:
			var t := lerpf(90.0, reach, (i + 0.5) / beam_lights.size())
			var q := origin + dir * t
			b.position = stage.to_3d(q + Vector2(0, 30), 0.5)
			b.light_energy = 2.6 * (0.95 + ripple * sin(stage.time * 47.0 + i * 1.7))
	# Dusk falls bolt by bolt during the call and lifts when the storm is over.
	storm_tone = move_toward(storm_tone, _dusk(), delta * (3.0 if arena.in_call() else 2.0))
	stage.grade.set_shader_parameter("storm", storm_tone)
	# Close on the teacher while the last question is called.
	if arena.in_call() and arena.storm_age > 0.15:
		call_framed = true
		stage.cine = Vector3(boss.position.x, boss.position.y - 40.0, 2.0)
	elif call_framed:
		call_framed = false
		stage.cine = Vector3.ZERO
	stage.sky_plane.visible = arena.storm_age >= 0.0 or arena.burst_left > 0.0 or boss.state == BossController.State.FIX or arena.wild() or not boss.drop_points.is_empty() or (finale_seen > 0.0 and finale_seen < Finale.SHATTER)
	# In the AI room the floor keeps bursting where the beam has just passed.
	ember_clock -= delta
	if firing and boss.phase == 2 and ember_clock <= 0.0:
		ember_clock = 0.07
		var q := origin + dir * randf_range(220.0, maxf(260.0, reach - 40.0))
		burst(stage.to_3d(q + Vector2(0, 30), 0.05), HOT, false, Vector3.UP, 40.0)
	wall_hit.emitting = firing
	if firing:
		var end_q := origin + dir * reach
		wall_hit.position = stage.to_3d(end_q + Vector2(0, 20), 0.35)
		var pm: ParticleProcessMaterial = wall_hit.process_material
		pm.color = HOT
		pm.direction = up3(Vector3(-dir.x, 1.2, -dir.y))
		pm.spread = 50.0
	beam_was_active = firing
	flash = move_toward(flash, 0.0, delta * 5.0)
	danger = move_toward(danger, 0.0, delta * 2.2)
	player_red = move_toward(player_red, 0.0, delta * 4.0)
	player_heal = move_toward(player_heal, 0.0, delta * 1.6)
	player_white = move_toward(player_white, 0.0, delta * 6.0)
	boss_white = move_toward(boss_white, 0.0, delta * 8.0)
	# The magic in the hands lights the floor and the desks around them.
	var magic := boss.rig.glow() if boss.state in [BossController.State.TELEGRAPH, BossController.State.ACTIVE, BossController.State.RECOVER] and not lens else 0.0
	hand_light.visible = magic > 0.03
	if hand_light.visible:
		hand_light.position = at(boss.position + boss.rig.glow_spot(), boss.position.y)
		hand_light.light_color = GOLD if boss.rig.tone == TeacherRig.GOLD else RED
		hand_light.light_energy = magic * (0.8 if boss.phase == 1 else 0.5)
	boss_fade = move_toward(boss_fade, 0.68 if boss.covers_player() else 1.0, delta * 6.0)
	stage.actor_cards[boss].material_override.set_shader_parameter("fade", boss_fade)
	stage.grade.set_shader_parameter("flash", flash * flash)
	stage.grade.set_shader_parameter("danger", danger * (0.5 if calm else 1.0))
	stage.room["dim"] = dim
	# In the dusk of the storm the two of them keep their own light.
	var own := lerpf(1.0, 1.7, storm_tone)
	_tint(boss, Color(own, own, own * 0.95).lerp(Color(1.25, 0.55, 0.6), boss_red * (0.7 if boss.state == BossController.State.TRANSITION else 0.2)), Color("ff3050").lerp(Color("8ff0ff"), 1.0 - boss_red), boss_white)
	var impact := player.down_phase() == 0 and player.down_time < 0.034
	var body := Color(0.86, 0.9, 1.0).lerp(Color(0.75, 1.45, 1.2), player_heal * player_heal).lerp(Color(1.4, 0.45, 0.5), player_red)
	body = Color(body.r * own, body.g * own, body.b * own)
	var rim := MINT if player_heal > 0.3 else (Color("ff4060") if boss_red > 0.4 else Color("a8c4ff"))
	_tint(player, body, rim, 1.0 if impact else player_white)

## Phase-2 domain expansion, on the boss TRANSITION clock (arena DOMAIN_PULSE = 3.94):
## knock-down, lines, blackout while red energy gathers and the camera pushes in, then the
## shockwave rolls out with a flash while the room turns into the white AI room.
## Returns how dark the room should be.
func _domain(delta: float) -> float:
	var pulse: float = arena.DOMAIN_PULSE
	if boss.state != BossController.State.TRANSITION:
		if domain_seen >= 0.0:
			domain_seen = -1.0
			core_light.visible = false
			for r in ring_lights:
				r.visible = false
			stage.cine = Vector3.ZERO
			var pm: ParticleProcessMaterial = motes.process_material
			pm.emission_sphere_radius = 1.3
		return 0.0
	var t := boss.domain_beat()
	var real := boss.TRANSITION_TIME - boss.state_timer
	var body := at(boss.get_body_center(), boss.position.y)
	var head := boss.position + Vector2(0, -100)
	if domain_seen < 0.0 and t < 0.5:
		screen_flash(0.3)
		kick(1.0)
		burst(body, WHITE, true)
		burst(body, MINT, true)
		light(body, WHITE, 10.0, 6.0, 0.5)
		domain_seen = 0.0
	if domain_seen < 0.82 and t >= 0.82:
		kick(0.5)
		for i in 3:
			puff(stage.to_3d(boss.position + Vector2(-66 + i * 40, 0), 0.1), 0.7)
	var gather := smoothstep(2.52, 3.87, t) * (1.0 - smoothstep(pulse, pulse + 0.1, t))
	core_light.visible = gather > 0.0
	core_light.position = body + SHEAR * Vector3(0, 0.1, 0.5)
	core_light.light_energy = gather * gather * 14.0 * (1.0 + ripple * sin(stage.time * 30.0))
	core_light.omni_range = 2.0 + gather * 5.0
	var pm: ParticleProcessMaterial = motes.process_material
	pm.emission_sphere_radius = 3.2
	motes.position = body
	motes.emitting = t > 2.55 and t < pulse - 0.1
	boss_red = maxf(boss_red, gather)
	danger = maxf(danger, gather * 0.6)
	# Push in on the teacher in whole zoom steps for the lines and the gathering, cut back at the wave.
	if t >= pulse:
		stage.cine = Vector3.ZERO
	elif real >= 1.82:
		# A second after the fall: close on the teacher, and stay there until it bursts.
		stage.cine = Vector3(head.x, head.y + 40.0, 2.0)
	else:
		stage.cine = Vector3.ZERO
	if domain_seen < pulse and t >= pulse:
		screen_flash(0.45, 3)
		danger = 1.0
		kick(1.5)
		burst(body, RED, true)
		burst(body, WHITE, true)
		light(body, WHITE, 16.0, 9.0, 0.6)
	var wave := t - pulse
	for i in ring_lights.size():
		var r := ring_lights[i]
		r.visible = wave > 0.0 and wave < 1.3
		if r.visible:
			var dir := Vector2.from_angle(i * TAU / ring_lights.size() + 0.3)
			var reach: float = wave * arena.DOMAIN_SPEED
			var q: Vector2 = boss.position + dir * Vector2(1.0, 0.66) * reach
			r.position = stage.to_3d(q, 0.4)
			r.light_energy = 6.0 * (1.0 - smoothstep(0.1, 1.3, wave))
	domain_seen = t
	if t < 2.4:
		return 0.0
	return 0.9 * smoothstep(2.4, 3.0, t) * (1.0 - smoothstep(pulse, pulse + 0.25, t))

## The last blow on the ending clock: the frozen close-up, the cut, the room coming apart.
func _finale_beats() -> void:
	if arena.session.state != GameSession.State.VICTORY:
		if finale_seen >= 0.0:
			finale_seen = -1.0
			stage.cine = Vector3.ZERO
		return
	var age: float = arena.ending_age
	var body := at(boss.get_body_center(), boss.position.y)
	var gap: float = arena.player.position.distance_to(boss.position)
	var mid: Vector2 = arena.player.position.lerp(boss.position, 0.55)
	if age >= Finale.STAMP - 0.3 or arena.ending_left <= 0.0:
		stage.cine = Vector3.ZERO
	elif age >= Finale.SHATTER and age < Finale.HOME:
		# Wide while the room breaks, so the change is seen.
		stage.cine = Vector3(boss.position.x, boss.position.y + 60.0, 4.0 / 3.0)
	else:
		# Wide for a breath, then in on the two of them: the frozen moment never sits still.
		var close: bool = gap < 260.0 and age > Finale.ASK or arena.finish_wait > 0.35 and gap < 420.0
		if age <= Finale.ASK:
			mid = mid.lerp(boss.position, smoothstep(0.0, Finale.ASK_LIMIT, arena.finish_wait) * 0.8)
		stage.cine = Vector3(mid.x, mid.y - 60.0, 2.0 if close else 4.0 / 3.0)
	if finale_seen <= Finale.ASK and age > Finale.ASK:
		screen_flash(0.35)
		kick(0.8)
		burst(body, WHITE, true)
		light(body, MINT, 9.0, 7.0, 0.5)
		boss_white = 1.0
	if finale_seen < Finale.SHATTER and age >= Finale.SHATTER:
		screen_flash(0.5, 3)
		kick(1.6)
		boss_white = 1.0
		light(body, WHITE, 14.0, 9.0, 1.0)
		for i in 4:
			var q := boss.position + Vector2.from_angle(i * TAU / 4.0 + 0.6) * Vector2(170, 110)
			burst(stage.to_3d(q, 0.2), [WHITE, MINT, RED, HOT][i], true, Vector3.UP, 80.0)
			puff(stage.to_3d(q, 0.1), 0.8)
	finale_seen = maxf(age, 0.0)

## One-shot beats of the opening: the glasses catch the light, then the title slams in.
func _intro_beats() -> void:
	var age := -1.0
	if arena.intro_left > 0.0:
		age = arena.INTRO_DURATION - arena.intro_left
	if age < 0.0:
		intro_seen = -1.0
		return
	var eyes := at(boss.get_glasses_pos(), boss.position.y)
	if intro_seen < 2.02 and age >= 2.02:
		burst(eyes + Vector3(0.25, 0.05, 0.2), WHITE, false)
		light(eyes + Vector3(0, 0, 0.4), WHITE, 5.0, 2.5, 0.25)
		boss_white = 0.6
	if intro_seen < 1.9 and age >= 1.9:
		screen_flash(0.3)
	if intro_seen < 3.2 and age >= 3.2:
		screen_flash(0.35)
		kick(0.9)
		light(at(boss.get_body_center(), boss.position.y) + Vector3(0, 0, 0.6), RED, 10.0, 7.0, 0.8)
		burst(at(boss.get_body_center(), boss.position.y), RED, true)
	intro_seen = age

func _tint(actor: Node2D, tint: Color, rim: Color, white: float) -> void:
	var card: Sprite3D = stage.actor_cards[actor]
	var m: ShaderMaterial = card.material_override
	m.set_shader_parameter("tint", tint.lerp(Color(3, 3, 3), white * 0.8))
	m.set_shader_parameter("rim", rim)
