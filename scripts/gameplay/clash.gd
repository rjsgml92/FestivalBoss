class_name Clash
extends RefCounted
## The last beam against the blade. After the three final attacks the teacher fires once
## more; the student catches it and every fresh press pushes it back. Winning is the kill.
const RUN := 0.45          # the student slides into place while the lens charges
const LIMIT := 6.0         # then the stronger side wins
const START := 0.40
const PUSH := 0.065        # per press
const PULL: Array[float] = [0.09, 0.14, 0.19]   # per second: practice, festival, challenge
const BREAK := 0.45        # the beam runs back into the teacher before the blow lands
const GAP := 520.0
const LOSS := 12
const INK := Color("16102c")
const RED := Color("ff2f55")
const HOT := Color("ffd0c4")
const CYAN := Color("49d8ff")
const MINT := Color("60ffe3")
const CREAM := Color("fff2dc")
const Cine := preload("res://scenes/arena/cinematic.gd")

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Beside the teacher, on whichever side has the floor for it.
static func stand(body: Vector2) -> Vector2:
	var side := 1.0 if body.x < 960.0 else -1.0
	return Vector2(body.x + side * GAP, body.y + 26.0).clamp(PlayerController.ARENA_MIN, PlayerController.ARENA_MAX)

static func meet(eyes: Vector2, blade: Vector2, push: float) -> Vector2:
	return blade.lerp(eyes, 0.10 + 0.86 * clampf(push, 0.0, 1.0))

## One ragged stream of light, its edges stepping on the pixel grid.
static func _stream(c: CanvasItem, from: Vector2, to: Vector2, wide: float, t: float, tones: Array) -> void:
	var dir := from.direction_to(to)
	var side := dir.orthogonal()
	var length := from.distance_to(to)
	if length < 8.0:
		return
	var n := maxi(2, int(length / 26.0))
	for layer in 4:
		var w: float = wide * float([1.55, 1.0, 0.62, 0.28][layer])
		var up := PackedVector2Array()
		var down := PackedVector2Array()
		for i in n + 1:
			var u := float(i) / n
			var flow := sin(u * length * 0.030 - t * 34.0 + layer) * 0.16 + sin(u * length * 0.011 - t * 21.0) * 0.14
			var swell := (0.55 + 0.45 * smoothstep(0.0, 0.25, u)) * (1.0 + 0.45 * smoothstep(0.86, 1.0, u))
			var p := from + dir * length * u
			up.append((p + side * w * (swell + flow)).snapped(Vector2(4, 4)))
			down.append((p - side * w * (swell - flow)).snapped(Vector2(4, 4)))
		for i in n:
			# Snapping can fold a thin slice flat, which the renderer refuses to fill.
			if up[i].distance_to(down[i]) > 6.0 and up[i + 1].distance_to(down[i + 1]) > 6.0:
				c.draw_colored_polygon(PackedVector2Array([up[i], up[i + 1], down[i + 1], down[i]]), Color(tones[layer], 0.55 if layer == 0 else 1.0))
	for i in 16:
		var u := fposmod(_hash(i, 3) + t * (1.6 + 1.4 * _hash(i, 4)), 1.0)
		var p := from + dir * length * u + side * (_hash(i, 5) - 0.5) * wide * 3.4
		var s := dir * (22.0 + 40.0 * _hash(i, 6))
		c.draw_line(p, p + s, Color(tones[2], 0.75), 4)

static func world(c: CanvasItem, age: float, push: float, broke: float, eyes: Vector2, blade: Vector2) -> void:
	if age < RUN:
		var u := age / RUN
		for i in 26:
			var a := i * 2.39996
			var r := 260.0 * (1.0 - fposmod(u * 1.4 + _hash(i, 1), 1.0))
			var p := eyes + Vector2.from_angle(a) * r
			c.draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(8, 8)), Color(RED if i % 3 else HOT, u))
		BladeFX.glint(c, eyes, Vector2.RIGHT, 30.0 + 90.0 * u, RED, u)
		return
	var t := age - RUN
	var at := meet(eyes, blade, push)
	if broke > 0.0:
		at = at.lerp(eyes, smoothstep(0.0, 0.18, broke))
	var open := smoothstep(0.0, 0.10, t)
	var strain := 1.0 - absf(push - 0.5)
	_stream(c, eyes, eyes.lerp(at, open), (34.0 + 18.0 * (1.0 - push)) * (1.0 if broke <= 0.0 else 0.4), t, [Color("7a0a30"), RED, Color("ff8d86"), CREAM])
	_stream(c, blade, blade.lerp(at, open), (24.0 + 32.0 * push) * (1.0 if broke <= 0.0 else 1.9), t, [Color("0b3f8f"), CYAN, MINT, Color.WHITE])
	if open < 1.0:
		return
	# Where they meet: a white knot throwing off both colors.
	var size := 58.0 + 26.0 * strain + 7.0 * sin(t * 23.0)
	var axis := eyes.direction_to(blade).orthogonal()
	for ring: Array in [[1.5, INK, 0.55], [1.15, MINT, 0.9], [0.8, CREAM, 1.0]]:
		var pts := PackedVector2Array()
		for i in 16:
			var r := size * float(ring[0]) * (1.0 if i % 2 else 0.62 + 0.14 * sin(t * 19.0 + i * 1.7))
			pts.append((at + Vector2.from_angle(i * TAU / 16.0 + t * 1.6) * r).snapped(Vector2(4, 4)))
		c.draw_colored_polygon(pts, Color(ring[1], ring[2]))
	for way: float in [-1.0, 1.0]:
		BladeFX.shard(c, at + axis * way * size * 1.6, axis * way, 120.0 + 40.0 * strain, 12.0, CREAM)
	for i in 34:
		var u := fposmod(_hash(i, 7) + t * (1.3 + _hash(i, 8)), 1.0)
		var spread := (axis * (1.0 if i % 2 else -1.0)).rotated((_hash(i, 9) - 0.5) * 1.9)
		var p := at + spread * (40.0 + 300.0 * u) + Vector2(0, 130.0 * u * u)
		var s := (1.0 - u) * (9.0 + 9.0 * _hash(i, 10))
		c.draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(s, s)), Color([MINT, RED, CREAM][i % 3], 1.0 - u))

static func screen(c: CanvasItem, age: float, push: float, broke: float, pressed: float, limit_left: float) -> void:
	var bar := 96.0 * smoothstep(0.0, 0.25, age)
	c.draw_rect(Rect2(0, 0, 1920, bar), Color("05050c"))
	c.draw_rect(Rect2(0, 1080 - bar, 1920, bar), Color("05050c"))
	if age < RUN:
		return
	# Speed lines squeeze the picture from the edges, away from the middle.
	var t := age - RUN
	for i in 40:
		var high := i % 2 == 0
		var y := 100.0 + 170.0 * _hash(i, 11) if high else 980.0 - 150.0 * _hash(i, 11)
		var x := fposmod(_hash(i, 12) * 2400.0 + t * (2200.0 + 1600.0 * _hash(i, 13)), 2400.0) - 300.0
		c.draw_rect(Rect2(x, snappedf(y, 4.0), 130.0 + 240.0 * _hash(i, 14), 4), Color(CREAM, 0.20))
	if broke > 0.0:
		return
	var y := 836.0
	c.draw_rect(Rect2(500, y - 62, 920, 146), Color(INK, 0.94))
	c.draw_rect(Rect2(500, y - 62, 920, 5), MINT)
	var pop := 1.0 + 0.16 * pressed + 0.35 * (1.0 - smoothstep(0.0, 0.14, t))
	c.draw_set_transform(Vector2(960, y + 10), 0.0, Vector2(pop, pop))
	var words := "좌클릭 연타!  밀어내라!"
	var w := Cine.FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	c.draw_string(Cine.FONT, Vector2(-w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, MINT if pressed > 0.5 else CREAM)
	c.draw_set_transform(Vector2.ZERO)
	var track := Rect2(540, y + 36, 840, 24)
	c.draw_rect(track.grow(4), Color("05050c"))
	c.draw_rect(track, RED)
	c.draw_rect(Rect2(track.position, Vector2(track.size.x * push, track.size.y)), MINT)
	c.draw_rect(Rect2(track.position.x + track.size.x * push - 6, track.position.y - 8, 12, 40), Color.WHITE)
	c.draw_rect(Rect2(540, y + 70, 840 * clampf(limit_left / LIMIT, 0.0, 1.0), 4), Color(CREAM, 0.6))
