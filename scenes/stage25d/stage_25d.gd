extends Node
## 2.5D presentation layer. The fight still runs in the 2D world (1920x1080 world pixels,
## feet as positions); this node shows it inside a lit 3D classroom rendered at pixel
## resolution. Gameplay code never reads anything from here except the aim cursor.

const Classroom := preload("res://scenes/stage25d/classroom.gd")
const OVERLAY_SHADER := preload("res://scenes/stage25d/overlay.gdshader")
const ACTOR_SHADER := preload("res://scenes/stage25d/actor.gdshader")

const RENDER_SIZE := Vector2i(640, 360)
const WORLD_SIZE := Vector2(1920.0, 1080.0)
## Meters per world pixel across the room. World y is 3/4-view foreshortened, so depth
## is stretched back by DEPTH to give a true floor plan.
const S := 0.01
const DEPTH := 1.25
const CENTER := Vector2(960.0, 600.0)
const UPPER_HEIGHT := 0.6
## Screen height of one vertical meter under the orthographic camera (cos of its pitch).
const HEIGHT_ON_SCREEN := 0.6

const LAYER_SCREEN := 1
const LAYER_FLOOR := 2
const LAYER_UPPER := 4
const LAYER_PLAYER := 8
const LAYER_BOSS := 16
const ALL_LAYERS := 0xFFFFF

const ACTOR_TEXELS := Vector2i(256, 256)
const ACTOR_FOOT := Vector2(128.0, 176.0)
const ACTOR_SCALE := 1.0 / 3.0

var arena: Node2D
var view: SubViewport
var camera: Camera3D
var display: TextureRect
var env: Environment
var grade: ShaderMaterial
var room: Dictionary = {}
var floor_view: SubViewport
var upper_view: SubViewport
var actor_views: Dictionary = {}
var actor_cards: Dictionary = {}
var shadows: Dictionary = {}
var time := 0.0
var shake := 0.0
var camera_home := Transform3D.IDENTITY
var fx: Node
## Camera override set by the effects director: (center x, center y, ortho size); z 0 = off.
var cine := Vector3.ZERO

static func to_3d(p: Vector2, height: float = 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) * S, height, (p.y - CENTER.y) * S * DEPTH)

static func to_2d(v: Vector3) -> Vector2:
	return Vector2(v.x / S + CENTER.x, v.z / (S * DEPTH) + CENTER.y)

func setup(owner_arena: Node2D) -> void:
	arena = owner_arena
	_build_view()
	room = Classroom.build(view)
	_build_overlays()
	_build_actor(arena.player, LAYER_PLAYER)
	_build_actor(arena.boss, LAYER_BOSS)
	_route_canvas()
	fx = preload("res://scenes/stage25d/fx_25d.gd").new()
	fx.name = "FX25D"
	add_child(fx)
	fx.setup(self, view)

func _build_view() -> void:
	view = SubViewport.new()
	view.name = "World3D"
	view.size = RENDER_SIZE
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 1024
	add_child(view)
	# Orthographic, pitched so the floor shrinks by exactly 1/DEPTH: every floor point lands
	# on the same screen pixel as in the 2D layout, like classic 3/4 pixel-art rooms.
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = WORLD_SIZE.y * S
	camera.near = 1.0
	camera.far = 60.0
	view.add_child(camera)
	var look := Vector3(0.0, -1.0 / DEPTH, -sqrt(1.0 - 1.0 / (DEPTH * DEPTH)))
	var aim := to_3d(WORLD_SIZE * 0.5)
	camera.position = aim - look * 24.0
	camera.look_at(aim, Vector3.UP)
	var ink := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	ink.mesh = quad
	var ink_mat := ShaderMaterial.new()
	ink_mat.shader = preload("res://scenes/stage25d/outline.gdshader")
	ink_mat.render_priority = -100
	ink.material_override = ink_mat
	ink.extra_cull_margin = 16384.0
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(ink)
	ink.position = Vector3(0, 0, -2.0)
	camera_home = camera.transform
	var layer := CanvasLayer.new()
	layer.name = "WorldDisplay"
	layer.layer = -10
	add_child(layer)
	display = TextureRect.new()
	display.texture = view.get_texture()
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.size = WORLD_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade = ShaderMaterial.new()
	grade.shader = preload("res://scenes/stage25d/grade.gdshader")
	display.material = grade
	layer.add_child(display)

func _overlay_view(mask: int, label: String) -> SubViewport:
	var v := SubViewport.new()
	v.name = label
	v.size = Vector2i(960, 540)
	v.transparent_bg = true
	v.disable_3d = true
	v.world_2d = arena.get_viewport().world_2d
	v.canvas_cull_mask = mask
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v

func _overlay_plane(texture: Texture2D, height: float, lift_px: float, glow: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(WORLD_SIZE.x * S, WORLD_SIZE.y * S * DEPTH)
	var mat := ShaderMaterial.new()
	mat.shader = OVERLAY_SHADER
	mat.set_shader_parameter("overlay", texture)
	mat.set_shader_parameter("glow", glow)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = to_3d(WORLD_SIZE * 0.5 + Vector2(0.0, lift_px), height)
	view.add_child(mesh)
	return mesh

func _build_overlays() -> void:
	floor_view = _overlay_view(LAYER_FLOOR, "FloorCanvas")
	floor_view.canvas_transform = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	upper_view = _overlay_view(LAYER_UPPER, "UpperCanvas")
	upper_view.canvas_transform = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2.ZERO)
	_overlay_plane(floor_view.get_texture(), 0.012, 0.0, 1.7)
	_overlay_plane(upper_view.get_texture(), UPPER_HEIGHT, UPPER_HEIGHT * HEIGHT_ON_SCREEN / S, 1.9)

func _build_actor(actor: Node2D, mask: int) -> void:
	var v := SubViewport.new()
	v.name = "%sCard" % actor.name
	v.size = ACTOR_TEXELS
	v.transparent_bg = true
	v.disable_3d = true
	v.world_2d = arena.get_viewport().world_2d
	v.canvas_cull_mask = mask
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	actor_views[actor] = v
	var card := Sprite3D.new()
	card.texture = v.get_texture()
	card.pixel_size = S / ACTOR_SCALE
	card.centered = true
	card.offset = Vector2(0.0, ACTOR_FOOT.y - ACTOR_TEXELS.y * 0.5)
	var mat := ShaderMaterial.new()
	mat.shader = ACTOR_SHADER
	mat.set_shader_parameter("card", v.get_texture())
	var is_boss: bool = actor == arena.boss
	mat.set_shader_parameter("tint", Color(0.86, 0.9, 1.0))
	mat.set_shader_parameter("rim", Color("8ff0ff") if is_boss else Color("a8c4ff"))
	mat.set_shader_parameter("rim_strength", 1.1 if is_boss else 0.7)
	mat.set_shader_parameter("rim_dir", Vector2(0.0, -1.0) if is_boss else Vector2(-1.0, -0.6))
	card.material_override = mat
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.sorting_offset = 2.0
	view.add_child(card)
	actor_cards[actor] = card
	var blob := MeshInstance3D.new()
	var disc := PlaneMesh.new()
	disc.size = Vector2(1.0, 1.0)
	blob.mesh = disc
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_texture = _blob_texture()
	shade.albedo_color = Color(0.0, 0.0, 0.02, 0.72)
	blob.material_override = shade
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(blob)
	shadows[actor] = blob

func _blob_texture() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d * d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func _route_canvas() -> void:
	arena.visibility_layer = ALL_LAYERS
	arena.get_node("Actors").visibility_layer = ALL_LAYERS
	arena.floor_hazards.visibility_layer = LAYER_FLOOR
	arena.upper_hazards.visibility_layer = LAYER_UPPER
	arena.player.visibility_layer = LAYER_PLAYER
	arena.boss.visibility_layer = LAYER_BOSS
	arena.get_node("NightLab").visible = false
	arena.get_viewport().canvas_cull_mask = LAYER_SCREEN

func kick(amount: float) -> void:
	shake = maxf(shake, amount)

func _process(delta: float) -> void:
	if not arena:
		return
	time += delta
	for actor: Node2D in actor_views:
		var v: SubViewport = actor_views[actor]
		var foot := actor.global_position
		v.canvas_transform = Transform2D(0.0, Vector2(ACTOR_SCALE, ACTOR_SCALE), 0.0, ACTOR_FOOT - foot * ACTOR_SCALE)
		var card: Sprite3D = actor_cards[actor]
		card.position = to_3d(foot, 0.0)
		card.visible = actor.visible
		var blob: MeshInstance3D = shadows[actor]
		var wide := 1.5 if actor == arena.boss else 0.95
		blob.position = to_3d(foot, 0.02)
		blob.scale = Vector3(wide, 1.0, wide * 0.62)
		blob.visible = actor.visible
	var intro_age := -1.0
	if arena.intro_left > 0.0:
		intro_age = arena.INTRO_DURATION - arena.intro_left
	room["boot"] = intro_age
	room["ai"] = _ai_reveal()
	RenderingServer.global_shader_parameter_set("ai_wipe", room["ai"])
	if arena.boss.state == BossController.State.TRANSITION or room["ai"] <= 0.0:
		RenderingServer.global_shader_parameter_set("ai_origin", to_3d(arena.boss.position, 0.0))
	Classroom.animate(room, arena, time, delta)
	var ai: float = room["ai"]
	grade.set_shader_parameter("vignette", lerpf(0.42, 0.22, ai))
	grade.set_shader_parameter("shadow_tone", Vector3(0.05, 0.07, 0.16).lerp(Vector3(0.12, 0.16, 0.26), ai))
	shake = move_toward(shake, 0.0, delta * 2.6)
	var t := camera_home
	var size := WORLD_SIZE.y * S
	if intro_age >= 0.0:
		var shot := _intro_shot(intro_age)
		size = shot.z
		var center := Vector2(shot.x, shot.y) - WORLD_SIZE * 0.5
		t.origin += t.basis.x * center.x * S - t.basis.y * center.y * S
	elif cine.z > 0.0:
		size = cine.z
		var center := Vector2(cine.x, cine.y) - WORLD_SIZE * 0.5
		t.origin += t.basis.x * center.x * S - t.basis.y * center.y * S
	camera.size = size
	if shake > 0.0:
		var wobble := Vector3(sin(time * 71.0), cos(time * 63.0), 0.0) * shake * 0.09 * size / (WORLD_SIZE.y * S)
		t.origin += t.basis * wobble
	camera.transform = t

## How far the white AI room has replaced the night lab, on the same clock as the 2D room.
func _ai_reveal() -> float:
	var boss: BossController = arena.boss
	if boss.phase != 2:
		return 0.0
	if boss.state == BossController.State.TRANSITION:
		return smoothstep(arena.DOMAIN_PULSE, 5.26, boss.TRANSITION_TIME - boss.state_timer)
	return 1.0

## Opening camera: (screen center x, y in world pixels, orthographic size in meters).
func _intro_shot(age: float) -> Vector3:
	var head: Vector2 = arena.boss.position + Vector2(0.0, -110.0)
	var close := Vector3(head.x, head.y + 70.0, lerpf(4.1, 3.5, smoothstep(0.0, 1.9, age)))
	if age >= 1.9:
		close = Vector3(head.x, head.y + 45.0, lerpf(3.5, 3.3, smoothstep(1.9, 3.2, age)))
	if age >= 3.2:
		var punch := 1.0 - smoothstep(3.2, 3.55, age)
		close = Vector3(head.x - 140.0, head.y + 60.0, 3.15 - 0.35 * punch + 0.0 * age)
	var full := Vector3(WORLD_SIZE.x * 0.5, WORLD_SIZE.y * 0.5, WORLD_SIZE.y * S)
	var out := smoothstep(arena.INTRO_DURATION - 1.45, arena.INTRO_DURATION - 0.5, age)
	out = out * out * (3.0 - 2.0 * out)
	return close.lerp(full, out)
