class_name CrossFX
extends RefCounted
## 교차 삭제 (matrix_cross). Warning: deleted code streams into the crossing while a band fills
## the lane, touching its edge exactly when it fires. Fire: white-hot beams race out from the
## crossing under a curtain of light. After: the erased floor breaks into rising pixels.
## The lane edges are the hit area in every beat; only thin sparks and light leave it.
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const WORDS := ["DELETE", "0x00", "NULL", "DROP", "101", "ERASE", "404", "010"]
const INK := Color("2a0a26")
const DEEP := Color("8d0f3f")
const RED := Color("ff214d")
const PINK := Color("ff6f8f")
const AMBER := Color("ffad55")
const WHITE := Color("fffbe7")
const ASH := Color("33304a")
const CYAN := Color("7fe9ff")
const RESIDUE := 0.75
const STEP := 4.0

static func crossing(lanes: Array[Rect2]) -> Vector2:
	return Vector2(lanes[1].get_center().x, lanes[0].get_center().y)

## Steady pseudo-random 0..1 for piece i.
static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func _axis(lane: Rect2) -> Vector2:
	return Vector2.RIGHT if lane.size.x > lane.size.y else Vector2.DOWN

## Block centred on the lane's middle line, `along` from the crossing, `half` thick each way.
static func _block(mid: Vector2, axis: Vector2, from: float, to: float, offset: float, half: float) -> Rect2:
	var side := axis.orthogonal()
	var a := mid + axis * from + side * (offset - half)
	var b := mid + axis * to + side * (offset + half)
	return Rect2(a.snapped(Vector2(STEP, STEP)), Vector2.ZERO).expand(b.snapped(Vector2(STEP, STEP)))

## How far the lane runs from the crossing: x toward the start (negative), y toward the end.
static func _reach(lane: Rect2, mid: Vector2) -> Vector2:
	if lane.size.x > lane.size.y:
		return Vector2(lane.position.x - mid.x, lane.end.x - mid.x)
	return Vector2(lane.position.y - mid.y, lane.end.y - mid.y)

static func warning(c: CanvasItem, lanes: Array[Rect2], t: float, age: float) -> void:
	var mid := crossing(lanes)
	var last := smoothstep(0.84, 0.92, t)
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		c.draw_rect(lane, Color(RED, 0.13 + 0.10 * t))
		c.draw_rect(_block(mid, axis, reach.x, reach.y, 0.0, half * t), Color(RED, 0.20 + 0.12 * t))
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		# Lines of code rushing into the crossing, faster as it charges.
		var travel := age * 130.0 + age * age * 320.0
		for arm: float in [-1.0, 1.0]:
			var length := absf(reach.x if arm < 0.0 else reach.y)
			for row in 2:
				for i in int(length / 170.0) + 1:
					var d := fposmod(i * 170.0 + row * 85.0 - travel, 170.0 * (int(length / 170.0) + 1))
					if d < half or d > length:
						continue
					var word: String = WORDS[(i * 3 + row * 5 + int(arm + 1.0)) % WORDS.size()]
					var p := mid + axis * arm * d + axis.orthogonal() * (row - 0.5) * half
					var w := FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
					var tint := AMBER.lerp(WHITE, 1.0 - smoothstep(half, half * 4.0, d))
					var at := (p + Vector2(-w * 0.5, 9)).round()
					c.draw_string_outline(FONT, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 6, Color(INK, 0.8))
					c.draw_string(FONT, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(tint, 0.55 + 0.45 * t))
		# Edges: solid ink and red, brightening once, with sparks running inward along them.
		for s: float in [-1.0, 1.0]:
			c.draw_rect(_block(mid, axis, reach.x, reach.y, s * half, 4.0 + 2.0 * last), INK)
			c.draw_rect(_block(mid, axis, reach.x, reach.y, s * half, 2.0 + 2.0 * last), RED.lerp(WHITE, last))
			for arm: float in [-1.0, 1.0]:
				var length := absf(reach.x if arm < 0.0 else reach.y)
				for i in 4:
					var d := (1.0 - fposmod(age * 1.3 + i * 0.25, 1.0)) * length
					c.draw_rect(_block(mid, axis, arm * d, arm * (d + 44.0), s * half, 4.0), Color(AMBER, 0.9))
	# The lock: square brackets turning and closing on the crossing.
	var size := lerpf(250.0, 96.0, smoothstep(0.0, 0.85, t))
	c.draw_set_transform(mid, (1.0 - smoothstep(0.0, 0.85, t)) * PI * 0.5)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p := corner * size
		var arms := PackedVector2Array([p - Vector2(corner.x * 46.0, 0), p, p - Vector2(0, corner.y * 46.0)])
		c.draw_polyline(arms, INK, 18)
		c.draw_polyline(arms, AMBER.lerp(WHITE, last), 9)
	c.draw_set_transform(Vector2.ZERO)

static func fire(c: CanvasItem, lanes: Array[Rect2], t: float) -> void:
	var mid := crossing(lanes)
	var power := 1.0 - t * t
	for lane in lanes:
		c.draw_rect(lane, Color(INK, 0.9))
		c.draw_rect(lane.grow(-6.0), Color(DEEP.lerp(RED, power), 0.95))
	# Each colour is laid over both beams before the next, so the crossing fuses into one star.
	for layer in 3:
		var tone: Color = [PINK, AMBER, WHITE][layer]
		var share: float = [0.78, 0.56, 0.36][layer]
		for lane in lanes:
			var axis := _axis(lane)
			var half := minf(lane.size.x, lane.size.y) * 0.5
			var reach := _reach(lane, mid)
			var from := reach.x
			var i := 0
			while from < reach.y:
				# A torn edge that streams outward with the beam.
				var piece := absi(int(absf(from) / 48.0) - int(t * 14.0))
				var thick := half * share * power * (0.78 + 0.22 * _hash(piece, layer + int(axis.x) * 7))
				thick *= 1.0 + 0.30 * (1.0 - smoothstep(0.0, half * 2.5, absf(from)))
				c.draw_rect(_block(mid, axis, from, minf(from + 48.0, reach.y), 0.0, minf(thick, half - 6.0)), tone)
				from += 48.0
				i += 1
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		for s: float in [-1.0, 1.0]:
			c.draw_rect(_block(mid, axis, reach.x, reach.y, s * (half - 2.0), 4.0), WHITE)
		# The beam head tearing out to the walls.
		var head := smoothstep(0.0, 0.45, t) * 1920.0
		for arm: float in [-1.0, 1.0]:
			var length := absf(reach.x if arm < 0.0 else reach.y)
			if head > length:
				continue
			for k in 4:
				var q := maxf(0.0, head - k * 60.0)
				var p := mid + axis * arm * q
				var side := axis.orthogonal() * (half - 14.0)
				c.draw_polyline(PackedVector2Array([p - side - axis * arm * 54.0, p, p + side - axis * arm * 54.0]), Color(INK if k % 2 else WHITE, 0.9), 14.0)
		# Shredded words flung outward on the dark margins of the beam.
		for i in 14:
			var arm := -1.0 if i % 2 == 0 else 1.0
			var d := half + _hash(i, 3) * 900.0 + t * 420.0
			if d > absf(reach.x if arm < 0.0 else reach.y):
				continue
			var p := mid + axis * arm * d + axis.orthogonal() * (half * 0.72) * (1.0 if _hash(i, 5) > 0.5 else -1.0)
			c.draw_rect(Rect2(p.snapped(Vector2(STEP, STEP)) - Vector2(10, 6), Vector2(12 + 24 * _hash(i, 8), 10)), INK if i % 3 else WHITE)

## Above the actors: light standing up from the lane edges and the star at the crossing.
static func curtain(c: CanvasItem, lanes: Array[Rect2], t: float) -> void:
	var mid := crossing(lanes)
	var rise := smoothstep(0.0, 0.25, t)
	var fade := 1.0 - smoothstep(0.35, 1.0, t)
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		var gap := 40.0 if axis.x > 0.0 else 56.0
		for s: float in [-1.0, 1.0]:
			for i in int((reach.y - reach.x) / gap):
				var p := mid + axis * (reach.x + (i + _hash(i, 11)) * gap) + axis.orthogonal() * s * half
				var tall := (70.0 + 170.0 * _hash(i, 13 + int(s))) * rise
				var wide := 6.0 if i % 3 else 12.0
				p = p.snapped(Vector2(STEP, STEP))
				c.draw_rect(Rect2(p - Vector2(wide, tall), Vector2(wide * 2.0, tall)), Color(RED, 0.50 * fade))
				c.draw_rect(Rect2(p - Vector2(wide * 0.5, tall * 0.7), Vector2(wide, tall * 0.7)), Color(WHITE, 0.9 * fade))
	# A square shock ring and a four-pointed star.
	var size := lerpf(60.0, 330.0, 1.0 - pow(1.0 - t, 3.0))
	for ring in 2:
		var r := size * (1.0 - ring * 0.28)
		var diamond := PackedVector2Array([mid + Vector2(0, -r), mid + Vector2(r, 0), mid + Vector2(0, r), mid + Vector2(-r, 0), mid + Vector2(0, -r)])
		c.draw_polyline(diamond, Color(INK, fade), 14.0 * fade + 2.0)
		c.draw_polyline(diamond, Color(WHITE if ring == 0 else AMBER, fade), 7.0 * fade + 1.0)

## The erased floor, harmless: cold ash with a lit crack, and pixels lifting off.
static func residue(c: CanvasItem, lanes: Array[Rect2], life: float) -> void:
	var u := 1.0 - life / RESIDUE
	var fade := (1.0 - u) * (1.0 - u)
	var mid := crossing(lanes)
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		c.draw_rect(_block(mid, axis, reach.x, reach.y, 0.0, half * (0.9 - 0.3 * u)), Color(ASH, 0.42 * fade))
		var from := reach.x
		var i := 0
		while from < reach.y:
			var wobble := (_hash(i, 21) - 0.5) * 28.0
			c.draw_rect(_block(mid, axis, from, from + 60.0, wobble, 4.0), Color(AMBER.lerp(CYAN, smoothstep(0.0, 0.4, u)), fade))
			from += 60.0
			i += 1

static func embers(c: CanvasItem, lanes: Array[Rect2], life: float) -> void:
	var u := 1.0 - life / RESIDUE
	var mid := crossing(lanes)
	for lane in lanes:
		var axis := _axis(lane)
		var half := minf(lane.size.x, lane.size.y) * 0.5
		var reach := _reach(lane, mid)
		for i in int((reach.y - reach.x) / 30.0):
			var end := 0.45 + 0.55 * _hash(i, 31)
			if u >= end:
				continue
			var v := u / end
			var p := mid + axis * (reach.x + (i + _hash(i, 33)) * 30.0) + axis.orthogonal() * (_hash(i, 35) - 0.5) * 1.7 * half
			p += Vector2((_hash(i, 37) - 0.5) * 50.0 * v, -(40.0 + 150.0 * _hash(i, 39)) * (1.0 - (1.0 - v) * (1.0 - v)))
			var size := snappedf((12.0 + 16.0 * _hash(i, 41)) * (1.0 - v), 2.0)
			if size <= 0.0:
				continue
			var tone := WHITE.lerp(PINK if i % 3 else CYAN, smoothstep(0.0, 0.3, v))
			c.draw_rect(Rect2(p.snapped(Vector2(2, 2)) - Vector2.ONE * (size * 0.5 + 2.0), Vector2.ONE * (size + 4.0)), Color(INK, 0.55 * (1.0 - v)))
			c.draw_rect(Rect2(p.snapped(Vector2(2, 2)) - Vector2.ONE * size * 0.5, Vector2.ONE * size), Color(tone, 1.0 - v * 0.5))
