class_name Hall
extends RefCounted
## The way to the lab: up the stairs, left along the dark corridor, and round the glass corner to
## the lab door. The four moves come up on the way as things that happen: the teacher's error
## windows pop up in the student's face, a fallen cable bars the floor, and gold packets fly out of
## the sealed door until they are sent back and break it. Nothing here can hurt or fail the visitor,
## and the three-minute clock has not started.
##
## The place is modelled by tools/make_hallway.py as a real plan in meters (X east, Z south). The
## 2D game sees one leg of it at a time: at the corner the whole plan turns a quarter round the
## student, so "left" stays the way ahead.

const MODEL := preload("res://assets/models/hallway.glb")
const FLOOR_SHADER := preload("res://scenes/stage25d/floor.gdshader")
const Classroom := preload("res://scenes/stage25d/classroom.gd")
const View := preload("res://scenes/stage25d/view_25d.gd")
const PICTURES := "res://assets/sprites/hall/%s.png"

enum { WALK, ATTACK, DASH, PARRY, DOOR, LEAVE }
## The middle of the corner on the plan (meters), and where the 2D game has it.
const CORNER := Vector2(-2.6, 2.6)
const CORNER_AT := Vector2(2740.0, 710.0)
## The wall line of both legs, and where the feet may go in front of it.
const BACK := 450.0
const NEAR := 890.0
const STAIRS := Vector2(4725.0, 5115.0)
const LANDING := 1530.0
const SPAWN := Vector2(4920.0, 1490.0)
## Error windows that pop up one after the other.
const WINDOWS := [4360.0, 4180.0, 4000.0]
const WINDOW_HITS := 2
const WINDOW_WORDS := ["출입 금지", "권한 없음", "접속 거부"]
## The cable's live stretch of floor: only a dash gets across.
const STRIP := Vector2(3460.0, 3620.0)
const TURN_FROM := 2900.0
const TURN_TIME := 0.6
const DOOR_AT := Vector2(1160.0, 480.0)
## Packets come once the door is in sight.
const PACKET_SIGHT := 2420.0
const PACKET_WAIT := 0.9
const PARRIES := 2
const LEAVE_TIME := 1.15
const SKIP_HOLD := 0.7
## Left alone this long, the game goes back to the title for the next visitor.
const IDLE_LIMIT := 45.0
const ROUTE := 4320.0
const RED := Color("ff2a50")
const GOLD := Color("ffd35a")
const MINT := Color("49f6d1")
const INK := Color("101127")
const PALE := Color("fff5dc")

var game: Node
var root: Node3D
var plan: Node3D
var walls: Array[Dictionary] = []
var lamps: Array[OmniLight3D] = []
var on := false
var step_now := WALK
var time := 0.0
## 0 = looking north along the first corridor, 1 = looking east along the second.
var turn := 0.0
var turning := false
var turn_age := 0.0
var turn_from := Vector2.ZERO
var window_now := 0
var window_left := WINDOW_HITS
var window_shake := 0.0
var window_age := -1.0
var window_y := 690.0
var shocked := 0.0
var packet := Vector2.ZERO
var packet_speed := 400.0
var flying := false
var returning := false
var wait := 0.0
var parried := 0
var missed := 0
var seal_shake := 0.0
var leave := 0.0
var skip := 0.0
var skip_armed := false
var quiet := 0.0
## Seconds without a step forward: only then do arrows show the way.
var still := 0.0
var last_at := Vector2.ZERO
var doors: Array[Node3D] = []
var student_light: OmniLight3D
var door_light: OmniLight3D
var spark_light: OmniLight3D
var flicker: Array[Light3D] = []

func _init(owner_arena: Node) -> void:
	game = owner_arena
	_build(game.stage.view)

# ------------------------------------------------------------------ the place
static func spot(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3((p.x - 960.0) * View.S, h, (p.y - 600.0) * View.S * View.DEPTH)

## Where a point of the plan is in the 2D game, with the plan turned this far (0..1).
static func seen(p: Vector2, turned: float) -> Vector2:
	return CORNER_AT + (p - CORNER).rotated(-turned * PI * 0.5) * 100.0

static func planned(p: Vector2, turned: float) -> Vector2:
	return CORNER + ((p - CORNER_AT) / 100.0).rotated(turned * PI * 0.5)

func _build(view: SubViewport) -> void:
	root = Node3D.new()
	root.name = "Hallway"
	root.visible = false
	view.add_child(root)
	plan = MODEL.instantiate()
	root.add_child(plan)
	var made := {}
	for mesh: MeshInstance3D in plan.find_children("*", "MeshInstance3D", true, false):
		var source: Material = mesh.mesh.surface_get_material(0)
		var key := source.resource_name
		if not made.has(key):
			made[key] = _material(key, source)
		mesh.material_override = made[key]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not mesh.name.begins_with("L_"):
			walls.append({"mesh": mesh, "east": mesh.name.begins_with("E_")})
		if mesh.name.contains("Door"):
			doors.append(mesh)
	# On the plan: x, z, height, color, strength, reach.
	# White tubes with dark between them; color only where it means something.
	for lamp: Array in [
			[21.6, 1.7, 2.3, "cfdcff", 2.0, 5.2], [19.2, 1.2, 2.2, "d5e4ff", 1.2, 4.6],
			[13.0, 1.7, 2.3, "cfdcff", 2.2, 5.4], [7.4, 1.7, 2.3, "cfdcff", 2.0, 5.4],
			[1.9, 1.7, 2.3, "cfdcff", 2.0, 5.2], [-7.5, 1.6, 1.6, "7f9cff", 0.8, 4.5],
			[19.2, 8.4, 1.0, "9db8ff", 1.5, 5.0], [9.65, 7.6, 2.2, "bfe0cf", 1.5, 5.6],
			[3.0, 8.4, 2.2, "8fa4d8", 1.0, 5.5], [-7.4, -9.0, 2.0, "ffc58a", 1.8, 5.5],
			[24.8, 1.1, 1.9, "35ff94", 0.6, 2.6], [15.8, 0.7, 1.5, "ff5050", 0.35, 1.8],
			[-1.7, -3.8, 2.3, "c4dcff", 2.2, 5.4], [-1.7, -10.0, 2.3, "c4dcff", 1.7, 4.8],
			[-0.7, -15.48, 1.8, "ffb060", 1.3, 3.0]]:
		var l := _lamp(Vector2(lamp[0], lamp[1]), lamp[2], Color(lamp[3]), lamp[4], lamp[5])
		if lamp[0] in [13.0, -1.7]:
			flicker.append(l)
	door_light = _lamp(Vector2(-0.7, -13.2), 1.3, Color("63dcff"), 2.0, 4.0)
	spark_light = _lamp(Vector2(5.4, 2.4), 0.7, Color("ff6a7c"), 1.2, 3.4)
	student_light = Classroom.omni(root, Vector3.ZERO, Color("cfdcff"), 1.5, 4.4)

func _lamp(at: Vector2, h: float, color: Color, strength: float, reach: float) -> OmniLight3D:
	var l := Classroom.omni(root, Vector3.ZERO, color, strength, reach)
	l.set_meta("energy", strength)
	l.set_meta("at", Vector3(at.x, h, at.y))
	lamps.append(l)
	return l

## Turns the whole plan round the corner; a wall seen from behind or edge-on is left out.
func _orient() -> void:
	var place := Transform3D(Basis(Vector3.UP, turn * PI * 0.5), spot(CORNER_AT)) * Transform3D(Basis.IDENTITY, Vector3(-CORNER.x, 0.0, -CORNER.y))
	plan.transform = Transform3D(View.SHEAR, Vector3.ZERO) * place
	for l in lamps:
		l.position = View.SHEAR * (place * (l.get_meta("at") as Vector3))
	for w in walls:
		w.mesh.visible = (sin(turn * PI * 0.5) if w.east else cos(turn * PI * 0.5)) > 0.03

func _tiles() -> ShaderMaterial:
	var tiles := ShaderMaterial.new()
	tiles.shader = FLOOR_SHADER
	tiles.set_shader_parameter("own_space", 1.0)
	tiles.set_shader_parameter("tile_a", Color("8d887c"))
	tiles.set_shader_parameter("tile_b", Color("8a8579"))
	tiles.set_shader_parameter("grout", Color("7c776c"))
	tiles.set_shader_parameter("tile_size", 0.6)
	tiles.set_shader_parameter("uneven", 0.2)
	tiles.set_shader_parameter("grain", 0.09)
	tiles.set_shader_parameter("arena_min", Vector2(-1000, -1000))
	tiles.set_shader_parameter("arena_max", Vector2(1000, 1000))
	return tiles

func _material(key: String, source: Material) -> Material:
	var kind := key.get_slice(":", 0)
	var rest := key.get_slice(":", 1)
	if kind == "glow":
		return Classroom.glow_mat(Color(rest), 2.4)
	if kind == "floor":
		return _tiles()
	var m := StandardMaterial3D.new()
	if kind in ["shade", "moon", "gloss", "gleam"]:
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
		m.emission_energy_multiplier = {"exit": 0.8, "lab_window": 1.1}.get(rest, 0.10)
	return m

## Called by the stage each frame, after the lab's own lights were set.
func light(env: Environment, now: float) -> void:
	env.ambient_light_color = Color("46527e")
	env.ambient_light_energy = 0.75
	env.volumetric_fog_density = 0.004
	var p: Vector2 = game.player.position
	student_light.position = View.SHEAR * spot(p + Vector2(0.0, 30.0), 1.7)
	for l in flicker:
		# A tired tube: a short dip every few seconds, well under three a second.
		var at: Vector3 = l.get_meta("at")
		var dip: bool = fmod(now + at.x, 5.3) < 0.09 and not game.stage.fx.calm
		l.light_energy = float(l.get_meta("energy")) * (0.45 if dip else 1.0)
	spark_light.light_energy = 1.1 + 0.5 * sin(now * 9.0) if step_now <= DASH else 0.0
	var open := clampf(leave / 0.45, 0.0, 1.0)
	var sealed := step_now < DOOR
	door_light.light_color = Color("ff5a70") if sealed else Color("63dcff")
	door_light.light_energy = (1.5 if sealed else 2.6) + 0.4 * sin(now * 2.0) + 5.0 * open
	# The leaves swing inward: seen from the front they narrow toward their hinges.
	var narrow := lerpf(1.0, 0.12, smoothstep(0.0, 1.0, open))
	for door in doors:
		var hinge := -14.4 if door.name.contains("DoorL") else -12.0
		door.scale.z = narrow
		door.position.z = hinge * (1.0 - narrow)

## Where the camera looks: ahead of the student, and up from the stairs.
func look() -> Vector2:
	var p: Vector2 = game.player.position
	var climbing := clampf((p.y - 900.0) / 200.0, 0.0, 1.0) * (1.0 - turn)
	return Vector2(p.x - lerpf(260.0, 0.0, climbing), maxf(540.0, p.y - 390.0))

func view_rect() -> Rect2:
	var a := lerpf(1850.0, 690.0, turn)
	var b := lerpf(5530.0, 3700.0, turn)
	return Rect2(a, 0.0, b - a, lerpf(1640.0, 1080.0, turn))

## 0 at the foot of the stairs, 1 at the lab door: how clearly the music comes through.
func nearness() -> float:
	var p: Vector2 = game.player.position
	var left := p.x - DOOR_AT.x if turn > 0.5 else p.x - CORNER_AT.x + 1580.0 + maxf(0.0, p.y - 900.0)
	return clampf(1.0 - left / ROUTE, 0.0, 1.0)

# ------------------------------------------------------------------ flow
func begin() -> void:
	on = true
	step_now = WALK
	time = 0.0
	turn = 0.0
	turning = false
	turn_age = 0.0
	window_now = 0
	window_left = WINDOW_HITS
	window_shake = 0.0
	window_age = -1.0
	shocked = 0.0
	flying = false
	returning = false
	wait = 0.35
	parried = 0
	missed = 0
	seal_shake = 0.0
	leave = 0.0
	skip = 0.0
	skip_armed = false
	quiet = 0.0
	still = 0.0
	_show(true)
	_orient()
	game.boss.set_active_enabled(false)
	var player: PlayerController = game.player
	player.position = SPAWN
	player.facing = Vector2.UP
	player.obstacle = null
	player.read_cursor = _aim
	player.wait_for_release = true
	player.set_controls_enabled(true)
	_fence()
	game.stage.focus = look()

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
	player.led = Vector2.ZERO
	player.pace = 1.0
	game.stage.focus = View.VIEW_CENTER
	game.impact_rings.clear()
	game._muffle(false, 0.0)

func _show(hall: bool) -> void:
	root.visible = hall
	game.stage.room.root.visible = not hall
	game.boss.visible = not hall

## Where the feet may go: real walls, the stairwell, and an error window in the face.
func _fence() -> void:
	var player: PlayerController = game.player
	var p := player.position
	if turning:
		player.area_min = Vector2(-9000, -9000)
		player.area_max = Vector2(9000, 9000)
	elif turn > 0.5:
		player.area_min = Vector2(730.0, 440.0 if step_now == LEAVE else 500.0)
		player.area_max = Vector2(2950.0, NEAR)
	elif p.y > NEAR + 2.0:
		player.area_min = Vector2(STAIRS.x, 500.0)
		player.area_max = Vector2(STAIRS.y, LANDING)
	else:
		player.area_min = Vector2(2000.0, 500.0)
		player.area_max = Vector2(5380.0, LANDING if p.x > STAIRS.x and p.x < STAIRS.y else NEAR)
	if window_now < WINDOWS.size() and not turning and p.y <= NEAR + 2.0:
		player.area_min.x = WINDOWS[window_now] + 125.0

func _aim() -> Vector2:
	var body: Vector2 = game.player.get_body_center()
	if window_age >= 0.0 and window_now < WINDOWS.size():
		return Vector2(WINDOWS[window_now], body.y)
	if step_now == PARRY and flying:
		return packet
	return body + game.player.facing * 100.0

func _pass(next: int) -> void:
	step_now = next
	game._play_cue(&"permission_ok")

func step(delta: float) -> void:
	time += delta
	shocked = maxf(0.0, shocked - delta)
	window_shake = maxf(0.0, window_shake - delta)
	seal_shake = maxf(0.0, seal_shake - delta)
	var player: PlayerController = game.player
	if step_now == LEAVE:
		leave += delta
		player.position.x = move_toward(player.position.x, DOOR_AT.x, 420.0 * delta)
		if leave >= LEAVE_TIME:
			game.leave_hall()
		return
	# Held, not tapped, so a curious press never skips the walk.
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
	still = 0.0 if player.position.distance_to(last_at) > 2.0 else still + delta
	last_at = player.position
	if turning:
		_round_the_corner(delta, player)
		return
	match step_now:
		WALK:
			if player.position.y < NEAR + 10.0:
				_pass(ATTACK)
		ATTACK:
			_popup(delta, player)
		DASH:
			_current(player)
		PARRY:
			if turn < 0.5:
				if player.position.x < TURN_FROM:
					turning = true
					turn_from = planned(player.position, 0.0)
					player.led = Vector2.LEFT
			elif player.position.x < PACKET_SIGHT or flying:
				_packets(delta, player)
		DOOR:
			if absf(player.position.x - DOOR_AT.x) < 150.0 and player.position.y < 600.0:
				step_now = LEAVE
				player.led = Vector2.UP
				player.pace = 0.55
				game._play_cue(&"boss_reflect_arrival")
	_fence()

## The student runs on while the building turns: a real right turn, with "left" still the way ahead.
func _round_the_corner(delta: float, player: PlayerController) -> void:
	turn_age = minf(1.0, turn_age + delta / TURN_TIME)
	turn = smoothstep(0.0, 1.0, turn_age)
	player.position = seen(turn_from.lerp(CORNER, turn), turn)
	player.afterimages.clear()
	if turn_age >= 1.0:
		turning = false
		turn = 1.0
		player.led = Vector2.ZERO
	_orient()
	_fence()

## An error window jumps up in front of the student and slides to stay in the way.
func _popup(delta: float, player: PlayerController) -> void:
	if window_age < 0.0:
		if player.position.x - WINDOWS[window_now] < 440.0:
			window_age = 0.0
			window_y = player.position.y
			game._play_cue(&"dash_ready")
		return
	window_age += delta
	window_y = lerpf(window_y, player.position.y, 1.0 - exp(-delta * 9.0))

## The student's swing, sent here by the arena instead of at the teacher.
func swing(origin: Vector2, direction: Vector2, reach: float, half_angle: float, variant: int) -> void:
	if window_age < 0.0 or window_now >= WINDOWS.size():
		return
	var at: float = WINDOWS[window_now]
	var hit := Vector2(at + 80.0, origin.y)
	if origin.distance_to(hit) > reach or absf(direction.angle_to(hit - origin)) > half_angle:
		return
	window_left -= 1
	window_shake = 0.16
	game._play_cue(game.STRIKES[variant])
	game._spawn_ring(hit, SignalFX.MINT, 80)
	game.impact_rings.back()["contact"] = hit
	game.impact_rings.back()["normal"] = Vector2.RIGHT
	game.player.hold(2)
	game.stage.fx.kick(0.3)
	if window_left > 0:
		return
	for lift in [0.4, 1.0, 1.6]:
		game.stage.fx.burst(game.stage.to_3d(Vector2(at, window_y), lift), RED if lift != 1.0 else PALE, true)
	game._play_cue(&"boss_mic_impact")
	game.stage.fx.kick(0.7)
	window_now += 1
	window_left = WINDOW_HITS
	window_age = -1.0
	if window_now == WINDOWS.size():
		_pass(DASH)

func _current(player: PlayerController) -> void:
	var x := player.position.x
	if x < STRIP.x:
		_pass(PARRY)
	elif x < STRIP.y and player.state != PlayerController.State.DASH:
		if x < STRIP.y - 0.4 * (STRIP.y - STRIP.x):
			# Most of the way over: be kind.
			player.position.x = STRIP.x - 4.0
			return
		player.position.x = STRIP.y + 4.0
		if player.knockback_velocity == Vector2.ZERO:
			shocked = 0.9
			player.hurt_flash_timer = 0.2
			player.knockback_velocity = Vector2(520.0, 0.0)
			game._play_cue(&"hit")
			game.stage.fx.burst(game.stage.to_3d(player.position, 0.4), RED)
			game.stage.fx.kick(0.4)

## Seconds until the packet reaches the guard, on the same scale as in the fight.
func eta() -> float:
	if not flying or returning:
		return INF
	return (packet.distance_to(game.player.get_body_center()) - PlayerController.PARRY_RADIUS) / packet_speed

## The first packet, and any after a miss, comes in slow motion and waits for the button.
func _teaching() -> bool:
	return missed > 0 or parried == 0

func _packets(delta: float, player: PlayerController) -> void:
	player.pace = 1.0
	if returning:
		packet = packet.move_toward(DOOR_AT, 2000.0 * delta)
		if packet.distance_to(DOOR_AT) < 8.0:
			returning = false
			flying = false
			parried += 1
			wait = PACKET_WAIT
			seal_shake = 0.25
			game.stage.fx.burst(game.stage.to_3d(DOOR_AT, 1.0), GOLD, true)
			game.stage.fx.kick(0.6)
			game._play_cue(&"boss_reflect_arrival")
			if parried >= PARRIES:
				for lift in [0.5, 1.2, 1.9]:
					game.stage.fx.burst(game.stage.to_3d(DOOR_AT, lift), RED, true)
				game.stage.fx.kick(0.9)
				_pass(DOOR)
		return
	if not flying:
		wait -= delta
		if wait <= 0.0:
			flying = true
			packet = DOOR_AT
			# The same flight time from near and far, so the beat can be learned.
			packet_speed = clampf(DOOR_AT.distance_to(player.get_body_center()) / 1.6, 220.0, 620.0)
			game._play_cue(&"boss_gold_launch")
		return
	var left := eta()
	var slow := clampf(left / 0.45, 0.14, 1.0) if _teaching() else 1.0
	if left > 0.02 or not _teaching():
		packet = packet.move_toward(player.get_body_center(), packet_speed * slow * delta)
	if _teaching():
		player.pace = slow if left > 0.06 else 0.0
	if left <= 0.04 and player.is_parrying():
		returning = true
		missed = 0
		player.pace = 1.0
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
		player.knockback_velocity = Vector2(420.0, 0.0)
		game._play_cue(&"hit")

# ------------------------------------------------------------------ drawing
func floor_layer(c: CanvasItem) -> void:
	if turning:
		return
	if still > 1.4 and step_now in [WALK, ATTACK, PARRY, DOOR] and window_age < 0.0 and not flying:
		_arrows(c)
	if step_now <= DASH:
		_live_cable(c)
	if step_now == DOOR:
		var glow := 0.5 + 0.2 * sin(time * 4.0)
		for i in 4:
			c.draw_rect(Rect2(DOOR_AT.x - 120.0 - i * 12.0, 456.0 + i * 36.0, 240.0 + i * 24.0, 36.0), Color(MINT, glow * (0.30 - i * 0.07)))

func _live_cable(c: CanvasItem) -> void:
	var mid := (STRIP.x + STRIP.y) * 0.5
	var beat := floorf(time * 9.0)
	# Scorched, humming floor; the arcs jump between a few fixed points of the cable.
	for y in range(456, 966, 12):
		var ragged := 10.0 * sin(y * 0.13) + 8.0 * sin(y * 0.31 + 1.7)
		var half := (STRIP.y - STRIP.x) * 0.5 + snappedf(ragged, 6.0)
		c.draw_rect(Rect2(mid - half, y, half * 2.0, 12.0), Color(RED, 0.20 + 0.05 * sin(time * 6.0 + y * 0.02)))
	var cable := PackedVector2Array()
	for n in 18:
		cable.append(Vector2(mid - 12.0 + 26.0 * sin(n * 0.9) * minf(1.0, n * 0.3), 470.0 + n * 29.0).snapped(Vector2(6, 6)))
	c.draw_polyline(cable, Color("0c0c14"), 12.0)
	for k in 4:
		var from: Vector2 = cable[(int(beat) * 5 + k * 5) % cable.size()]
		var side := -1.0 if k % 2 else 1.0
		var arc := PackedVector2Array([from])
		for n in 4:
			arc.append((from + Vector2(side * (n + 1) * 20.0, 15.0 * sin(beat * 2.1 + n * 2.7 + k))).snapped(Vector2(6, 6)))
		c.draw_polyline(arc, RED, 12.0)
		c.draw_polyline(arc, Color("ffe3e6"), 6.0)

## Which way to go from here, for someone who has stopped.
func _ahead(p: Vector2) -> Vector2:
	if turn < 0.5:
		return Vector2.UP if p.y > 760.0 and p.x > STAIRS.x - 10.0 else Vector2.LEFT
	if step_now == DOOR and p.x < DOOR_AT.x + 260.0:
		return p.direction_to(DOOR_AT)
	return Vector2.LEFT

func _arrows(c: CanvasItem) -> void:
	var p: Vector2 = game.player.position
	var way := _ahead(p)
	for k in 3:
		var at := p + way * (130.0 + k * 95.0)
		var a := smoothstep(1.4, 1.9, still) * (0.25 + 0.4 * maxf(0.0, sin(time * 5.0 - k * 1.1)))
		var side := way.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([at + way * 26.0, at - way * 14.0 + side * 30.0, at - way * 14.0 - side * 30.0]), Color(MINT, a))

func upper_layer(c: CanvasItem) -> void:
	if window_age >= 0.0 and window_now < WINDOWS.size():
		var pop := minf(1.0, window_age / 0.12)
		pop = pop + 0.12 * sin(pop * PI)
		var jolt := Vector2(roundf(10.0 * sin(time * 70.0)), 0.0) if window_shake > 0.0 else Vector2(0.0, roundf(4.0 * sin(time * 3.0)))
		c.draw_rect(Rect2(WINDOWS[window_now] - 100.0, window_y - 6.0, 200.0, 18.0), Color(0, 0, 0, 0.4))
		_error_window(c, Vector2(WINDOWS[window_now], window_y - 122.0) + jolt, Vector2(236, 168) * pop, WINDOW_WORDS[window_now], 1.0 - float(window_left) / WINDOW_HITS, window_shake > 0.0)
	if flying:
		var p := packet.snapped(Vector2(2, 2))
		var back: Vector2 = (packet - game.player.get_body_center()).normalized() * (1.0 if not returning else -1.0)
		for i in 4:
			var size := Vector2(14, 14) * (1.0 - i * 0.2)
			c.draw_rect(Rect2((p + back * (18.0 + i * 16.0)).round() - size * 0.5, size), Color(GOLD, 0.6 - i * 0.13))
		SignalFX.diamond(c, p, 22.0, INK, GOLD if not returning else MINT)

func _error_window(c: CanvasItem, center: Vector2, size: Vector2, words: String, hurt: float, struck: bool) -> void:
	var r := Rect2(center - size * 0.5, size)
	c.draw_rect(Rect2(r.position + Vector2(8, 8), r.size), Color(0, 0, 0, 0.45))
	c.draw_rect(r, Color("3a3d55"))
	c.draw_rect(r.grow(-6), Color.WHITE if struck else Color("d8dbe8"))
	if size.x < 200.0:
		return
	c.draw_rect(Rect2(r.position + Vector2(6, 6), Vector2(r.size.x - 12, 34)), Color("c01f3f"))
	c.draw_string(SignalFX.FONT, r.position + Vector2(16, 33), "오류", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PALE)
	c.draw_rect(Rect2(r.end.x - 34, r.position.y + 13, 20, 20), PALE)
	var wide := SignalFX.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x
	c.draw_string(SignalFX.FONT, Vector2(roundf(center.x - wide * 0.5), r.end.y - 42.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color("2a2c44"))
	if hurt > 0.0:
		# Cracks run out from where the blade landed.
		var at := r.position + r.size * Vector2(0.62, 0.55)
		for n in 7:
			var way := Vector2.from_angle(n * 0.9 + 0.3)
			var knee := at + way * 34.0 + way.orthogonal() * 8.0
			c.draw_polyline(PackedVector2Array([at, knee, (knee + way * 46.0).clamp(r.position, r.end)]), Color("2a2c44"), 5.0)

func _keys(pad: String, keyboard: String) -> String:
	return pad if Pad.on else keyboard

## The one thing to do now, as [key, words]; empty while nothing is in the way.
func _hint() -> Array:
	var x: float = game.player.position.x
	match step_now:
		WALK: return [_keys("스틱", "WASD"), "위로"] if time > 1.0 else []
		ATTACK: return [_keys("공격", "좌클릭"), "꾹 누르기"] if window_age > 0.1 else []
		DASH: return [_keys("대시", "SPACE"), "뛰어넘기"] if x < STRIP.y + 460.0 else []
	return []

func _chip(h: Node2D, at: Vector2, key: String, words: String, tone: Color, alpha: float) -> void:
	var font: Font = h.FONT
	var key_w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 32.0
	var w := key_w + 20.0 + font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x + 36.0
	var x := roundf(at.x - w * 0.5)
	var y := roundf(at.y)
	h._box(x, y, w, 66, Color(INK, 0.88 * alpha))
	var push := 4.0 if fmod(time, 0.9) < 0.3 else 0.0
	h._box(x + 10, y + 52, key_w, 6, Color(tone.darkened(0.5), alpha))
	h._box(x + 10, y + 6 + push, key_w, 46, Color(tone, alpha))
	h.draw_string(font, Vector2(x + 26, y + 42 + push), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(INK, alpha))
	h.draw_string(font, Vector2(x + key_w + 28, y + 46), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(PALE, alpha))

func screen(h: Node2D) -> void:
	var hold := _keys("START", "Enter") + " 꾹: 건너뛰기"
	var wide: float = h.FONT.get_string_size(hold, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	h.draw_string(h.FONT, Vector2(1890.0 - wide, 48), hold, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(PALE, 0.55 if skip <= 0.0 else 1.0))
	h._box(1890.0 - wide, 58, wide * clampf(skip / SKIP_HOLD, 0.0, 1.0), 6, PALE)
	var body: Vector2 = h._screen(game.player.get_body_center())
	if turn > 0.99 and step_now <= PARRY:
		# On the door, which is taller than the effect layers of the room.
		var jolt := Vector2(roundf(8.0 * sin(time * 70.0)), 0.0) if seal_shake > 0.0 else Vector2.ZERO
		h.draw_set_transform(h._screen(Vector2.ZERO), 0.0, Vector2.ONE * game.stage.cam_scale)
		_error_window(h, Vector2(DOOR_AT.x, 346.0) + jolt, Vector2(236, 150), "잠김", float(parried) / PARRIES, seal_shake > 0.0)
		h.draw_set_transform(Vector2.ZERO)
	var hint := _hint()
	if not hint.is_empty():
		_chip(h, body + Vector2(0.0, -176.0), hint[0], hint[1], RED.lightened(0.35) if shocked > 0.0 else MINT, 1.0)
	var left := eta()
	if left < 1.2:
		# The same closing ring as in the fight: white, then gold means press.
		var gold: bool = left <= PlayerController.PARRY_WINDOW_DURATION
		var radius: float = (PlayerController.PARRY_RADIUS + 185.0 * maxf(left, 0.0)) * game.stage.cam_scale
		h.draw_arc(body, radius, 0, TAU, 24, INK, 11)
		h.draw_arc(body, radius, 0, TAU, 24, GOLD if gold else PALE, 9 if gold else 5)
		if gold or _teaching():
			h._tag(body, _keys("패링!", "우클릭!") if gold else "아직…", GOLD if gold else PALE, 60 if gold else 36)
	if step_now == LEAVE:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), smoothstep(0.55, LEAVE_TIME - 0.1, leave)))
	elif time < 0.6:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), 1.0 - time / 0.6))
