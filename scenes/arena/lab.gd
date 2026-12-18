extends Node2D

const INK := Color("10162b")


func box(x: int, y: int, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(x, y, width, height), color)


func monitor(x: int, y: int, warm: bool) -> void:
	var glow := Color("ffac65") if warm else Color("6de5ea")
	box(x - 19, y + 4, 38, 34, INK)
	box(x - 18, y + 5, 36, 20, Color("626382"))
	box(x - 18, y + 25, 36, 9, Color("342f54"))
	box(x - 5, y + 10, 10, 6, INK)
	box(x - 14, y - 5, 28, 18, INK)
	box(x - 12, y - 3, 24, 13, Color("1e3454"))
	box(x - 12, y - 3, 24, 1, glow)
	for i in 3:
		box(x - 10 + (i % 2) * 2, y + i * 3, 12 - i * 2, 1, glow)
	box(x + 8, y + 11, 3, 1, glow)
	box(x - 11, y + 17, 20, 6, INK)
	for i in 6:
		box(x - 10 + i * 3, y + 18, 2, 3, Color("9192ab"))
	box(x + 12, y + 17, 3, 5, Color("c3cadc"))
	box(x - 8, y + 26, 16, 2, Color("736e8b"))


func _draw() -> void:
	box(0, 0, 640, 360, INK)
	# Back wall, chalkboard and two rows of computer desks.
	box(0, 36, 640, 56, Color("414868"))
	for x in range(0, 640, 32):
		box(x, 36, 1, 56, Color("343755"))
	box(0, 77, 640, 15, Color("292d4b"))
	box(0, 78, 640, 2, Color("626787"))
	box(0, 91, 640, 6, INK)
	box(213, 39, 214, 50, INK)
	box(216, 41, 208, 45, Color("916153"))
	box(219, 44, 202, 38, Color("1e4550"))
	box(219, 44, 202, 4, Color("193847"))
	box(214, 83, 212, 2, Color("e2a572"))
	box(369, 79, 17, 3, Color("fed890"))
	box(244, 80, 9, 2, Color("e3f2ce"))
	var chalk := Color("89b5ad")
	for x in [237, 403]:
		var sign_x := 1 if x < 320 else -1
		draw_polyline(PackedVector2Array([Vector2(x + 7 * sign_x, 53), Vector2(x, 62), Vector2(x + 7 * sign_x, 71)]), chalk, 2)
	for x in [70, 450]:
		box(x, 38, 119, 37, INK)
		for i in 3:
			var px: int = x + 3 + i * 39
			box(px, 39, 35, 32, Color("3b588f"))
			box(px, 39, 35, 15, Color("324374"))
			box(px + 5 + 6 * i, 45, 2, 2, Color("c4d6ff"))
			for k in 4:
				var height := 3 + (k * 5 + i * 3) % 12
				box(px + k * 9, 71 - height, 8, height, Color("202d53"))
				box(px + k * 9 + 3, 72 - height, 2, 2, Color("ffc174"))
		box(x - 3, 72, 125, 3, Color("7e84a4"))
	for x in [29, 611]:
		box(x - 14, 39, 28, 40, Color("202741"))
		box(x - 8, 46, 16, 22, Color("faaa61"))
		box(x - 6, 47, 12, 19, Color("ffebaa"))
		for y in [50, 63]:
			box(x - 9, y, 18, 2, Color("a76456"))
	for y in range(97, 324, 24):
		for x in range(0, 640, 32):
			box(x, y, 32, 24, Color("212946"))
			box(x, y, 31, 23, Color("344061") if (x / 32 + (y - 97) / 24) % 2 else Color("313c5c"))
			box(x, y, 31, 1, Color("3a4768"))
	for x in [54, 585]:
		box(x, 101, 1, 216, Color("65779a"))
	for y in [101, 316]:
		box(54, y, 532, 1, Color("65779a"))
		for x in [54, 570]:
			box(x, y, 16, 2, Color("e7b978"))
	for side in [0, 590]:
		box(side, 97, 50, 226, Color("1d2440"))
		for y in range(101, 320, 8):
			box(side + (45 if side == 0 else 3), y, 2, 4, Color("536384"))
		for i in 5:
			monitor(side + 25, 108 + i * 43, i == 2)
	for x in [92, 134, 176, 464, 506, 548]:
		monitor(x, 59, false)
