class_name Hall
extends RefCounted
## The way to the lab, and the first half minute of the story: up the stairs, left along the dark
## corridor, round the glass corner and up to the lab, on the right-hand wall as in the real
## school. The view never turns. The teacher speaks over the
## school's loudspeakers while the student walks, and the bugs that got out of the student's old
## code are the first opponents: a small one to hit, a big one that throws gold (parry) and charges
## along red (dodge), with the teacher's own signs. Nothing here can hurt or fail the visitor, and
## the three-minute clock has not started.
##
## The place is modelled by tools/make_hallway.py in meters (X east, Z south).

const MODEL := preload("res://assets/models/hallway.glb")
const FLOOR_SHADER := preload("res://scenes/stage25d/floor.gdshader")
const Classroom := preload("res://scenes/stage25d/classroom.gd")
const View := preload("res://scenes/stage25d/view_25d.gd")
const PICTURES := "res://assets/sprites/hall/%s.png"
const BUG := preload("res://assets/sprites/hall/bug.png")
const BUG_BIG := preload("res://assets/sprites/hall/bug_big.png")

enum { WALK, BUG_ONE, QUIET, BUG_TWO, DOOR, LEAVE }
## What a bug is doing. GOLD, FLYING and RED are the big one's lessons.
enum Mood { ARRIVE, CRAWL, GOLD, FLYING, DIZZY, RED, CHARGE, STUCK }
## Where the plan's origin is in the 2D game.
const ORIGIN := Vector2(3000.0, 450.0)
## Where the feet may go: the stairwell, the first corridor, the lab's corridor (the passage).
const NEAR := 890.0
const STAIRS := Vector2(4725.0, 5115.0)
const LANDING := 1530.0
const PASSAGE := Vector2(2530.0, 2950.0)
const TOP_FAR := -1290.0
const SPAWN := Vector2(4920.0, 1490.0)
## The open half of the lab's double door, in the right-hand wall.
const DOOR_AT := Vector2(3000.0, -930.0)
const HINGE := Vector3(0.1, 0.0, -14.4)
const BUG_AT := Vector2(3960.0, 710.0)
const BUG_SIGHT := 640.0
const BIG_AT := Vector2(2740.0, -900.0)
## The bug appears when the student gets this far.
const BIG_SIGHT := -560.0
## While it fights, the student stays on this side of the passage.
const LINE_AT := -370.0
## Nobody fights in here at full speed: walking pace, and slower up the stairs.
const STROLL := 0.72
const CLIMB := 0.5
const BUG_HITS := 3
const BIG_HITS := 5
## The big bug keeps the student this far off until a shot has come back: a parry needs room.
const BIG_ROOM := 310.0
const LANE_HALF := 74.0
const CHARGE_SPEED := 1150.0
const PACKET_FLIGHT := 1.9
## Two good parries: the first shot slows down and waits for the button, the second does not.
const PARRIES := 2
const LEAVE_TIME := 1.15
const SKIP_HOLD := 0.7
## Left alone this long, the game goes back to the title for the next visitor.
const IDLE_LIMIT := 45.0
const ROUTE := 4400.0
## A line stays up at least this long before the next may replace it, and at most this long.
const LINE_LEAST := 2.8
const LINE_MOST := 5.6
const LETTER := 0.05
const RED := Color("ff2a50")
const GOLD := Color("ffd35a")
const MINT := Color("49f6d1")
const INK := Color("101127")
const PALE := Color("fff5dc")

var game: Node
var root: Node3D
var plan: Node3D
var lamps: Array[OmniLight3D] = []
var on := false
var step_now := WALK
var time := 0.0
# The bug on stage, if any.
var bug_on := false
var bug_big := false
var bug_at := Vector2.ZERO
var bug_hits := 0
var bug_age := 0.0
var bug_shake := 0.0
var bug_push := 0.0
var mood := Mood.ARRIVE
var mood_age := 0.0
var lane_from := Vector2.ZERO
var lane_to := Vector2.ZERO
var red_misses := 0
var red_done := false
## Fixed: the bug is a line of working code now, flying into the sword.
var mend := -1.0
var mend_at := Vector2.ZERO
var mended := 0
var packet := Vector2.ZERO
var packet_speed := 400.0
var flying := false
var returning := false
var parried := 0
var missed := 0
var shocked := 0.0
# The teacher's voice.
var said := 0
var asked: Array[int] = []
var line := -1
var line_age := 0.0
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
var bug_light: OmniLight3D
var flicker: Array[Light3D] = []

func _init(owner_arena: Node) -> void:
	game = owner_arena
	_build(game.stage.view)

# ------------------------------------------------------------------ the place
static func spot(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3((p.x - 960.0) * View.S, h, (p.y - 600.0) * View.S * View.DEPTH)

## A point of the plan (meters) in the 2D game.
static func placed(x: float, z: float) -> Vector2:
	return ORIGIN + Vector2(x, z) * 100.0

func _build(view: SubViewport) -> void:
	root = Node3D.new()
	root.name = "Hallway"
	root.visible = false
	view.add_child(root)
	plan = MODEL.instantiate()
	root.add_child(plan)
	plan.transform = Transform3D(View.SHEAR, View.SHEAR * spot(ORIGIN))
	var made := {}
	for mesh: MeshInstance3D in plan.find_children("*", "MeshInstance3D", true, false):
		var source: Material = mesh.mesh.surface_get_material(0)
		var key := source.resource_name
		if not made.has(key):
			made[key] = _material(key, source)
		mesh.material_override = made[key]
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh.name.contains("DoorL"):
			doors.append(mesh)
	# On the plan: x, z, height, color, strength, reach.
	# White tubes with dark between them; color only where it means something.
	for lamp: Array in [
			[21.6, 1.7, 2.3, "cfdcff", 2.0, 5.2], [19.2, 1.2, 2.2, "d5e4ff", 1.2, 4.6],
			[13.0, 1.7, 2.3, "cfdcff", 2.2, 5.4], [7.4, 1.7, 2.3, "cfdcff", 2.0, 5.4],
			[1.9, 1.7, 2.3, "cfdcff", 2.0, 5.2], [-7.5, 1.6, 1.6, "7f9cff", 0.8, 4.5],
			[19.2, 8.4, 1.0, "9db8ff", 1.5, 5.0], [9.65, 7.6, 2.2, "bfe0cf", 1.5, 5.6],
			[3.0, 8.4, 2.2, "8fa4d8", 1.0, 5.5], [-7.4, -6.6, 2.0, "ffc58a", 1.7, 5.0],
			[-7.4, -14.0, 2.0, "ffc58a", 1.5, 5.0],
			[24.8, 1.1, 1.9, "35ff94", 0.6, 2.6], [15.8, 0.7, 1.5, "ff5050", 0.35, 1.8],
			[-2.6, -3.4, 2.3, "b9ccff", 1.4, 4.6], [-2.6, -9.2, 2.3, "c4dcff", 1.3, 4.8],
			[-2.6, -16.4, 2.0, "d5e0ff", 1.5, 4.6], [3.2, -6.8, 1.8, "8fb4c8", 0.9, 4.2],
			[4.4, -14.6, 1.9, "7fd8ff", 1.6, 5.6], [-0.4, -15.4, 1.8, "ffb060", 0.7, 2.2]]:
		var l := _lamp(Vector2(lamp[0], lamp[1]), lamp[2], Color(lamp[3]), lamp[4], lamp[5])
		if lamp[0] == 13.0 or lamp[1] == -9.2:
			flicker.append(l)
	door_light = _lamp(Vector2(-0.5, -13.4), 1.3, Color("63dcff"), 2.6, 5.4)
	bug_light = Classroom.omni(root, Vector3.ZERO, Color("ff4a64"), 0.0, 4.2)
	student_light = Classroom.omni(root, Vector3.ZERO, Color("cfdcff"), 1.5, 4.4)

func _lamp(at: Vector2, h: float, color: Color, strength: float, reach: float) -> OmniLight3D:
	var l := Classroom.omni(root, View.SHEAR * spot(placed(at.x, at.y), h), color, strength, reach)
	l.set_meta("energy", strength)
	lamps.append(l)
	return l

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
		m.emission_energy_multiplier = {"exit": 0.8, "lab_window": 1.1, "sign_way": 0.9}.get(rest, 0.10)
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
		var dip: bool = fmod(now + l.position.x, 5.3) < 0.09 and not game.stage.fx.calm
		l.light_energy = float(l.get_meta("energy")) * (0.45 if dip else 1.0)
	bug_light.position = View.SHEAR * spot(bug_at + Vector2(0.0, 40.0), 0.9)
	bug_light.light_color = MINT if mend >= 0.0 else Color("ff4a64")
	bug_light.light_energy = (2.6 if bug_big else 1.7) if bug_on else maxf(0.0, 3.0 * (1.0 - mend / 0.9)) if mend >= 0.0 else 0.0
	var open := clampf(leave / 0.45, 0.0, 1.0)
	var sealed := step_now < DOOR
	door_light.light_color = Color("ff5a70") if step_now == BUG_TWO else Color("63dcff")
	door_light.light_energy = (2.0 if sealed else 3.0) + 0.4 * sin(now * 2.0) + 5.0 * open
	# The far leaf swings into the lab. After the big bug it stands ajar.
	var ajar := 0.0 if sealed else 0.6 * smoothstep(0.0, 0.7, quiet_door)
	var swing_in := Basis(Vector3.UP, deg_to_rad(88.0) * smoothstep(0.0, 1.0, maxf(open, ajar)))
	for door in doors:
		door.transform = Transform3D(swing_in, HINGE - swing_in * HINGE)

## Where the camera looks: ahead of the student. It slides, it never turns.
func look() -> Vector2:
	var p: Vector2 = game.player.position
	var north := clampf((3300.0 - p.x) / 420.0, 0.0, 1.0)
	var ahead := Vector2(p.x - 260.0, maxf(560.0, p.y - 230.0))
	# On the stairs, straight up.
	ahead.x += 260.0 * clampf((p.y - 900.0) / 200.0, 0.0, 1.0)
	return ahead.lerp(Vector2(2900.0 + (p.x - 2740.0) * 0.4, p.y - 230.0 - 70.0 * clampf(-p.y / 400.0, 0.0, 1.0)), smoothstep(0.0, 1.0, north))

func view_rect() -> Rect2:
	return Rect2(1500.0, -1700.0, 4030.0, 3500.0)

## 0 at the foot of the stairs, 1 at the lab door: how clearly the music comes through.
func nearness() -> float:
	var p: Vector2 = game.player.position
	var left := absf(p.y - DOOR_AT.y) + absf(p.x - DOOR_AT.x)
	return clampf(1.0 - left / ROUTE, 0.0, 1.0)

# ------------------------------------------------------------------ flow
var quiet_door := 0.0

func begin() -> void:
	on = true
	step_now = WALK
	time = 0.0
	bug_on = false
	mend = -1.0
	mended = 0
	flying = false
	returning = false
	parried = 0
	missed = 0
	red_misses = 0
	red_done = false
	shocked = 0.0
	said = 0
	asked.clear()
	line = -1
	line_age = 0.0
	leave = 0.0
	quiet_door = 0.0
	skip = 0.0
	skip_armed = false
	quiet = 0.0
	still = 0.0
	_show(true)
	game.boss.set_active_enabled(false)
	var player: PlayerController = game.player
	player.position = SPAWN
	player.facing = Vector2.UP
	player.obstacle = null
	player.read_cursor = _aim
	player.wait_for_release = true
	player.set_controls_enabled(true)
	player.pace = CLIMB
	_fence()
	game.stage.focus = look()
	game._play_cue(&"chime")

## Puts the lab back exactly as it was.
func stop() -> void:
	if not on:
		return
	on = false
	bug_on = false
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

## Where the feet may go: the four stretches join like the real floor, and a bug bars the way.
func _fence() -> void:
	var player: PlayerController = game.player
	var p := player.position
	var low := Vector2(2000.0, 500.0)
	var high := Vector2(5380.0, NEAR)
	if p.y > NEAR + 2.0:
		low = Vector2(STAIRS.x, 500.0)
		high = Vector2(STAIRS.y, LANDING)
	elif p.y >= 500.0:
		if p.x > PASSAGE.x and p.x < PASSAGE.y:
			low.y = TOP_FAR
		if p.x > STAIRS.x and p.x < STAIRS.y:
			high.y = LANDING
	else:
		low = Vector2(PASSAGE.x, TOP_FAR)
		high = Vector2(PASSAGE.y, NEAR)
	if step_now == LEAVE:
		high.x = DOOR_AT.x + 90.0
	elif bug_on and not bug_big:
		low.x = maxf(low.x, bug_at.x + 95.0)
	elif step_now == BUG_TWO:
		# The fight stays before the lab.
		high.y = minf(high.y, LINE_AT - 30.0)
	player.area_min = low
	player.area_max = high

func _aim() -> Vector2:
	var body: Vector2 = game.player.get_body_center()
	if flying and not returning:
		return packet
	if bug_on:
		return bug_at + Vector2(0.0, -50.0)
	return body + game.player.facing * 100.0

func _pass(next: int) -> void:
	step_now = next
	quiet_door = 0.0

## Asks for the lines up to here, in order; each waits for the one before to be read.
func _say(upto: int) -> void:
	while said < upto:
		asked.append(said)
		said += 1

func _voice(delta: float) -> void:
	line_age += delta
	if not asked.is_empty() and (line < 0 or line_age >= LINE_LEAST):
		line = asked.pop_front()
		line_age = 0.0
	elif line >= 0 and line_age >= LINE_MOST:
		line = -1

## The line on screen has done its work: gone in this many seconds.
func _hush(left: float) -> void:
	line_age = maxf(line_age, LINE_MOST - left)

func step(delta: float) -> void:
	time += delta
	quiet_door += delta
	shocked = maxf(0.0, shocked - delta)
	bug_shake = maxf(0.0, bug_shake - delta)
	if mend >= 0.0:
		mend = mend + delta if mend < 1.6 else -1.0
	_voice(delta)
	var player: PlayerController = game.player
	if step_now == LEAVE:
		leave += delta
		player.position.y = move_toward(player.position.y, DOOR_AT.y, 420.0 * delta)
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
	player.pace = CLIMB if player.position.y > NEAR + 10.0 else (1.0 if bug_on else STROLL)
	match step_now:
		WALK:
			if time > 0.5:
				_say(1)
			if player.position.y < 1290.0:
				_say(2)
			# The bug waits for the voice, so nobody meets it before hearing what it is.
			if player.position.y < NEAR and player.position.x - BUG_AT.x < BUG_SIGHT and said >= 2 and asked.is_empty():
				_say(3)
				_pass(BUG_ONE)
				_appear(BUG_AT, false)
		BUG_ONE:
			if bug_on:
				_small(delta, player)
		QUIET:
			if player.position.x < 3240.0:
				_say(5)
			if player.position.y < BIG_SIGHT and asked.is_empty():
				_say(6)
				_pass(BUG_TWO)
				_appear(BIG_AT, true)
		BUG_TWO:
			if bug_on:
				_big(delta, player)
		DOOR:
			if absf(player.position.y - DOOR_AT.y) < 110.0 and player.position.x > DOOR_AT.x - 110.0:
				_pass(LEAVE)
				line = -1
				asked.clear()
				player.led = Vector2.RIGHT
				player.pace = 0.55
				game._play_cue(&"boss_reflect_arrival")
	_fence()

# ------------------------------------------------------------------ the bugs
func _appear(at: Vector2, big: bool) -> void:
	bug_on = true
	bug_big = big
	bug_at = at
	bug_hits = BIG_HITS if big else BUG_HITS
	bug_age = 0.0
	bug_push = 0.0
	_feel(Mood.ARRIVE)
	game._play_cue(&"boss_error_arm")

func _feel(next: Mood) -> void:
	mood = next
	mood_age = 0.0

## Along the corridor after the student, never past them.
func _small(delta: float, player: PlayerController) -> void:
	bug_age += delta
	mood_age += delta
	bug_push = move_toward(bug_push, 0.0, 900.0 * delta)
	if mood == Mood.ARRIVE:
		if mood_age > 1.1:
			_feel(Mood.CRAWL)
		return
	var gap := player.position.x - bug_at.x
	if gap < 420.0 or mood_age > 1.6:
		_say(4)
	bug_at.x -= bug_push * delta
	if bug_push <= 0.0 and gap > 165.0:
		bug_at.x += minf(110.0, gap - 165.0) * delta * 1.4
	bug_at.x = maxf(bug_at.x, 3500.0)
	bug_at.y = lerpf(bug_at.y, clampf(player.position.y, 600.0, NEAR), 1.0 - exp(-delta * 3.5))

func _big(delta: float, player: PlayerController) -> void:
	bug_age += delta
	mood_age += delta
	if mood in [Mood.ARRIVE, Mood.GOLD, Mood.FLYING]:
		_keep_off(delta, player)
	match mood:
		Mood.ARRIVE:
			# The sign is explained first, then shown.
			if mood_age > 2.6 and asked.is_empty() and line_age > 2.4:
				_feel(Mood.GOLD)
				game._play_cue(&"packet")
		Mood.GOLD:
			bug_at.x = move_toward(bug_at.x, clampf(player.position.x, 2620.0, 2860.0), 150.0 * delta)
			if mood_age > 1.5:
				_feel(Mood.FLYING)
				flying = true
				returning = false
				packet = bug_at + Vector2(0.0, -70.0)
				_hush(0.25)
				# The same flight time from near and far, so the beat can be learned.
				packet_speed = clampf(packet.distance_to(player.get_body_center()) / PACKET_FLIGHT, 220.0, 700.0)
				game._play_cue(&"boss_gold_launch")
		Mood.FLYING:
			_packet(delta, player)
		Mood.DIZZY:
			if parried in range(1, PARRIES) and missed < 3:
				if mood_age > 1.8:
					_feel(Mood.GOLD)
					game._play_cue(&"packet")
			else:
				# The other half of the sign, once it has been read.
				_say(7)
				if mood_age > 2.4 and asked.is_empty() and line_age > 2.4:
					_wind_up(player)
		Mood.RED:
			var tell := _tell_time()
			if mood_age < tell - 0.4:
				_aim_lane(player)
			if mood_age >= tell:
				_feel(Mood.CHARGE)
				_hush(0.25)
				game._play_cue(&"boss_rush_drive")
				game.stage.fx.puff(game.stage.to_3d(bug_at, 0.1), 0.7)
		Mood.CHARGE:
			var before := bug_at
			bug_at = bug_at.move_toward(lane_to, CHARGE_SPEED * delta)
			if not red_done and Geometry2D.get_closest_point_to_segment(player.position, before, bug_at).distance_to(player.position) < LANE_HALF + 14.0 and not player.is_invulnerable():
				_run_over(player)
			elif bug_at == lane_to:
				red_done = true
				_feel(Mood.STUCK)
				game._play_cue(&"boss_mic_impact")
				game.stage.fx.kick(0.9)
				game.stage.fx.burst(game.stage.to_3d(bug_at, 0.6), Color("ff8a3c"), true)
				for i in 3:
					game.stage.fx.puff(game.stage.to_3d(bug_at + Vector2(80.0 * (i - 1), 0.0), 0.1), 0.8)
		Mood.STUCK:
			if mood_age > 5.0:
				red_done = false
				_wind_up(player)

## Eased out of arm's reach, sideways where a wall is in the way.
func _keep_off(delta: float, player: PlayerController) -> void:
	var off := player.position - bug_at
	if off.length() >= BIG_ROOM:
		return
	var way := off.normalized() if off.length() > 8.0 else Vector2.DOWN
	var goal := player.position + way * minf(BIG_ROOM - off.length(), 1100.0 * delta)
	var free := goal.clamp(player.area_min, player.area_max)
	if free != goal:
		free.x = clampf(free.x + (1.0 if free.x >= bug_at.x else -1.0) * 700.0 * delta, player.area_min.x, player.area_max.x)
	player.position = free

func _tell_time() -> float:
	return 1.9 + 0.5 * red_misses

func _wind_up(player: PlayerController) -> void:
	_feel(Mood.RED)
	_aim_lane(player)
	game._play_cue(&"lock_on")

## Straight at the student and on to the wall behind them.
func _aim_lane(player: PlayerController) -> void:
	lane_from = bug_at
	# Never so close to a side wall that the bug would end up in it.
	var goal := Vector2(clampf(player.position.x, PASSAGE.x + 60.0, PASSAGE.y - 60.0), player.position.y)
	var way := (goal - bug_at).normalized() if goal.distance_to(bug_at) > 8.0 else Vector2.DOWN
	lane_to = bug_at
	while _roomy(lane_to + way * 20.0):
		lane_to += way * 20.0

## Floor the big bug can run on: the corridor down to that line.
func _roomy(p: Vector2) -> bool:
	return Rect2(PASSAGE.x + 40.0, TOP_FAR + 60.0, PASSAGE.y - PASSAGE.x - 80.0, LINE_AT - TOP_FAR - 70.0).has_point(p)

## Caught by the charge: knocked aside, nothing lost. The third time the bug trips by itself.
func _run_over(player: PlayerController) -> void:
	red_misses += 1
	shocked = 0.9
	player.hurt_flash_timer = 0.2
	var way := (lane_to - lane_from).normalized()
	var side := way.orthogonal() * (1.0 if way.orthogonal().dot(player.position - lane_from) >= 0.0 else -1.0)
	player.knockback_velocity = (side + way * 0.4).normalized() * 620.0
	game._play_cue(&"hit")
	game.stage.fx.kick(0.5)
	if red_misses >= 3:
		red_done = true
		return
	bug_at = bug_at.move_toward(lane_from, 160.0)
	_feel(Mood.DIZZY)
	mood_age = 0.7

## Seconds until the packet reaches the guard, on the same scale as in the fight.
func eta() -> float:
	if not flying or returning:
		return INF
	return (packet.distance_to(game.player.get_body_center()) - PlayerController.PARRY_RADIUS) / packet_speed

## Until one has been sent back, a shot comes in slow motion and waits for the button.
func _teaching() -> bool:
	return parried == 0

func _packet(delta: float, player: PlayerController) -> void:
	if returning:
		var body := bug_at + Vector2(0.0, -70.0)
		packet = packet.move_toward(body, 2000.0 * delta)
		if packet.distance_to(body) < 8.0:
			returning = false
			flying = false
			parried += 1
			bug_shake = 0.3
			_feel(Mood.DIZZY)
			game.stage.fx.burst(game.stage.to_3d(bug_at, 0.9), GOLD, true)
			game.stage.fx.kick(0.7)
			game._play_cue(&"boss_reflect_arrival")
		return
	var left := eta()
	var slow := clampf(left / 0.45, 0.14, 1.0) if _teaching() else 1.0
	if left > 0.02 or not _teaching():
		packet = packet.move_toward(player.get_body_center(), packet_speed * slow * delta)
	if _teaching():
		player.pace = slow if left > 0.06 else 0.0
	if left <= PlayerController.PARRY_WINDOW_DURATION * 0.5 and player.is_parrying():
		returning = true
		player.pace = 1.0
		player.parry_flash_timer = 0.26
		player.parry_cooldown_timer = 0.0
		player.hold(game.FREEZE_PARRY)
		game._play_cue(&"parry")
		game._spawn_ring(player.get_body_center(), SignalFX.GOLD, 137)
		game.impact_rings.back()["contact"] = packet
		game.impact_rings.back()["normal"] = player.get_body_center().direction_to(packet)
		game.impact_rings.back()["guard"] = true
	elif left <= -0.12 or _teaching() and mood_age > 8.0:
		flying = false
		missed += 1
		player.pace = 1.0
		player.hurt_flash_timer = 0.2
		player.knockback_velocity = bug_at.direction_to(player.position) * 420.0
		game._play_cue(&"hit")
		if missed >= 3:
			# Enough of this: on with the walk.
			_feel(Mood.DIZZY)
		else:
			_feel(Mood.GOLD)

## The student's swing, sent here by the arena instead of at the teacher.
func swing(origin: Vector2, direction: Vector2, reach: float, half_angle: float, variant: int) -> void:
	if not bug_on or mood in [Mood.ARRIVE, Mood.CHARGE]:
		return
	var body := bug_at + Vector2(0.0, -70.0 if bug_big else -45.0)
	var hit := body.move_toward(origin, 95.0 if bug_big else 60.0)
	if origin.distance_to(hit) > reach or absf(direction.angle_to(body - origin)) > half_angle:
		return
	if bug_big and mood not in [Mood.DIZZY, Mood.STUCK]:
		# Still guarded: the blade rings off it, gray, and nothing gives.
		game._play_cue(&"deflect")
		game._spawn_ring(hit, Color("a9b0c4"), 50)
		game.impact_rings.back()["contact"] = hit
		game.impact_rings.back()["normal"] = hit.direction_to(origin)
		return
	# Staggered it can be hurt, on its back it can be finished.
	bug_hits = maxi(1 if bug_big and mood == Mood.DIZZY else 0, bug_hits - 1)
	bug_shake = 0.16
	bug_push = 0.0 if bug_big else 330.0
	game._play_cue(game.STRIKES[variant])
	game._spawn_ring(hit, SignalFX.MINT, 80)
	game.impact_rings.back()["contact"] = hit
	game.impact_rings.back()["normal"] = hit.direction_to(origin)
	game.player.hold(2)
	game.stage.fx.kick(0.3)
	if bug_hits <= 0:
		_mend()

## Not deleted: mended. What is left is one working line, and it goes into the sword.
func _mend() -> void:
	bug_on = false
	mend = 0.0
	mend_at = bug_at + Vector2(0.0, -215.0 if not bug_big else -285.0)
	mended += 1
	game._play_cue(&"fix")
	game._play_cue(&"heal")
	game.stage.fx.kick(0.8 if bug_big else 0.5)
	for lift in ([0.3, 0.8, 1.3] if bug_big else [0.3, 0.8]):
		game.stage.fx.burst(game.stage.to_3d(bug_at, lift), MINT if lift != 0.8 else PALE, true)
	if bug_big:
		_pass(DOOR)
		line = -1
	else:
		_say(4)
		if line == 3:
			_hush(0.8)
		_pass(QUIET)

# ------------------------------------------------------------------ drawing
func floor_layer(c: CanvasItem) -> void:
	if still > 1.4 and step_now in [WALK, QUIET, DOOR]:
		_arrows(c)
	if bug_on:
		_shadow_floor(c)
	if step_now == DOOR:
		var glow := 0.5 + 0.2 * sin(time * 4.0)
		for i in 4:
			c.draw_rect(Rect2(DOOR_AT.x - 40.0 - (i + 1) * 36.0, DOOR_AT.y - 60.0 - i * 12.0, 36.0, 120.0 + i * 24.0), Color(MINT, glow * (0.30 - i * 0.07)))
		for i in 2:
			var tip := Vector2(DOOR_AT.x - 200.0 + i * 70.0, DOOR_AT.y)
			c.draw_colored_polygon(PackedVector2Array([tip + Vector2(26, 0), tip + Vector2(-14, 30), tip + Vector2(-14, -30)]), Color(MINT, 0.25 + 0.4 * maxf(0.0, sin(time * 5.0 - i * 1.1))))

## The hole in the floor it climbs out of, its shadow, and the red path of its charge.
func _shadow_floor(c: CanvasItem) -> void:
	var wide := 105.0 if bug_big else 62.0
	if mood == Mood.ARRIVE:
		var out := (1.0 - smoothstep(1.0, 1.5, mood_age)) if bug_big else (1.0 - smoothstep(0.5, 0.75, mood_age))
		var gap := wide * 1.35 * smoothstep(0.0, 0.18, mood_age) * out
		for i in 9:
			var y := -4 + i
			var half := gap * sqrt(maxf(0.0, 1.0 - y * y / 20.0)) + 9.0 * sin(time * 21.0 + i * 2.3) * out
			var r := Rect2(bug_at.x - half, bug_at.y + y * 10.0, half * 2.0, 10.0)
			c.draw_rect(r.grow_individual(9, 0, 9, 0), Color(RED, 0.85 * out))
			c.draw_rect(r, Color("1a0410", out))
	else:
		c.draw_set_transform(bug_at, 0.0, Vector2(1.0, 0.36))
		c.draw_circle(Vector2.ZERO, wide, Color(0, 0, 0, 0.42))
		c.draw_set_transform(Vector2.ZERO)
	if mood == Mood.RED or mood == Mood.CHARGE:
		SignalFX._lane(c, bug_at if mood == Mood.CHARGE else lane_from, lane_to, LANE_HALF, false, mood == Mood.CHARGE)
		if mood == Mood.RED:
			var u := clampf(mood_age / _tell_time(), 0.0, 1.0)
			c.draw_line(lane_from, lane_from.lerp(lane_to, u), Color(RED, 0.22), LANE_HALF * 2.0)

## Which way to go from here, for someone who has stopped.
func _ahead(p: Vector2) -> Vector2:
	if p.y > 760.0 and p.x > STAIRS.x - 10.0:
		return Vector2.UP
	if p.y >= 500.0 and p.x > PASSAGE.y - 20.0:
		return Vector2.LEFT
	if step_now == DOOR:
		return Vector2.UP if p.y > DOOR_AT.y + 110.0 else p.direction_to(DOOR_AT)
	return Vector2.UP

func _arrows(c: CanvasItem) -> void:
	var p: Vector2 = game.player.position
	var way := _ahead(p)
	for k in 3:
		var at := p + way * (130.0 + k * 95.0)
		var a := smoothstep(1.4, 1.9, still) * (0.25 + 0.4 * maxf(0.0, sin(time * 5.0 - k * 1.1)))
		var side := way.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([at + way * 26.0, at - way * 14.0 + side * 30.0, at - way * 14.0 - side * 30.0]), Color(MINT, a))

func upper_layer(c: CanvasItem) -> void:
	if bug_on:
		_draw_bug(c)
	if flying:
		var p := packet.snapped(Vector2(2, 2))
		var back: Vector2 = (packet - game.player.get_body_center()).normalized() * (1.0 if not returning else -1.0)
		for i in 5:
			var size := Vector2(18, 18) * (1.0 - i * 0.17)
			c.draw_rect(Rect2((p + back * (20.0 + i * 18.0)).round() - size * 0.5, size), Color(GOLD, 0.65 - i * 0.12))
		SignalFX.diamond(c, p, 27.0, INK, GOLD if not returning else MINT)
		SignalFX.diamond(c, p, 12.0, INK, PALE)

func _draw_bug(c: CanvasItem) -> void:
	var sheet: Texture2D = BUG_BIG if bug_big else BUG
	var cel := Vector2(sheet.get_width() / 5.0, sheet.get_height())
	var beat := int(bug_age * (14.0 if mood == Mood.CHARGE else 7.0)) % 2
	var frame := beat
	var off := Vector2.ZERO
	match mood:
		Mood.GOLD: frame = 3
		Mood.RED:
			frame = 3
			off.x = roundf(6.0 * sin(time * 60.0)) * smoothstep(0.3, 1.0, mood_age / _tell_time())
		Mood.STUCK: frame = 4
		Mood.DIZZY:
			frame = 2 if mood_age < 0.25 else 0
			off.x = roundf(8.0 * sin(time * 9.0))
		Mood.CHARGE:
			for i in 3:
				var back := (lane_from - lane_to).normalized() * (46.0 * (i + 1))
				_cel(c, sheet, cel, 3, bug_at + back, Color(1.0, 0.25, 0.35, 0.34 - 0.1 * i), 0.0)
			frame = 3
	if bug_shake > 0.0:
		frame = 2 if mood != Mood.STUCK else 4
		off.x += roundf(9.0 * sin(time * 80.0))
	var sunk := 0.0
	if mood == Mood.ARRIVE:
		# Out of the hole: cut off at the floor until it stands.
		sunk = 1.0 - smoothstep(0.2, 0.9 if bug_big else 0.5, mood_age)
	_cel(c, sheet, cel, frame, bug_at + off, Color.WHITE, sunk)
	if mood == Mood.STUCK and mood_age > 0.3:
		for i in 3:
			var a := time * 4.0 + i * TAU / 3.0
			BladeFX.glint(c, bug_at + Vector2(cos(a) * 88.0, -205.0 + sin(a) * 20.0), Vector2.RIGHT, 20.0, GOLD)

func _cel(c: CanvasItem, sheet: Texture2D, cel: Vector2, frame: int, foot: Vector2, tint: Color, sunk: float) -> void:
	var shown := roundf(cel.y * (1.0 - sunk))
	if shown < 1.0:
		return
	var at := (foot + Vector2(-cel.x * 1.5, 12.0 - shown * 3.0)).snapped(Vector2(3, 3))
	c.draw_texture_rect_region(sheet, Rect2(at, Vector2(cel.x, shown) * 3.0), Rect2(Vector2(frame * cel.x, 0.0), Vector2(cel.x, shown)), tint)

## The mended line: it writes itself where the bug was, then pours into the blade. On the screen
## layer, so no wall or notice board stands in front of it.
func _draw_mend(c: Node2D) -> void:
	var code: String = Story.MENDED[mini(mended, Story.MENDED.size()) - 1]
	var hand: Vector2 = c._screen(game.player.get_body_center())
	var start: Vector2 = c._screen(mend_at)
	var font: Font = SignalFX.FONT
	var wide := font.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	var x := start.x - wide * 0.5
	for i in code.length():
		var letter := code[i]
		var home := Vector2(x, start.y + 14.0)
		x += font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
		if mend < i * 0.014:
			break
		var go := clampf((mend - 0.85 - i * 0.012) / 0.38, 0.0, 1.0)
		if go >= 1.0:
			continue
		go = go * go
		var at := home.lerp(hand, go) + Vector2(0.0, -70.0 * sin(PI * go))
		c.draw_string_outline(font, at.round(), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, 10, INK)
		c.draw_string(font, at.round(), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, MINT.lerp(PALE, go))
	var drink := clampf((mend - 1.15) / 0.4, 0.0, 1.0)
	if drink > 0.0 and drink < 1.0:
		c.draw_arc(hand, lerpf(120.0, 34.0, drink), 0, TAU, 36, Color(MINT, 1.0 - drink), 9)
		BladeFX.glint(c, hand + Vector2(40.0, 6.0), Vector2(1, -1).normalized(), 70.0 * sin(PI * drink), MINT)

func _keys(pad: String, keyboard: String) -> String:
	return pad if Pad.on else keyboard

## The one thing to do now, as [key, words]; empty while nothing is in the way.
func _hint() -> Array:
	if step_now == WALK:
		return [_keys("스틱", "WASD"), "위로"] if time > 1.0 and game.player.position.y > 1400.0 else []
	if not bug_on:
		return []
	if not bug_big:
		return [_keys("공격", "좌클릭"), "꾹 누르기"] if mood == Mood.CRAWL else []
	match mood:
		Mood.RED: return [_keys("대시", "SPACE"), "빨간 길 밖으로"]
		Mood.STUCK: return [_keys("공격", "좌클릭"), "지금!"]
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
	h._box(1878.0 - wide, 18, wide + 24.0, 50, Color(INK, 0.6))
	h.draw_string(h.FONT, Vector2(1890.0 - wide, 48), hold, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(PALE, 0.55 if skip <= 0.0 else 1.0))
	h._box(1890.0 - wide, 58, wide * clampf(skip / SKIP_HOLD, 0.0, 1.0), 6, PALE)
	var body: Vector2 = h._screen(game.player.get_body_center())
	if bug_on and bug_big and mood in [Mood.GOLD, Mood.FLYING] and not returning:
		# The same gold sign as by the teacher's head.
		var p: Vector2 = h._screen(bug_at) + Vector2(150.0, -190.0 + roundf(5.0 * sin(time * 6.0)))
		BladeFX.shard(h, p, Vector2.UP, 44, 30, INK)
		BladeFX.shard(h, p, Vector2.UP, 35, 23, GOLD)
		BladeFX.shard(h, p, Vector2.UP, 20, 12, INK)
		BladeFX.shard(h, p, Vector2.UP, 13, 7, PALE)
	if mend >= 0.0:
		_draw_mend(h)
	if mend >= 0.25:
		var a := 1.0 - smoothstep(1.25, 1.6, mend)
		var at: Vector2 = h._screen(mend_at) + Vector2(0.0, -96.0 - 26.0 * smoothstep(0.25, 0.6, mend))
		var words := "오류 1개 수정"
		var w: float = h.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		h._box(roundf(at.x - w * 0.5 - 18.0), roundf(at.y - 40.0), w + 36.0, 56, Color(INK, 0.8 * a))
		h.draw_string(h.FONT, Vector2(roundf(at.x - w * 0.5), roundf(at.y)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(MINT, a))
	var hint := _hint()
	if not hint.is_empty():
		_chip(h, body + Vector2(0.0, -176.0), hint[0], hint[1], RED.lightened(0.35) if shocked > 0.0 or mood == Mood.RED and bug_on else MINT, 1.0)
	var left := eta()
	if left < 1.2:
		# The same closing ring as in the fight: white, then gold means press.
		var gold: bool = left <= PlayerController.PARRY_WINDOW_DURATION
		var radius: float = (PlayerController.PARRY_RADIUS + 185.0 * maxf(left, 0.0)) * game.stage.cam_scale
		h.draw_arc(body, radius, 0, TAU, 24, INK, 11)
		h.draw_arc(body, radius, 0, TAU, 24, GOLD if gold else PALE, 9 if gold else 5)
		h._tag(body, _keys("패링!", "우클릭!") if gold else "원이 노래지면 " + _keys("패링", "우클릭"), GOLD if gold else PALE, 60 if gold else 36)
	_speech(h)
	if step_now == LEAVE:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), smoothstep(0.55, LEAVE_TIME - 0.1, leave)))
	elif time < 0.6:
		h._box(0, 0, 1920, 1080, Color(Color("05050c"), 1.0 - time / 0.6))

## The talk box along the bottom, as in the old handheld adventures: who, then one line.
func _speech(h: Node2D) -> void:
	if line < 0:
		return
	var teacher: bool = Story.WAY[line][0] == Story.TEACHER
	var words: String = Story.WAY[line][1]
	var a := smoothstep(0.0, 0.1, line_age) * (1.0 - smoothstep(LINE_MOST - 0.25, LINE_MOST, line_age))
	var tone := RED if teacher else MINT
	var r := Rect2(420.0, 958.0, 1080.0, 98.0)
	h.draw_rect(r.grow(4.0), Color(PALE, 0.9 * a))
	h.draw_rect(r, Color(INK, a))
	var who := Story.OVER_THE_SPEAKER if teacher else String(Story.NARRATOR)
	var tab: float = h.FONT.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + (72.0 if teacher else 36.0)
	h.draw_rect(Rect2(r.position + Vector2(20.0, -24.0), Vector2(tab, 38.0)), Color(tone, a))
	h.draw_string(h.FONT, r.position + Vector2(38.0, 5.0), who, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(INK, a))
	if teacher:
		# A loudspeaker, humming while the voice runs.
		var talking := line_age < words.length() * LETTER + 0.3
		var at := r.position + Vector2(tab - 16.0, -5.0)
		h.draw_rect(Rect2(at + Vector2(0, -5), Vector2(6, 10)), Color(INK, a))
		h.draw_colored_polygon(PackedVector2Array([at + Vector2(6, -5), at + Vector2(14, -12), at + Vector2(14, 12), at + Vector2(6, 5)]), Color(INK, a))
		if talking and fmod(time, 0.3) < 0.18:
			h.draw_arc(at + Vector2(14, 0), 11.0, -0.8, 0.8, 6, Color(INK, a), 4)
	h.draw_string(h.FONT, r.position + Vector2(38.0, 66.0), words.left(int(line_age / LETTER) + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 42, Color(PALE, a))
