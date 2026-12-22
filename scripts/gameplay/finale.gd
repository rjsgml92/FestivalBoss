class_name Finale
extends RefCounted
## The last blow, on the arena's ending clock: everything stops, the student lands the final
## cut by hand, the AI room shatters back into the quiet lab, the teacher speaks, the stamp.
const ASK := 0.5          # the clock waits here for the final press
const ASK_LIMIT := 3.0    # and goes on alone after this long
const DASH := 0.10
const SHATTER := 1.55
const HOME := 3.3         # the night lab is back
const RISE := 3.9         # the teacher gets up
const DAWN := 8.7         # cut to the windows: the night is over
const STAMP := 14.2
const END := 16.4
const PAST := 175.0       # how far beyond the teacher the cut ends
const INK := Color("100d21")
const CREAM := Color("fff2dc")
const MINT := Color("60ffe3")
const RED := Color("ff365b")

static func _hash(i: int, salt: int = 0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## Where the cut ends: through the teacher, turned aside if that spot is outside the floor.
static func landing(from: Vector2, body: Vector2) -> Vector2:
	var dir := from.direction_to(body) if from.distance_to(body) > 12.0 else Vector2.UP
	var best := body
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.57, -1.57]:
		var p := body + dir.rotated(turn) * PAST
		var inside := p.clamp(PlayerController.ARENA_MIN, PlayerController.ARENA_MAX)
		if inside == p:
			return p
		if inside.distance_to(body) > best.distance_to(body):
			best = inside
	return best

## World layer: the thread to the target while time stands still, then the cut itself.
static func world(c: CanvasItem, age: float, wait: float, from: Vector2, to: Vector2, body: Vector2) -> void:
	var lift := Vector2(0, -60)
	if age <= ASK:
		if wait <= 0.0:
			return
		var ready := smoothstep(0.0, 0.25, wait)
		var a := from + lift
		var b := body + lift
		var n := int(a.distance_to(b) / 34.0)
		for i in n:
			var u := fposmod((i + wait * 5.0) / maxf(1.0, n), 1.0)
			c.draw_rect(Rect2(a.lerp(b, u).snapped(Vector2(4, 4)) - Vector2(5, 5), Vector2(10, 10)), Color(MINT, ready * 0.9))
		return
	if age < SHATTER:
		# One long blade of light through everything, thinning until the world breaks.
		var u := (age - ASK) / (SHATTER - ASK)
		var dir := from.direction_to(to)
		var mid := body + lift
		var reach := 1500.0 * smoothstep(0.0, 0.10, u)
		var w := lerpf(46.0, 5.0, smoothstep(0.02, 0.45, u))
		for layer: Array in [[1.5, INK, 0.8], [1.0, MINT, 0.95], [0.5, Color.WHITE, 1.0]]:
			var side := dir.orthogonal() * w * float(layer[0])
			c.draw_colored_polygon(PackedVector2Array([mid - dir * reach, mid + side, mid + dir * reach, mid - side]), Color(layer[1], layer[2]))
		BladeFX.glint(c, mid, dir, 60.0 * (1.0 - u) + 20.0, Color.WHITE, 1.0 - 0.5 * u)
		return
	# Blocks of the finished code rising out of the floor where the teacher stands.
	var t := age - SHATTER
	if t < 5.0:
		for i in 46:
			var delay := 1.6 * _hash(i, 3)
			var v := (t - delay) / 2.4
			if v <= 0.0 or v >= 1.0:
				continue
			var p := body + Vector2((_hash(i, 5) - 0.5) * 1100.0, 60.0 - 420.0 * v * (0.5 + _hash(i, 7)))
			var s := 6.0 + 10.0 * _hash(i, 9)
			c.draw_rect(Rect2(p.snapped(Vector2(4, 4)), Vector2(s, s)), Color(MINT if i % 3 else CREAM, sin(PI * v) * 0.85))

## Screen layer: letterbox, the prompt, the breaking picture, the lines.
static func screen(c: CanvasItem, age: float, wait: float, at: Vector2) -> void:
	if age >= DAWN - 0.3:
		if age >= DAWN:
			Memory.dawn(c, age - DAWN, END - DAWN)
		# A short dip to black hides the change of picture.
		c.draw_rect(Rect2(0, 0, 1920, 1080), Color("05050c", smoothstep(DAWN - 0.3, DAWN, age) * (1.0 - smoothstep(DAWN, DAWN + 0.6, age))))
	var bar := 96.0 * smoothstep(0.0, 0.35, age + wait)
	c.draw_rect(Rect2(0, 0, 1920, bar), Color("05050c"))
	c.draw_rect(Rect2(0, 1080 - bar, 1920, bar), Color("05050c"))
	if age <= ASK and wait > 0.0:
		_prompt(c, wait, at)
	if age >= 0.95 and age < SHATTER:
		_cracks(c, at, smoothstep(0.95, SHATTER - 0.05, age))
	elif age >= SHATTER and age < SHATTER + 1.5:
		_shards(c, at, age - SHATTER)
	if age >= 2.9 and age < DAWN:
		var a := smoothstep(2.9, 3.1, age) * (1.0 - smoothstep(DAWN - 0.5, DAWN - 0.2, age))
		var shown := mini(Story.CONSOLE.length(), int((age - 2.9) / 0.03))
		Cine.line_text(c, Vector2(110, 66), Story.CONSOLE.substr(0, shown), 34, Color(MINT, a))
	for i in Story.VICTORY.size():
		var from: float = Story.VICTORY[i][0]
		var to: float = Story.VICTORY[i + 1][0] if i + 1 < Story.VICTORY.size() else STAMP - 0.2
		Cine.say(c, age, from, to - 0.1, Story.VICTORY[i][1])
	if age > SHATTER + 1.0 and age < STAMP - 0.3:
		Cine.line_text(c, Vector2(1650, 1048), "Enter  건너뛰기", 24, Color(CREAM, 0.55))

const Cine := preload("res://scenes/arena/cinematic.gd")

static func _prompt(c: CanvasItem, wait: float, at: Vector2) -> void:
	var pop := 1.0 + 0.5 * (1.0 - smoothstep(0.0, 0.12, wait))
	var y := 918.0
	c.draw_rect(Rect2(560, y - 74, 800, 128), Color(INK, 0.94))
	c.draw_rect(Rect2(560, y - 74, 800, 5), MINT)
	c.draw_set_transform(Vector2(960, y), 0.0, Vector2(pop, pop))
	var font := Cine.FONT
	var words := "좌클릭  ·  마지막 오류를 베어라"
	var w := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	c.draw_string(font, Vector2(-w * 0.5, 0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, CREAM)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_rect(Rect2(600, y + 28, 720, 8), Color("2a2946"))
	c.draw_rect(Rect2(600, y + 28, 720 * clampf(1.0 - wait / ASK_LIMIT, 0.0, 1.0), 8), MINT)
	# Brackets closing on the teacher.
	var r := lerpf(260.0, 118.0, smoothstep(0.0, 0.3, wait))
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var q := at + corner * r
		var arms := PackedVector2Array([q - Vector2(corner.x * 52.0, 0), q, q - Vector2(0, corner.y * 52.0)])
		c.draw_polyline(arms, INK, 16)
		c.draw_polyline(arms, MINT, 8)

## Eleven jagged cracks running out from the teacher over the whole picture.
static func _ray(i: int, at: Vector2, u: float) -> PackedVector2Array:
	var angle := i * TAU / 11.0 + 0.35 * (_hash(i, 1) - 0.5)
	var line := PackedVector2Array([at])
	for k in range(1, 8):
		var r := 210.0 * k * u
		line.append(at + Vector2.from_angle(angle + 0.22 * (_hash(i * 9 + k, 2) - 0.5)) * r)
	return line

static func _cracks(c: CanvasItem, at: Vector2, u: float) -> void:
	for i in 11:
		var line := _ray(i, at, u)
		c.draw_polyline(line, Color(INK, 0.8), 11)
		c.draw_polyline(line, CREAM, 4)
		if i % 2 == 0:
			var next := _ray((i + 1) % 11, at, u)
			for k: int in [2, 4, 6]:
				c.draw_line(line[k], next[k - 1], Color(CREAM, 0.8), 3)

## The picture between the cracks comes loose, spins and falls.
static func _shards(c: CanvasItem, at: Vector2, t: float) -> void:
	var fade := 1.0 - smoothstep(0.7, 1.5, t)
	for i in 11:
		var a := _ray(i, at, 1.0)
		var b := _ray((i + 1) % 11, at, 1.0)
		for k in range(1, 7):
			var center := (a[k] + b[k] + a[k + 1]) / 3.0
			var out := at.direction_to(center) * (260.0 + 420.0 * _hash(i * 7 + k, 4)) * t
			var drop := Vector2(0, 1100.0 * t * t)
			var spin := (_hash(i * 7 + k, 6) - 0.5) * 5.0 * t
			var size := 0.92 * (1.0 - 0.35 * t)
			var tri := PackedVector2Array()
			for p: Vector2 in [a[k], b[k], a[k + 1]]:
				tri.append(center + out + drop + (p - center).rotated(spin) * size)
			var tone: Color = [Color("ffd9df"), Color("bfeaf2"), Color("ff6680")][(i + k) % 3]
			c.draw_colored_polygon(tri, Color(tone, 0.30 * fade))
			tri.append(tri[0])
			c.draw_polyline(tri, Color(CREAM, 0.9 * fade), 3)
