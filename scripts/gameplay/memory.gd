class_name Memory
extends RefCounted
## The story pictures: three years ago at sunset, tonight, and the morning after.
## Layers from tools/make_story_art.py at 480x270, drawn 4x; sky, screen and light are live.
const ROOM := preload("res://assets/sprites/story/room.png")
const DESK := preload("res://assets/sprites/story/desk.png")
const KID := preload("res://assets/sprites/story/kid.png")
const KID_RIM := preload("res://assets/sprites/story/kid_rim.png")
const TEACHER := preload("res://assets/sprites/story/teacher.png")
const TEACHER_RIM := preload("res://assets/sprites/story/teacher_rim.png")
const TEACHER_ARM := preload("res://assets/sprites/story/teacher_arm.png")
const TEACHER_ARM_RIM := preload("res://assets/sprites/story/teacher_arm_rim.png")
const STUDENT := preload("res://assets/sprites/story/student.png")
const STUDENT_RIM := preload("res://assets/sprites/story/student_rim.png")
const FACE := preload("res://assets/sprites/instructor.png")
const FONT := preload("res://assets/fonts/Galmuri11-Bold.ttf")
const PX := 4.0
const SCREEN := Rect2(243, 123, 112, 70)
const RED := Color("ff365b")
const MINT := Color("60ffe3")
const CREAM := Color("fff2dc")
const INK := Color("070912")

## Shots of the prologue, in seconds of its clock.
const CLOSE := 3.4      # the delete question fills the screen
const CAUGHT := 5.3     # the teacher's reflection stops the hand
const BACK := 5.7       # the hand on the shoulder
const YEARS := 7.7      # three years of days run past the windows
const TONIGHT := 9.5    # the student stands there now, the old file opens
const DIVE := 11.0      # into the red screen
const LINES := [
	[0.55, 14, 0], [0.75, 26, 6], [0.95, 20, 6], [1.15, 34, 12], [1.3, 18, 12],
	[1.5, 40, 12], [1.65, 22, 6], [1.8, 30, 6], [1.95, 16, 0], [2.1, 36, 0],
]
## Sky stops: [top, middle, horizon, wall light, rim].
const SUNSET := [Color("5b3f86"), Color("e8655a"), Color("ffc46b"), Color("ffc3a0"), Color("ffb060")]
const NIGHT := [Color("060a24"), Color("0f1f4e"), Color("274b86"), Color("4a5f9c"), Color("6ea6ff")]
const DAWN := [Color("4f79c4"), Color("ff9f9a"), Color("ffe6a3"), Color("fff0dc"), Color("fff0b0")]

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func _mix(a: Array, b: Array, u: float) -> Array:
	var out := []
	for i in a.size():
		out.append((a[i] as Color).lerp(b[i], u))
	return out

static func _px(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(floorf(x), floorf(y), w, h), color)

static func _art(c: CanvasItem, tex: Texture2D, at: Vector2, tint: Color, flip: bool = false) -> void:
	var size := tex.get_size()
	at = at.floor()
	c.draw_texture_rect(tex, Rect2(at, Vector2(-size.x if flip else size.x, size.y)), false, tint)

## A picture scaled about a point in whole steps of one screen pixel per art pixel.
static func _frame(c: CanvasItem, scale: float, focus: Vector2) -> void:
	var half := Vector2(960, 540) / scale
	var at := Vector2(clampf(focus.x, half.x, 480.0 - half.x), clampf(focus.y, half.y, 270.0 - half.y))
	c.draw_set_transform((Vector2(960, 540) - at * scale).round(), 0.0, Vector2(scale, scale))

## Sky, sun, clouds and the school yard's skyline behind the window holes.
static func _sky(c: CanvasItem, tones: Array, sun: Vector2, glow: float, stars: float, t: float) -> void:
	for i in 24:
		var u := i / 23.0
		var tone: Color = (tones[0] as Color).lerp(tones[1], u * 2.0) if u < 0.5 else (tones[1] as Color).lerp(tones[2], u * 2.0 - 1.0)
		_px(c, 0, 16 + i * 6.4, 480, 7, tone)
	if stars > 0.0:
		for i in 44:
			_px(c, _hash(i, 1) * 480.0, 46 + _hash(i, 2) * 80.0, 1, 1, Color(CREAM, stars * (0.4 + 0.6 * _hash(i, 3))))
	if glow > 0.0:
		_glow(c, sun, 70.0, Color(tones[2], 0.75 * glow))
		c.draw_circle(sun, 14.0, Color("fff6d8", glow))
	for i in 7:
		var x := fposmod(_hash(i, 5) * 620.0 + t * (3.0 + 3.0 * _hash(i, 6)), 620.0) - 70.0
		var y := 72.0 + _hash(i, 7) * 50.0
		var w := 34.0 + 46.0 * _hash(i, 8)
		var tone := (tones[2] as Color).lerp(tones[1], 0.35)
		_px(c, x, y, w, 3, Color(tone, 0.55))
		_px(c, x + 7, y - 3, w * 0.55, 3, Color(tone, 0.45))
	var far := (tones[1] as Color).lerp(tones[0], 0.55).darkened(0.25)
	for i in 30:
		var h := 10.0 + 26.0 * _hash(i, 9)
		_px(c, i * 16.0, 164 - h, 16, h, far)
		if stars > 0.0 and i % 2:
			_px(c, i * 16.0 + 5, 164 - h + 5, 2, 2, Color("ffd98a", stars))
			_px(c, i * 16.0 + 10, 164 - h + 11, 2, 2, Color("ffd98a", stars * 0.7))
	var near := (tones[0] as Color).darkened(0.55)
	for i in 9:
		c.draw_circle(Vector2(i * 60.0 + 14.0, 163.0), 11.0 + 6.0 * _hash(i, 11), near)

## A soft round light: many faint rings, so no edge shows.
static func _glow(c: CanvasItem, at: Vector2, radius: float, tone: Color) -> void:
	for i in 14:
		c.draw_circle(at, radius * (1.0 - i / 14.0), Color(tone, tone.a / 14.0))

## Slanted light from the windows across the wall and the floor, with dust in it.
static func _light(c: CanvasItem, tone: Color, power: float, sun_x: float, t: float) -> void:
	if power <= 0.0:
		return
	for x: float in [22.0, 176.0, 330.0]:
		var lean := (x + 64.0 - sun_x) * 0.22
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, 100), Vector2(x + 128, 100), Vector2(x + 142 + lean, 270), Vector2(x - 14 + lean, 270)]), Color(tone, 0.13 * power))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + 4, 216), Vector2(x + 124, 216), Vector2(x + 140 + lean, 270), Vector2(x - 6 + lean, 270)]), Color(tone, 0.16 * power))
	for i in 38:
		var x := fposmod(_hash(i, 21) * 480.0 + t * (4.0 * _hash(i, 22) - 1.0), 480.0)
		var y := fposmod(_hash(i, 23) * 220.0 - t * (3.0 + 5.0 * _hash(i, 24)), 220.0) + 45.0
		_px(c, x, y, 1, 1, Color(tone, power * (0.25 + 0.6 * absf(sin(t * 0.9 + i)))))

static func _room(c: CanvasItem, tones: Array) -> void:
	_art(c, ROOM, Vector2.ZERO, (tones[3] as Color).lerp(Color.WHITE, 0.12))

static func _figure(c: CanvasItem, body: Texture2D, rim: Texture2D, at: Vector2, tones: Array, flip: bool = false, lit: float = 1.0) -> void:
	_art(c, body, at, (tones[3] as Color).lerp(Color.WHITE, 0.25), flip)
	_art(c, rim, at, Color(tones[4], lit), flip)

## The code on the small monitor: errors pile up line by line.
static func _monitor(c: CanvasItem, tones: Array, age: float, alarm: float) -> void:
	_art(c, DESK, Vector2.ZERO, (tones[3] as Color).lerp(Color.WHITE, 0.3))
	c.draw_rect(SCREEN, INK.lerp(Color("3a0718"), alarm))
	for i in LINES.size():
		var line: Array = LINES[i]
		if age < line[0]:
			break
		var broken := i % 3 != 0 or alarm > 0.0
		_px(c, SCREEN.position.x + 6 + line[2], SCREEN.position.y + 6 + i * 6, line[1], 2, RED if broken else MINT)
		if broken:
			_px(c, SCREEN.end.x - 14, SCREEN.position.y + 5 + i * 6, 3, 3, RED)
	c.draw_rect(Rect2(SCREEN.position.x - 20, 214, SCREEN.size.x + 40, 1), Color(RED if age > 1.0 else MINT, 0.7))
	_glow(c, SCREEN.get_center(), 88.0, Color(RED if age > 1.0 else MINT, 0.10 + 0.22 * alarm))

static func prologue(c: CanvasItem, age: float) -> void:
	if age < CLOSE:
		# Two whole-pixel framings: the room, then closer over the small shoulder.
		var near := age >= 1.9
		_frame(c, 6.0 if near else PX, Vector2(262 + 6.0 * age, 172) if near else Vector2(240, 135))
		var sun := Vector2(392, 128 + age * 1.5)
		_sky(c, SUNSET, sun, 1.0, 0.0, age)
		_room(c, SUNSET)
		_light(c, SUNSET[2], 1.0, sun.x, age)
		_monitor(c, SUNSET, age, 0.0)
		var slump := 0.0 if age < 2.1 else 2.0
		_figure(c, KID, KID_RIM, Vector2(165, 140 + slump + (1.0 if fposmod(age, 1.6) > 0.8 else 0.0)), SUNSET)
	elif age < BACK:
		_question(c, age)
	elif age < YEARS:
		var u := age - BACK
		_frame(c, 6.0, Vector2(176 + u * 6.0, 180))
		var sun := Vector2(392, 134)
		_sky(c, SUNSET, sun, 1.0, 0.0, age)
		_room(c, SUNSET)
		_light(c, SUNSET[2], 1.2, sun.x, age)
		_monitor(c, SUNSET, age, 0.0)
		_figure(c, KID, KID_RIM, Vector2(165, 141), SUNSET)
		_figure(c, TEACHER_ARM, TEACHER_ARM_RIM, Vector2(35, 62 + (1.0 if fposmod(age, 1.8) > 0.9 else 0.0)), SUNSET, true)
	else:
		_years(c, age)
	c.draw_set_transform(Vector2.ZERO)

## The screen from up close: the question, the cursor creeping to yes, then a face in the glass.
static func _question(c: CanvasItem, age: float) -> void:
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(0, 0, 1920, 1080), INK)
	var t := age - CLOSE
	for i in 17:
		var y := 70.0 + i * 58.0 - t * 20.0
		var indent := 60.0 * (int(_hash(i, 31) * 4.0))
		var w := 220.0 + 620.0 * _hash(i, 32)
		c.draw_rect(Rect2(150 + indent, snappedf(y, 4.0), snappedf(w, 8.0), 16), Color(RED if i % 3 else MINT, 0.34))
		if i % 3:
			c.draw_string(FONT, Vector2(1560, snappedf(y, 4.0) + 20), "ERROR", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(RED, 0.55))
	var caught := age >= CAUGHT
	# The teacher's reflection grows in the dark glass behind the question.
	var show := smoothstep(CAUGHT - 0.75, CAUGHT + 0.05, age)
	if show > 0.0:
		var size := 1040.0
		c.draw_texture_rect_region(FACE, Rect2(960 - size * 0.5, 64 + 28 * (1.0 - show), size, size), Rect2(0, 0, 64, 64), Color(0.6, 0.76, 1.0, 0.62 * show))
	var box := Rect2(520, 560, 880, 300)
	c.draw_rect(box.grow(10), Color("04050c", 0.9))
	c.draw_rect(box, Color("191832"))
	c.draw_rect(Rect2(box.position, Vector2(box.size.x, 54)), RED.darkened(0.25))
	c.draw_string(FONT, box.position + Vector2(26, 40), "first_code.py", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, CREAM)
	c.draw_string(FONT, box.position + Vector2(70, 138), "이 파일을 삭제할까요?", HORIZONTAL_ALIGNMENT_LEFT, -1, 52, CREAM)
	var yes := Rect2(610, 750, 300, 84)
	var no := Rect2(1010, 750, 300, 84)
	var near := age > CAUGHT - 0.5
	c.draw_rect(yes, RED if near else Color("3a2036"))
	c.draw_rect(no, Color("2c2b4c"))
	c.draw_string(FONT, yes.position + Vector2(0, 58), "삭제", HORIZONTAL_ALIGNMENT_CENTER, yes.size.x, 44, CREAM)
	c.draw_string(FONT, no.position + Vector2(0, 58), "취소", HORIZONTAL_ALIGNMENT_CENTER, no.size.x, 44, Color(CREAM, 0.7))
	# The hand hesitates, trembling, and freezes when it is seen.
	var u := smoothstep(0.2, 1.5, t)
	var tip := Vector2(1290, 520).lerp(Vector2(790, 796), u)
	if not caught:
		tip += Vector2(sin(age * 47.0), cos(age * 39.0)) * 5.0 * u
	tip = tip.snapped(Vector2(4, 4))
	var arrow := PackedVector2Array([tip, tip + Vector2(0, 72), tip + Vector2(17, 56), tip + Vector2(31, 84), tip + Vector2(44, 77), tip + Vector2(31, 50), tip + Vector2(52, 50)])
	c.draw_colored_polygon(arrow, Color.WHITE)
	arrow.append(tip)
	c.draw_polyline(arrow, Color("05050c"), 6)
	if caught:
		# The glasses catch the light: one long glint, no full-screen flash.
		var g := (age - CAUGHT) / (BACK - CAUGHT)
		var wide := 760.0 * smoothstep(0.0, 0.25, g)
		var fade := 1.0 - 0.5 * g
		for eye: Vector2 in [Vector2(846, 465), Vector2(1025, 465)]:
			c.draw_colored_polygon(PackedVector2Array([eye - Vector2(wide * 0.5, 0), eye - Vector2(0, 26 * fade), eye + Vector2(wide * 0.5, 0), eye + Vector2(0, 26 * fade)]), Color(CREAM, fade))
	for y in range(0, 1080, 8):
		c.draw_rect(Rect2(0, y, 1920, 2), Color(0, 0, 0, 0.22))

## Three springs of sunsets run past; the small chair is empty, then someone stands there.
static func _years(c: CanvasItem, age: float) -> void:
	var run := clampf((age - YEARS) / (TONIGHT - YEARS), 0.0, 1.0)
	var eased := run * run * (3.0 - 2.0 * run)
	# Three and a half slow-fast-slow days, ending at night: colors slide, nothing strobes.
	var turn := eased * 3.5
	var day := 0.5 + 0.5 * cos(turn * TAU)
	var tones := _mix(NIGHT, SUNSET, day)
	var arc := fposmod(turn + 0.25, 1.0)
	var sun := Vector2(520.0 - 960.0 * (arc - 0.02), 150.0 - 90.0 * sin(PI * clampf(arc * 2.0, 0.0, 1.0)))
	var tonight := smoothstep(TONIGHT, TONIGHT + 0.35, age)
	var dive := clampf((age - DIVE) / (Story.PROLOGUE_TIME - DIVE), 0.0, 1.0)
	var scale := PX if dive <= 0.0 else lerpf(PX, 30.0, dive * dive)
	_frame(c, scale, Vector2(240, 135).lerp(SCREEN.get_center(), minf(1.0, dive * 3.0)))
	_sky(c, tones, sun, day, 1.0 - day, age * (1.0 + 30.0 * run))
	_room(c, tones)
	_light(c, tones[2], 0.4 + 0.6 * day, sun.x, age)
	_monitor(c, tones, 99.0 if tonight > 0.0 else 0.0, tonight)
	if run < 0.28:
		_figure(c, KID, KID_RIM, Vector2(165, 141), tones)
	elif run > 0.62:
		var red := tones.duplicate()
		red[4] = (tones[4] as Color).lerp(RED, tonight)
		_figure(c, STUDENT, STUDENT_RIM, Vector2(96, 74 + (1.0 if fposmod(age, 1.8) > 0.9 else 0.0)), red)
	if tonight > 0.0 and age < DIVE + 0.5:
		var words := "first_code.py"
		c.draw_rect(Rect2(SCREEN.position + Vector2(0, 27), Vector2(SCREEN.size.x, 18)), Color("22040f", tonight))
		c.draw_string(FONT, SCREEN.position + Vector2(0, 40), words, HORIZONTAL_ALIGNMENT_CENTER, SCREEN.size.x, 12, Color(CREAM, tonight))
	c.draw_set_transform(Vector2.ZERO)
	if dive > 0.0:
		c.draw_rect(Rect2(0, 0, 1920, 1080), Color("05050c", smoothstep(0.55, 1.0, dive)))

## The morning after: the same windows, the night running out behind them, two people.
static func dawn(c: CanvasItem, t: float, length: float) -> void:
	var u := smoothstep(0.0, 2.6, t)
	var tones := _mix(NIGHT, DAWN, u)
	var sun := Vector2(247, lerpf(178.0, 112.0, smoothstep(0.3, length, t)))
	var near := t > 2.9
	_frame(c, 6.0 if near else PX, Vector2(246, 134) if near else Vector2(240, 135))
	_sky(c, tones, sun, u, 1.0 - u, t * 2.0)
	_room(c, tones)
	# Every sleeping monitor in the room comes on, one after another, all green.
	for i in 4:
		var x: float = [6.0, 92.0, 384.0, 440.0][i]
		var on := smoothstep(0.7 + i * 0.22, 0.9 + i * 0.22, t)
		_px(c, x + 3, 163, 34, 21, Color("0c3a3c", on))
		for k in 4:
			_px(c, x + 6, 166 + k * 4, 10 + 16 * _hash(i * 4 + k, 41), 1, Color(MINT, on))
	_light(c, tones[2], u * 1.5, sun.x, t)
	_figure(c, STUDENT, STUDENT_RIM, Vector2(100, 74 + (1.0 if fposmod(t, 1.8) > 0.9 else 0.0)), tones, false, 0.5 + 0.5 * u)
	_figure(c, TEACHER, TEACHER_RIM, Vector2(200, 62 + (1.0 if fposmod(t + 0.5, 2.0) > 1.0 else 0.0)), tones, false, 0.5 + 0.5 * u)
	# Sunlight spilling between the two figures, and finished code drifting up like petals.
	_glow(c, sun, 120.0, Color("ffe9b0", u * 0.55))
	for i in 34:
		var v := fposmod(t * (0.10 + 0.10 * _hash(i, 51)) + _hash(i, 52), 1.0)
		var x := _hash(i, 53) * 480.0 + sin(t * 1.3 + i) * 8.0
		var s := 1.0 + floorf(_hash(i, 54) * 3.0)
		_px(c, x, 262.0 - 230.0 * v, s, s, Color(MINT if i % 3 == 0 else Color("ffd9d0"), u * sin(PI * v) * 0.9))
	c.draw_set_transform(Vector2.ZERO)
