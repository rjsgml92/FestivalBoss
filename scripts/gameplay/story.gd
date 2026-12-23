class_name Story
extends RefCounted
## Every story line in one place, so the club can reword them without touching the fight.
## The story: three years ago the student nearly deleted a first, broken program. The teacher
## kept it. Tonight that code is the exam: its bugs run loose in the school, the sword is the
## student's debugger, and the teacher holds the last of them. All fictional.
const NARRATOR := &"나"
const TEACHER := &"정보실의 절대자"

## What the teacher is called until the title card names them.
const PLAIN_NAME := "정보 선생님"
const OVER_THE_SPEAKER := "정보 선생님 · 교내 방송"

## On the way to the lab (hall.gd says when): [speaker, line].
const WAY := [
	[TEACHER, "3년 전 네가 지우려던 코드, 기억하나."],
	[TEACHER, "내가 맡아 뒀다. 그게 오늘 시험이다."],
	[TEACHER, "코드를 켜자 버그가 복도로 나왔다."],
	[TEACHER, "그 칼이 수정 도구다. 베면 고쳐진다."],
	[NARRATOR, "그땐 못 고쳐서, 지우려고만 했다."],
	[TEACHER, "금색 표시가 뜨면, 맞서서 받아쳐라."],
	[TEACHER, "표시가 없으면, 빨간 길에서 피해라."],
]
## What a mended bug turns into: one working line.
const MENDED := ["print(\"안녕!\")", "오류 = 오류 - 1"]

## The teacher's entrance: [from, to, line] in seconds.
const ENTRANCE := [
	[1.3, 3.35, "네 코드의 남은 버그는 내가 쥐고 있다."],
	[3.35, 5.2, "나를 넘어라. 지우지 말고, 고쳐라."],
]

## Said during the fight, once a round each. The fight never waits for them.
const BARKS := {
	&"parry": "좋아. 오류는 그렇게 되돌리는 거다.",
	&"fix": "그 줄이다. 3년 전에 네가 막힌 곳.",
	&"half": "3년 전의 네가 아니구나.",
	&"override": "이게 네 코드의 전부다. 끝까지 봐라.",
	&"ai_half": "오류가 줄고 있다. 멈추지 마라.",
	&"hurt": "막히면 물러서서, 다시 봐라.",
	&"clock": "곧 종이 친다. 끝까지 고쳐라.",
	&"last_stand": "마지막 버그다. 나도 전력으로 가마.",
}
const BARK_TIME := 2.4

## When the bar is half gone and the whole program opens.
const DOMAIN := ["여기까진 잘 고쳤다.", "그럼, 코드 전체를 열겠다."]

## After the last blow: [second on the ending clock, line].
const CONSOLE := "> first_code.py    실행 성공    ·    오류 0개"
const VICTORY := [
	[3.8, "…돌아간다. 오류가 하나도 없구나."],
	[5.6, "지우지 않길 잘했지. 네가 고쳤다."],
	[7.4, "이제 맡아 둘 게 없구나. 합격이다."],
]
const DEFEAT := "코드는 남겨 두마. 다시 고치러 와라."
