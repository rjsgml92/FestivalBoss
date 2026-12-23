class_name Storm
extends RefCounted
## The call of the last question: the music dies, error windows flood the screen, lightning
## walks up to the teacher and the climax of the song starts with the final bolt, which
## throws every window off the screen. The fight itself is last_exam.gd.
const SLAM := 2.1         # the final bolt; the song's climax starts on it
const TITLE := 0.28       # seconds after it
const LINE := [0.35, 2.0]
## [second, place from the teacher, dB]
const STRIKES: Array = [[0.70, Vector2(-430, 90), -7.0], [1.10, Vector2(400, 60), -5.0], [1.45, Vector2(-210, -20), -3.0], [SLAM, Vector2(0, -60), 0.0]]
const VIOLET := Color("b45cff")
const RED := Color("ff2146")
const INK := Color("120a24")
const PALE := Color("fff5dc")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const WORDS := ["ERROR 404", "SyntaxError", "NULL", "OVERFLOW", "DENIED", "FATAL", "0xDEAD", "Traceback"]

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Under the bars: the windows, a few torn lines, and the title as the last bolt lands.
static func screen(c: CanvasItem, age: float, boss: Vector2, to_screen: Callable) -> void:
	for i in STRIKES.size():
		var last := i == STRIKES.size() - 1
		for k in 3 if last else 1:
			ExamFX.bolt(c, to_screen.call(boss + STRIKES[i][1]), age - float(STRIKES[i][0]), 7 + i * 5 + k, 1.7 if last else 1.35)
	var slam := age - SLAM
	for i in 26:
		var born := 0.25 + 1.6 * _hash(i, 11)
		if age < born:
			continue
		# The teacher and the lightning keep the middle of the picture.
		var at := Vector2((20.0 if i % 2 else 1240.0) + 460.0 * _hash(i, 12), 110.0 + 660.0 * _hash(i, 13))
		if slam > 0.0:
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
	elif slam > TITLE and slam < TITLE + 0.75:
		# First the bolt alone, then the title.
		var fade := 1.0 - smoothstep(0.5, 0.75, slam - TITLE)
		var pop := 1.0 + 1.3 * (1.0 - smoothstep(0.0, 0.10, slam - TITLE))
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
