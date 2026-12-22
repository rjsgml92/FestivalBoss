class_name Story
extends RefCounted
## Every story line in one place, so the club can reword them without touching the fight.
## The story: three years ago the student nearly deleted a first, broken program. The
## teacher kept it. Tonight that code is the exam. All fictional.
const NARRATOR := &"나"
const TEACHER := &"정보실의 절대자"

## Before the first fight: [second, speaker, line]. Enter or a click skips it.
const PROLOGUE := [
	[0.3, NARRATOR, "3년 전, 정보실 첫 수업."],
	[1.9, NARRATOR, "내 첫 코드는 오류투성이였다."],
	[3.5, NARRATOR, "지우려던 내 손을, 선생님이 막았다."],
	[5.5, TEACHER, "지우지 마라. 언젠가 네가 고칠 거다."],
	[7.7, NARRATOR, "그리고 오늘 밤, 그 코드가 시험 문제로 나왔다."],
]
const PROLOGUE_TIME := 10.2

## Said during the fight, once a round each. The fight never waits for them.
const BARKS := {
	&"parry": "그걸 받아쳐? 제법인데.",
	&"fix": "그래, 그 줄. 3년 전에 네가 막혔던 곳이다.",
	&"half": "손놀림이 달라졌구나.",
	&"override": "이 공간 전부가, 네가 짠 그 코드다.",
	&"ai_half": "오류가 줄고 있군. 계속해 봐.",
	&"hurt": "지우지 마라. 끝까지 고쳐!",
	&"clock": "종 치기 전에 끝내 봐라.",
	&"last_stand": "이게 마지막 문제다. 전부 받아 봐라!",
}
const BARK_TIME := 2.4

## After the last blow: [second on the ending clock, line].
const CONSOLE := "> first_code.py    실행 성공    ·    오류 0개"
const VICTORY := [
	[4.4, "…드디어 돌아가는구나."],
	[6.3, "3년 전 네가 지우려던 코드다. 네 손으로 끝냈어."],
	[8.9, "더 가르칠 게 없다. …합격이다."],
]
const DEFEAT := "지우지 마라. 다시 고치면 된다."
