extends SceneTree
## Verifies our full-size RGBA cels. This is a source check, not a general .aseprite importer.
var failed := false

func _initialize() -> void:
	for spec in [["instructor", 64, 8, 5], ["student", 40, 8, 3], ["terminal", 36, 1, 1],
			["after_hours", 640, 1, 5], ["ai_chamber", 640, 1, 5],
			["duelist",48,14,4], ["prism_edge",64,1,3]]:
		if not verify(spec[0], spec[1], spec[2], spec[3]):
			printerr("Mismatch in ", spec[0])
			failed = true
	quit(int(failed))

func verify(asset: String, cell_width: int, columns: int, layers: int) -> bool:
	var base := "res://assets/sprites/" + asset
	var src := FileAccess.open(base + ".aseprite", FileAccess.READ)
	if not src or src.get_32() != src.get_length() or src.get_16() != 0xa5e0:
		return false
	var frames := src.get_16()
	var w := src.get_16()
	var h := src.get_16()
	if w != cell_width or src.get_16() != 32:
		return false
	var png := Image.new()
	if png.load_png_from_buffer(FileAccess.get_file_as_bytes(base + ".png")) != OK:
		return false
	if png.get_width() != columns*w or png.get_height()*columns != frames*h:
		return false
	src.seek(128)
	var layer_count := 0
	for f in frames:
		var sheet_cell := png.get_region(Rect2i(f % columns * w, (f / columns) * h, w, h))
		var composited := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
		var cel_count := 0
		var next := src.get_position() + src.get_32()
		if src.get_16() != 0xf1fa:
			return false
		var chunks := src.get_16()
		src.seek(src.get_position() + 8)
		for i in chunks:
			var end := src.get_position() + src.get_32()
			match src.get_16():
				0x2004:
					layer_count += 1
				0x2005:
					if src.get_16() != cel_count or src.get_32() != 0 or src.get_8() != 255 or src.get_16() != 2:
						return false
					src.seek(src.get_position() + 7)
					if src.get_16() != w or src.get_16() != h:
						return false
					var bytes := src.get_buffer(end - src.get_position()).decompress(w*h*4, FileAccess.COMPRESSION_DEFLATE)
					var cel := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
					composited.blend_rect(cel, Rect2i(0, 0, w, h), Vector2i.ZERO)
					cel_count += 1
			src.seek(end)
		if layer_count != layers or cel_count != layers or src.get_position() != next:
			return false
		if composited.get_data() != sheet_cell.get_data():
			return false
	print("MATCH ", asset, "  ", w, "x", h, "  layers=", layers, " frames=", frames)
	return true
