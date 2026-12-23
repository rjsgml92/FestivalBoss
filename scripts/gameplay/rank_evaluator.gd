class_name RankEvaluator
extends RefCounted
## Precision action-game grading formula inspired by Cuphead (weighted multi-metric),
## ULTRAKILL (strict S-rank gatekeeping), Metal Gear Rising (heavy no-damage weight),
## and Bayonetta (time + combat mastery).
##
## Hard S-Rank Gate: Victory AND hits == 0 AND elapsed <= 49.0s.
## Score = S_time(45) + S_hit(35) + S_parry(10) + S_tech(10)  in [0, 100].

const S_TIME_LIMIT: float = 49.0
const S_MAX_HITS: int = 0
const ROUND_LIMIT: float = 180.0

const W_TIME: float = 45.0
const W_HIT: float = 35.0
const W_PARRY: float = 10.0
const W_TECH: float = 10.0

static func evaluate(
	win: bool,
	elapsed: float,
	hits: int,
	parries: int,
	fixes: int,
	boss_hp: int,
	boss_max_hp: int,
	r_interrupts: int = 0,
	adrenaline_count: int = 0
) -> Dictionary:
	if not win:
		var dealt_ratio := clampf(1.0 - float(maxi(0, boss_hp)) / maxf(1.0, float(boss_max_hp)), 0.0, 1.0)
		return {
			"grade": "F",
			"progress": clampf(dealt_ratio, 0.03, 0.99),
			"score": dealt_ratio * 15.0,
			"color": Color("ff526a"),
			"note": "보스 격파 진행도 %d%%" % roundi(dealt_ratio * 100.0),
		}

	# 1) Time component: 45 pts at <= 49s, smooth non-linear exponential decay past 49s
	var over_ratio := maxf(0.0, (elapsed - S_TIME_LIMIT) / (ROUND_LIMIT - S_TIME_LIMIT))
	var time_pts := W_TIME * exp(-1.85 * pow(over_ratio, 1.35))

	# 2) No-hit component: 35 pts at 0 hits, steep exponential penalty per hit
	var hit_pts := W_HIT * exp(-0.62 * float(maxi(0, hits)))

	# 3) Parry mastery: saturating exponential up to 10 pts
	var parry_pts := W_PARRY * (1.0 - exp(-0.55 * float(maxi(0, parries))))

	# 4) Combat tech mastery (FIX + R skill interrupts + Adrenaline triggers): saturating up to 10 pts
	var tech_actions := float(maxi(0, fixes)) + float(maxi(0, r_interrupts)) * 1.5 + float(maxi(0, adrenaline_count))
	var tech_pts := W_TECH * (1.0 - exp(-0.50 * tech_actions))

	var total_score := clampf(time_pts + hit_pts + parry_pts + tech_pts, 0.0, 100.0)

	# Hard S-Rank gate: 0 hits AND <= 49.0s!
	if hits <= S_MAX_HITS and elapsed <= S_TIME_LIMIT:
		var speed_mastery := 1.0 - exp(-0.14 * maxf(0.0, S_TIME_LIMIT - elapsed))
		var style_mastery := (parry_pts + tech_pts) / (W_PARRY + W_TECH)
		var s_prog := clampf(0.15 + 0.65 * speed_mastery + 0.20 * style_mastery, 0.15, 1.0)
		return {
			"grade": "S",
			"progress": s_prog,
			"score": total_score,
			"color": Color("ffdb67"),
			"note": "노히트 · 49초 이내 달성! (%.1f점)" % total_score,
		}

	if total_score >= 72.0:
		var prog := clampf((total_score - 72.0) / 28.0, 0.05, 0.99)
		var note := "S 조건: 노히트 + 49초 이내"
		if hits == 0 and elapsed > S_TIME_LIMIT:
			note = "S까지 %.1f초 단축 필요!" % (elapsed - S_TIME_LIMIT)
		elif hits > 0 and elapsed <= S_TIME_LIMIT:
			note = "49초 달성! 노히트 시 S"
		return {"grade": "A", "progress": prog, "score": total_score, "color": Color("49f6d1"), "note": note}
	if total_score >= 52.0:
		var prog := clampf((total_score - 52.0) / 20.0, 0.05, 0.99)
		return {"grade": "B", "progress": prog, "score": total_score, "color": Color("62c8ff"), "note": "총점 %.1f · 패링/시간 단축!" % total_score}
	if total_score >= 32.0:
		var prog := clampf((total_score - 32.0) / 20.0, 0.05, 0.99)
		return {"grade": "C", "progress": prog, "score": total_score, "color": Color("ffad55"), "note": "총점 %.1f · 피격 줄이기!" % total_score}
	if total_score >= 16.0:
		var prog := clampf((total_score - 16.0) / 16.0, 0.05, 0.99)
		return {"grade": "D", "progress": prog, "score": total_score, "color": Color("ff8093"), "note": "총점 %.1f · 기록 단축 도전!" % total_score}
	var f_prog := clampf(total_score / 16.0, 0.05, 0.99)
	return {"grade": "F", "progress": f_prog, "score": total_score, "color": Color("ff526a"), "note": "총점 %.1f · 재도전!" % total_score}
