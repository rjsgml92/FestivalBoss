class_name RedShift
extends RefCounted
## One locked high-speed charge followed by a wide 360-degree circular slash around the boss.
## Coordinates refer to the actors' feet.
const RUN := 0.13
const CUT := 0.33
const WIDTH := 69.0
const HALF_ARC := PI
const LOW := Vector2(334, 340)
const HIGH := Vector2(1586, 814)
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
		aim = start.direction_to(Vector2(960,588))
	if aim.is_zero_approx():
		aim = Vector2.RIGHT
	var distance := clampf(start.distance_to(target) - 70, 390, 1100)
	finish = (origin + aim * distance).clamp(LOW, HIGH)
	# At the edge, pass across the target and slash back toward the original mark.
	if finish.distance_to(start) < 250:
		var side := aim.orthogonal()
		var left := (origin + side * 390).clamp(LOW,HIGH)
		var right := (origin - side * 390).clamp(LOW,HIGH)
		finish = left if left.distance_to(start) > right.distance_to(start) else right
	direction = start.direction_to(finish)
	facing = finish.direction_to(target)
	if facing.is_zero_approx():
		facing = direction

func at(seconds: float) -> Vector2:
	return start.lerp(finish, smoothstep(0.0, RUN, seconds))

func in_fan(foot: Vector2) -> bool:
	return foot.distance_squared_to(finish) <= radius * radius

func touches(foot: Vector2, previous: Vector2) -> bool:
	if age >= CUT:
		return in_fan(foot)
	if age > RUN + 0.00001 and previous.is_equal_approx(finish):
		return false
	var segment := at(age) - previous
	var u := clampf((foot - previous).dot(segment) / maxf(segment.length_squared(),0.0001),0,1)
	return foot.distance_to(previous + segment * u) <= WIDTH

func sector(r: float, portion: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 48
	for i in steps + 1:
		var a := -PI + TAU * portion * float(i) / float(steps)
		points.append(finish + facing.rotated(a) * r)
	return points
