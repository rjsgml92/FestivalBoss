class_name OverrideFX
extends RefCounted
## What the AI room adds to the attacks: strike marks, light pillars and craters, erupting error
## zones, and louder gold and red volleys. Hit areas are always drawn by the attack itself.
const INK := Color("2a0a26")
const DARK_INK := Color("140207")
const DARK_BLOOD := Color("630516")
const DARK_CRIMSON := Color("c91232")
const DARK_CORE := Color("ffd6de")
const RED := Color("ff214d")
const AMBER := Color("ffad55")
const WHITE := Color("fffbe7")
const GOLD := Color("ffe86a")
const CYAN := Color("7fe9ff")
const CRATER := 1.1

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## A dark target tightening on its mark, and brackets closing with it.
static func strike_mark(c: CanvasItem, p: Vector2, r: float, t: float, dark: bool = false) -> void:
	var ink := DARK_INK if dark else INK
	var red := DARK_BLOOD if dark else RED
	var accent := DARK_CRIMSON if dark else AMBER
	var core := DARK_CORE if dark else WHITE
	var dark_r := lerpf(r * 0.95, r * 0.42, t)
	c.draw_circle(p, dark_r, Color(ink, (0.34 if dark else 0.20) + 0.50 * t))
	c.draw_circle(p, dark_r * 0.55, Color(red, (0.24 if dark else 0.15) + 0.45 * t))
	c.draw_set_transform(p, (1.0 - t) * 1.2)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q := corner * lerpf(r * 1.05, r * 0.52, smoothstep(0.0, 0.9, t))
		var arms := PackedVector2Array([q - Vector2(corner.x * 38.0, 0), q, q - Vector2(0, corner.y * 38.0)])
		c.draw_polyline(arms, ink, 14)
		c.draw_polyline(arms, accent.lerp(core, smoothstep(0.8, 1.0, t)), 7)
	c.draw_set_transform(Vector2.ZERO)

## Molten blast filling the hit circle, with torn blocks of floor at its edge.
static func strike_blast(c: CanvasItem, p: Vector2, r: float, t: float, dark: bool = false) -> void:
	var ink := DARK_INK if dark else INK
	var red := DARK_BLOOD if dark else RED
	var accent := DARK_CRIMSON if dark else AMBER
	var core := DARK_CORE if dark else WHITE
	var power := 1.0 - t
	c.draw_circle(p, r, Color(ink, 0.85 if dark else 0.75))
	c.draw_circle(p, r * 0.94, Color(red, 0.92))
	c.draw_circle(p, r * (0.80 - 0.25 * t), Color(accent, 0.95))
	c.draw_circle(p, r * (0.60 - 0.35 * t), core)
	for i in 14:
		var axis := Vector2.from_angle(i * TAU / 14.0 + 0.2 * _hash(i))
		var from := r * (0.35 + 0.2 * t)
		var to := r * (0.80 + 0.18 * _hash(i, 3))
		var bend := axis.rotated(0.18 * (_hash(i, 5) - 0.5)) * lerpf(from, to, 0.5)
		c.draw_polyline(PackedVector2Array([p + axis * from, p + bend, p + axis * to]), ink, 9.0 * power + 3.0)
	c.draw_arc(p, r, 0, TAU, 48, ink, 10)
	c.draw_arc(p, r, 0, TAU, 48, core if not dark else accent, 5)

## A sight line from the sky with code pouring down it, then the head of the pillar arriving.
static func strike_descent(c: CanvasItem, p: Vector2, t: float, salt: int, dark: bool = false) -> void:
	var ink := DARK_INK if dark else INK
	var red := DARK_BLOOD if dark else RED
	var accent := DARK_CRIMSON if dark else AMBER
	var top := -20.0
	var tall := p.y - top
	var wide := lerpf(3.0, 13.0, t * t)
	c.draw_rect(Rect2(p.x - wide - 4.0, top, wide * 2.0 + 8.0, tall), Color(ink, (0.55 if dark else 0.35) * t))
	c.draw_rect(Rect2(p.x - wide, top, wide * 2.0, tall), Color(red, 0.26 + 0.42 * t))
	c.draw_rect(Rect2(p.x - 2.0, top, 4.0, tall), Color(accent, 0.45 + 0.5 * t))
	for i in 18:
		var u := fposmod(_hash(i, salt) + t * t * (2.2 + 1.4 * _hash(i, salt + 2)), 1.0)
		var x := (_hash(i, salt + 4) - 0.5) * lerpf(150.0, 54.0, t)
		var bit := Vector2(6, 22) if i % 3 else Vector2(14, 14)
		var q := Vector2(p.x + x, top + u * tall).snapped(Vector2(4, 4))
		var a := smoothstep(0.0, 0.25, t) * smoothstep(0.0, 0.15, u)
		c.draw_rect(Rect2(q - Vector2(bit.x * 0.5 + 3.0, bit.y + 3.0), bit + Vector2(6, 6)), Color(ink, 0.8 * a))
		c.draw_rect(Rect2(q - Vector2(bit.x * 0.5, bit.y), bit), Color(accent if i % 2 else red, a))
	var head := smoothstep(0.86, 1.0, t)
	if head > 0.0:
		_pillar(c, p.x, top, top + tall * head, 46.0, 1.0, salt, dark)

## Stacked slices with ragged stepped edges, so the light is pixel art and not a smooth bar.
static func _pillar(c: CanvasItem, x: float, top: float, bottom: float, half: float, alpha: float, salt: int, dark: bool = false) -> void:
	var layers: Array = [[1.42, DARK_INK, 0.72], [1.15, DARK_BLOOD, 0.90], [0.76, DARK_CRIMSON, 0.95], [0.42, DARK_CORE, 1.0]] if dark else [[1.35, INK, 0.45], [1.15, RED, 0.85], [0.78, AMBER, 0.95], [0.46, WHITE, 1.0]]
	for layer: Array in layers:
		var y := bottom
		var k := 0
		while y > top:
			k += 1
			var w: float = snappedf(half * float(layer[0]) * (0.86 + 0.28 * _hash(k, salt)), 4.0)
			var h := minf(36.0, y - top)
			if w >= 2.0:
				c.draw_rect(Rect2(x - w, y - h, w * 2.0, h), Color(layer[1], float(layer[2]) * alpha))
			y -= 36.0

## The pillar slams down, splashes over the mark, thins to a thread and lets its code rise.
static func strike_pillar(c: CanvasItem, p: Vector2, r: float, t: float, salt: int, dark: bool = false) -> void:
	var ink := DARK_INK if dark else INK
	var red := DARK_BLOOD if dark else RED
	var accent := DARK_CRIMSON if dark else AMBER
	var core := DARK_CORE if dark else WHITE
	var fade := 1.0 - smoothstep(0.70, 1.0, t)
	var half := r * 0.40 * (1.0 - smoothstep(0.22, 1.0, t))
	var flicker := salt + int(t * 7.0)
	# Crown thrown up around the foot, tallest in the middle.
	for i in 16:
		var side := (float(i) + 0.5) / 16.0 * 2.0 - 1.0
		var tall := (70.0 + 130.0 * _hash(i, salt + 3)) * (1.0 - absf(side) * 0.7) * smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.35, 0.9, t))
		var foot := (p + Vector2(side * r * 0.82, sqrt(1.0 - side * side) * r * 0.26)).snapped(Vector2(4, 4))
		c.draw_rect(Rect2(foot - Vector2(10, tall), Vector2(20, tall)), Color(red, 0.85 if dark else 0.75))
		c.draw_rect(Rect2(foot - Vector2(5, tall * 0.7), Vector2(10, tall * 0.7)), accent if i % 2 else core)
	if half > 2.0:
		_pillar(c, p.x, -20.0, p.y + 10.0, half, fade, flicker, dark)
	for i in 12:
		var u := clampf(t * 1.25 - 0.25 * _hash(i, salt + 5), 0.0, 1.0)
		if u <= 0.0:
			continue
		var q := (p + Vector2((_hash(i, salt + 7) - 0.5) * r * 1.3, -u * (180.0 + 260.0 * _hash(i, salt + 9)))).snapped(Vector2(4, 4))
		var s := 16.0 * (1.0 - u) + 4.0
		c.draw_rect(Rect2(q - Vector2.ONE * (s * 0.5 + 3.0), Vector2.ONE * (s + 6.0)), Color(ink, 0.85 * fade))
		c.draw_rect(Rect2(q - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(accent if i % 2 else core, fade))
	var ring := r * (0.5 + 0.7 * (1.0 - pow(1.0 - t, 3.0)))
	for i in 16:
		var at := (p + Vector2.from_angle(i * TAU / 16.0) * ring).snapped(Vector2(4, 4))
		var s := 18.0 * (1.0 - smoothstep(0.35, 1.0, t))
		c.draw_rect(Rect2(at - Vector2.ONE * (s * 0.5 + 3.0), Vector2.ONE * (s + 6.0)), Color(ink, fade))
		c.draw_rect(Rect2(at - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(core if i % 2 else accent, fade))

## Harmless: a cooling crater, darker and smaller than the hit circle was.
static func crater(c: CanvasItem, p: Vector2, r: float, life: float) -> void:
	var u := 1.0 - life / CRATER
	var fade := 1.0 - u * u
	c.draw_circle(p, r * 0.62, Color("201a30", 0.55 * fade))
	for i in 9:
		var axis := Vector2.from_angle(i * TAU / 9.0 + _hash(i, 11))
		var mid := axis.rotated(0.3 * (_hash(i, 13) - 0.5)) * r * 0.38
		var tip := axis * r * (0.5 + 0.35 * _hash(i, 15))
		var line := PackedVector2Array([p + axis * r * 0.12, p + mid, p + tip])
		c.draw_polyline(line, Color("201a30", 0.8 * fade), 11)
		c.draw_polyline(line, Color(AMBER.lerp(Color("a02043"), smoothstep(0.0, 0.7, u)), fade * (1.0 - 0.6 * u)), 4)

## Error zones in the AI room: code pillars shoot up from every tile as it goes off.
static func zone_eruption(c: CanvasItem, zone: Dictionary) -> void:
	var t := (float(zone.timer) - float(zone.telegraph)) / float(zone.active)
	if t < 0.0 or t >= 1.0:
		return
	var rise := smoothstep(0.0, 0.3, t)
	var fade := 1.0 - smoothstep(0.4, 1.0, t)
	var k := 0
	for r: Rect2 in zone.rects:
		for i in 2:
			k += 1
			var tall := (50.0 + 150.0 * _hash(k, 21)) * rise
			var foot := (r.position + Vector2(_hash(k, 23), 0.3 + 0.7 * _hash(k, 25)) * r.size).snapped(Vector2(4, 4))
			var wide := 5.0 if k % 3 else 9.0
			c.draw_rect(Rect2(foot - Vector2(wide, tall), Vector2(wide * 2.0, tall)), Color(RED, 0.40 * fade))
			c.draw_rect(Rect2(foot - Vector2(wide * 0.5, tall * 0.7), Vector2(wide, tall * 0.7)), Color(WHITE if k % 2 else AMBER, 0.8 * fade))

## Which of the staggered zones goes off next: a heavy frame that fills toward its time.
static func zone_frame(c: CanvasItem, zone: Dictionary) -> void:
	var t := float(zone.timer) / float(zone.telegraph)
	if t >= 1.0 or zone.rects.is_empty():
		return
	var all: Rect2 = zone.rects[0]
	for r: Rect2 in zone.rects:
		all = all.merge(r)
	var inner := all.grow(-6.0)
	c.draw_rect(inner, INK, false, 14)
	c.draw_rect(inner, AMBER.lerp(WHITE, smoothstep(0.8, 1.0, t)), false, 4.0 + 5.0 * t)
	var core := Rect2(all.get_center(), Vector2.ZERO).grow_individual(all.size.x * 0.5 * t, all.size.y * 0.5 * t, all.size.x * 0.5 * t, all.size.y * 0.5 * t)
	c.draw_rect(core, Color(RED, 0.20))

## `flown`: how far it has come, so the light never starts behind the hand that threw it.
static func gold_wake(c: CanvasItem, pos: Vector2, dir: Vector2, flown: float = 230.0, black_flame: bool = false) -> void:
	var k := clampf(flown / 230.0, 0.0, 1.0)
	var side := dir.orthogonal()
	if black_flame:
		c.draw_line(pos, pos - dir * 240.0 * k, Color(0.03, 0.03, 0.05, 0.85), 26)
		for s: float in [-1.0, 1.0]:
			c.draw_line(pos + side * s * 22.0, pos + side * s * 6.0 - dir * 185.0 * k, Color(0.04, 0.04, 0.07, 0.80), 10)
			c.draw_line(pos + side * s * 17.0, pos + side * s * 4.0 - dir * 145.0 * k, Color(0.92, 0.95, 1.0, 0.65), 3)
		c.draw_line(pos, pos - dir * 215.0 * k, Color(1.0, 1.0, 1.0, 0.92), 8)
		return
	for s: float in [-1.0, 1.0]:
		c.draw_line(pos + side * s * 20.0, pos + side * s * 5.0 - dir * 170.0 * k, Color(GOLD, 0.55), 6)
	c.draw_line(pos, pos - dir * 230.0 * k, Color(WHITE, 0.55), 9)

static func red_wake(c: CanvasItem, pos: Vector2, dir: Vector2, seed: int, flown: float = 250.0) -> void:
	var k := clampf(flown / 250.0, 0.0, 1.0)
	var side := dir.orthogonal()
	c.draw_line(pos, pos - dir * 210.0 * k, Color(RED, 0.45), 40)
	c.draw_line(pos, pos - dir * 160.0 * k, Color(AMBER, 0.7), 20)
	c.draw_line(pos, pos - dir * 110.0 * k, Color(WHITE, 0.85), 8)
	for i in 5:
		var q := (pos - dir * (60.0 + 38.0 * i) * k + side * (_hash(i + seed * 9, 31) - 0.5) * 78.0).snapped(Vector2(4, 4))
		var s := 16.0 - 2.0 * i
		c.draw_rect(Rect2(q - Vector2.ONE * s * 0.5, Vector2.ONE * s), AMBER if i % 2 else RED)

## Mic roar: square shock fronts, brighter and more of them.
static func roar(c: CanvasItem, p: Vector2, r: float, t: float, dark: bool = false, gold: bool = false) -> void:
	var palette := [DARK_CORE, DARK_CRIMSON, DARK_BLOOD] if dark else ([WHITE, GOLD, AMBER] if gold else [WHITE, AMBER, RED])
	for k in 3:
		var u := clampf(t * 1.5 - k * 0.16, 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			continue
		for i in 24:
			var at := (p + Vector2.from_angle(i * TAU / 24.0 + k * 0.1) * r * u).snapped(Vector2(4, 4))
			var s := 22.0 * (1.0 - u) + 6.0
			c.draw_rect(Rect2(at - Vector2.ONE * s * 0.5, Vector2.ONE * s), Color(palette[k], 1.0 - u))
