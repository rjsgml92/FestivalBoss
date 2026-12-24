extends SceneTree
## The arcade stick: every action reachable with one stick and four buttons, and the words follow.
const ATTACK := 4
const PARRY := 3
const DASH := 0
const START := 6
var checks := 0
var failures := 0
func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func _initialize() -> void:
	run.call_deferred()

func button(number: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = number as JoyButton
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(number: int) -> void:
	button(number, true)
	await physics_frame
	await physics_frame
	button(number, false)
	await physics_frame

func stick(axis: int, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = axis as JoyAxis
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	var game: Node = current_scene
	game.pause_on_focus_loss = false
	for i in 10:
		await physics_frame
	# The MAKE Stick sends the hat along with the axis.
	stick(1, 1.0)
	button(12, true)
	stick(1, 0.9)
	await physics_frame
	stick(1, 0.0)
	button(12, false)
	check(Pad.on, "the stick is noticed")
	check(game.hud.menu.focus == 1, "one push moves the menu one step")
	check(Pad.words("좌클릭 공격") == "공격" and Pad.words("우클릭!") == "패링 버튼!", "words for the stick")
	await tap(ATTACK)
	check(game.hud.menu.page != 0, "attack opens the chosen page")
	await tap(PARRY)
	check(game.hud.menu.page == 0, "parry goes back")
	game.reset_round(true)
	game.hud.menu.reset()
	await tap(ATTACK)
	for i in 2400:
		if game.player.controls_enabled:
			break
		if i % 60 == 0:
			await tap(ATTACK)
		await physics_frame
	check(game.session.is_playing() and game.player.controls_enabled, "attack starts and skips the opening")
	game.boss.set_active_enabled(false)
	for i in 30:
		await physics_frame
	var x: float = game.player.position.x
	stick(0, -1.0)
	for i in 20:
		await physics_frame
	stick(0, 0.0)
	check(game.player.position.x < x - 60.0, "stick walks")
	await physics_frame
	button(DASH, true)
	await physics_frame
	await physics_frame
	check(game.player.state == PlayerController.State.DASH, "dash button")
	button(DASH, false)
	for i in 40:
		await physics_frame
	button(PARRY, true)
	await physics_frame
	await physics_frame
	check(game.player.is_parrying(), "parry button")
	button(PARRY, false)
	for i in 60:
		await physics_frame
	game.boss.set_active_enabled(true)
	game.player.position = game.boss.position + Vector2(150, 100)
	var hp: int = game.boss.hp
	button(ATTACK, true)
	for i in 12:
		await physics_frame
	button(ATTACK, false)
	check(game.boss.hp < hp, "attack finds the teacher without a mouse")
	await tap(START)
	check(game.paused, "start pauses")
	await tap(ATTACK)
	check(not game.paused, "attack goes on")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	check(not Pad.on and Pad.words("좌클릭") == "좌클릭", "back to keyboard words")
	print("Stick checks ", checks, ", failed ", failures)
	quit(1 if failures else 0)
