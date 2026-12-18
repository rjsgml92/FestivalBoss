extends Node2D

const BASE := Color("10152b")
const TEXT := Color("f2f5ff")
const MUTED := Color("a0b3d8")
const MINT := Color("5af1cd")
const GOLD := Color("ffc36a")
const RED := Color("ff717a")

var font := SystemFont.new()
var player
var boss
var seconds := 180
var result := ""


func _ready() -> void:
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Arial"])
	font.font_weight = 700


func refresh(student, teacher, time: int, outcome: String) -> void:
	player = student
	boss = teacher
	seconds = time
	result = outcome
	queue_redraw()


func label(value: String, x: int, y: int, size: int, color: Color, centered := false) -> void:
	if centered:
		x -= roundi(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2)
	draw_string(font, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func meter(x: int, title: String, hp: int, color: Color) -> void:
	label(title, x, 16, 12, color)
	label("%d / 100" % hp, x + 194, 16, 11, TEXT)
	draw_rect(Rect2(x, 21, 246, 8), Color("37405e"))
	draw_rect(Rect2(x, 21, 246 * hp / 100.0, 8), color)
	for i in range(1, 10):
		draw_rect(Rect2(x + roundi(i * 24.6), 21, 2, 8), BASE)


func key_hint(x: int, key: String, action: String, color: Color, ratio := 1.0) -> void:
	draw_rect(Rect2(x, 331, 47, 19), Color("2b3454"))
	draw_rect(Rect2(x, 349, 47 * ratio, 2), color)
	label(key, x + 23, 345, 10, TEXT, true)
	label(action, x + 54, 345, 12, color if ratio >= 1 else MUTED)


func _draw() -> void:
	if not player:
		return
	draw_rect(Rect2(0, 0, 640, 36), BASE)
	meter(13, "플레이어", player.hp, MINT)
	meter(381, "정보실의 절대자", boss.hp, GOLD)
	label("%02d:%02d" % [seconds / 60, seconds % 60], 320, 25, 21, TEXT if seconds > 30 else RED, true)
	draw_rect(Rect2(0, 323, 640, 37), BASE)
	key_hint(18, "WASD", "이동", TEXT)
	key_hint(159, "SPACE", "대시", MINT, 1.0 - float(player.dash_cd) / player.DASH_COOLDOWN)
	key_hint(308, "좌클릭", "기본 공격", GOLD, 1.0 - float(player.attack_cd) / player.ATTACK_COOLDOWN)
	key_hint(483, "우클릭", "코드 패링", Color("d2b5ff"), 1.0 - float(player.parry_cd) / player.PARRY_COOLDOWN)
	var message := "방어막이 꺼지면 공격!"
	var color := TEXT
	match boss.state:
		boss.State.IDLE:
			draw_rect(Rect2(213, 190, 214, 33), BASE)
			draw_rect(Rect2(213, 190, 214, 33), MINT, false, 1)
			label("WASD로 이동하면 시작", 320, 212, 14, MINT, true)
		boss.State.WARNING, boss.State.ACTIVE:
			message = ["안경 빔  ·  대시", "코드 전송  ·  패링", "오류 구역  ·  이동"][boss.pattern.kind]
			color = GOLD if boss.state == boss.State.WARNING else Color("ffa6a1")
			if boss.reflected:
				message = "패링 성공!"
				color = MINT
			elif boss.block_flash:
				message = "방어막 작동 중"
		boss.State.RECOVERY:
			message = "지금 공격!  ·  좌클릭"
			color = MINT
		boss.State.END:
			message = "실기 시험 종료"
	label(message, 320, 67, 13, color, true)
	if boss.state in [boss.State.RECOVERY, boss.State.WARNING]:
		var fraction: float = float(boss.tick) / boss.duration
		if boss.state == boss.State.RECOVERY:
			fraction = 1.0 - fraction
		draw_rect(Rect2(257, 74, 126, 2), Color("112e3b"))
		draw_rect(Rect2(257, 74, 126 * fraction, 2), color)
	if result != "":
		var accent := MINT if boss.hp == 0 else GOLD
		draw_rect(Rect2(0, 36, 640, 287), Color("0d112679"))
		draw_rect(Rect2(192, 123, 256, 114), BASE)
		draw_rect(Rect2(192, 123, 256, 114), accent, false, 2)
		label(result, 320, 169, 26, accent, true)
		label("ENTER   다시 도전", 320, 209, 14, TEXT, true)
