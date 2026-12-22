class_name RedShift
extends RefCounted
## One locked charge and fan cut. Coordinates refer to the actors' feet.
const RUN := 0.37
const CUT := 0.73
const WIDTH := 69.0
const HALF_ARC := 1.32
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
	var distance := clampf(start.distance_to(target) - 104, 310, 875)
	finish = (origin + aim * distance).clamp(LOW, HIGH)
	# At the edge, pass across the target and slash back toward the original mark.
	if finish.distance_to(start) < 200:
		var side := aim.orthogonal()
		var left := (origin + side * 310).clamp(LOW,HIGH)
		var right := (origin - side * 310).clamp(LOW,HIGH)
		finish = left if left.distance_to(start) > right.distance_to(start) else right
	direction = start.direction_to(finish)
	facing = finish.direction_to(target)
	if facing.is_zero_approx():
		facing = direction

func at(seconds: float) -> Vector2:
	return start.lerp(finish, smoothstep(0.0, RUN, seconds))

func in_fan(foot: Vector2) -> bool:
	var v := foot - finish
	return v.length_squared() <= radius * radius and (v.is_zero_approx() or absf(facing.angle_to(v)) <= HALF_ARC)

func touches(foot: Vector2, previous: Vector2) -> bool:
	if age >= CUT:
		return in_fan(foot)
	if age > RUN + 0.00001 and previous.is_equal_approx(finish):
		return false
	var segment := at(age) - previous
	var u := clampf((foot - previous).dot(segment) / maxf(segment.length_squared(),0.0001),0,1)
	return foot.distance_to(previous + segment * u) <= WIDTH

func sector(r: float, portion: float = 1.0) -> PackedVector2Array:
	var points := PackedVector2Array([finish])
	for i in 37:
		var a := HALF_ARC * (-1.0 + 2.0 * portion * i / 36.0)
		points.append(finish + facing.rotated(a) * r)
	points.append(finish)
	return points
