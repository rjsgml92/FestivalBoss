class_name GameSession
extends Node

enum State {
	READY,
	PLAYING,
	VICTORY,
	DEFEAT,
}

signal state_changed(new_state: int, reason: String)
signal time_changed(remaining_seconds: float, max_seconds: float)

const ROUND_DURATION_SECONDS: float = 180.0

var state: int = State.READY
var remaining_time: float = ROUND_DURATION_SECONDS
var end_reason: String = ""

func reset(ready_only: bool = false) -> void:
	state = State.READY if ready_only else State.PLAYING
	remaining_time = ROUND_DURATION_SECONDS
	end_reason = ""
	time_changed.emit(remaining_time, ROUND_DURATION_SECONDS)
	state_changed.emit(state, end_reason)

func step(delta: float) -> void:
	if state != State.PLAYING:
		return
	remaining_time = maxf(0.0, remaining_time - delta)
	if remaining_time < 0.000001:
		remaining_time = 0.0
	time_changed.emit(remaining_time, ROUND_DURATION_SECONDS)
	if remaining_time == 0.0:
		finish_defeat("시간 초과 (180초)")

func finish_victory(reason: String = "보스 처치!") -> void:
	if state != State.PLAYING:
		return
	state = State.VICTORY
	end_reason = reason
	state_changed.emit(state, end_reason)

func finish_defeat(reason: String = "체력 소진") -> void:
	if state != State.PLAYING:
		return
	state = State.DEFEAT
	end_reason = reason
	state_changed.emit(state, end_reason)

func is_playing() -> bool:
	return state == State.PLAYING

func get_elapsed_time() -> float:
	return clampf(ROUND_DURATION_SECONDS - remaining_time, 0.0, ROUND_DURATION_SECONDS)
