class_name Pad
extends RefCounted
## The arcade stick: one stick and three buttons. Whichever device was touched last decides
## the words on screen, so the booth can put stickers reading 공격, 패링 and 대시 on it.
## The numbers are those of the booth's MAKE Stick Mini (it shows up as "ISTsolution MAKE Stick V3.6"),
## counted from 0: Windows' joy.cpl shows them one higher. Its other buttons do nothing on purpose.
const BUTTONS := {&"attack": [4], &"parry": [3], &"dodge": [0]}
const START := [6]
const MOVES := {&"move_left": [0, -1.0, 13], &"move_right": [0, 1.0, 14], &"move_up": [1, -1.0, 11], &"move_down": [1, 1.0, 12]}
const WORDS := [["SPACE 대시", "대시"], ["우클릭 패링", "패링"], ["좌클릭 공격", "공격"], ["좌클릭 유지", "공격 버튼 꾹"],
	["우클릭으로", "패링 버튼으로"], ["우클릭", "패링 버튼"], ["좌클릭", "공격 버튼"], ["WASD", "스틱"], ["SPACE", "대시 버튼"],
	["ENTER", "공격"], ["Enter", "공격 버튼"]]
static var on := false
static var ready := false

static func setup() -> void:
	if ready:
		return
	ready = true
	for action: StringName in BUTTONS:
		for number: int in BUTTONS[action]:
			_button(action, number)
	for number: int in START:
		_button(&"restart", number)
	for action: StringName in MOVES:
		var way: Array = MOVES[action]
		var axis := InputEventJoypadMotion.new()
		axis.device = -1
		axis.axis = way[0]
		axis.axis_value = way[1]
		InputMap.action_add_event(action, axis)
		_button(action, way[2])
		InputMap.action_set_deadzone(action, 0.35)

static func _button(action: StringName, number: int) -> void:
	var press := InputEventJoypadButton.new()
	press.device = -1
	press.button_index = number as JoyButton
	InputMap.action_add_event(action, press)

## True when the event changed which device is in use.
static func watch(event: InputEvent) -> bool:
	var was := on
	if event is InputEventJoypadButton and event.pressed or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		on = true
	elif event is InputEventKey and event.pressed or event is InputEventMouseButton and event.pressed:
		on = false
	return on != was

static func words(text: String) -> String:
	if on:
		for pair: Array in WORDS:
			text = text.replace(pair[0], pair[1])
	return text
