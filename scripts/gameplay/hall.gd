class_name Hall
extends RefCounted
## The way to the lab: a short walk down the dark school corridor before the first fight.
## One lesson at a time (walk, attack, dash, parry), each passed by doing it once or twice;
## nothing here can hurt or fail the visitor, and the three-minute clock has not started.
## The corridor is modelled by tools/make_hallway.py; world pixels are its meters times 100.

const MODEL := preload("res://assets/models/hallway.glb")
const FLOOR_SHADER := preload("res://scenes/stage25d/floor.gdshader")
const Classroom := preload("res://scenes/stage25d/classroom.gd")
const View := preload("res://scenes/stage25d/view_25d.gd")
const PICTURES := "res://assets/sprites/hall/%s.png"

enum { WALK, ATTACK, DASH, PARRY, DOOR, LEAVE }
const LENGTH := 6000.0
const BACK := 450.0
const AREA_MIN := Vector2(60.0, 500.0)
const AREA_MAX := Vector2(5940.0, 890.0)
const SPAWN := Vector2(260.0, 690.0)
const VIEW := Rect2(0.0, 0.0, LENGTH, 1080.0)
const WALKED := 900.0
## The error window that blocks the way.
const WINDOW := Vector2(1800.0, 690.0)
const WINDOW_HITS := 6
## Strips of live current: only a dash gets across.
const STRIPS := [Vector2(2650.0, 2820.0), Vector2(3230.0, 3400.0)]
const SHOOTER := Vector2(4812.0, 700.0)
const SHOOTER_FROM := 3950.0
const SHOOTER_FENCE := 4480.0
const PACKET_SPEED := 300.0
const PACKET_WAIT := 1.1
const PARRIES := 2
const DOOR_AT := Vector2(5520.0, 500.0)
const LEAVE_TIME := 1.15
const SKIP_HOLD := 0.7
## Left alone this long, the game goes back to the title for the next visitor.
const IDLE_LIMIT := 45.0
const NAMES := ["이동", "공격", "대시", "패링"]
const RED := Color("ff2a50")
const GOLD := Color("ffd35a")
const MINT := Color("49f6d1")
const INK := Color("101127")
const PALE := Color("fff5dc")

var game: Node
var root: Node3D
var on := false
var step_now := WALK
var time := 0.0
var window_left := WINDOW_HITS
var window_shake := 0.0
var strips_done := 0
var shocked := 0.0
var packet := Vector2.ZERO
var flying := false
var returning := false
var wait := 0.0
var parried := 0
var missed := 0
var leave := 0.0
var skip := 0.0
var skip_armed := false
var quiet := 0.0
var praise := 0.0
var doors: Array[Node3D] = []
## The projector's angry eyes, out once it is beaten.
var face: Node3D
var shooter_light: OmniLight3D
var student_light: OmniLight3D
var door_light: OmniLight3D
var flicker: Array[Light3D] = []

func _init(owner_arena: Node) -> void:
	game = owner_arena
	_build(game.stage.view)

# ------------------------------------------------------------------ the place
static func spot(x: float, y: float, h: float = 0.0) -> Vector3:
	return Vector3((x - 960.0) * View.S, h, (y - 600.0) * View.S * View.DEPTH)

func _build(view: SubViewport) -> void:
	root = Node3D.new()
	root.name = "Hallway"
	root.visible = false
	view.add_child(root)
	var model: Node3D = MODEL.instantiate()
	Classroom.place(model, spot(0.0, BACK))
	root.add_child(model)
	var made := {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: Material = mesh.mesh.surface_get_material(0)
		var key := source.resource_name
		if not made.has(key):
			made[key] = _material(key, source)
		mesh.material_override = made[key]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh.name.begins_with("Door"):
			doors.append(mesh)
		elif mesh.name.begins_with("ShooterFace"):
			face = mesh
	var plane := PlaneMesh.new()
	plane.size = Vector2(LENGTH * View.S + 1.0, 11.0)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	var tiles := ShaderMaterial.new()
	tiles.shader = FLOOR_SHADER
	tiles.set_shader_parameter("tile_a", Color("8d887c"))
	tiles.set_shader_parameter("tile_b", Color("8a8579"))
	tiles.set_shader_parameter("grout", Color("6f6b61"))
	tiles.set_shader_parameter("tile_size", 0.6)
	tiles.set_shader_parameter("uneven", 0.2)
	tiles.set_shader_parameter("floor_squash", View.FLOOR)
	tiles.set_shader_parameter("arena_min", Vector2(-1000, -1000))
	tiles.set_shader_parameter("arena_max", Vector2(1000, 1000))
	ground.material_override = tiles
	ground.position = View.SHEAR * (spot(LENGTH * 0.5, BACK) + Vector3(0, 0, 3.5))
	root.add_child(ground)
	# White tubes with dark between them; color only where it means something:
	# the way out, the fire lamps, and the lab.
	for lamp: Array in [
			[380, 640, 2.4, "b9ccff", 1.7, 5.4], [1340, 620, 2.3, "cfdcff", 2.2, 5.4],
			[2260, 620, 2.3, "d8dcf0", 2.2, 5.6], [3190, 620, 2.3, "cfdcff", 2.0, 5.4],
			[2740, 620, 2.3, "d8dcf0", 1.4, 4.2],
			[3990, 420, 1.0, "7f9cff", 0.7, 2.6], [4550, 620, 2.3, "c4dcff", 2.2, 5.4],
			[5220, 620, 2.3, "c4dcff", 1.7, 4.8],
			[1490, 560, 1.9, "35ff94", 0.5, 2.4], [820, 520, 1.5, "ff5050", 0.3, 1.8],
			[5748, 520, 1.8, "ffb060", 1.3, 3.0]]:
		var l := Classroom.omni(root, spot(lamp[0], lamp[1], lamp[2]), Color(lamp[3]), lamp[4], lamp[5])
		l.set_meta("energy", float(lamp[4]))
		if lamp[0] in [1340, 4550]:
			flicker.append(l)
	student_light = Classroom.omni(root, spot(0, 600, 1.7), Color("cfdcff"), 1.5, 4.4)
	shooter_light = Classroom.omni(root, spot(SHOOTER.x, SHOOTER.y + 50, 1.0), GOLD, 0.0, 3.2)
	door_light = Classroom.omni(root, spot(DOOR_AT.x, 520, 1.3), Color("63dcff"), 2.0, 4.0)

func _material(key: String, source: Material) -> Material:
	var kind := key.get_slice(":", 0)
	var rest := key.get_slice(":", 1)
	if kind == "glow":
		return Classroom.glow_mat(Color(rest), 2.4)
	var m := StandardMaterial3D.new()
	if kind in ["shade", "moon", "gleam"]:
		# Painted light and shadow on the floor and under the door heads.
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
		m.albedo_color = Color.WHITE if kind == "gleam" else Color(Color("05070f") if kind == "shade" else Color("9db8ff"), float(rest))
		if kind == "gleam":
			m.albedo_texture = load(PICTURES % rest)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		return m
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.8
	if kind == "flat":
		m.albedo_color = (source as BaseMaterial3D).albedo_color
		return m
	m.albedo_texture = load(PICTURES % rest)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if kind == "lit":
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = {"exit": 0.8, "lab_window": 1.1, "night": 0.6}.get(rest, 0.10)
	return m

## Called by the stage each frame, after the lab's own lights were set.
func light(env: Environment, now: float) -> void:
	env.ambient_light_color = Color("46527e")
	env.ambient_light_energy = 0.75
	env.volumetric_fog_density = 0.004
	var p: Vector2 = game.player.position
	student_light.position = View.SHEAR * spot(p.x, p.y + 30.0, 1.7)
	for l in flicker:
		# A tired tube: a short dip every few seconds, well under three a second.
		var dip: bool = fmod(now + l.position.x, 5.3) < 0.09 and not game.stage.fx.calm
		l.light_energy = float(l.get_meta("energy")) * (0.45 if dip else 1.0)
	var threat := step_now == PARRY and p.x > SHOOTER_FROM
	shooter_light.light_energy = (1.6 + 0.4 * sin(now * 5.0)) if threat else 0.0
	face.visible = step_now <= PARRY and fmod(now, 2.6) > 0.12
	var open := clampf(leave / 0.45, 0.0, 1.0)
	door_light.light_energy = 2.0 + 0.4 * sin(now * 2.0) + 5.0 * open
	# The leaves swing inward: seen from the front they narrow toward their hinges.
	var narrow := lerpf(1.0, 0.12, smoothstep(0.0, 1.0, open))
	for door in doors:
		var hinge := 54.0 if door.name.begins_with("DoorL") else 56.4
		door.scale.x = narrow
		door.position.x = hinge * (1.0 - narrow)

# ------------------------------------------------------------------ flow
func begin() -> void:
	on = true
	step_now = WALK
	time = 0.0
	window_left = WINDOW_HITS
	window_shake = 0.0
	strips_done = 0
	shocked = 0.0
	flying = false
	returning = false
	wait = 0.6
	parried = 0
	missed = 0
	leave = 0.0
	skip = 0.0
	skip_armed = false
	quiet = 0.0
	praise = 0.0
	_show(true)
	game.boss.set_active_enabled(false)
	var player: PlayerController = game.player
	player.position = SPAWN
	player.facing = Vector2.RIGHT
	player.obstacle = null
	player.read_cursor = _aim
	player.wait_for_release = true
	player.set_controls_enabled(true)
	_fence()
	game.stage.focus = Vector2(SPAWN.x, VIEW.get_center().y)

## Puts the lab back exactly as it was.
func stop() -> void:
	if not on:
		return
	on = false
	_show(false)
	var player: PlayerController = game.player
	player.obstacle = game.boss
	player.read_cursor = game._aim_point
	player.area_min = PlayerController.ARENA_MIN
	player.area_max = PlayerController.ARENA_MAX
	game.stage.focus = View.VIEW_CENTER
	game.impact_rings.clear()
	game._muffle(false, 0.0)

func _show(hall: bool) -> void:
	root.visible = hall
	game.stage.room.root.visible = not hall
	game.boss.visible = not hall

func _fence() -> void:
	var player: PlayerController = game.player
	player.area_min = AREA_MIN
	player.area_max = AREA_MAX
	if window_left > 0:
		player.area_max.x = WINDOW.x - 95.0
	elif step_now == PARRY:
		player.area_max.x = SHOOTER_FENCE

func _aim() -> Vector2:
	var body: Vector2 = game.player.get_body_center()
	if step_now <= ATTACK and window_left > 0 and body.x > WINDOW.x - 600.0:
		return Vector2(WINDOW.x, body.y)
	if step_now == PARRY and body.x > SHOOTER_FROM:
		return packet if flying else SHOOTER
	return body + game.player.facing * 100.0

func _pass(next: int) -> void:
	step_now = next
	praise = 1.0
	_fence()
	game._play_cue(&"permission_ok")

func step(delta: float) -> void:
	time += delta
	praise = maxf(0.0, praise - delta)
	shocked = maxf(0.0, shocked - delta)
	window_shake = maxf(0.0, window_shake - delta)
	var player: PlayerController = game.player
	if step_now == LEAVE:
		leave += delta
		player.position = player.position.move_toward(DOOR_AT + Vector2(0, -8), 420.0 * delta)
		if leave >= LEAVE_TIME:
			game.leave_hall()
		return
	# Held, not tapped, so a curious press never throws the lesson away.
	var holding := Input.is_action_pressed("restart")
	if not holding:
		skip_armed = true
	skip = skip + delta if holding and skip_armed else 0.0
	if skip >= SKIP_HOLD:
		game.leave_hall()
		return
	quiet += delta
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down", &"attack", &"parry", &"dodge", &"restart"]:
		if Input.is_action_pressed(action):
			quiet = 0.0
	if quiet > IDLE_LIMIT:
		game.reset_round(true)
		return
	var x := player.position.x
	match step_now:
		WALK:
			if x > WALKED:
				_pass(ATTACK)
		DASH:
			_current(player)
		PARRY:
			if x > SHOOTER_FROM or flying or returning:
				_packets(delta, player)
		DOOR:
			if absf(x - DOOR_AT.x) < 150.0 and player.position.y < 590.0:
				step_now = LEAVE
				player.set_controls_enabled(false)
				player.facing = Vector2.UP
				game._play_cue(&"boss_reflect_arrival")

## The student's swing, sent here by the arena instead of at the teacher.
func swing(origin: Vector2, direction: Vector2, reach: float, half_angle: float, variant: int) -> void:
	if window_left <= 0:
		return
	var hit := Vector2(WINDOW.x - 60.0, origin.y)
	if origin.distance_to(hit) > reach or absf(direction.angle_to(hit - origin)) > half_angle:
		return
	window_left -= 1
	window_shake = 0.16
	game._play_cue(game.STRIKES[variant])
	game._spawn_ring(hit, SignalFX.MINT, 80)
	game.impact_rings.back()["contact"] = hit
	game.impact_rings.back()["normal"] = Vector2.LEFT
	game.player.hold(2)
	game.stage.fx.kick(0.3)
	if window_left <= 0:
		for y in [540.0, 640.0, 740.0, 840.0]:
			game.stage.fx.burst(game.stage.to_3d(Vector2(WINDOW.x, y), 0.6), RED, true)
		game._play_cue(&"boss_mic_impact")
		game.stage.fx.kick(0.9)
		_pass(DASH)

func _current(player: PlayerController) -> void:
	for i in range(strips_done, STRIPS.size()):
		var strip: Vector2 = STRIPS[i]
		var x := player.position.x
		if x > strip.y:
			strips_done = i + 1
			if strips_done == STRIPS.size():
				_pass(PARRY)
			else:
				game._play_cue(&"dash_ready")
			return
		if x > strip.x and player.state != PlayerController.State.DASH:
			if x > strip.x + 0.4 * (strip.y - strip.x):
				# Most of the way over: be kind.
				player.position.x = strip.y + 4.0
				return
			player.position.x = strip.x - 4.0
			if player.knockback_velocity == Vector2.ZERO:
				shocked = 0.9
				player.hurt_flash_timer = 0.2
				player.knockback_velocity = Vector2(-620.0, 0.0)
				game._play_cue(&"hit")
				game.stage.fx.kick(0.4)
			return

## Seconds until the packet reaches the guard, on the same scale as in the fight.
func eta() -> float:
	if not flying or returning:
		return INF
	return (packet.distance_to(game.player.get_body_center()) - PlayerController.PARRY_RADIUS) / PACKET_SPEED

func _packets(delta: float, player: PlayerController) -> void:
	var from := SHOOTER + Vector2(-40, -90)
	if returning:
		packet = packet.move_toward(from, 1500.0 * delta)
		if packet.distance_to(from) < 8.0:
			returning = false
			flying = false
			parried += 1
			wait = PACKET_WAIT
			game.stage.fx.burst(game.stage.to_3d(SHOOTER, 1.0), GOLD, true)
			game.stage.fx.kick(0.6)
			game._play_cue(&"boss_reflect_arrival")
			if parried >= PARRIES:
				_pass(DOOR)
		return
	if not flying:
		wait -= delta
		if wait <= 0.0:
			flying = true
			packet = from
			game._play_cue(&"boss_gold_launch")
		return
	var left := eta()
	# The first packet, and any after a miss, waits in front of the guard for the button.
	if left > 0.02 or not (missed > 0 or parried == 0):
		packet = packet.move_toward(player.get_body_center(), PACKET_SPEED * delta)
	if left <= 0.04 and player.is_parrying():
		returning = true
		missed = 0
		player.parry_flash_timer = 0.26
		player.parry_cooldown_timer = 0.0
		player.hold(game.FREEZE_PARRY)
		game._play_cue(&"parry")
		game._spawn_ring(player.get_body_center(), SignalFX.GOLD, 137, "반사!")
		game.impact_rings.back()["contact"] = packet
		game.impact_rings.back()["normal"] = player.get_body_center().direction_to(packet)
		game.impact_rings.back()["guard"] = true
	elif left <= -0.12:
		flying = false
		missed += 1
		wait = PACKET_WAIT
		player.hurt_flash_timer = 0.2
		player.knockback_velocity = Vector2(-420.0, 0.0)
		game._play_cue(&"hit")

# ------------------------------------------------------------------ drawing
func floor_layer(c: CanvasItem) -> void:
	var x: float = game.player.position.x
	if step_now in [WALK, DASH, PARRY] or step_now == DOOR:
		_arrows(c, x)
	for i in STRIPS.size():
		if absf(STRIPS[i].x - x) > 1500.0:
			continue
		if i < strips_done or step_now > DASH:
			continue
		var r := Rect2(STRIPS[i].x, 470.0, STRIPS[i].y - STRIPS[i].x, 490.0)
		c.draw_rect(r, Color(RED, 0.34))
		for edge in [r.position.x, r.end.x - 8.0]:
			c.draw_rect(Rect2(edge, 470.0, 8.0, 490.0), RED)
		for k in 3:
			var points := PackedVector2Array()
			for n in 13:
				var sway := sin(n * 2.3 + k * 1.9 + floorf(time * 3.0) * 1.7) * 26.0
				points.append(Vector2(r.position.x + r.size.x * (k + 1) / 4.0 + sway, 470.0 + n * 40.0).snapped(Vector2(6, 6)))
			c.draw_polyline(points, Color("ff9fae"), 6.0)
	if step_now == PARRY and x > SHOOTER_FROM - 700.0:
		for y in range(470, 950, 36):
			c.draw_rect(Rect2(SHOOTER_FENCE + 60.0, y + fmod(time * 30.0, 36.0), 6, 18), Color(RED, 0.7))
	if step_now >= DOOR:
		var glow := 0.5 + 0.2 * sin(time * 4.0)
		c.draw_rect(Rect2(DOOR_AT.x - 120, 456, 240, 110), Color(MINT, 0.22 * glow + 0.08))
		c.draw_rect(Rect2(DOOR_AT.x - 120, 560, 240, 6), Color(MINT, glow))

func _arrows(c: CanvasItem, x: float) -> void:
	var first := ceilf((x + 130.0) / 210.0) * 210.0
	for k in 3:
		var at := Vector2(first + k * 210.0, 690.0)
		if step_now == DOOR:
			at.y = lerpf(690.0, 600.0, clampf((at.x - 4900.0) / 600.0, 0.0, 1.0))
			if at.x > DOOR_AT.x:
				continue
		var blocked := step_now == PARRY and at.x > SHOOTER_FENCE
		for strip: Vector2 in STRIPS:
			blocked = blocked or (at.x > strip.x - 50.0 and at.x < strip.y + 10.0)
		if blocked:
			continue
		var a := 0.25 + 0.35 * maxf(0.0, sin(time * 5.0 - k * 1.1))
		for n in 5:
			var w := 8.0 * (5 - absi(n - 2) * 2)
			c.draw_rect(Rect2(at.x, at.y - 30.0 + n * 12.0, w, 12.0), Color(MINT, a))

func upper_layer(c: CanvasItem) -> void:
	if window_left > 0 and absf(WINDOW.x - game.player.position.x) < 1500.0:
		_error_window(c)
	if flying:
		var p := packet.snapped(Vector2(2, 2))
		for i in 4:
			var tail := (Vector2.RIGHT if not returning else Vector2.LEFT) * (18.0 + i * 16.0)
			c.draw_rect(Rect2(p + tail - Vector2(7, 7) * (1.0 - i * 0.2), Vector2(14, 14) * (1.0 - i * 0.2)), Color(GOLD, 0.6 - i * 0.13))
		SignalFX.diamond(c, p, 22.0, INK, GOLD if not returning else MINT)

func _error_window(c: CanvasItem) -> void:
	var jolt := Vector2(roundf(8.0 * sin(time * 70.0)), 0.0) if window_shake > 0.0 else Vector2.ZERO
	for y in range(470, 900, 24):
		c.draw_rect(Rect2(WINDOW.x - 3.0, y, 6, 12), Color(RED, 0.55))
	var hurt := 1.0 - float(window_left) / WINDOW_HITS
	for k in 3:
		var r := Rect2(WINDOW + Vector2(-66.0 + k * 22.0, -240.0 + k * 118.0) + jolt * (1.0 if k == 1 else -1.0), Vector2(190, 128))
		c.draw_rect(Rect2(r.position + Vector2(8, 8), r.size), Color(0, 0, 0, 0.45))
		c.draw_rect(r, Color("3a3d55"))
		c.draw_rect(r.grow(-6), Color("d8dbe8") if window_shake <= 0.0 else Color("ffffff"))
		c.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 28)), Color("c01f3f"))
		c.draw_string(SignalFX.FONT, r.position + Vector2(14, 29), "오류", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PALE)
		c.draw_rect(Rect2(r.end.x - 30, r.position.y + 11, 18, 18), PALE)
		c.draw_string(SignalFX.FONT, r.position + Vector2(20, 82), "출입 금지", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("2a2c44"))
		# It cracks as it is hit.
		for n in int(hurt * 5.0):
			c.draw_line(r.position + Vector2(20 + n * 32, 34), r.position + Vector2(44 + n * 26, 120), Color("2a2c44"), 4.0)

func _keys(pad: String, keyboard: String) -> String:
	return pad if Pad.on else keyboard

func _lesson() -> Array:
	var x: float = game.player.position.x
	match step_now:
		WALK: return [_keys("스틱", "WASD"), "오른쪽으로 가세요"]
		ATTACK: return [_keys("공격", "좌클릭"), "꾹 눌러서 오류 창을 부수세요"] if x > WINDOW.x - 420.0 else ["", "오류 창이 길을 막고 있다!"]
		DASH: return [_keys("대시", "SPACE"), "오른쪽으로 밀면서 눌러 전기를 뛰어넘으세요"]
		PARRY:
			if x <= SHOOTER_FROM:
				return ["", "정보실이 가까워졌다…"]
			return [_keys("패링", "우클릭"), "원이 노래지는 순간 누르세요  %d / %d" % [parried, PARRIES]]
		DOOR: return ["", "정보실 문으로 들어가세요"]
	return ["", ""]

func screen(h: Node2D) -> void:
	# Four pips: what has been learned.
	for i in NAMES.size():
		var x := 620.0 + i * 175.0
		var done := i < step_now
		var now := i == step_now
		h._box(x, 26, 160, 50, Color(INK, 0.9))
		h._box(x, 70, 160, 6, MINT if done else (GOLD if now else Color("363956")))
		h._txt(x + 80, 61, NAMES[i], 30, MINT if done else (GOLD if now else Color("7f88aa")), true)
	var hold := _keys("START", "Enter")
	h._box(1590, 26, 306, 50, Color(INK, 0.8))
	h._box(1590, 70, 306.0 * clampf(skip / SKIP_HOLD, 0.0, 1.0), 6, PALE)
	h.draw_string(h.FONT, Vector2(1608, 61), hold + " 꾹: 건너뛰기", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, PALE)
	var lesson := _lesson()
	if lesson[1] != "" and step_now != LEAVE:
		var key: String = lesson[0]
		var font: Font = h.FONT
		var words_w := font.get_string_size(lesson[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
		var key_w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 48.0 if key != "" else 0.0
		var w := words_w + key_w + (28.0 if key != "" else 0.0) + 72.0
		var x := roundf(960.0 - w * 0.5)
		var tone := GOLD if step_now == PARRY else MINT
		h._box(x, 954, w, 96, Color(INK, 0.94))
		h._box(x, 954, w, 5, tone)
		if key != "":
			var push := 4.0 if fmod(time, 0.9) < 0.3 else 0.0
			h._box(x + 36, 972 + push, key_w, 60, tone)
			h._box(x + 36, 1032, key_w, 6, tone.darkened(0.5))
			h.draw_string(font, Vector2(x + 60, 1019 + push), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, INK)
		h.draw_string(font, Vector2(x + w - words_w - 36, 1019), lesson[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 46, PALE)
	var body: Vector2 = h._screen(game.player.get_body_center())
	if praise > 0.0 and step_now != LEAVE:
		h._txt(body.x, body.y - 110.0 - roundf(30.0 * (1.0 - praise)), "좋아!", 48, Color(MINT, minf(1.0, praise * 3.0)), true)
	elif shocked > 0.0:
		h._tag(body, _keys("대시!", "SPACE!"), RED, 44)
	var left := eta()
	if left < 1.2:
		# The same closing ring as in the fight: white, then gold means press.
		var gold: bool = left <= PlayerController.PARRY_WINDOW_DURATION
		var radius: float = (PlayerController.PARRY_RADIUS + 185.0 * maxf(left, 0.0)) * game.stage.cam_scale
		h.draw_arc(body, radius, 0, TAU, 24, INK, 11)
		h.draw_arc(body, radius, 0, TAU, 24, GOLD if gold else PALE, 9 if gold else 5)
		h._tag(body, _keys("패링!", "우클릭!") if gold else "아직…", GOLD if gold else PALE, 60 if gold else 36)
	if step_now == LEAVE:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), smoothstep(0.55, LEAVE_TIME - 0.1, leave)))
	elif time < 0.6:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), 1.0 - time / 0.6))
