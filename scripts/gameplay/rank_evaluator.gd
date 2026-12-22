class_name RankEvaluator
extends RefCounted
## Evaluates round performance into grades F..S with an intra-grade progress ratio (0.0..1.0)
## drawn clockwise from 12 o'clock around the rank letter.

const S_TIME_LIMIT: float = 49.0
const S_MAX_HITS: int = 0

static func evaluate(
	win: bool,
	elapsed: float,
	hits: int,
	parries: int,
	fixes: int,
	boss_hp: int,
	boss_max_hp: int
) -> Dictionary:
	if not win:
		var dealt_ratio := clampf(1.0 - float(maxi(0, boss_hp)) / maxf(1.0, float(boss_max_hp)), 0.0, 1.0)
		var prog := clampf(dealt_ratio, 0.03, 0.99)
		return {
			"grade": "F",
			"progress": prog,
			"color": Color("ff526a"),
			"note": "보스 격파 진행도 %d%%" % roundi(dealt_ratio * 100.0),
		}

	# Strict S-rank gate: 0 hits AND within 49.0 seconds!
	if hits <= S_MAX_HITS and elapsed <= S_TIME_LIMIT:
		var speed_part := clampf((S_TIME_LIMIT - elapsed) / 17.0, 0.0, 1.0)
		var mastery_bonus := minf(0.15, float(parries) * 0.03 + float(fixes) * 0.03)
		var prog := clampf(0.12 + speed_part * 0.88 + mastery_bonus, 0.12, 1.0)
		return {
			"grade": "S",
			"progress": prog,
			"color": Color("ffdb67"),
			"note": "노히트 · 49초 이내 달성!",
		}

	var time_pts := clampf((180.0 - elapsed) / (180.0 - S_TIME_LIMIT), 0.0, 1.0) * 60.0
	var hit_pts := maxf(0.0, 32.0 - float(hits) * 9.0)
	var skill_pts := minf(8.0, float(parries) * 2.0 + float(fixes) * 2.0)
	var score := clampf(time_pts + hit_pts + skill_pts, 0.0, 100.0)

	if score >= 72.0:
		var prog := clampf((score - 72.0) / 28.0, 0.06, 0.98)
		var note := "S 조건: 노히트 + 49초 이내"
		if hits == 0 and elapsed > S_TIME_LIMIT:
			note = "S까지 %.1f초 단축 필요!" % (elapsed - S_TIME_LIMIT)
		elif hits > 0 and elapsed <= S_TIME_LIMIT:
			note = "시간 달성! 노히트 시 S"
		return {"grade": "A", "progress": prog, "color": Color("49f6d1"), "note": note}
	if score >= 50.0:
		var prog := clampf((score - 50.0) / 22.0, 0.06, 0.98)
		return {"grade": "B", "progress": prog, "color": Color("62c8ff"), "note": "A까지 조금 더 빠르게!"}
	if score >= 28.0:
		var prog := clampf((score - 28.0) / 22.0, 0.06, 0.98)
		return {"grade": "C", "progress": prog, "color": Color("ffad55"), "note": "피격을 줄여 보세요"}
	var d_prog := clampf(score / 28.0, 0.08, 0.98)
	return {"grade": "D", "progress": d_prog, "color": Color("ff8093"), "note": "클리어 성공! 기록 단축 도전"}
