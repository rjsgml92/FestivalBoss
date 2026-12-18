extends Node2D

const ALERT := Color("ffb64a")
const DANGER := Color("ff596c")
const CODE := Color("be93ff")
@onready var boss := $"../Actors/Boss"


func _draw() -> void:
	if boss.state not in [boss.State.WARNING, boss.State.ACTIVE]:
		return
	var warning: bool = boss.state == boss.State.WARNING
	var progress: float = float(boss.tick) / boss.duration
	var origin: Vector2 = boss.position
	match boss.pattern.kind:
		ExamPattern.Kind.BEAM:
			if warning:
				var fan := PackedVector2Array([origin])
				for i in range(17):
					fan.append(origin + boss.aim.rotated(boss.sweep * (i / 16.0 - 0.5)) * 520)
				draw_colored_polygon(fan, Color(ALERT, 0.18))
				draw_line(origin, fan[1], ALERT, 3)
				draw_dashed_line(origin, fan[-1], ALERT, 1, 5)
				var direction: Vector2 = boss.aim.rotated(boss.sweep * (progress - 0.5))
				draw_line(origin, origin + direction * 520, Color(ALERT, 0.7), 2)
			else:
				draw_line(origin, boss.beam_end(), Color(DANGER, 0.25), 17)
				draw_line(origin, boss.beam_end(), DANGER, 10)
				draw_line(origin, boss.beam_end(), Color("fff7cf"), 3)
		ExamPattern.Kind.CODE:
			if warning:
				draw_dashed_line(origin, origin + boss.aim * 520, CODE, 2, 5)
				draw_circle(origin, 7 + progress * 12, CODE, false, 2)
		ExamPattern.Kind.ZONE:
			for cell in boss.cells:
				var color := ALERT if warning else DANGER
				draw_rect(cell, Color(color, 0.22 if warning else 0.68))
				draw_rect(cell.grow(-1), color, false, 2)
				var center: Vector2 = cell.get_center()
				var dx := Vector2(6, 6)
				draw_line(center - dx, center + dx, color if warning else Color.WHITE, 2)
				dx.x *= -1
				draw_line(center - dx, center + dx, color if warning else Color.WHITE, 2)
