extends CharacterBody2D

enum State { IDLE, WARNING, ACTIVE, RECOVERY, END }
const PATTERNS := [
	preload("res://resources/patterns/beam.tres"),
	preload("res://resources/patterns/code.tres"),
	preload("res://resources/patterns/zone.tres")
]

var hp := 100
var state := State.IDLE
var action_id := 0
var pattern: ExamPattern
var tick := 0
var duration := 0
var aim := Vector2.DOWN
var sweep := 0.0
var cells: Array[Rect2] = []
var code_position := Vector2.ZERO
var reflected := false
var hit_flash := 0
var block_flash := 0
var rng := RandomNumberGenerator.new()
@onready var target: Vector2 = $Hurtbox.global_position
@onready var radius: float = $Hurtbox/Shape.shape.radius


func _ready() -> void:
	rng.seed = 925


func begin_pattern(player_position: Vector2) -> void:
	pattern = PATTERNS[action_id % PATTERNS.size()]
	action_id += 1
	state = State.WARNING
	duration = pattern.warning_ticks
	tick = 0
	reflected = false
	code_position = position
	aim = position.direction_to(player_position)
	sweep = deg_to_rad(pattern.sweep_degrees) * (1 if rng.randi_range(0, 1) else -1)
	cells.clear()
	if pattern.kind == ExamPattern.Kind.ZONE:
		var size := Vector2.ONE * pattern.cell_size
		var center := player_position.snapped(size)
		for offset in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			cells.append(Rect2(center + size * offset - size / 2, size))


func recover() -> void:
	state = State.RECOVERY
	tick = 0
	duration = 115 if reflected else pattern.recovery_ticks


func beam_end() -> Vector2:
	var fraction := float(tick) / maxi(1, duration - 1)
	return position + aim.rotated((fraction - 0.5) * sweep) * 520


func advance(player) -> void:
	hit_flash = maxi(0, hit_flash - 1)
	block_flash = maxi(0, block_flash - 1)
	tick += 1
	if tick >= duration:
		match state:
			State.IDLE, State.RECOVERY:
				begin_pattern(player.position)
			State.WARNING:
				state = State.ACTIVE
				duration = pattern.active_ticks
				tick = 0
			State.ACTIVE:
				recover()
	if state == State.ACTIVE:
		match pattern.kind:
			ExamPattern.Kind.BEAM:
				var nearest := Geometry2D.get_closest_point_to_segment(player.position, position, beam_end())
				if nearest.distance_to(player.position) <= 5 + player.radius:
					player.take_hit(action_id, pattern.damage)
			ExamPattern.Kind.CODE:
				move_code(player)
			ExamPattern.Kind.ZONE:
				for cell in cells:
					if cell.has_point(player.position):
						player.take_hit(action_id, pattern.damage)
						break
	queue_redraw()


func move_code(player) -> void:
	if reflected:
		code_position = code_position.move_toward(position, 7)
		if code_position.distance_to(position) < 5:
			recover()
		return
	code_position += aim * pattern.projectile_speed / 60.0
	var distance := code_position.distance_to(player.position)
	if player.state == player.State.PARRY and distance <= 22:
		reflected = true
		duration = tick + 70
	elif distance <= 8 + player.radius:
		player.take_hit(action_id, pattern.damage)
		recover()
	elif not Rect2(46, 89, 548, 235).has_point(code_position):
		recover()


func receive_shot() -> void:
	if state == State.RECOVERY:
		hp = maxi(0, hp - 20)
		hit_flash = 7
	else:
		block_flash = 6


func _draw() -> void:
	ActorArt.teacher(self, state == State.RECOVERY, hit_flash > 0)
	if state in [State.WARNING, State.ACTIVE]:
		var color := Color.WHITE if block_flash else Color("93cbff")
		draw_arc(Vector2(0, -19), 29, 0, TAU, 32, color, 1)
		draw_arc(Vector2(0, -19), 29, -PI * 0.85, -PI * 0.5, 10, color, 3)
