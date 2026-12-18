extends Node2D

var draw_callback: Callable = Callable()

func _draw() -> void:
	if draw_callback.is_valid():
		draw_callback.call(self)
