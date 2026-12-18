extends Node2D

signal hud_changed(player, boss, seconds: int, result: String)
const LIMIT := 180 * 60
const SHOT_SPEED := 7.0
var ticks_left := LIMIT
var started := false
var waiting_for_release := false
var result := ""
var shots: Array[Dictionary] = []
var mouse_target := Vector2.ZERO
@onready var player := $Actors/Player
@onready var boss := $Actors/Boss


func _ready() -> void:
	mouse_target = get_global_mouse_position()
	waiting_for_release = has_game_input()
	hud_changed.connect($Interface/HUD.refresh)
	$VFX.draw.connect(draw_effects)
	update_hud()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse_target = event.position


func has_game_input() -> bool:
	for action in ["move_left", "move_right", "move_up", "move_down", "attack", "parry", "dodge"]:
		if Input.is_action_pressed(action):
			return true
	return false


func _physics_process(_delta: float) -> void:
	if result != "":
		if Input.is_action_just_pressed("restart"):
			get_tree().reload_current_scene()
		return
	if not started:
		if waiting_for_release:
			waiting_for_release = has_game_input()
			return
		started = has_game_input() or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("parry") or Input.is_action_just_pressed("dodge")
		if not started:
			return
	if player.advance():
		fire(mouse_target)
	boss.advance(player)
	move_shots()
	ticks_left -= 1
	if boss.hp == 0:
		finish("도전 성공")
	elif player.hp == 0:
		finish("도전 실패")
	elif ticks_left == 0:
		finish("시간 종료")
	$Field.queue_redraw()
	$VFX.queue_redraw()
	update_hud()


func fire(destination: Vector2) -> void:
	var origin: Vector2 = player.position - Vector2(0, 13)
	var direction := origin.direction_to(destination)
	if direction == Vector2.ZERO:
		direction = player.facing
	shots.append({"point": origin, "motion": direction * SHOT_SPEED})


func move_shots() -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		shot.point += shot.motion
		if boss.target.distance_to(shot.point) <= boss.radius + 3:
			boss.receive_shot()
			shots.remove_at(index)
		elif not Rect2(0, 0, 640, 360).has_point(shot.point):
			shots.remove_at(index)


func finish(message: String) -> void:
	result = message
	player.state = player.State.END
	boss.state = boss.State.END
	shots.clear()
	player.queue_redraw()
	boss.queue_redraw()


func update_hud() -> void:
	hud_changed.emit(player, boss, ceili(ticks_left / 60.0), result)


func draw_effects() -> void:
	var canvas := $VFX
	for shot in shots:
		canvas.draw_line(shot.point - shot.motion * 2, shot.point, Color("37f3eb"), 4)
		canvas.draw_circle(shot.point, 3, Color.WHITE)
	if boss.state == boss.State.ACTIVE and boss.pattern.kind == ExamPattern.Kind.CODE:
		var center: Vector2 = boss.code_position
		var tint := Color("54ffd7") if boss.reflected else Color("c894ff")
		canvas.draw_rect(Rect2(center - Vector2.ONE * 11, Vector2.ONE * 22), Color(tint, 0.36))
		canvas.draw_rect(Rect2(center - Vector2.ONE * 8, Vector2.ONE * 16), tint)
		canvas.draw_rect(Rect2(center - Vector2.ONE * 5, Vector2.ONE * 10), Color("39265b"))
		canvas.draw_line(center + Vector2(1, -3), center + Vector2(-1, 3), Color.WHITE, 2)
