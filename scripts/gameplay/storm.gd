class_name Storm
extends RefCounted
## The last question. The call: the music dies, error windows flood the screen, lightning
## walks up to the teacher and the climax of the song starts with the final bolt. Until the
## three attacks are over the storm goes on around the floor, never on it: every bolt here is
## scenery, so it is violet and stays outside the area where red means a real attack.
const SLAM := 2.1         # the final bolt; the song's climax starts on it
const LINE := [0.35, 2.0]
const STRIKES: Array = [[0.70, Vector2(-430, 90)], [1.10, Vector2(400, 60)], [1.45, Vector2(-210, -20)], [SLAM, Vector2(0, -60)]]
const EVERY := 0.95       # seconds between bolts around the room afterwards, closing in
const EVERY_LAST := 0.55  # to this
const LIFE := 0.30
const VIOLET := Color("b45cff")
const RED := Color("ff2146")
const INK := Color("120a24")
const PALE := Color("fff5dc")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const WORDS := ["ERROR 404", "SyntaxError", "NULL", "OVERFLOW", "DENIED", "FATAL", "0xDEAD", "Traceback"]

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Every bolt as [second, place], up to this age.
static func bolts(age: float, boss: Vector2) -> Array:
	var out := []
	for strike: Array in STRIKES:
		out.append([strike[0], boss + strike[1]])
	var when := SLAM + 1.0
	for k in 60:
		if when > age + 0.1:
			break
		var born := when
		when += maxf(EVERY_LAST, EVERY - 0.03 * k)
		if born < age - 1.0:
			continue
		var side := k % 3
		var at := Vector2(70.0 if side == 0 else 1850.0, 320.0 + 560.0 * _hash(k, 3))
		if side == 2:
			at = Vector2(260.0 + 1400.0 * _hash(k, 5), 205.0)
		out.append([born, at])
	return out

static func world(c: CanvasItem, age: float, boss: Vector2) -> void:
	for bolt: Array in bolts(age, boss):
		var t: float = age - float(bolt[0])
		if t < 0.0 or t >= LIFE:
			continue
		var at: Vector2 = bolt[1]
		var final := is_equal_approx(bolt[0], SLAM)
		for i in 3 if final else 1:
			var from := at + Vector2((_hash(int(float(bolt[0]) * 90.0), i) - 0.5) * 420.0, -720.0)
			RageFX._draw_bolt(c, {"from": from, "to": at, "tone": VIOLET if i != 1 else RED, "wide": 34.0 if final else 22.0, "life": LIFE, "age": t, "seed": int(float(bolt[0]) * 100.0) + i * 7})
		RageFX._draw_ring(c, {"at": at, "radius": 330.0 if final else 120.0, "tone": VIOLET, "wide": 20.0, "life": LIFE, "age": t})

## Under the bars: the windows, a few torn lines, and the title as the last bolt lands.
static func screen(c: CanvasItem, age: float) -> void:
	var slam := age - SLAM
	for i in 26:
		var born := 0.25 + 1.6 * _hash(i, 11)
		if age < born:
			continue
		# Afterwards a few stay along the two sides, over the desks.
		var stays := i % 4 == 0
		var at := Vector2(60.0 + 1500.0 * _hash(i, 12), 110.0 + 660.0 * _hash(i, 13))
		if stays:
			at = Vector2(14.0 if i % 8 == 0 else 1706.0, 170.0 + 680.0 * _hash(i, 14))
		elif slam > 0.0:
			# The bolt throws the others off the screen.
			at += (at + Vector2(130, 45) - Vector2(960, 500)).normalized() * 3400.0 * slam * slam + Vector2(0, 900.0 * slam * slam)
			if slam > 0.7:
				continue
		_window(c, at.round(), i, smoothstep(0.0, 0.07, age - born))
	if age < SLAM:
		for i in 7:
			var tick := int(age * 9.0)
			var y := 90.0 + 880.0 * _hash(i, tick)
			c.draw_rect(Rect2(0, snappedf(y, 6.0), 1920, 6.0 + 12.0 * _hash(i, tick + 40)), Color(RED if i % 2 else VIOLET, 0.20))
	elif slam < 0.95:
		var fade := 1.0 - smoothstep(0.65, 0.95, slam)
		var pop := 1.0 + 1.3 * (1.0 - smoothstep(0.0, 0.10, slam))
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, 470), Vector2(1920, 400), Vector2(1920, 610), Vector2(0, 680)]), Color(INK, 0.88 * fade))
		c.draw_line(Vector2(0, 470), Vector2(1920, 400), Color(RED, fade), 8)
		c.draw_line(Vector2(0, 680), Vector2(1920, 610), Color(RED, fade), 8)
		c.draw_set_transform(Vector2(960, 592), -0.036, Vector2(pop, pop))
		var w := FONT.get_string_size("최종 문제", HORIZONTAL_ALIGNMENT_LEFT, -1, 150).x
		c.draw_string(FONT, Vector2(-w * 0.5 + 9, 9), "최종 문제", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, Color(RED, fade))
		c.draw_string(FONT, Vector2(-w * 0.5, 0), "최종 문제", HORIZONTAL_ALIGNMENT_LEFT, -1, 150, Color(PALE, fade))
		c.draw_set_transform(Vector2.ZERO)

static func _window(c: CanvasItem, at: Vector2, i: int, open: float) -> void:
	var size := Vector2(200, 84)
	var box := Rect2(at + size * 0.5 * (1.0 - open), size * open)
	c.draw_rect(box.grow(4), INK)
	c.draw_rect(box, Color("2a0f2e"))
	c.draw_rect(Rect2(box.position, Vector2(box.size.x, 24 * open)), RED)
	if open >= 1.0:
		c.draw_rect(Rect2(at + Vector2(size.x - 20, 6), Vector2(12, 12)), PALE)
		c.draw_string(FONT, at + Vector2(12, 62), WORDS[(i / 4 + i % 4 * 3) % WORDS.size()], HORIZONTAL_ALIGNMENT_LEFT, size.x - 16, 24, PALE)
