class_name LastExam
extends RefCounted
## The last question, played on the beat of the song's climax (150 BPM). Lightning, erased
## lanes, laser cuts and chains of error codes land exactly on beats, in eight bars with two
## openings, faster to read than to describe: every strike shows its whole area two beats
## ahead. Nothing here can be parried; the student moves, and hits in between. It goes round
## until the bar is empty, then the teacher breaks and the white FIX opens.
const BEAT := 0.4
const LOOP := 32.0
const WARN := 2.0          # beats of warning; the easier modes stretch it, not the lanes
const LIVE := 0.5          # beats a strike hurts
const FADE := 1.6          # beats its harmless traces stay
const BOLT_RADIUS := 150.0
const COLUMNS := 7
const ROWS := 6
const ROW_TOP := 210.0
const ROW_TALL := 132.0
const BEAM_HALF := 40.0
const BEAM_GAP := 0.8      # radians between two cuts
const CHAIN_HALF := 44.0
const CHAIN_LOCK := 1.1    # beats before landing at which a chain stops following
const LENGTH := 1900.0
const DAMAGE := 14
## [beat it lands on, kind, variant]
const CHART: Array = [
	[0.0, &"bolt", 1], [1.0, &"bolt", 1], [2.0, &"bolt", 1], [3.0, &"bolt", 3], [5.0, &"sky", 0],
	[6.0, &"lanes", 0], [7.0, &"bolt", -1], [8.0, &"lanes", 1],
	[10.0, &"chain", 1], [11.0, &"chain", 1], [12.0, &"chain", 1], [13.0, &"sky", 1],
	[18.0, &"lanes", 2], [19.0, &"bolt", -1], [20.0, &"lanes", 3],
	[22.0, &"beam", 0], [24.0, &"beam", 1], [25.0, &"sky", 2],
	[26.0, &"chain", 1], [27.0, &"chain", 1], [28.0, &"chain", 3], [29.0, &"sky", 3],
]
const CUES := {&"bolt": &"boss_exam_bolt", &"lanes": &"boss_exam_lanes", &"beam": &"boss_exam_beam", &"chain": &"boss_exam_chain", &"sky": &"thunder"}
const SOURCES := {&"bolt": &"exam_bolt", &"lanes": &"exam_lanes", &"beam": &"exam_beam", &"chain": &"exam_chain"}

var beat := -4.0
## Beats the song is ahead of this clock (arena.gd); eaten up a little every tick.
var drift := 0.0
var warn := WARN
var next := 0
var marks: Array[Dictionary] = []
var beam_center := PI * 0.5

func _init(start: float, ease: float) -> void:
	beat = start
	warn = WARN * clampf(ease, 1.0, 1.25)

func step(delta: float, boss: BossController) -> void:
	var nudge := clampf(drift, -0.3, 0.3) * minf(1.0, delta * 20.0)
	drift -= nudge
	beat += delta / BEAT + nudge
	while true:
		var event: Array = CHART[next % CHART.size()]
		var lap := next / CHART.size()
		var land: float = lap * LOOP + float(event[0])
		if land - warn > beat:
			break
		next += 1
		# Variant -1: only from the second time round.
		if int(event[2]) < 0 and lap == 0:
			continue
		_add(event[1], event[2], land, boss)
	var rung := {}
	for i in range(marks.size() - 1, -1, -1):
		var m := marks[i]
		m.fresh = false
		if m.kind == &"chain" and beat < m.land - CHAIN_LOCK:
			_aim_chain(m, boss)
		if not m.struck and beat >= m.land:
			m.struck = true
			m.fresh = true
			rung[m.kind] = true
		if m.struck and m.kind != &"sky" and beat <= m.land + LIVE and touches(m, boss.target_player.global_position):
			boss.damage_player_requested.emit(DAMAGE, m.id, SOURCES[m.kind])
			if boss.exam != self or not boss.active_enabled:
				return
		if beat > m.land + FADE:
			marks.remove_at(i)
	for kind: StringName in rung:
		boss.attack_sound.emit(CUES[kind])

func _add(kind: StringName, variant: int, land: float, boss: BossController) -> void:
	boss.current_action_id += 1
	var foot := boss.target_player.global_position
	var m := {"kind": kind, "variant": variant, "land": land, "id": boss.current_action_id, "struck": false, "fresh": false,
		"points": [], "lanes": [], "from": Vector2.ZERO, "ways": []}
	match kind:
		&"bolt":
			m.points = [foot]
			if variant == 3:
				var side := boss.global_position.direction_to(foot).orthogonal() * 350.0
				m.points = [foot, foot + side, foot - side]
		&"sky":
			# Into the desks along both walls, never where the student can stand.
			m.points = [Vector2(92.0, 400.0 + 110.0 * variant), Vector2(1828.0, 760.0 - 120.0 * variant)]
		&"lanes":
			if variant < 2:
				var wide := 1920.0 / COLUMNS
				for i in range(variant, COLUMNS, 2):
					m.lanes.append(Rect2(i * wide, 0, wide, 1080))
			else:
				for i in range(variant - 2, ROWS, 2):
					m.lanes.append(Rect2(0, ROW_TOP + i * ROW_TALL, 1920, ROW_TALL))
		&"beam":
			m.from = boss.get_glasses_pos()
			if variant == 0:
				beam_center = (foot + Vector2(0, -20) - m.from).angle()
			for i in 5 if variant == 0 else 4:
				m.ways.append(Vector2.from_angle(beam_center + (i - (2.0 if variant == 0 else 1.5)) * BEAM_GAP))
		&"chain":
			_aim_chain(m, boss)
	marks.append(m)

func _aim_chain(m: Dictionary, boss: BossController) -> void:
	m.from = boss.global_position + Vector2(66, -76)
	var way: Vector2 = m.from.direction_to(boss.target_player.global_position + Vector2(0, -30))
	m.ways = [way] if m.variant == 1 else [way.rotated(-0.42), way, way.rotated(0.42)]

## Whether a student standing here is inside the area, the same shapes that are drawn.
static func touches(m: Dictionary, foot: Vector2, margin: float = 0.0) -> bool:
	for p: Vector2 in m.points:
		if m.kind == &"bolt" and foot.distance_to(p) <= BOLT_RADIUS + margin:
			return true
	for lane: Rect2 in m.lanes:
		if lane.grow(margin).has_point(foot):
			return true
	var half := (BEAM_HALF if m.kind == &"beam" else CHAIN_HALF) + margin
	for way: Vector2 in m.ways:
		var gap: Vector2 = foot + Vector2(0, -30) - m.from
		if gap.dot(way) > 0.0 and absf(gap.cross(way)) <= half:
			return true
	return false

## What the teacher is doing: the next strike in sight, or one that just landed, or {}.
func acting() -> Dictionary:
	var best := {}
	for m in marks:
		if m.kind == &"sky" or beat > m.land + LIVE:
			continue
		if best.is_empty() or m.land < best.land:
			best = m
	return best

## 0 to 1 over a strike's warning.
func ready(m: Dictionary) -> float:
	var span := WARN if m.kind == &"lanes" else warn
	return clampf(1.0 - (m.land - beat) / span, 0.0, 1.0)

func threatened(foot: Vector2, ahead: float, margin: float = 26.0) -> bool:
	for m in marks:
		if m.kind == &"sky" or beat > m.land + LIVE or m.land > beat + ahead or (m.kind == &"chain" and beat < m.land - CHAIN_LOCK):
			continue
		if touches(m, foot, margin):
			return true
	return false

## The nearest safe floor, leaning toward the teacher; for the demo and the tests.
func refuge(from: Vector2, boss: Vector2) -> Vector2:
	var home := boss + Vector2(0, 170)
	var best := from
	var cost := INF
	for ahead: float in [2.1, 1.1]:
		for x in range(180, 1760, 44):
			for y in range(260, 960, 40):
				var p := Vector2(x, y)
				var c := 0.6 * p.distance_to(from) + p.distance_to(home)
				if c < cost and p.distance_to(boss) > 110.0 and not threatened(p, ahead):
					cost = c
					best = p
		if cost < INF:
			break
	return best
