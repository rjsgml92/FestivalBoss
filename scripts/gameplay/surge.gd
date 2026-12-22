class_name Surge
extends RefCounted
## Everything the FIX key does to the picture: the light it stands in, and the light that runs
## from it along the floor and erupts under the teacher. Light and flame only: no rings,
## diamonds or stars. The key after the last question burns white.
const INK := Color("092533")
const DEEP := Color("0b7f7a")
const MINT := Color("60ffe3")
const WHITE := Color("f6fffb")
## Blue enough for the dusk of the storm to leave it alone (grade.gdshader spares saturation).
const COOL := Color("4f9dff")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## A shaft of light: bright at the foot, gone at the top.
static func shaft(c: CanvasItem, foot: Vector2, wide: float, tall: float, tone: Color, alpha: float) -> void:
	if alpha <= 0.01 or wide < 2.0 or tall < 4.0:
		return
	for i in 4:
		var w := wide * (1.0 - i * 0.22) * 0.5
		var low := Color(tone.lerp(WHITE, i * 0.28), alpha * (0.22 + 0.10 * i))
		c.draw_polygon(PackedVector2Array([foot + Vector2(-w, 0), foot + Vector2(w, 0), foot + Vector2(w * 0.86, -tall), foot + Vector2(-w * 0.86, -tall)]),
				PackedColorArray([low, low, Color(low, 0.0), Color(low, 0.0)]))

## Light lying on the floor, soft at the rim.
static func pool(c: CanvasItem, at: Vector2, radius: float, tone: Color, alpha: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
	for i in 18:
		c.draw_circle(Vector2.ZERO, radius * (1.0 - i * 0.05), Color(tone, alpha * 0.062))
	c.draw_set_transform(Vector2.ZERO)

## Tongues of light standing around a spot, licking upward.
static func aura(c: CanvasItem, foot: Vector2, half: float, tall: float, tone: Color, time: float, alpha: float, count: int) -> void:
	for i in count:
		var v := fposmod(time * (0.9 + 0.5 * _hash(i, 1)) + _hash(i, 2), 1.0)
		var a := i * TAU / count
		var at := foot + Vector2(cos(a) * half * (1.0 - 0.25 * v), sin(a) * half * 0.55 - tall * v * 0.75)
		var size := sin(PI * v)
		BladeFX.shard(c, at, Vector2.UP, tall * 0.42 * size, 11.0 * size, Color(tone, alpha * 0.5))
		BladeFX.shard(c, at, Vector2.UP, tall * 0.30 * size, 5.5 * size, Color(WHITE, alpha * 0.9))

## One flame of light: broad low down, drawn out to a point, bending as it burns. No outline.
static func tongue(c: CanvasItem, foot: Vector2, wide: float, tall: float, tone: Color, alpha: float, bend: float) -> void:
	for layer: Array in [[1.0, 1.0, tone, 0.6], [0.70, 0.88, tone.lerp(WHITE, 0.45), 0.8], [0.42, 0.72, WHITE, 1.0]]:
		var w: float = wide * float(layer[0]) * 0.5
		var h: float = tall * float(layer[1])
		if w < 1.5 or h < 6.0:
			continue
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in 7:
			var v := i / 6.0
			var x := bend * v * v * wide * 0.7
			var half := w * (0.72 + 0.9 * v) * pow(1.0 - v, 0.8)
			left.append(foot + Vector2(x - half, -h * v))
			if i < 6:
				right.append(foot + Vector2(x + half, -h * v))
		right.reverse()
		left.append_array(right)
		c.draw_colored_polygon(left, Color(layer[2], alpha * float(layer[3])))

static func key(c: CanvasItem, p: Vector2, r: float, t: float, last: bool, time: float) -> void:
	var tone := WHITE if last else MINT
	var beat := 0.85 + 0.15 * sin(time * 5.0)
	if last:
		pool(c, p, r * 3.0, COOL, 1.6 * beat)
		pool(c, p, r * 1.7, WHITE, 2.4 * beat)
		shaft(c, p, r * 3.4, 700.0, COOL, 1.5 * beat)
		shaft(c, p, r * 1.7, 900.0, WHITE, 2.6)
		for i in 9:
			# White fire standing in a crown around it.
			var a := i * TAU / 9.0 + 0.3
			var lick := 0.75 + 0.25 * sin(time * 7.0 + i * 2.1)
			tongue(c, p + Vector2(cos(a) * r * 1.25, sin(a) * r * 0.7), 46.0, 190.0 * lick, COOL, 1.0, cos(a) * 0.8 + 0.3 * sin(time * 4.0 + i))
	else:
		pool(c, p, r * 1.5, MINT, 0.8 * beat)
		shaft(c, p, r * 1.7, 300.0, MINT, 0.75 * beat)
		aura(c, p, r * 0.95, 90.0, DEEP, time, 0.7, 9)
	# How long it stays, as an arc on the floor.
	c.draw_arc(p, r, 0, TAU, 40, INK, 12)
	c.draw_arc(p, r, -PI / 2, TAU * (1.0 - t) - PI / 2, 48, tone, 7)
	var at := (p + Vector2(0, -26 + 7 * sin(time * 5.0))).round()
	var face := Rect2(at - Vector2(49, 30), Vector2(98, 60))
	c.draw_rect(face.grow(7), INK)
	c.draw_rect(face, Color("8fb7d6") if last else Color("0aa88d"))
	c.draw_rect(face.grow_individual(0, 0, 0, -9), tone)
	c.draw_string(FONT, at + Vector2(-36, 9), "FIX", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, INK)
	for side: int in [-1, 1]:
		var tip := at - Vector2(0, 51)
		c.draw_line(tip, tip + Vector2(side * 21, -18), INK, 17)
		c.draw_line(tip, tip + Vector2(side * 21, -18), tone, 9)

## The light runs along the floor to the teacher, then the floor under them erupts.
static func strike(c: CanvasItem, from: Vector2, to: Vector2, t: float, last: bool) -> void:
	var tone := COOL if last else Color("16c9ae")
	var steps := 12
	var reach := 0.22 # share of the time the light needs to arrive
	for i in steps:
		var u := (i + 0.5) / steps
		var age := (t - u * reach) / 0.30
		if age <= 0.0 or age >= 1.0:
			continue
		var at := from.lerp(to, u) + Vector2((_hash(i, 5) - 0.5) * 24.0, (_hash(i, 6) - 0.5) * 14.0)
		var grow := 1.0 - pow(1.0 - minf(1.0, age * 3.5), 2.0)
		pool(c, at, 70.0 * grow, tone, 0.9 * (1.0 - age))
		tongue(c, at, (58.0 if last else 44.0) * (1.0 - 0.6 * age), (150.0 + 130.0 * u) * grow * (1.3 if last else 1.0), tone, 1.0 - age * age, (_hash(i, 7) - 0.5) * 1.6)
	if t < reach:
		return
	var v := (t - reach) / (1.0 - reach)
	var up := 1.0 - pow(1.0 - minf(1.0, v * 4.5), 3.0)
	var fade := 1.0 - smoothstep(0.30, 1.0, v)
	pool(c, to, (340.0 if last else 220.0) * up, tone, 1.2 * fade)
	shaft(c, to, (400.0 if last else 220.0) * (1.0 - 0.5 * v), 1000.0 * up, tone, (2.0 if last else 1.3) * fade)
	shaft(c, to, (190.0 if last else 84.0) * (1.0 - 0.7 * v), 1150.0 * up, WHITE, (3.0 if last else 1.8) * fade)
	var count := 7
	for i in count:
		var side := (i / float(count - 1) - 0.5) * 2.0
		var age := clampf((v - 0.05 * absf(side)) / 0.72, 0.0, 1.0)
		if age <= 0.0 or age >= 1.0:
			continue
		var grow := 1.0 - pow(1.0 - minf(1.0, age * 4.0), 2.0)
		var tall := (400.0 if last else 340.0) * (1.0 - 0.55 * absf(side)) * (0.8 + 0.4 * _hash(i, 9)) * grow * (1.0 + 0.25 * age)
		tongue(c, to + Vector2(side * (230.0 if last else 120.0), 16.0 * (1.0 - absf(side)) + (_hash(i, 8) - 0.5) * 28.0), (72.0 if last else 62.0) * (1.0 - 0.7 * age), tall, tone, 1.0 - age * age, side * 1.1 + sin(age * 9.0 + i) * 0.35)
