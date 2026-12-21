extends RefCounted
## The night computer lab, built from primitives so it can be tuned in code. Meters.
## Gameplay floor: x -8.0..8.0, z -4.45..4.5 (feet). Boss starts at z -3.2, student at z 2.85.

const FLOOR_SHADER := preload("res://scenes/stage25d/floor.gdshader")

const NAVY := Color("1b2233")
const WALL := Color("2a3449")
const WAINSCOT := Color("1c2435")
const DESK := Color("6d7383")
const BEZEL := Color("0d0f16")
const CHAIR := Color("1f2b52")
const SCREEN := Color("49d8ff")
const MOON := Color("8fb0ff")
const RED := Color("ff2448")

static func mat(color: Color, rough: float = 0.75, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	return m

static func glow_mat(color: Color, energy: float, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	if tex:
		m.emission_texture = tex
		m.emission = Color.WHITE
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m

static func box(parent: Node, size: Vector3, pos: Vector3, material: Material, shadow: bool = true) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = material
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

static func omni(parent: Node, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.6
	l.light_volumetric_fog_energy = 0.6
	parent.add_child(l)
	return l

static func code_texture(w: int, h: int, seed_value: int, ink: Color, paper: Color) -> ImageTexture:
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
			var tone := ink if rng.randf() > 0.18 else Color("ff6b8b")
			for i in word:
				if x + i < w - 2:
					img.set_pixel(x + i, y, tone)
			x += word + 1
		y += 2 if h < 24 else 3
	return ImageTexture.create_from_image(img)

static func sky_texture() -> ImageTexture:
	var w := 96
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in h:
		var t := float(y) / h
		var c := Color("0a1030").lerp(Color("2b3a7a"), t * t)
		for x in w:
			img.set_pixel(x, y, c)
	# Apartment blocks and lit windows on the horizon.
	var x := 0
	while x < w:
		var bw := rng.randi_range(5, 11)
		var bh := rng.randi_range(8, 22)
		for yy in range(h - bh, h):
			for xx in range(x, mini(x + bw, w)):
				var lit := (yy % 3 == 1) and (xx % 2 == 0) and rng.randf() < 0.35
				img.set_pixel(xx, yy, Color("ffd27a") if lit else Color("070a1a"))
		x += bw + rng.randi_range(0, 2)
	for i in 30:
		img.set_pixel(rng.randi_range(0, w - 1), rng.randi_range(0, h / 2), Color(0.8, 0.85, 1.0))
	return ImageTexture.create_from_image(img)

static func build(view: SubViewport) -> Dictionary:
	var root := Node3D.new()
	root.name = "Classroom"
	view.add_child(root)
	var refs := {"root": root, "monitors": [], "monitor_lights": [], "leds": []}
	_environment(root, refs)
	_floor_and_walls(root, refs)
	_front_wall(root, refs)
	_windows(root, refs)
	_right_wall(root, refs)
	for side in [-1, 1]:
		for i in 6:
			_workstation(root, refs, side, -4.55 + i * 1.72)
	_foreground(root)
	_dust(root)
	return refs

static func _environment(root: Node3D, refs: Dictionary) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("04050b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("1a2340")
	env.ambient_light_energy = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.7)
	env.set_glow_level(4, 0.45)
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0075
	env.volumetric_fog_albedo = Color("5d6a96")
	env.volumetric_fog_emission = Color("000000")
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 36.0
	env.ssr_enabled = true
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 2.0
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 1.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	refs["env"] = env
	var moon := DirectionalLight3D.new()
	moon.light_color = MOON
	moon.light_energy = 3.2
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = 5.0
	moon.directional_shadow_max_distance = 40.0
	root.add_child(moon)
	moon.look_at_from_position(Vector3.ZERO, Vector3(0.9, -0.4, -0.18), Vector3.UP)
	refs["moon"] = moon

static func _floor_and_walls(root: Node3D, refs: Dictionary) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(26.0, 20.0)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = plane
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = FLOOR_SHADER
	floor_mesh.material_override = floor_mat
	floor_mesh.position = Vector3(0.0, 0.0, 0.5)
	root.add_child(floor_mesh)
	refs["floor_mat"] = floor_mat
	# Back wall with a darker wainscot and a skirting line.
	box(root, Vector3(24.0, 3.8, 0.3), Vector3(0.0, 1.9, -6.55), mat(WALL, 0.9))
	box(root, Vector3(24.0, 1.05, 0.06), Vector3(0.0, 0.53, -6.38), mat(WAINSCOT, 0.8))
	box(root, Vector3(24.0, 0.05, 0.08), Vector3(0.0, 1.06, -6.37), mat(Color("3b4866"), 0.5))
	# Ceiling the camera never sees: it only casts shadow, so moonlight enters through windows.
	var lid := box(root, Vector3(24.5, 0.2, 15.5), Vector3(0.0, 3.85, 0.55), mat(NAVY))
	lid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

static func _front_wall(root: Node3D, refs: Dictionary) -> void:
	# The big lab screen behind the teacher: the brightest thing in phase 1, it back-lights him.
	var tex := code_texture(128, 60, 3, Color("3fb7d6"), Color("03080f"))
	box(root, Vector3(3.7, 2.0, 0.08), Vector3(0.0, 1.95, -6.36), mat(BEZEL, 0.4))
	var screen := box(root, Vector3(3.45, 1.76, 0.02), Vector3(0.0, 1.95, -6.31), glow_mat(SCREEN, 1.0, tex), false)
	refs["big_screen"] = screen
	var spot := SpotLight3D.new()
	spot.light_color = Color("6fe0ff")
	spot.light_energy = 9.0
	spot.spot_range = 16.0
	spot.spot_angle = 48.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = true
	spot.light_volumetric_fog_energy = 2.2
	root.add_child(spot)
	spot.look_at_from_position(Vector3(0.0, 2.3, -6.0), Vector3(0.0, 0.0, 1.5), Vector3.UP)
	refs["big_screen_light"] = spot
	for side in [-1, 1]:
		var board_tex := code_texture(64, 30, 11 + side, Color("4a5a7a"), Color("b9c3cf"))
		var board_mat := mat(Color("aeb8c6"), 0.35)
		board_mat.albedo_texture = board_tex
		board_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		box(root, Vector3(2.9, 1.45, 0.05), Vector3(side * 4.65, 1.85, -6.37), board_mat)
		box(root, Vector3(2.9, 0.06, 0.16), Vector3(side * 4.65, 1.1, -6.3), mat(Color("566075")))
	# Clock.
	var disc := CylinderMesh.new()
	disc.top_radius = 0.32
	disc.bottom_radius = 0.32
	disc.height = 0.06
	var clock := MeshInstance3D.new()
	clock.mesh = disc
	clock.material_override = mat(Color("d8dde6"), 0.4)
	clock.rotation_degrees = Vector3(90, 0, 0)
	clock.position = Vector3(7.9, 2.95, -6.36)
	root.add_child(clock)
	# Teacher desk and server rack in the corner.
	box(root, Vector3(2.8, 0.82, 0.9), Vector3(0.0, 0.41, -5.55), mat(Color("4b5162"), 0.6))
	box(root, Vector3(0.6, 0.38, 0.05), Vector3(-0.7, 1.05, -5.75), mat(BEZEL, 0.4))
	box(root, Vector3(1.1, 2.3, 0.9), Vector3(10.1, 1.15, -5.7), mat(Color("12151f"), 0.5, 0.4))
	for i in 9:
		var led := box(root, Vector3(0.07, 0.03, 0.02), Vector3(9.75 + (i % 3) * 0.12, 0.5 + i * 0.2, -5.24), glow_mat(Color("3dff9e") if i % 4 else RED, 3.0), false)
		refs["leds"].append(led)

static func _windows(root: Node3D, refs: Dictionary) -> void:
	var x := -11.7
	var wall := mat(WALL, 0.9)
	var z0 := -6.4
	var z1 := 7.5
	box(root, Vector3(0.3, 1.0, z1 - z0), Vector3(x, 0.5, (z0 + z1) * 0.5), wall)
	box(root, Vector3(0.3, 0.8, z1 - z0), Vector3(x, 3.4, (z0 + z1) * 0.5), wall)
	var windows := [-4.1, -0.6, 2.9]
	var cuts := [z0]
	for c in windows:
		cuts.append(c - 1.3)
		cuts.append(c + 1.3)
	cuts.append(z1)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		box(root, Vector3(0.3, 2.0, b - a), Vector3(x, 2.0, (a + b) * 0.5), wall)
	var frame := mat(Color("8c97ad"), 0.5, 0.3)
	var slat := mat(Color("b8c2d6"), 0.6)
	for c in windows:
		box(root, Vector3(0.12, 0.06, 2.6), Vector3(x + 0.12, 1.0, c), frame)
		box(root, Vector3(0.12, 0.06, 2.6), Vector3(x + 0.12, 3.0, c), frame)
		box(root, Vector3(0.12, 2.0, 0.06), Vector3(x + 0.12, 2.0, c), frame)
		# Half-open blinds: the gaps cut the moonlight into stripes on the floor.
		for k in 9:
			var s := box(root, Vector3(0.04, 0.07, 2.5), Vector3(x + 0.2, 2.94 - k * 0.11, c), slat)
			s.rotation_degrees = Vector3(0, 0, 38)
	var sky := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(22.0, 9.0)
	sky.mesh = q
	sky.material_override = glow_mat(Color.WHITE, 0.9, sky_texture())
	sky.rotation_degrees = Vector3(0, 90, 0)
	sky.position = Vector3(-17.5, 2.6, 0.5)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sky)

static func _right_wall(root: Node3D, refs: Dictionary) -> void:
	var x := 11.7
	box(root, Vector3(0.3, 3.8, 14.0), Vector3(x, 1.9, 0.55), mat(WALL, 0.9))
	box(root, Vector3(0.06, 1.05, 14.0), Vector3(x - 0.17, 0.53, 0.55), mat(WAINSCOT, 0.8))
	# Door to the corridor, light leaking through its window.
	box(root, Vector3(0.08, 2.2, 1.1), Vector3(x - 0.18, 1.1, 4.4), mat(Color("3a3046"), 0.6))
	box(root, Vector3(0.02, 0.5, 0.35), Vector3(x - 0.23, 1.6, 4.4), glow_mat(Color("ffc47a"), 2.0), false)
	omni(root, Vector3(x - 0.8, 1.4, 4.4), Color("ffb36b"), 0.9, 4.0)
	# Bulletin board with notices.
	var notes := Image.create(40, 20, false, Image.FORMAT_RGBA8)
	notes.fill(Color("5b4630"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 9:
		var nx := rng.randi_range(1, 33)
		var ny := rng.randi_range(1, 12)
		var tone: Color = [Color("e9e2cf"), Color("ffd6e0"), Color("cfe8ff"), Color("fff1a8")][i % 4]
		for yy in range(ny, ny + rng.randi_range(5, 7)):
			for xx in range(nx, nx + rng.randi_range(4, 6)):
				notes.set_pixel(mini(xx, 39), mini(yy, 19), tone)
	var board := mat(Color.WHITE, 0.8)
	board.albedo_texture = ImageTexture.create_from_image(notes)
	board.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var b := box(root, Vector3(0.05, 1.2, 2.4), Vector3(x - 0.18, 1.85, -2.0), board)
	b.rotation_degrees = Vector3(0, 0, 0)

static func _workstation(root: Node3D, refs: Dictionary, side: int, z: float) -> void:
	var x := side * 9.75
	box(root, Vector3(0.9, 0.05, 1.55), Vector3(x, 0.74, z), mat(DESK, 0.55))
	box(root, Vector3(0.8, 0.7, 0.04), Vector3(x + side * 0.05, 0.37, z - 0.74), mat(Color("3d4352")))
	box(root, Vector3(0.8, 0.7, 0.04), Vector3(x + side * 0.05, 0.37, z + 0.74), mat(Color("3d4352")))
	# Monitor on the wall side, screen facing the room.
	var mx := x + side * 0.28
	box(root, Vector3(0.07, 0.46, 0.68), Vector3(mx, 1.02, z), mat(BEZEL, 0.35))
	box(root, Vector3(0.12, 0.2, 0.08), Vector3(mx, 0.84, z), mat(BEZEL, 0.35))
	var tex := code_texture(24, 16, int(z * 10.0) + side * 100, Color("7fe8ff"), Color("061826"))
	var screen := box(root, Vector3(0.01, 0.4, 0.6), Vector3(mx - side * 0.04, 1.03, z), glow_mat(SCREEN, 2.4, tex), false)
	refs["monitors"].append(screen)
	box(root, Vector3(0.18, 0.02, 0.48), Vector3(x - side * 0.1, 0.775, z), mat(Color("2a2f3c"), 0.5))
	# Chair pushed in toward the room.
	var cx := x - side * 0.78
	box(root, Vector3(0.48, 0.07, 0.48), Vector3(cx, 0.48, z), mat(CHAIR, 0.6))
	box(root, Vector3(0.07, 0.55, 0.46), Vector3(cx - side * 0.23, 0.8, z), mat(CHAIR, 0.6))
	box(root, Vector3(0.05, 0.45, 0.05), Vector3(cx, 0.23, z), mat(Color("20232c"), 0.4, 0.6))
	if int(round(z * 10.0)) % 2 == 0:
		refs["monitor_lights"].append(omni(root, Vector3(mx - side * 0.6, 1.1, z), Color("4fcfff"), 1.4, 3.2))

static func _foreground(root: Node3D) -> void:
	# A row of desks between the camera and the fight frames the room and adds depth.
	for i in 7:
		var x := -9.0 + i * 3.0
		box(root, Vector3(2.6, 0.78, 0.8), Vector3(x, 0.39, 6.9), mat(Color("2b3040"), 0.7))
		box(root, Vector3(0.62, 0.44, 0.06), Vector3(x - 0.6, 1.0, 6.75), mat(BEZEL, 0.4))
		box(root, Vector3(0.62, 0.44, 0.06), Vector3(x + 0.6, 1.0, 6.75), mat(BEZEL, 0.4))

static func _dust(root: Node3D) -> void:
	var p := GPUParticles3D.new()
	p.amount = 160
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-13, -1, -8), Vector3(26, 6, 17))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(11.0, 1.6, 6.5)
	pm.direction = Vector3(0.3, 0.2, 0.0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.12
	pm.gravity = Vector3(0.0, 0.01, 0.0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_speed_random = 0.2
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.85, 1.0, 0.55)
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0.0, 1.7, 0.0)
	root.add_child(p)

## Per-frame lighting cues from the fight (reads the same values the old 2D shader used).
static func animate(refs: Dictionary, arena: Node, time: float, _delta: float) -> void:
	var leds: Array = refs["leds"]
	for i in leds.size():
		var led: MeshInstance3D = leds[i]
		led.visible = fmod(time * (1.3 + i * 0.37), 1.0) > 0.25
	var screen_light: SpotLight3D = refs["big_screen_light"]
	screen_light.light_energy = 9.0 + sin(time * 3.1) * 0.4 + (1.2 if fmod(time, 4.7) < 0.06 else 0.0)
