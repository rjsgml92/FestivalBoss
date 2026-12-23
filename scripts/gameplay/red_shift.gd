class_name RedShift
extends RefCounted
## One locked high-speed charge followed by a wide 360-degree circular slash around the boss.
## Coordinates refer to the actors' feet.
const RUN := 0.13
const CUT := 0.33
const WIDTH := 138.0
const NOSE := 24.0
const HALF_ARC := PI
const LOW := Vector2(240, 300)
const HIGH := Vector2(1680, 860)
var start: Vector2
var finish: Vector2
var direction: Vector2
var facing: Vector2
var radius: float
var age := 0.0

func _init(origin: Vector2, target: Vector2, reach: float) -> void:
	start = origin
	radius = reach
	var aim := start.direction_to(target)
	if aim.is_zero_approx():
		aim = start.direction_to(Vector2(960, 588))
	if aim.is_zero_approx():
		aim = Vector2.RIGHT
	var distance := clampf(start.distance_to(target) - 70.0, 390.0, 1100.0)
	# Lock strictly onto the player's initial direction with ray-box clamping (no homing, no angle warp).
	finish = _ray_to_box(origin, aim, distance, LOW, HIGH)
	# Only redirect if pinned flush against a wall/corner facing outward (unable to advance toward the player).
	# If the straight ray advances at least 90px toward the player, keep aiming directly at the player!
	if finish.distance_to(start) < 90.0:
		var best := finish
		var best_score := -INF
		for deg in [18.0, -18.0, 36.0, -36.0, 54.0, -54.0, 72.0, -72.0, 90.0, -90.0, 115.0, -115.0, 145.0, -145.0, 180.0]:
			var cand_dir := aim.rotated(deg_to_rad(deg))
			var cand := _ray_to_box(origin, cand_dir, maxf(distance, 390.0), LOW, HIGH)
			var len := cand.distance_to(start)
			if len >= 250.0:
				var score := cand_dir.dot(aim)
				if score > best_score:
					best_score = score
					best = cand
		if best_score > -INF:
			finish = best
		else:
			var clamped := (origin + aim * distance).clamp(LOW, HIGH)
			if clamped.distance_to(start) >= 250.0:
				finish = clamped
			else:
				var side := aim.orthogonal()
				var left := (origin + side * 390.0).clamp(LOW, HIGH)
				var right := (origin - side * 390.0).clamp(LOW, HIGH)
				finish = left if left.distance_to(start) > right.distance_to(start) else right
	direction = start.direction_to(finish)
	if direction.is_zero_approx():
		direction = aim
	facing = finish.direction_to(target)
	if facing.is_zero_approx():
		facing = direction

static func _ray_to_box(origin: Vector2, dir: Vector2, max_dist: float, box_min: Vector2, box_max: Vector2) -> Vector2:
	var t_max := max_dist
	if dir.x > 0.0001:
		t_max = minf(t_max, maxf(0.0, (box_max.x - origin.x) / dir.x))
	elif dir.x < -0.0001:
		t_max = minf(t_max, maxf(0.0, (box_min.x - origin.x) / dir.x))
	if dir.y > 0.0001:
		t_max = minf(t_max, maxf(0.0, (box_max.y - origin.y) / dir.y))
	elif dir.y < -0.0001:
		t_max = minf(t_max, maxf(0.0, (box_min.y - origin.y) / dir.y))
	return (origin + dir * maxf(0.0, t_max)).clamp(box_min, box_max)

func at(seconds: float) -> Vector2:
	return start.lerp(finish, smoothstep(0.0, RUN, seconds))

func in_fan(foot: Vector2) -> bool:
	return foot.distance_squared_to(finish) <= radius * radius

func in_dash_corridor(foot: Vector2, previous: Vector2, extra_width: float = 0.0, extra_end: float = 0.0) -> bool:
	var curr := at(age)
	var seg_len := maxf(0.0, (curr - previous).dot(direction))
	var rel := foot - previous
	var along := rel.dot(direction)
	var lateral := absf(rel.dot(direction.orthogonal()))
	return lateral <= WIDTH + extra_width and along >= -(NOSE + extra_end) and along <= seg_len + NOSE + extra_end

func touches(foot: Vector2, previous: Vector2) -> bool:
	if age >= CUT:
		return in_fan(foot)
	if age > RUN + 0.00001 and previous.is_equal_approx(finish):
		return false
	return in_dash_corridor(foot, previous)

func sector(r: float, portion: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 48
	for i in steps + 1:
		var a := -PI + TAU * portion * float(i) / float(steps)
		points.append(finish + facing.rotated(a) * r)
	return points
