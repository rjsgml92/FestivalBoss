class_name RageFX
extends RefCounted
## "폭주" mode only: lightning, blade waves, ghosts, pillars and the hit counter, layered over
## the normal effects. Presentation only. Two rules keep the fight readable: nothing here is
## drawn as a filled red floor area (that always means a real attack), and big shapes fade
## in one direction instead of blinking.
const INK := Color("120a24")
const RED := Color("ff2146")
const HOT := Color("ff8a3c")
const GOLD := Color("ffe066")
const WHITE := Color("fffaf0")
const CYAN := Color("4ff4ff")
const BLUE := Color("3a6bff")
const VIOLET := Color("b45cff")
const BLADE := [[Color("1236a8"), Color("2fa8ff"), CYAN], [Color("4a14a0"), VIOLET, Color("ff9cf5")], [Color("a03a08"), Color("ffae2e"), GOLD]]
const RANKS := [[0, "", CYAN], [8, "가속", CYAN], [18, "폭주", VIOLET], [32, "초월", GOLD]]
const COMBO_TIME := 3.0
const SHEET := preload("res://assets/sprites/duelist.png")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")

var game: Node
var bolts: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var pillars: Array[Dictionary] = []
var cracks: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var time := 0.0
var combo := 0
var best_combo := 0
var combo_left := 0.0
var combo_pop := 0.0
var rank_pop := 0.0
var ghost_clock := 0.0
var beam_clock := 0.0
var arc_clock := 0.0

func _init(arena: Node) -> void:
	game = arena
	var player: PlayerController = game.player
	var boss: BossController = game.boss
	player.dash_started.connect(_on_dash)
	player.parry_succeeded.connect(_on_parry)
	player.damaged.connect(_on_hurt)
	boss.attack_sound.connect(_on_cue)
	boss.cut_started.connect(_on_cut)
	boss.fix_applied.connect(_on_fix)
	boss.blinked.connect(_on_blink)

func on() -> bool:
	return game.wild()

func reset() -> void:
	for list: Array in [bolts, waves, rings, pillars, cracks, ghosts, bits]:
		list.clear()
	combo = 0
	best_combo = 0
	combo_left = 0.0
	combo_pop = 0.0
	rank_pop = 0.0

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

func _add(list: Array[Dictionary], item: Dictionary, limit: int) -> void:
	item["age"] = 0.0
	if list.size() >= limit:
		list.pop_front()
	list.append(item)

func bolt(from: Vector2, to: Vector2, tone: Color, life: float = 0.3, wide: float = 11.0) -> void:
	_add(bolts, {"from": from, "to": to, "tone": tone, "life": life, "wide": wide, "seed": randi() % 997}, 26)

func ring(at: Vector2, radius: float, tone: Color, life: float = 0.45, wide: float = 22.0) -> void:
	_add(rings, {"at": at, "radius": radius, "tone": tone, "life": life, "wide": wide}, 12)

func pillar(at: Vector2, tall: float, tone: Color, life: float = 0.55, wide: float = 34.0) -> void:
	_add(pillars, {"at": at, "tall": tall, "tone": tone, "life": life, "wide": wide, "seed": randi() % 997}, 30)

func crack(at: Vector2, radius: float, arms: int = 9) -> void:
	_add(cracks, {"at": at, "radius": radius, "arms": arms, "life": 1.5, "seed": randi() % 997}, 7)

func spray(at: Vector2, tone: Color, count: int, speed: float, way: Vector2 = Vector2.ZERO) -> void:
	for i in count:
		var dir := Vector2.from_angle(randf() * TAU) if way == Vector2.ZERO else way.rotated(randf_range(-0.8, 0.8))
		_add(bits, {"at": at, "go": dir * speed * randf_range(0.35, 1.0) + Vector2(0, -160), "tone": tone, "life": randf_range(0.35, 0.8), "size": randf_range(6.0, 18.0)}, 150)

func rank() -> int:
	var r := 0
	for i in RANKS.size():
		if combo >= int(RANKS[i][0]):
			r = i
	return r

func _break_combo() -> void:
	combo = 0
	combo_left = 0.0

func _on_hurt(_amount: int, _id: int) -> void:
	if on():
		_break_combo()
		crack(game.player.position, 150.0, 7)

func _on_blink(from: Vector2) -> void:
	if on():
		bolt(from + Vector2(0, -80), game.boss.get_body_center(), RED, 0.4, 16.0)

## Every swing throws a blade of light; every hit answers with lightning, more with each rank.
func swing(origin: Vector2, dir: Vector2, variant: int, landed: bool) -> void:
	var tones: Array = BLADE[variant]
	var heavy := variant == 2
	for i in (3 if heavy else 1):
		_add(waves, {"at": origin, "dir": dir.rotated((i - 1) * 0.42 if heavy else 0.0), "tones": tones, "life": 0.42 if heavy else 0.30, "size": 150.0 if heavy else 112.0, "side": -1.0 if variant == 1 else 1.0}, 9)
	if not landed:
		return
	var before := rank()
	combo += 1
	best_combo = maxi(best_combo, combo)
	combo_left = COMBO_TIME
	combo_pop = 1.0
	var body: Vector2 = game.boss.get_body_center()
	var hit := body.move_toward(origin, 40.0)
	var r := rank()
	if r > before:
		rank_pop = 1.0
		ring(game.player.position, 420.0, RANKS[r][2], 0.6, 30.0)
		for i in 6:
			pillar(game.player.position + Vector2.from_angle(i * TAU / 6.0) * Vector2(150, 90), 330.0, RANKS[r][2], 0.7, 26.0)
	for i in (5 if heavy else 2) + r:
		bolt(hit, hit + dir.rotated(randf_range(-1.1, 1.1)) * randf_range(150.0, 330.0 if heavy else 230.0), tones[2 if i % 2 else 1], randf_range(0.18, 0.32), 14.0 if heavy else 9.0)
	spray(hit, tones[2], 16 if heavy else 7, 720.0 if heavy else 480.0, dir)
	if heavy:
		ring(game.boss.position, 330.0, GOLD, 0.42, 26.0)
		crack(game.boss.position + dir * 40.0, 230.0, 11)
		pillar(game.boss.position, 520.0, GOLD, 0.4, 52.0)

func _on_dash() -> void:
	if not on():
		return
	var p: PlayerController = game.player
	ring(p.position, 170.0, CYAN, 0.35, 16.0)
	bolt(p.get_body_center(), p.get_body_center() + p.dash_dir * 340.0, CYAN, 0.34, 15.0)
	bolt(p.get_body_center() + Vector2(0, 26), p.get_body_center() + Vector2(0, 26) + p.dash_dir * 330.0, VIOLET, 0.28, 10.0)
	spray(p.position + Vector2(0, -20), CYAN, 9, 420.0, -p.dash_dir)

func _on_parry(at: Vector2) -> void:
	if not on():
		return
	ring(at, 520.0, GOLD, 0.6, 38.0)
	ring(at, 300.0, WHITE, 0.4, 20.0)
	for i in 10:
		var way := Vector2.from_angle(i * TAU / 10.0 + randf() * 0.4)
		bolt(at + way * 60.0, at + way * randf_range(260.0, 440.0), GOLD if i % 2 else WHITE, randf_range(0.28, 0.5), 13.0)
	spray(at, GOLD, 26, 860.0)
	crack(game.player.position, 260.0, 12)

func _on_fix(from: Vector2, _amount: int) -> void:
	if not on():
		return
	var body: Vector2 = game.boss.get_body_center()
	for i in 5:
		bolt(from + Vector2(0, -20), body + Vector2(randf_range(-40, 40), randf_range(-50, 50)), CYAN if i % 2 else WHITE, 0.4 + i * 0.06, 18.0)
	for i in 8:
		pillar(game.boss.position + Vector2.from_angle(i * TAU / 8.0) * Vector2(190, 110), 420.0, CYAN, 0.7, 30.0)
	crack(game.boss.position, 380.0, 14)

func _on_cut() -> void:
	if not on() or game.boss.rush == null:
		return
	var rush: RedShift = game.boss.rush
	for i in 7:
		pillar(rush.start.lerp(rush.finish, (i + 0.5) / 7.0), 210.0 + 40.0 * i, RED if i % 2 else HOT, 0.45 + i * 0.05, 36.0)
	crack(rush.finish, 330.0, 13)
	ring(rush.finish, 460.0, HOT, 0.5, 30.0)
	spray(rush.finish + Vector2(0, -40), HOT, 24, 900.0, rush.facing)
	for i in 5:
		bolt(rush.finish + Vector2(0, -50), rush.finish + rush.facing.rotated(randf_range(-0.9, 0.9)) * randf_range(260.0, 420.0), RED, 0.35, 15.0)

func _on_cue(cue: StringName) -> void:
	if not on():
		return
	var boss: BossController = game.boss
	var foot := boss.position
	match cue:
		&"boss_mic_impact":
			if boss.melee != null:
				# The last leap wave borrows this sound; its own bolts fill the floor already.
				ring(foot, 320.0, WHITE, 0.42, 30.0)
				crack(foot, 320.0, 8)
				return
			var r := boss.mic_radius()
			for i in 3:
				ring(foot, r * (1.0 + i * 0.12), [WHITE, VIOLET, RED][i], 0.42 + i * 0.12, 30.0 - i * 6.0)
			crack(foot, r, 16)
			for i in 12:
				pillar(foot + Vector2.from_angle(i * TAU / 12.0) * r * 0.86, 210.0, VIOLET if i % 2 else RED, 0.55, 30.0)
		&"boss_lens_launch":
			ring(foot, 260.0, HOT, 0.4, 24.0)
			for i in 6:
				var way := Vector2.from_angle(boss.beam_current_angle + randf_range(-0.7, 0.7))
				bolt(boss.get_glasses_pos(), boss.get_glasses_pos() + way * randf_range(280.0, 520.0), RED if i % 2 else HOT, 0.4, 15.0)
		&"boss_cross_ignite":
			if boss.cross_lanes.is_empty():
				return
			var mid := CrossFX.crossing(boss.cross_lanes)
			crack(mid, 420.0, 16)
			for arm: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				bolt(mid, mid + arm * 900.0, HOT, 0.5, 24.0)
				for i in 4:
					var p := mid + arm * (150.0 + i * 190.0)
					if Rect2(120, 220, 1680, 780).has_point(p):
						pillar(p, 380.0 - i * 40.0, RED if i % 2 else HOT, 0.4 + i * 0.07, 40.0)
		&"boss_data_land":
			for p: Vector2 in boss.drop_points:
				bolt(p + Vector2(randf_range(-90, 90), -760), p, WHITE, 0.4, 24.0)
				crack(p, 210.0, 10)
				ring(p, boss.current_pattern.radius * 1.5, HOT, 0.45, 26.0)
				spray(p, HOT, 12, 760.0)
		&"boss_error_ignite":
			for zone in boss.error_zones:
				if zone["timer"] >= zone["telegraph"] and zone["timer"] < zone["telegraph"] + 0.06:
					var n := 0
					for rect: Rect2 in zone["rects"]:
						if n % 2 == 0:
							pillar(rect.get_center(), 300.0, HOT if n % 4 else RED, 0.5, minf(rect.size.x * 0.4, 44.0))
						n += 1
		&"boss_compile_shot":
			for start: Vector2 in boss.compile_starts:
				bolt(start, start + boss.compile_dir * 420.0, RED, 0.22, 10.0)
			ring(foot, 200.0, RED, 0.3, 16.0)
		&"boss_gold_launch":
			ring(foot, 300.0, GOLD, 0.45, 24.0)
			for i in 8:
				bolt(boss.get_body_center(), boss.get_body_center() + Vector2.from_angle(i * TAU / 8.0) * 230.0, GOLD, 0.35, 11.0)
		&"boss_reflect_arrival":
			ring(foot, 480.0, GOLD, 0.55, 34.0)
			crack(foot, 330.0, 13)
			pillar(foot, 760.0, GOLD, 0.6, 70.0)

func step(delta: float) -> void:
	if not on():
		return
	time += delta
	for list: Array in [bolts, waves, rings, pillars, cracks, ghosts, bits]:
		for i in range(list.size() - 1, -1, -1):
			list[i].age += delta
			if list[i].age >= list[i].life:
				list.remove_at(i)
	for bit in bits:
		bit.at += bit.go * delta
		bit.go += Vector2(0, 1500.0 * delta)
	combo_pop = move_toward(combo_pop, 0.0, delta * 5.0)
	rank_pop = move_toward(rank_pop, 0.0, delta * 1.1)
	if combo > 0:
		combo_left -= delta
		if combo_left <= 0.0:
			_break_combo()
	var player: PlayerController = game.player
	var boss: BossController = game.boss
	# Colored cels left behind: always in a dash, and while running once the student speeds up.
	ghost_clock -= delta
	var dashing := player.state == PlayerController.State.DASH
	if ghost_clock <= 0.0 and (dashing or (rank() > 0 and player.velocity.length() > 200.0)) and player.sheet_cel.size.x > 0.0:
		ghost_clock = 0.022 if dashing else 0.07
		_add(ghosts, {"at": player.position, "cel": player.sheet_cel, "flip": player.sheet_flip, "tone": [CYAN, BLUE, VIOLET][randi() % 3], "life": 0.36}, 16)
	# Lightning crawls along the beam and out of its far end.
	if boss.state == BossController.State.ACTIVE and boss.current_pattern and boss.current_pattern.pattern_id == &"glasses_beam" and boss.beam_lit:
		beam_clock -= delta
		if beam_clock <= 0.0:
			beam_clock = 0.055
			var way := Vector2.from_angle(boss.beam_current_angle)
			var from := boss.get_glasses_pos() + way * randf_range(60.0, 700.0)
			bolt(from, from + way.rotated(randf_range(-0.5, 0.5)) * randf_range(150.0, 280.0), HOT if randf() < 0.5 else WHITE, 0.2, 10.0)
			pillar(boss.get_glasses_pos() + way * randf_range(200.0, 1100.0) + Vector2(0, 50), 190.0, HOT, 0.4, 26.0)
	# The teacher's aura spits arcs, faster while an attack is being called.
	arc_clock -= delta
	if arc_clock <= 0.0 and session_on():
		arc_clock = 0.12 if boss.state == BossController.State.TELEGRAPH else 0.32
		var a := randf() * TAU
		var body := boss.get_body_center()
		bolt(body + Vector2.from_angle(a) * 55.0, body + Vector2.from_angle(a + randf_range(-0.7, 0.7)) * randf_range(110.0, 175.0), RED if boss.phase == 1 else VIOLET, 0.16, 7.0)

func session_on() -> bool:
	return game.session.is_playing() and game.prologue_left <= 0.0 and game.intro_left <= 0.0

static func _snap(p: Vector2) -> Vector2:
	return p.snapped(Vector2(4, 4))

static func _draw_bolt(c: CanvasItem, item: Dictionary) -> void:
	var u: float = item.age / item.life
	var from: Vector2 = item.from
	var to: Vector2 = item.to
	var length := from.distance_to(to)
	if length < 12.0:
		return
	var side := from.direction_to(to).orthogonal()
	var n := clampi(int(length / 44.0), 3, 16)
	# Two shapes over its life, not one per frame: it jumps once, it does not buzz.
	var salt: int = int(item.seed) + (31 if u > 0.45 else 0)
	var line := PackedVector2Array()
	for i in n + 1:
		var v := float(i) / n
		var sway := (_hash(i, salt) - 0.5) * minf(96.0, length * 0.34) * sin(PI * clampf(v * 1.15, 0.0, 1.0))
		line.append(_snap(from.lerp(to, v) + side * sway))
	var fade := 1.0 - u * u
	var w: float = float(item.wide) * (1.0 - 0.55 * u)
	c.draw_polyline(line, Color(INK, 0.65 * fade), w * 2.0)
	c.draw_polyline(line, Color(item.tone, fade), w)
	c.draw_polyline(line, Color(WHITE, fade), maxf(2.0, w * 0.36))
	for k: int in [n / 3, n * 2 / 3]:
		var way := (line[k + 1] - line[k]).normalized().rotated((_hash(k, salt + 5) - 0.5) * 2.4)
		var tip := _snap(line[k] + way * length * 0.22)
		c.draw_line(line[k], tip, Color(item.tone, fade), w * 0.6)
		c.draw_line(line[k], tip, Color(WHITE, fade), maxf(2.0, w * 0.2))

static func _draw_ring(c: CanvasItem, item: Dictionary) -> void:
	var u: float = item.age / item.life
	var at: Vector2 = item.at
	var r := lerpf(30.0, item.radius, 1.0 - pow(1.0 - u, 3.0))
	var fade := 1.0 - smoothstep(0.35, 1.0, u)
	var w: float = float(item.wide) * (1.0 - 0.8 * u)
	c.draw_arc(at, r, 0, TAU, 64, Color(INK, 0.4 * fade), w * 1.5)
	c.draw_arc(at, r, 0, TAU, 64, Color(item.tone, fade), w)
	c.draw_arc(at, r + w * 0.3, 0, TAU, 64, Color(WHITE, fade), maxf(2.0, w * 0.3))
	for i in 18:
		var way := Vector2.from_angle(i * TAU / 18.0 + 0.2)
		BladeFX.shard(c, at + way * (r + 14.0), way, (18.0 + 26.0 * _hash(i, 3)) * fade, 5.0, Color(item.tone, fade))

static func _draw_crack(c: CanvasItem, item: Dictionary) -> void:
	var u: float = item.age / item.life
	var at: Vector2 = item.at
	var salt: int = item.seed
	var grow := smoothstep(0.0, 0.09, u)
	var heat := 1.0 - smoothstep(0.1, 0.75, u)
	var fade := 1.0 - smoothstep(0.6, 1.0, u)
	for i: int in item.arms:
		var a := i * TAU / float(item.arms) + (_hash(i, salt) - 0.5) * 0.5
		var line := PackedVector2Array([at])
		var reach := float(item.radius) * (0.6 + 0.5 * _hash(i, salt + 2)) * grow
		for k in range(1, 5):
			line.append(_snap(at + Vector2.from_angle(a + (_hash(i * 5 + k, salt) - 0.5) * 0.5) * reach * k / 4.0))
		c.draw_polyline(line, Color(INK, 0.8 * fade), 13)
		c.draw_polyline(line, Color(HOT, heat * fade), 7)
		c.draw_polyline(line, Color(GOLD, heat * heat * fade), 3)

static func _draw_pillar(c: CanvasItem, item: Dictionary) -> void:
	var u: float = item.age / item.life
	var fade := 1.0 - smoothstep(0.35, 1.0, u)
	var tall: float = float(item.tall) * (1.0 - pow(1.0 - minf(1.0, u * 2.6), 3.0))
	var w: float = float(item.wide) * (1.0 - 0.75 * u)
	var foot: Vector2 = item.at
	# Tongues of flame, wide at the foot and ragged on top.
	for layer: Array in [[1.25, INK, 0.45, 1.0], [1.0, item.tone, 0.85, 0.94], [0.6, item.get("inner", GOLD), 0.9, 0.7], [0.28, WHITE, 1.0, 0.5]]:
		var half := w * float(layer[0])
		var top := tall * float(layer[3])
		if half < 3.0 or top < 24.0:
			continue
		for k in 5:
			var v0 := k / 5.0
			var v1 := (k + 1) / 5.0
			var x0 := sin(v0 * 7.0 + u * 11.0 + int(item.seed)) * half * 0.35 * v0
			var x1 := sin(v1 * 7.0 + u * 11.0 + int(item.seed)) * half * 0.35 * v1
			var t0 := half * pow(1.0 - v0, 0.6)
			var t1 := maxf(1.5, half * pow(1.0 - v1, 0.6))
			c.draw_colored_polygon(PackedVector2Array([
				foot + Vector2(x0 - t0, -top * v0), foot + Vector2(x0 + t0, -top * v0),
				foot + Vector2(x1 + t1, -top * v1), foot + Vector2(x1 - t1, -top * v1)]), Color(layer[1], float(layer[2]) * fade))

static func _draw_wave(c: CanvasItem, item: Dictionary) -> void:
	var u: float = item.age / item.life
	var go := 1.0 - pow(1.0 - u, 2.0)
	var dir: Vector2 = item.dir
	var from: Vector2 = item.at
	var r: float = float(item.size) * (0.75 + 0.55 * go)
	var fade := 1.0 - smoothstep(0.45, 1.0, u)
	var slim := 1.0 - 0.5 * u
	var a := dir.angle()
	var center := from + dir * (50.0 + 330.0 * go - r * 0.7)
	var span: float = 1.05 * float(item.side)
	BladeFX.ribbon(c, center, a - span, a + span, r + 10.0, 74.0 * slim, Color(INK, 0.6 * fade))
	BladeFX.ribbon(c, center, a - span, a + span, r + 4.0, 60.0 * slim, Color(item.tones[0], fade))
	BladeFX.ribbon(c, center, a - span * 0.95, a + span, r + 2.0, 42.0 * slim, Color(item.tones[1], fade))
	BladeFX.ribbon(c, center, a - span * 0.9, a + span, r, 24.0 * slim, Color(item.tones[2], fade))
	BladeFX.ribbon(c, center, a - span * 0.8, a + span * 0.95, r, 9.0, Color(WHITE, fade))

func floor_layer(c: CanvasItem) -> void:
	if not on() or not session_on():
		return
	# A slowly turning seal under the teacher, thin lines only.
	var boss: BossController = game.boss
	var tone := RED if boss.phase == 1 else VIOLET
	var p := boss.position
	var hot := 0.52 if boss.state == BossController.State.TELEGRAPH else 0.30
	for i in 2:
		var pts := PackedVector2Array()
		for k in 4:
			pts.append(p + Vector2.from_angle(k * TAU / 3.0 + time * 0.8 + i * PI / 3.0) * 128.0)
		c.draw_polyline(pts, Color(tone, hot), 5)
	c.draw_arc(p, 128, 0, TAU, 48, Color(tone, hot), 6)
	c.draw_arc(p, 148, 0, TAU, 48, Color(tone, hot * 0.6), 3)
	for i in 12:
		var way := Vector2.from_angle(i * TAU / 12.0 - time * 0.5)
		c.draw_line(p + way * 134.0, p + way * 146.0, Color(HOT, hot + 0.2), 8)
	var r := rank()
	if r > 0:
		var q: Vector2 = game.player.position
		c.draw_arc(q, 66 + 5 * r, time * 3.0, time * 3.0 + 4.6, 28, Color(RANKS[r][2], 0.7), 5)
	for item in cracks:
		_draw_crack(c, item)

func upper_layer(c: CanvasItem) -> void:
	if not on():
		return
	if session_on():
		_embers(c)
		var night: bool = game.boss.phase == 1
		_aura(c, game.boss.position, 96.0, 250.0, [Color("4d0a2c"), RED, HOT] if night else [Color("2a0d5e"), VIOLET, Color("ff7ad9")], 0.5)
		var r := rank()
		if r > 0 and game.player.state != PlayerController.State.DOWN:
			_aura(c, game.player.position, 44.0, 110.0 + 45.0 * r, BLADE[r - 1], 0.42)
	for item in ghosts:
		var u: float = item.age / item.life
		c.draw_set_transform(item.at, 0.0, Vector2(item.flip, 1))
		c.draw_texture_rect_region(SHEET, Rect2(-72, -132, 144, 144), item.cel, Color(Color(item.tone) * 1.6, 0.75 * (1.0 - u)))
	c.draw_set_transform(Vector2.ZERO)
	for item in pillars:
		_draw_pillar(c, item)
	for item in rings:
		_draw_ring(c, item)
	for item in waves:
		_draw_wave(c, item)
	for item in bolts:
		_draw_bolt(c, item)
	for item in bits:
		var at: Vector2 = _snap(item.at)
		var s: float = float(item.size) * (1.0 - float(item.age) / float(item.life))
		c.draw_rect(Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), item.tone)
		c.draw_rect(Rect2(at - Vector2(s, s) * 0.25, Vector2(s, s) * 0.5), WHITE)

## Flame licking up around the edge of a body, open in the middle so the face stays clear.
func _aura(c: CanvasItem, foot: Vector2, half: float, tall: float, tones: Array, strength: float) -> void:
	for i in 14:
		var v := fposmod(time * (1.0 + 0.5 * _hash(i, 61)) + _hash(i, 62), 1.0)
		var side := -1.0 if i % 2 else 1.0
		var x := side * half * (0.62 + 0.45 * _hash(i, 63)) * (1.0 - 0.35 * v)
		var at := foot + Vector2(x, -tall * v * (0.6 + 0.4 * _hash(i, 64)))
		var way := Vector2(-side * 0.22, -1).normalized()
		var size := sin(PI * v)
		BladeFX.shard(c, at, way, 46.0 * size, 15.0 * size, Color(tones[0], strength))
		BladeFX.shard(c, at, way, 34.0 * size, 9.0 * size, Color(tones[1], strength * 1.5))
		BladeFX.shard(c, at + Vector2(0, 6), way, 17.0 * size, 4.0 * size, Color(tones[2], strength * 1.8))

func _embers(c: CanvasItem) -> void:
	var tones := [RED, HOT, GOLD] if game.boss.phase == 1 else [VIOLET, CYAN, WHITE]
	for i in 60:
		var v := fposmod(time * (0.10 + 0.20 * _hash(i, 71)) + _hash(i, 72), 1.0)
		var x := 130.0 + 1660.0 * _hash(i, 73) + sin(time * 1.4 + i) * 26.0
		var s := 4.0 + 4.0 * floorf(_hash(i, 74) * 3.0)
		c.draw_rect(Rect2(_snap(Vector2(x, 1000.0 - 900.0 * v)), Vector2(s, s)), Color(tones[i % 3], sin(PI * v) * 0.85))

## Under the HUD bars: burning picture edges, the hit counter and the rank call.
func screen(c: CanvasItem) -> void:
	if not on() or not session_on():
		return
	var tones := [Color("5c0a20"), RED, HOT] if game.boss.phase == 1 else [Color("301066"), VIOLET, Color("ff86dd")]
	for i in 44:
		var left := i % 2 == 0
		var v := fposmod(time * (0.5 + 0.4 * _hash(i, 81)) + _hash(i, 82), 1.0)
		var at := Vector2(0.0 if left else 1920.0, 1000.0 - 860.0 * v)
		var way := Vector2(0.45 if left else -0.45, -1).normalized()
		var size := sin(PI * v) * (0.6 + 0.6 * _hash(i, 83))
		BladeFX.shard(c, at, way, 120.0 * size, 34.0 * size, Color(tones[0], 0.6))
		BladeFX.shard(c, at + Vector2(0, 10), way, 84.0 * size, 20.0 * size, Color(tones[1], 0.75))
		BladeFX.shard(c, at + Vector2(0, 20), way, 44.0 * size, 9.0 * size, Color(tones[2], 0.9))
	var r := rank()
	if combo >= 2:
		var tone: Color = RANKS[r][2]
		var pop := 1.0 + 0.35 * combo_pop
		c.draw_set_transform(Vector2(1700, 330), -0.08, Vector2(pop, pop))
		_word(c, str(combo), Vector2.ZERO, 132, tone)
		_word(c, "HIT", Vector2(0, 58), 50, WHITE)
		c.draw_rect(Rect2(-110, 78, 220, 10), INK)
		c.draw_rect(Rect2(-110, 78, 220 * clampf(combo_left / COMBO_TIME, 0.0, 1.0), 10), tone)
		if r > 0:
			_word(c, RANKS[r][1], Vector2(0, 142), 52, tone)
		c.draw_set_transform(Vector2.ZERO)
	if rank_pop > 0.0 and r > 0:
		var u := 1.0 - rank_pop
		var slam := 1.0 + 1.2 * (1.0 - smoothstep(0.0, 0.12, u))
		var fade := 1.0 - smoothstep(0.55, 0.95, u)
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, 236), Vector2(1920, 190), Vector2(1920, 330), Vector2(0, 376)]), Color(INK, 0.6 * fade))
		c.draw_set_transform(Vector2(960, 326), -0.024, Vector2(slam, slam))
		_word(c, String(RANKS[r][1]) + "!", Vector2.ZERO, 120, Color(RANKS[r][2], fade))
		c.draw_set_transform(Vector2.ZERO)

static func _word(c: CanvasItem, words: String, at: Vector2, size: int, tone: Color) -> void:
	var p := at - Vector2(FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 0)
	c.draw_string_outline(FONT, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 18, Color(INK, tone.a))
	c.draw_string(FONT, p + Vector2(5, 5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(RED, tone.a * 0.8))
	c.draw_string(FONT, p, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tone)
