extends RefCounted
## The night computer lab, built from primitives and drawn in oblique 3/4 projection so it
## reads like a hand-drawn pixel room (Sephiria-style) while keeping real light.
## Geometry is modelled in room space (meters; px() converts 2D world pixels) and every node
## is placed through SHEAR, see stage_25d.gd.
## Fight floor: x 158..1762, y 244..960. Boss starts at (960, 344), student at (960, 828).

const FLOOR_SHADER := preload("res://scenes/stage25d/floor.gdshader")
const ROOM_SHADER := preload("res://scenes/stage25d/room.gdshader")
const AI_LIGHT := Color(0.9, 0.93, 0.98)

const WALL := Color("2b3550")
const WALL_DARK := Color("1d2438")
const TRIM := Color("44527a")
const DESK := Color("767d92")
const DESK_EDGE := Color("4a5068")
const BEZEL := Color("10121b")
const CHAIR := Color("26357a")
const SCREEN := Color("49d8ff")
const MOON := Color("9db8ff")
const RED := Color("ff2448")
const MOON_HAZE := 4.0
const BACK_Y := 226.0
const WALL_H := 3.6
## Side walls (room x), well outside the fight floor (x -8.02..8.02).
const ROOM_HALF := 13.9
## Render layer of the corridor (hall.gd), which the moon and the lights of the lab leave alone.
const CORRIDOR_LAYER := 2
const View := preload("res://scenes/stage25d/view_25d.gd")
const SHEAR := View.SHEAR

static func px(x: float, y: float, h: float = 0.0) -> Vector3:
	return Vector3((x - 960.0) * View.S, h, (y - 600.0) * View.S * View.DEPTH)

## Place a node at a room-space point with an optional room-space rotation, drawn sheared.
static func place(node: Node3D, pos: Vector3, rot := Basis.IDENTITY) -> void:
	node.transform = Transform3D(SHEAR * rot, SHEAR * pos)

## Toon surface that turns into its phase-2 color as the AI wipe passes over it.
static func mat(color: Color, rough: float = 0.8, ai: Color = Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ROOM_SHADER
	if ai.a == 0.0:
		ai = color.lerp(AI_LIGHT, 0.82 if color.get_luminance() > 0.08 else 0.3)
	m.set_shader_parameter("night_color", color)
	m.set_shader_parameter("ai_color", ai)
	m.set_shader_parameter("roughness", rough)
	return m

## Glowing surface; with a texture it is a screen that shows the picture as is. Box faces use
## a third by a half of the UVs, so box_uv stretches the picture over one face.
static func glow_mat(color: Color, energy: float, tex: Texture2D = null, box_uv: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if tex:
		# Screens show their picture as is: unshaded, so room light and fog never wash them.
		m.emission_enabled = false
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color.WHITE
		m.albedo_texture = tex
		if box_uv:
			m.uv1_scale = Vector3(3.0, 2.0, 1.0)
		m.disable_fog = true
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material, shadow: bool = true, rot := Basis.IDENTITY) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = material
	place(m, pos, rot)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func omni(parent: Node, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = SHEAR * pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 0.08
	parent.add_child(l)
	return l

static func code_texture(w: int, h: int, seed_value: int, ink: Color, paper: Color, step: int = 2) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(paper)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var y := 2
	while y < h - 2:
		var x := 2 + rng.randi_range(0, 3) * 2
		var end := rng.randi_range(w / 3, w - 3)
		while x < end:
			var word := rng.randi_range(2, 6)
			var tone := ink if rng.randf() > 0.15 else Color("ff6b8b")
			for i in word:
				if x + i < w - 2:
					img.set_pixel(x + i, y, tone)
			x += word + 1
		y += step
	return ImageTexture.create_from_image(img)

static func sky_texture() -> ImageTexture:
	var w := 64
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in h:
		var t := float(y) / h
		var c := Color("0b1236").lerp(Color("33458a"), t * t)
		for x in w:
			img.set_pixel(x, y, c)
	var x := 0
	while x < w:
		var bw := rng.randi_range(4, 9)
		var bh := rng.randi_range(8, 20)
		for yy in range(h - bh, h):
			for xx in range(x, mini(x + bw, w)):
				var lit := (yy % 3 == 1) and (xx % 2 == 0) and rng.randf() < 0.4
				img.set_pixel(xx, yy, Color("ffd27a") if lit else Color("080b1c"))
		x += bw + rng.randi_range(0, 2)
	for i in 18:
		img.set_pixel(rng.randi_range(0, w - 1), rng.randi_range(0, h / 3), Color(0.85, 0.9, 1.0))
	return ImageTexture.create_from_image(img)

static func day_sky_texture() -> ImageTexture:
	var w := 64
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in h:
		var c := Color("bfe3ff").lerp(Color("eef8ff"), float(y) / h)
		for x in w:
			img.set_pixel(x, y, c)
	var x := 0
	while x < w:
		var bw := rng.randi_range(4, 9)
		var bh := rng.randi_range(8, 20)
		for yy in range(h - bh, h):
			for xx in range(x, mini(x + bw, w)):
				var glass := (yy % 3 == 1) and (xx % 2 == 0)
				img.set_pixel(xx, yy, Color("9fc4e6") if glass else Color("7f9fc4"))
		x += bw + rng.randi_range(0, 2)
	return ImageTexture.create_from_image(img)

## Phase-2 lab screen: the system's </> sigil, red on white.
static func sigil_texture() -> ImageTexture:
	var w := 96
	var h := 46
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("f2f6fb"))
	var red := Color("ff2a55")
	var c := Vector2(48, 23)
	for y in h:
		for x in w:
			var d := (Vector2(x, y) - c) * Vector2(1.0, 1.9)
			var r := d.length()
			if absf(r - 40.0) < 1.2 or absf(r - 34.0) < 0.7:
				img.set_pixel(x, y, red)
	for i in 9:
		img.set_pixel(36 - i, 23 - i, red)
		img.set_pixel(36 - i, 23 + i, red)
		img.set_pixel(60 + i, 23 - i, red)
		img.set_pixel(60 + i, 23 + i, red)
		img.set_pixel(36 - i, 24 - i, red)
		img.set_pixel(36 - i, 24 + i, red)
		img.set_pixel(60 + i, 24 - i, red)
		img.set_pixel(60 + i, 24 + i, red)
	for i in 22:
		img.set_pixel(52 - i / 3, 12 + i, red)
		img.set_pixel(53 - i / 3, 12 + i, red)
	for y in range(4, 42, 4):
		for x in [3, 4, 5, 6, 89, 90, 91, 92]:
			img.set_pixel(x, y, Color("8fd8ff"))
	return ImageTexture.create_from_image(img)

static func build(view: SubViewport) -> Dictionary:
	var root := Node3D.new()
	root.name = "Classroom"
	view.add_child(root)
	# What stands where the corridor and the print room are: only there during the fight.
	var outside := Node3D.new()
	root.add_child(outside)
	var refs := {"root": root, "outside": outside, "monitors": [], "monitor_lights": [], "leds": []}
	_environment(root, refs)
	_floor(root, refs)
	_back_wall(root, refs)
	for side in [-1, 1]:
		_side(root, refs, side)
	_dust(root)
	for l: Light3D in root.find_children("*", "Light3D", true, false):
		l.light_cull_mask = 0xFFFFF & ~CORRIDOR_LAYER
	return refs

static func _environment(root: Node3D, refs: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05060d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("1c2547")
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(4, 0.3)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color("5d6a96")
	env.volumetric_fog_anisotropy = 0.5
	env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.15
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	refs["env"] = env
	# Moonlight through the back windows, falling toward the camera.
	var moon := DirectionalLight3D.new()
	moon.light_color = MOON
	moon.light_energy = 2.4
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = MOON_HAZE
	moon.directional_shadow_max_distance = 40.0
	root.add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, SHEAR * Vector3(0.22, -0.62, 0.75), Vector3.UP)
	refs["moon"] = moon
	# Shadow-only ceiling from the back wall forward so the moon enters only through the windows.
	var back := px(0, BACK_Y).z
	var lid := box(root, Vector3(ROOM_HALF * 2.0 + 2.0, 0.2, 40.0 - back), Vector3(0.0, WALL_H + 0.1, (back + 40.0) * 0.5), mat(WALL_DARK))
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

static func _floor(root: Node3D, refs: Dictionary) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(ROOM_HALF * 2.0 + 2.0, 40.0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = plane
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = FLOOR_SHADER
	floor_mat.set_shader_parameter("floor_squash", View.FLOOR)
	# The fight floor (player bounds plus a margin) gets its own mat and edge.
	var a := px(130, 236)
	var b := px(1790, 988)
	floor_mat.set_shader_parameter("arena_min", Vector2(a.x, a.z))
	floor_mat.set_shader_parameter("arena_max", Vector2(b.x, b.z))
	floor_mesh.material_override = floor_mat
	floor_mesh.position = px(960, 600)
	root.add_child(floor_mesh)
	refs["floor_mat"] = floor_mat
	refs["floor"] = floor_mesh

static func _back_wall(root: Node3D, refs: Dictionary) -> void:
	var z := px(0, BACK_Y).z
	var wall := mat(WALL)
	var t := 0.3
	var zc := z - t * 0.5
	var span := ROOM_HALF * 2.0 + 0.6
	# Three tall windows each side of the lab screen.
	var openings := []
	for side in [-1, 1]:
		for k in 3:
			var inner := 2.7 + k * 3.55
			openings.append([minf(side * inner, side * (inner + 2.85)), maxf(side * inner, side * (inner + 2.85))])
	openings.sort_custom(func(l, r): return l[0] < r[0])
	var sill := 0.95
	var head := 2.6
	box(root, Vector3(span, sill, t), Vector3(0, sill * 0.5, zc), wall)
	box(root, Vector3(span, WALL_H - head, t), Vector3(0, (head + WALL_H) * 0.5, zc), wall)
	var cuts := [-span * 0.5]
	for o in openings:
		cuts.append(o[0])
		cuts.append(o[1])
	cuts.append(span * 0.5)
	for i in range(0, cuts.size(), 2):
		var l: float = cuts[i]
		var r: float = cuts[i + 1]
		box(root, Vector3(r - l, head - sill, t), Vector3((l + r) * 0.5, (sill + head) * 0.5, zc), wall)
	# Wainscot, a lit edge line and a cornice, like the trim in pixel rooms.
	box(root, Vector3(span, 0.7, 0.04), Vector3(0, 0.35, z + 0.02), mat(WALL_DARK))
	box(root, Vector3(span, 0.05, 0.07), Vector3(0, 0.71, z + 0.03), mat(TRIM, 0.4))
	box(root, Vector3(span, 0.08, 0.1), Vector3(0, WALL_H - 0.06, z + 0.04), mat(TRIM, 0.5))
	var frame := mat(Color("8e9ab4"), 0.5)
	var slat := mat(Color("c3cde0"), 0.6)
	for o in openings:
		var l: float = o[0]
		var r: float = o[1]
		var cx := (l + r) * 0.5
		var w := r - l
		box(root, Vector3(w + 0.1, 0.08, 0.16), Vector3(cx, sill, z), frame)
		box(root, Vector3(w + 0.1, 0.08, 0.16), Vector3(cx, head, z), frame)
		for k in 3:
			box(root, Vector3(0.07, head - sill, 0.12), Vector3(l + w * k / 2.0, (sill + head) * 0.5, z), frame)
		# Blinds half down: the top part of each window is slats, the bottom shows the night.
		for k in 7:
			box(root, Vector3(w, 0.06, 0.08), Vector3(cx, head - 0.1 - k * 0.12, z - 0.12), slat, true, Basis.from_euler(Vector3(deg_to_rad(35.0), 0.0, 0.0)))
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(span, 6.0)
	sky.mesh = q
	sky.material_override = glow_mat(Color.WHITE, 0.8, sky_texture(), false)
	refs["sky"] = sky
	refs["sky_night"] = sky.material_override.albedo_texture
	refs["sky_day"] = day_sky_texture()
	# The view runs 45 degrees down through the windows, so the sky card stands close behind.
	place(sky, Vector3(0, 1.0, z - 0.6))
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sky)
	# The lab screen: the brightest thing in phase 1, back-lighting the teacher.
	var tex := code_texture(96, 46, 3, Color("4cc9e8"), Color("040a12"), 3)
	box(root, Vector3(3.5, 1.62, 0.08), Vector3(0, 1.62, z + 0.03), mat(BEZEL, 0.4))
	var screen := box(root, Vector3(3.3, 1.44, 0.02), Vector3(0, 1.62, z + 0.08), glow_mat(SCREEN, 0.7, tex), false)
	refs["big_screen"] = screen
	refs["screen_night"] = tex
	refs["screen_ai"] = sigil_texture()
	var spot := SpotLight3D.new()
	spot.light_color = Color("6fe0ff")
	spot.light_energy = 6.0
	spot.spot_range = 10.0
	spot.spot_angle = 55.0
	spot.spot_attenuation = 1.3
	spot.light_volumetric_fog_energy = 0.12
	root.add_child(spot)
	spot.look_at_from_position(SHEAR * Vector3(0, 1.6, z + 0.4), SHEAR * px(960, 560), Vector3.UP)
	refs["big_screen_light"] = spot
	# Clock above the screen, a server rack in the right corner with blinking LEDs.
	var disc := CylinderMesh.new()
	disc.top_radius = 0.24
	disc.bottom_radius = 0.24
	disc.height = 0.05
	var clock := MeshInstance3D.new()
	clock.mesh = disc
	clock.material_override = mat(Color("dfe4ec"), 0.4)
	place(clock, Vector3(0.0, 2.95, z + 0.04), Basis.from_euler(Vector3(PI * 0.5, 0.0, 0.0)))
	root.add_child(clock)
	box(root, Vector3(0.05, 0.16, 0.02), Vector3(0.0, 3.0, z + 0.08), mat(BEZEL))
	box(root, Vector3(0.12, 0.04, 0.02), Vector3(0.05, 2.95, z + 0.08), mat(BEZEL))
	var rack_x := ROOM_HALF - 0.6
	box(root, Vector3(0.9, 2.1, 0.7), Vector3(rack_x, 1.05, z + 0.4), mat(Color("141826"), 0.5))
	for i in 12:
		var led := box(root, Vector3(0.08, 0.04, 0.02), Vector3(rack_x - 0.25 + (i % 3) * 0.13, 0.4 + int(i / 3) * 0.4, z + 0.76), glow_mat(Color("3dff9e") if i % 5 else RED, 3.2), false)
		refs["leds"].append(led)
	# A cabinet with a printer in the left corner.
	box(root, Vector3(1.6, 0.9, 0.6), Vector3(-ROOM_HALF + 1.0, 0.45, z + 0.35), mat(Color("5b6378"), 0.6))
	box(root, Vector3(0.7, 0.3, 0.5), Vector3(-ROOM_HALF + 0.8, 1.05, z + 0.35), mat(Color("c7ccd6"), 0.5))

## Rows of double desks outside the fight floor. Students face the lab screen, so the
## monitors face the camera and the chairs stand on our side of the desks.
static func _side(root: Node3D, refs: Dictionary, side: int) -> void:
	var wall_x := side * ROOM_HALF
	# Side walls run past the bottom of the screen; their tops read as the thick dark band
	# that frames pixel-art rooms.
	var back := px(0, BACK_Y).z
	box(refs["outside"], Vector3(0.3, WALL_H, 40.0 - back), Vector3(wall_x, WALL_H * 0.5, (back + 40.0) * 0.5), mat(WALL_DARK))
	var desk_top := mat(DESK, 0.6)
	var desk_side := mat(DESK_EDGE)
	var panel := mat(Color("39405a"), 0.7)
	var bezel := mat(BEZEL, 0.4)
	var chair_mat := mat(CHAIR, 0.6)
	var pole := mat(Color("1c1f2a"))
	var keys := mat(Color("2a2f3c"), 0.5)
	var columns := [9.45, 12.4]
	if side < 0:
		_door(refs["outside"], wall_x)
	for col in columns.size():
		for row in 5:
			if side < 0 and col == 1 and row in [1, 2]:
				continue # the way in
			var cx: float = side * columns[col]
			var spot: Node3D = root if row < 4 else refs["outside"]
			var z := px(0, 350.0 + row * 195.0).z
			box(spot, Vector3(2.3, 0.06, 0.78), Vector3(cx, 0.74, z), desk_top)
			box(spot, Vector3(2.3, 0.6, 0.03), Vector3(cx, 0.41, z + 0.37), panel)
			box(spot, Vector3(0.05, 0.72, 0.74), Vector3(cx - 1.12, 0.36, z), desk_side)
			box(spot, Vector3(0.05, 0.72, 0.74), Vector3(cx + 1.12, 0.36, z), desk_side)
			for seat in 2:
				var sx := cx + (seat - 0.5) * 1.14
				var m := Vector3(sx, 1.13, z - 0.2)
				box(spot, Vector3(0.68, 0.48, 0.05), m, bezel)
				box(spot, Vector3(0.1, 0.16, 0.06), Vector3(sx, 0.85, z - 0.22), bezel)
				box(spot, Vector3(0.3, 0.02, 0.2), Vector3(sx, 0.775, z - 0.22), bezel)
				var tex := code_texture(22, 14, row * 7 + col * 31 + seat * 3 + side * 50, Color("7fe8ff"), Color("061826"))
				var screen := box(spot, Vector3(0.6, 0.4, 0.01), m + Vector3(0, 0.01, 0.03), glow_mat(SCREEN, 0.85, tex), false)
				refs["monitors"].append(screen)
				box(spot, Vector3(0.48, 0.025, 0.16), Vector3(sx, 0.78, z + 0.13), keys)
				var chair := Vector3(sx, 0.0, z + 0.7)
				box(spot, Vector3(0.08, 0.44, 0.08), chair + Vector3(0, 0.22, 0), pole)
				box(spot, Vector3(0.5, 0.07, 0.48), chair + Vector3(0, 0.47, 0), chair_mat)
				box(spot, Vector3(0.48, 0.52, 0.07), chair + Vector3(0, 0.8, 0.22), chair_mat)
			if row % 2 == 0:
				refs["monitor_lights"].append(omni(spot, Vector3(cx, 1.2, z + 0.5), Color("4fcfff"), 1.2, 3.0))
			if (row == 1 and col == 0 and side < 0) or (row == 3 and col == 1 and side > 0):
				# A warm desk lamp left on: the complementary pool against the blue night.
				var lx := cx + side * -0.0 + (0.95 if side < 0 else -0.95)
				box(spot, Vector3(0.05, 0.36, 0.05), Vector3(lx, 0.95, z - 0.1), mat(Color("2b2b33")))
				box(spot, Vector3(0.24, 0.1, 0.2), Vector3(lx, 1.12, z - 0.04), mat(Color("c9a05a"), 0.4))
				box(spot, Vector3(0.18, 0.02, 0.14), Vector3(lx, 1.06, z - 0.04), glow_mat(Color("ffc87a"), 4.0), false)
				var lamp := omni(spot, Vector3(lx, 0.95, z + 0.2), Color("ffb36b"), 2.4, 3.8)
				lamp.shadow_enabled = true
				refs["lamps"] = refs.get("lamps", []) + [lamp]

## The double door from the corridor (hall.gd), its far leaf open into the room.
static func _door(root: Node3D, wall_x: float) -> void:
	var far := px(0, BACK_Y).z + 3.3
	var near := far + 2.4
	var frame := mat(Color("8296dc"), 0.6)
	var x := wall_x + 0.2
	for z: float in [far - 0.17, near + 0.17]:
		box(root, Vector3(0.24, 2.74, 0.34), Vector3(x, 1.37, z), frame)
	box(root, Vector3(0.24, 0.34, near - far), Vector3(x, 2.57, (near + far) * 0.5), frame)
	box(root, Vector3(1.15, 2.2, 0.07), Vector3(x + 0.7, 1.1, far + 0.05), mat(Color("e0cda0")))
	box(root, Vector3(0.7, 0.82, 0.02), Vector3(x + 0.7, 1.36, far + 0.1), mat(Color("24344e"), 0.3))
	box(root, Vector3(0.1, 0.1, 0.06), Vector3(x + 1.18, 0.82, far + 0.12), mat(Color("f0f4fa"), 0.4))

static func _dust(root: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.amount = 220
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-15, -6, -12), Vector3(30, 14, 24))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(13.5, 1.6, 7.5)
	pm.direction = Vector3(0.3, 0.2, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.1
	pm.gravity = Vector3(0.0, 0.01, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.85, 1.0, 0.5)
	q.material = m
	p.draw_pass_1 = q
	place(p, px(960, 600, 1.6))
	root.add_child(p)

## Puts the room behind its door in the corridor (at: where, in render space) or back in place.
static func stand_at(refs: Dictionary, at: Vector3, in_corridor: bool) -> void:
	var root: Node3D = refs["root"]
	# A hair below the corridor's floor, which wins where both lie.
	root.position = at - Vector3(0.0, 0.03, 0.0) if in_corridor else Vector3.ZERO
	(refs["outside"] as Node3D).visible = not in_corridor
	(refs["moon"] as DirectionalLight3D).light_volumetric_fog_energy = MOON_HAZE
	(refs["floor_mat"] as ShaderMaterial).set_shader_parameter("origin", Vector2(root.position.x, root.position.z))
	var ground: MeshInstance3D = refs["floor"]
	var near := px(0, 1050).z
	ground.scale = Vector3((ROOM_HALF * 2.0 - 0.2) / (ROOM_HALF * 2.0 + 2.0), 1.0, (near + 20.0) / 40.0) if in_corridor else Vector3.ONE
	ground.position.z = (near - 20.0) * 0.5 if in_corridor else 0.0

## Per-frame lighting cues from the fight.
static func animate(refs: Dictionary, _arena: Node, time: float, _delta: float) -> void:
	var leds: Array = refs["leds"]
	for i in leds.size():
		var led: MeshInstance3D = leds[i]
		led.visible = fmod(time * (1.3 + i * 0.37), 1.0) > 0.25
	# "dim" is raised by the effects director before big attacks: the room holds its breath.
	var keep := 1.0 - float(refs.get("dim", 0.0))
	# "boot" is the opening clock: the lab starts dark and the monitors wake row by row.
	var boot := float(refs.get("boot", -1.0))
	var monitors: Array = refs["monitors"]
	for i in monitors.size():
		var screen: MeshInstance3D = monitors[i]
		var start := 0.62 + (i % 10) * 0.07 + (0.03 if (i / 10) % 2 == 1 else 0.0)
		var on := boot < 0.0 or boot > start
		if on and boot >= 0.0 and boot < start + 0.14:
			on = fmod(boot * 37.0, 1.0) > 0.45
		screen.visible = on
	var big: MeshInstance3D = refs["big_screen"]
	big.visible = boot < 0.0 or boot > 0.7 or (boot > 0.45 and fmod(boot * 30.0, 1.0) > 0.5)
	var power := 1.0 if boot < 0.0 else smoothstep(0.6, 1.2, boot)
	keep *= 0.35 + 0.65 * power
	# "ai" is the phase-2 reveal: daylight, a white room and the system's sigil on screen.
	var ai := float(refs.get("ai", 0.0))
	var day := ai > 0.5
	var sky: MeshInstance3D = refs["sky"]
	var sky_mat: StandardMaterial3D = sky.material_override
	sky_mat.albedo_texture = refs["sky_day"] if day else refs["sky_night"]
	var big_mat: StandardMaterial3D = big.material_override
	big_mat.albedo_texture = refs["screen_ai"] if day else refs["screen_night"]
	var floor_mat: ShaderMaterial = refs["floor_mat"]
	floor_mat.set_shader_parameter("time_s", time)
	var screen_light: SpotLight3D = refs["big_screen_light"]
	screen_light.light_color = Color("6fe0ff").lerp(Color("ff6f8e"), ai)
	screen_light.light_energy = (6.0 + sin(time * 3.1) * 0.3 + (1.0 if fmod(time, 4.7) < 0.06 else 0.0)) * (0.25 + 0.75 * keep) * (1.0 if big.visible else 0.0) * lerpf(1.0, 0.3, ai)
	var env: Environment = refs["env"]
	env.ambient_light_color = Color("1c2547").lerp(Color("b9cbe8"), ai)
	env.ambient_light_energy = lerpf(0.34, 0.95, ai) * (0.45 + 0.55 * keep)
	env.volumetric_fog_density = lerpf(0.006, 0.0012, ai)
	env.volumetric_fog_albedo = Color("5d6a96").lerp(Color("dfe8ff"), ai)
	env.background_color = Color("05060d").lerp(Color("cfdcf0"), ai)
	var moon: DirectionalLight3D = refs["moon"]
	moon.light_color = MOON.lerp(Color("fff6ee"), ai)
	moon.light_energy = lerpf(2.4, 2.0, ai) * (0.5 + 0.5 * keep)
	for l: OmniLight3D in refs["monitor_lights"]:
		l.light_energy = 1.1 * (0.35 + 0.65 * keep) * power * (1.0 - 0.6 * ai)
	for l: OmniLight3D in refs.get("lamps", []):
		l.light_energy = 2.2 * (0.5 + 0.5 * keep) * (1.0 - ai)
