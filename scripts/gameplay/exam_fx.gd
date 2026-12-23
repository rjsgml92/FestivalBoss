class_name ExamFX
extends RefCounted
## Pictures of the last question (last_exam.gd). Red on the floor is always the hit area;
## the lightning itself is white and electric blue so that it reads as lightning.
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const INK := Color("1a0a20")
const RED := Color("ff214d")
const DEEP := Color("8d0f3f")
const AMBER := Color("ffad55")
const WHITE := Color("fffbe7")
const BLUE := Color("5cc8ff")
const HAZE := Color("8a6bff")
const WORDS := ["ERR", "404", "NULL", "500", "DENY", "0xFF"]
const NAMES := {
	&"bolt": ["낙뢰", "원 밖으로 계속 움직이기"],
	&"lanes": ["구역 삭제", "빈 칸으로, 다음엔 반대 칸으로"],
	&"beam": ["레이저 절단", "빨간 선 사이로"],
	&"chain": ["오류 사슬", "선이 멈추면 옆으로"],
}
const BOLT_LIFE := 0.46

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func floor_marks(c: CanvasItem, exam: LastExam) -> void:
	for m in exam.marks:
		var past := (exam.beat - float(m.land)) / LastExam.FADE
		var t := exam.ready(m)
		match m.kind:
			&"bolt":
				for p: Vector2 in m.points:
					if m.struck:
						_scorch(c, p, past, int(m.id))
					else:
						SignalFX._ring(c, p, LastExam.BOLT_RADIUS, t, false)
						OverrideFX.strike_mark(c, p, LastExam.BOLT_RADIUS, t)
			&"lanes":
				if t <= 0.0:
					continue
				for lane: Rect2 in m.lanes:
					_lane(c, lane, t, past, m.struck)
			&"beam", &"chain":
				var half := LastExam.BEAM_HALF if m.kind == &"beam" else LastExam.CHAIN_HALF
				for way: Vector2 in m.ways:
					if m.struck:
						c.draw_line(m.from + way * 60.0, m.from + way * LastExam.LENGTH, Color("201a30", 0.5 * (1.0 - past)), half * (1.2 - past))
						c.draw_line(m.from + way * 60.0, m.from + way * LastExam.LENGTH, Color(AMBER, 0.8 * pow(1.0 - past, 2.0)), 5.0)
					else:
						_strip(c, m.from, way, half, t, exam.beat, m.kind == &"beam" or exam.beat >= m.land - LastExam.CHAIN_LOCK)

static func _strip(c: CanvasItem, from: Vector2, way: Vector2, half: float, t: float, beat: float, locked: bool) -> void:
	var to := from + way * LastExam.LENGTH
	var side := way.orthogonal() * half
	c.draw_line(from, to, Color(RED, 0.16 + 0.14 * t), half * 2.0)
	c.draw_line(from, to, Color(RED, 0.30 + 0.2 * t), half * 2.0 * t)
	var last := smoothstep(0.82, 0.96, t)
	for s: float in [-1.0, 1.0]:
		c.draw_line(from + side * s, to + side * s, INK, 9.0)
		c.draw_line(from + side * s, to + side * s, (RED if locked else AMBER).lerp(WHITE, last), 4.0 + 2.0 * last)
	if locked:
		for i in 9:
			var p := from + way * (90.0 + 210.0 * (i + fposmod(beat * 1.5, 1.0)))
			for s: float in [-1.0, 1.0]:
				c.draw_line(p, p - way * 26.0 + way.orthogonal() * s * 22.0, INK, 12.0)
				c.draw_line(p, p - way * 26.0 + way.orthogonal() * s * 22.0, AMBER, 6.0)

static func _lane(c: CanvasItem, lane: Rect2, t: float, past: float, struck: bool) -> void:
	var tall := lane.size.y > lane.size.x
	var axis := Vector2.DOWN if tall else Vector2.RIGHT
	var mid := lane.get_center()
	var half := minf(lane.size.x, lane.size.y) * 0.5
	var far := maxf(lane.size.x, lane.size.y) * 0.5
	if not struck:
		var last := smoothstep(0.84, 0.95, t)
		c.draw_rect(lane, Color(RED, 0.15 + 0.12 * t))
		c.draw_rect(CrossFX._block(mid, axis, -far, far, 0.0, half * t), Color(RED, 0.24 + 0.12 * t))
		for s: float in [-1.0, 1.0]:
			c.draw_rect(CrossFX._block(mid, axis, -far, far, s * (half - 4.0), 5.0), INK)
			c.draw_rect(CrossFX._block(mid, axis, -far, far, s * (half - 4.0), 2.5 + 2.0 * last), RED.lerp(WHITE, last))
		for i in int(far * 2.0 / 180.0):
			var word: String = CrossFX.WORDS[(i + int(mid.x + mid.y)) % CrossFX.WORDS.size()]
			var at := mid + axis * (-far + 90.0 + i * 180.0)
			var w := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			c.draw_string(FONT, (at + Vector2(-w * 0.5, 9)).round(), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(AMBER, 0.35 + 0.5 * t))
		return
	var u := past * LastExam.FADE / LastExam.LIVE # 1 when it stops hurting
	if u <= 1.0:
		var power := 1.0 - 0.7 * u * u
		c.draw_rect(lane, Color(INK, 0.9))
		c.draw_rect(lane.grow(-6.0), Color(DEEP.lerp(RED, power), 0.95))
		for layer: Array in [[Color("ff6f8f"), 0.78], [AMBER, 0.56], [WHITE, 0.34]]:
			var from := -far
			var i := 0
			while from < far:
				var thick: float = half * float(layer[1]) * power * (0.76 + 0.24 * _hash(i + int(u * 5.0), int(mid.x)))
				c.draw_rect(CrossFX._block(mid, axis, from, minf(from + 60.0, far), 0.0, thick), layer[0])
				from += 60.0
				i += 1
	else:
		var fade := pow(1.0 - past, 1.5)
		c.draw_rect(CrossFX._block(mid, axis, -far, far, 0.0, half * 0.8 * fade), Color("33304a", 0.6 * fade))
		c.draw_rect(CrossFX._block(mid, axis, -far, far, 0.0, 4.0), Color(AMBER, fade))

## Where lightning went in: a white-hot spot, then glowing cracks in burnt floor.
static func _scorch(c: CanvasItem, p: Vector2, past: float, salt: int) -> void:
	var r := LastExam.BOLT_RADIUS
	var fade := 1.0 - past * past
	c.draw_circle(p, r * (0.95 - 0.25 * past), Color("140c24", 0.75 * fade))
	var hot := clampf(1.0 - past * 3.2, 0.0, 1.0)
	if hot > 0.0:
		c.draw_circle(p, r, Color(BLUE, 0.55 * hot))
		c.draw_circle(p, r * 0.72 * (0.6 + 0.4 * hot), Color(WHITE, hot))
		c.draw_arc(p, r, 0, TAU, 48, Color(WHITE, hot), 8.0)
	for i in 8:
		var a := i * TAU / 8.0 + (_hash(i, salt) - 0.5) * 0.5
		var line := PackedVector2Array([p])
		for k in range(1, 4):
			line.append(p + Vector2.from_angle(a + (_hash(i * 4 + k, salt) - 0.5) * 0.8) * r * k * 0.33)
		c.draw_polyline(line, Color(WHITE.lerp(BLUE, smoothstep(0.0, 0.5, past)), fade), 6.0 * fade + 1.0)

static func upper(c: CanvasItem, exam: LastExam) -> void:
	for m in exam.marks:
		var since := exam.beat - float(m.land)
		if m.kind == &"beam" and since >= 0.0 and since <= LastExam.LIVE + 0.2:
			TeacherRig.eyes_burning(c, m.from - BossController.GLASSES_OFFSET, 1.0)
			for way: Vector2 in m.ways:
				BladeFX.laser(c, m.from, way, LastExam.LENGTH, LastExam.BEAM_HALF * (1.0 - smoothstep(LastExam.LIVE, LastExam.LIVE + 0.2, since)), since / 0.7)
		elif m.kind == &"chain" and since >= -0.3:
			for k in m.ways.size():
				_chain(c, m.from, m.ways[k], since, int(m.id) + k)

## Error codes hooked into each other, thrown out in a tenth of a second behind a hook,
## pulled tight on the beat, then breaking apart link by link.
static func _chain(c: CanvasItem, from: Vector2, way: Vector2, since: float, salt: int) -> void:
	var reach := LastExam.LENGTH * clampf((since + 0.3) / 0.3, 0.0, 1.0)
	var broken := clampf((since - LastExam.LIVE) / (LastExam.FADE - LastExam.LIVE), 0.0, 1.0)
	var fade := 1.0 - broken
	var angle := way.angle()
	var upright := absf(angle) > PI * 0.5
	var side := way.orthogonal()
	if broken <= 0.0:
		c.draw_line(from, from + way * reach, Color(RED, 0.35), 62.0)
		c.draw_line(from, from + way * reach, Color(INK, 0.9), 20.0)
		c.draw_line(from, from + way * reach, Color(AMBER, 0.95), 8.0)
	var gap := 92.0
	for i in range(1, int(reach / gap) + 1):
		var p := from + way * (i * gap)
		# Tight, it trembles; broken, the links drop and spin.
		p += side * (6.0 * sin(i * 2.1 + since * 40.0) * fade if broken <= 0.0 else (_hash(i, salt) - 0.5) * 120.0 * broken)
		p += Vector2(0, 90.0 * broken * broken)
		var turn := angle + (PI if upright else 0.0) + (_hash(i, salt + 3) - 0.5) * 3.0 * broken
		c.draw_set_transform(p.round(), turn)
		for s: float in [-1.0, 1.0]:
			# Oval links between the plates.
			c.draw_rect(Rect2(s * 46.0 - 17.0, -13, 34, 26), Color(INK, fade), false, 13.0)
			c.draw_rect(Rect2(s * 46.0 - 17.0, -13, 34, 26), Color("ff8a5c", fade), false, 6.0)
		c.draw_rect(Rect2(-37, -25, 74, 50), Color(INK, fade))
		c.draw_rect(Rect2(-33, -21, 66, 42), Color(RED, fade))
		c.draw_rect(Rect2(-33, -21, 66, 7), Color("ff8296", fade))
		var word: String = WORDS[(i + salt) % WORDS.size()]
		var w := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		c.draw_string(FONT, Vector2(roundf(-w * 0.5), 14), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(WHITE, fade))
	if broken <= 0.0:
		c.draw_set_transform(from + way * reach, angle)
		c.draw_colored_polygon(PackedVector2Array([Vector2(74, 0), Vector2(-26, -52), Vector2(-4, 0), Vector2(-26, 52)]), INK)
		c.draw_colored_polygon(PackedVector2Array([Vector2(56, 0), Vector2(-14, -34), Vector2(6, 0), Vector2(-14, 34)]), WHITE)
	c.draw_set_transform(Vector2.ZERO)

## Lightning over the picture, in screen space: nothing in the room can hide it.
static func bolts(c: CanvasItem, exam: LastExam, to_screen: Callable) -> void:
	for m in exam.marks:
		if not m.struck or m.kind not in [&"bolt", &"sky"]:
			continue
		for i in m.points.size():
			bolt(c, to_screen.call(m.points[i]), (exam.beat - m.land) * LastExam.BEAT, int(m.id) * 3 + i, 1.5 if m.kind == &"sky" else 1.0)

## One stroke from the top of the screen: thin leader, a gap, the thick return stroke.
static func bolt(c: CanvasItem, to: Vector2, age: float, salt: int, size: float = 1.0) -> void:
	if age < 0.0 or age >= BOLT_LIFE:
		return
	var second := age >= 0.12
	var u := age / BOLT_LIFE
	var fade := 1.0 - smoothstep(0.45, 1.0, u)
	if age > 0.08 and not second:
		fade = 0.35
	var from := Vector2(to.x + (_hash(salt, 1) - 0.5) * 520.0, -30.0)
	var line := _jag(from, to, salt + (17 if second else 0), 0.17)
	_stroke(c, line, 15.0 * size * (1.0 - 0.5 * u), fade)
	for k in 5:
		var at: int = 3 + int(_hash(k, salt + 4) * (line.size() - 9))
		var way := (to - from).normalized().rotated((0.45 + 0.6 * _hash(k, salt + 6)) * (1.0 if k % 2 else -1.0))
		var tip := line[at] + way * (130.0 + 240.0 * _hash(k, salt + 8)) * size
		_stroke(c, _jag(line[at], tip, salt + k * 5 + 40, 0.2, 3), 6.5 * size * (1.0 - 0.6 * u), fade * 0.9)
	# The foot: a flat flare and splinters of light.
	c.draw_set_transform(to, 0.0, Vector2(1.0, 0.45))
	c.draw_circle(Vector2.ZERO, 120.0 * size * (0.7 + 0.6 * u), Color(BLUE, 0.35 * fade))
	c.draw_circle(Vector2.ZERO, 64.0 * size, Color(WHITE, 0.95 * fade))
	c.draw_set_transform(Vector2.ZERO)
	for i in 9:
		var way := Vector2.from_angle(PI + (i + 0.5) * PI / 9.0)
		BladeFX.shard(c, to + way * (60.0 + 150.0 * u) * size, way, (30.0 + 60.0 * _hash(i, salt + 9)) * size * fade, 7.0 * size, Color(WHITE if i % 2 else BLUE, fade))

## Midpoint displacement: big swings made of small ones, like the real thing.
static func _jag(from: Vector2, to: Vector2, salt: int, amount: float, depth: int = 5) -> PackedVector2Array:
	var line := PackedVector2Array([from, to])
	var sway := from.distance_to(to) * amount
	for level in depth:
		var finer := PackedVector2Array([line[0]])
		for i in line.size() - 1:
			var side := line[i].direction_to(line[i + 1]).orthogonal()
			finer.append(((line[i] + line[i + 1]) * 0.5 + side * (_hash(i + level * 37, salt) - 0.5) * sway).snapped(Vector2(3, 3)))
			finer.append(line[i + 1])
		line = finer
		sway *= 0.52
	return line

static func _stroke(c: CanvasItem, line: PackedVector2Array, w: float, fade: float) -> void:
	for layer: Array in [[7.0, HAZE, 0.13], [4.0, BLUE, 0.26], [2.1, BLUE, 0.85], [1.0, Color.WHITE, 1.0]]:
		c.draw_polyline(line, Color(layer[1], float(layer[2]) * fade), maxf(2.0, w * float(layer[0])))
