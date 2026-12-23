class_name AttackFX
extends RageFX
## What the teacher's attacks leave in the air and on the floor in every mode but the wild one:
## power gathering before a blow, flame and cracks where it lands. The shapes are RageFX's, used
## sparingly: only the teacher's attacks, never the student's hits, and never a filled red floor
## area (that always means a real attack).
var scorch_clock := 0.0

func on() -> bool:
	return not game.wild()

func swing(_origin: Vector2, _dir: Vector2, _variant: int, _landed: bool) -> void:
	pass

func _on_dash() -> void:
	pass

func _on_parry(_at: Vector2) -> void:
	pass

func _on_hurt(_amount: int, _id: int) -> void:
	pass

func _on_fix(_from: Vector2, _amount: int) -> void:
	if on():
		crack(game.boss.position, 230.0, 10)

func _on_blink(_from: Vector2) -> void:
	pass

func _on_cut() -> void:
	if not on() or game.boss.rush == null:
		return
	var rush: RedShift = game.boss.rush
	# A trail of fire along the charge, then the floor splits where the blade went round.
	for i in 6:
		pillar(rush.start.lerp(rush.finish, (i + 0.4) / 6.0), 110.0 + 22.0 * i, RED if i % 2 else HOT, 0.34 + i * 0.05, 24.0)
	crack(rush.finish, 250.0, 11)
	ring(rush.finish, rush.radius * 1.12, HOT, 0.4, 20.0)
	spray(rush.finish + Vector2(0, -40), HOT, 16, 760.0)

func _on_melee(at: Vector2, kind: StringName) -> void:
	if not on():
		return
	var boss: BossController = game.boss
	var m := boss.melee
	match kind:
		&"combo_slash":
			if m == null:
				return
			# Sparks along the edge the blade has just drawn, and a gouge under it.
			for i in 5:
				var way := m.facing.rotated(lerpf(-1.0, 1.0, i / 4.0) * 1.1)
				spray(at + way * m.radius * 0.86, HOT if i % 2 else GOLD, 3, 430.0, way)
			crack(at + m.facing * m.radius * 0.55, 120.0, 6)
		&"combo_thrust":
			if m == null:
				return
			for i in 5:
				pillar(at + m.facing * (150.0 + i * 118.0), 200.0 - i * 18.0, RED if i % 2 else HOT, 0.32 + i * 0.05, 26.0)
			ring(at + m.facing * 120.0, 190.0, WHITE, 0.26, 16.0)
		&"shadow_vanish":
			ring(at, 210.0, RED, 0.45, 20.0)
			spray(at, Color("5a0f2c"), 18, 420.0)
			for i in 6:
				pillar(at + Vector2.from_angle(i * TAU / 6.0) * Vector2(80, 46), 150.0, Color("7a1238"), 0.5, 26.0)
		&"shadow_appear":
			crack(at, 210.0, 10)
			for i in 8:
				pillar(at + Vector2.from_angle(i * TAU / 8.0) * Vector2(120, 70), 190.0, RED if i % 2 else HOT, 0.42, 26.0)
		&"shadow_step":
			if m == null:
				return
			for i in 5:
				var way := m.facing.rotated(lerpf(-1.8, 1.8, i / 4.0))
				bolt(at + way * 90.0 + Vector2(0, -40), at + way * m.radius * 0.9, RED if i % 2 else HOT, 0.3, 13.0)
				spray(at + way * m.radius * 0.8, HOT, 4, 520.0, way)

func _on_cue(cue: StringName) -> void:
	if not on():
		return
	var boss: BossController = game.boss
	var foot := boss.position
	match cue:
		&"boss_mic_impact":
			var r := boss.mic_radius()
			for i in 3:
				ring(foot, r * (1.0 - i * 0.16), [WHITE, HOT, RED][i], 0.36 + i * 0.12, 26.0 - i * 6.0)
			crack(foot, r * 0.92, 14)
			for i in 14:
				pillar(foot + Vector2.from_angle(i * TAU / 14.0) * r * 0.9, 150.0 + 60.0 * (i % 2), RED if i % 2 else HOT, 0.42, 24.0)
		&"boss_lens_launch":
			ring(foot, 210.0, HOT, 0.34, 20.0)
			spray(boss.get_glasses_pos(), HOT, 14, 620.0, Vector2.from_angle(boss.beam_current_angle))
		&"boss_cross_ignite":
			if boss.cross_lanes.size() >= 2:
				crack(CrossFX.crossing(boss.cross_lanes), 360.0, 14)
		&"boss_data_land":
			for p: Vector2 in boss.drop_points:
				crack(p, 170.0, 9)
				spray(p, HOT, 6, 640.0)
		&"boss_error_ignite":
			for zone in boss.error_zones:
				if zone["timer"] < zone["telegraph"] or zone["timer"] >= zone["telegraph"] + 0.06:
					continue
				var all: Rect2 = zone["rects"][0]
				for rect: Rect2 in zone["rects"]:
					all = all.merge(rect)
				var n := 0
				for rect: Rect2 in zone["rects"]:
					if n % 3 == 0:
						pillar(rect.get_center(), 210.0 + 60.0 * (n % 2), HOT if n % 2 else RED, 0.4, 26.0)
					n += 1
				ring(all.get_center(), all.size.x * 0.72, HOT, 0.4, 20.0)
				spray(all.get_center(), GOLD, 12, 700.0)
		&"boss_compile_shot":
			ring(foot + Vector2(0, -40), 150.0, RED, 0.26, 16.0)
			for start: Vector2 in boss.compile_starts:
				spray(start, HOT, 4, 560.0, boss.compile_dir)
		&"boss_gold_launch":
			ring(foot, 230.0, GOLD, 0.38, 20.0)
			for i in 5:
				bolt(boss.get_body_center(), boss.get_body_center() + Vector2.from_angle(PI * (0.1 + 0.2 * i)) * 190.0, GOLD, 0.24, 9.0)
		&"boss_reflect_arrival":
			ring(foot, 380.0, GOLD, 0.5, 28.0)
			crack(foot, 240.0, 11)
			pillar(foot, 420.0, GOLD, 0.45, 44.0)

func step(delta: float) -> void:
	if not on():
		return
	time += delta
	for list: Array in [bolts, rings, pillars, cracks, bits]:
		for i in range(list.size() - 1, -1, -1):
			list[i].age += delta
			if list[i].age >= list[i].life:
				list.remove_at(i)
	for bit in bits:
		bit.at += bit.go * delta
		bit.go += Vector2(0, 1500.0 * delta)
	var boss: BossController = game.boss
	if not session_on() or boss.state != BossController.State.ACTIVE or boss.current_pattern == null:
		return
	if boss.current_pattern.pattern_id == &"glasses_beam" and boss.beam_lit:
		# The floor burns behind the beam as it sweeps.
		scorch_clock -= delta
		if scorch_clock <= 0.0:
			scorch_clock = 0.07
			var way := Vector2.from_angle(boss.beam_current_angle)
			for k in 2:
				var at := boss.get_glasses_pos() + way * randf_range(170.0 + 420.0 * k, 560.0 + 420.0 * k) + Vector2(0, 40)
				if Rect2(120, 250, 1680, 730).has_point(at):
					pillar(at, randf_range(80.0, 150.0), HOT if k else RED, 0.5, 22.0)

## The attack being called, in the colour of its answer: gold for a parry, red for a dodge.
func _tell() -> Color:
	var boss: BossController = game.boss
	return GOLD if boss.PARRYABLE.has(boss.current_pattern.pattern_id) else RED

func _calling() -> bool:
	var boss: BossController = game.boss
	return session_on() and boss.state == BossController.State.TELEGRAPH and boss.current_pattern != null and not boss.is_vanished()

func floor_layer(c: CanvasItem) -> void:
	if not on():
		return
	for item in cracks:
		_draw_crack(c, item)
	if not _calling():
		return
	# Light runs along the floor into the teacher's feet and a thin seal closes round them.
	var boss: BossController = game.boss
	var t := boss.get_state_progress()
	var tone := _tell()
	var p := boss.position
	var strength := smoothstep(0.0, 0.25, t)
	for i in 16:
		var a := i * TAU / 16.0 + 0.35 * _hash(i, 5)
		var u := fposmod(_hash(i, 7) + t * 2.6, 1.0)
		var far := lerpf(230.0, 74.0, u)
		var way := Vector2.from_angle(a)
		var tail := way * lerpf(10.0, 58.0, sin(PI * u))
		c.draw_line(_snap(p + way * far), _snap(p + way * far + tail), Color(tone, strength * sin(PI * u) * 0.85), 5)
	c.draw_arc(p, lerpf(150.0, 84.0, t), 0, TAU, 40, Color(tone, 0.55 * strength), 4)
	for i in 8:
		var way := Vector2.from_angle(i * TAU / 8.0 + t * 3.0)
		var r := lerpf(150.0, 84.0, t)
		c.draw_line(p + way * (r - 10.0), p + way * (r + 10.0), Color(tone, 0.9 * strength), 7)

func upper_layer(c: CanvasItem) -> void:
	if not on():
		return
	if _calling():
		_aura(c, game.boss.position, 82.0, 130.0 + 90.0 * game.boss.get_state_progress(), [INK, _tell(), WHITE], 0.45 * smoothstep(0.1, 0.7, game.boss.get_state_progress()))
	for item in pillars:
		_draw_pillar(c, item)
	for item in rings:
		_draw_ring(c, item)
	for item in bolts:
		_draw_bolt(c, item)
	for item in bits:
		var at: Vector2 = _snap(item.at)
		var s: float = float(item.size) * (1.0 - float(item.age) / float(item.life))
		c.draw_rect(Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), item.tone)
		c.draw_rect(Rect2(at - Vector2(s, s) * 0.25, Vector2(s, s) * 0.5), WHITE)

func screen(_c: CanvasItem) -> void:
	pass
