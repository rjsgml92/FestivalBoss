extends Node
## 2.5D presentation layer. The fight still runs in the 2D world (1920x1080 world pixels,
## feet as positions); this node shows it inside a lit 3D classroom rendered at pixel
## resolution. Gameplay code never reads anything from here except the aim cursor.

const Classroom := preload("res://scenes/stage25d/classroom.gd")
const OVERLAY_SHADER := preload("res://scenes/stage25d/overlay.gdshader")
const ACTOR_SHADER := preload("res://scenes/stage25d/actor.gdshader")

const WORLD_SIZE := Vector2(1920.0, 1080.0)
const View := preload("res://scenes/stage25d/view_25d.gd")
const S := View.S
const DEPTH := View.DEPTH
const SHEAR := View.SHEAR
const HEIGHT_ON_SCREEN := View.HEIGHT
const CENTER := Vector2(960.0, 600.0)
const UPPER_HEIGHT := 0.6
## Light from the sky also crosses the back wall, which hides the upper layer above this line.
const SKY_HEIGHT := 3.2
const SKY_LINE := 184.0
const VIEW_CENTER := View.VIEW_CENTER
const VIEW_WORLD := View.VIEW_WORLD
const SCREEN := Vector2(1920.0, 1080.0)
const CAMERA_HEIGHT := 6.0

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
var sky_plane: MeshInstance3D
var actor_views: Dictionary = {}
var actor_cards: Dictionary = {}
var shadows: Dictionary = {}
var time := 0.0
var shake := 0.0
var camera_home := Transform3D.IDENTITY
var fx: Node
## Cutscene framing set by the effects director: (focus x, focus y in world pixels, integer
## zoom of the finished image); z 0 = off.
var cine := Vector3.ZERO
## Frames left of a hard white cut flash.
var cut_frames := 0
var shake_offset := Vector2i.ZERO
## Screen pixels per world pixel in play, and how much the camera follows the fight.
var zoom := View.ZOOM
var follow := View.FOLLOW
var render_size := Vector2i.ZERO
## Smoothed play framing, and the framing actually shown this frame (cutscenes included).
var focus := VIEW_CENTER
var cam_focus := VIEW_CENTER
var cam_scale := View.ZOOM
## The flat effect layers, which slide along with the camera in the corridor.
var layers: Array[MeshInstance3D] = []
var slide := Vector2.ZERO

## Room-space point standing `height` meters above the floor point `p` (world pixels).
static func room_point(p: Vector2, height: float = 0.0) -> Vector3:
	return Vector3((p.x - CENTER.x) * S, height, (p.y - CENTER.y) * S * DEPTH)

## Render-space position of the same point (what nodes in the 3D view are placed at).
static func to_3d(p: Vector2, height: float = 0.0) -> Vector3:
	return SHEAR * room_point(p, height)

## Screen position (1920x1080 canvas) of a world point under the current framing.
func world_to_screen(p: Vector2) -> Vector2:
	return SCREEN * 0.5 + (p - cam_focus) * cam_scale

## Render-space direction for a room-space direction, e.g. "up" for particles.
static func dir_3d(v: Vector3) -> Vector3:
	return (SHEAR * v).normalized()

func setup(owner_arena: Node2D) -> void:
	arena = owner_arena
	var pick := OS.get_environment("FB_VIEW").split(",")
	if pick.size() == 2:
		zoom = float(pick[0])
		follow = float(pick[1])
	cam_scale = zoom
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
	# Enough texels to cover the screen at the play zoom, plus a margin for smooth scrolling.
	# Whole-pixel snapping can pull the play zoom down to 3/4 of the design zoom (2 px of 2.5).
	render_size = Vector2i((SCREEN / (View.TEXEL_WORLD * zoom * 0.75)).ceil()) + Vector2i(4, 4)
	render_size += render_size % 2
	view.size = render_size
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 1024
	add_child(view)
	# Orthographic, straight down onto the sheared room: every floor point lands on the same
	# screen pixel as in the 2D layout, and a point h meters up sits h*100 pixels higher.
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = render_size.y * View.TEXEL_WORLD * S
	camera.near = 0.5
	camera.far = 24.0
	view.add_child(camera)
	var aim := to_3d(VIEW_CENTER)
	camera.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), aim + Vector3(0.0, CAMERA_HEIGHT, 0.0))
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
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.size = Vector2(render_size)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade = ShaderMaterial.new()
	grade.shader = preload("res://scenes/stage25d/grade.gdshader")
	display.material = grade
	layer.add_child(display)

func _overlay_view(mask: int, label: String) -> SubViewport:
	var v := SubViewport.new()
	v.name = label
	v.size = Vector2i(VIEW_WORLD * 0.5)
	v.transparent_bg = true
	v.disable_3d = true
	v.world_2d = arena.get_viewport().world_2d
	v.canvas_cull_mask = mask
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	return v

func _overlay_plane(texture: Texture2D, height: float, lift_px: float, glow: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = VIEW_WORLD * S
	var mat := ShaderMaterial.new()
	mat.shader = OVERLAY_SHADER
	mat.set_shader_parameter("overlay", texture)
	mat.set_shader_parameter("glow", glow)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Flat layers sit straight under the camera: height only decides what they cover.
	mesh.position = to_3d(VIEW_CENTER + Vector2(0.0, lift_px)) + Vector3(0.0, height, 0.0)
	view.add_child(mesh)
	return mesh

func _build_overlays() -> void:
	floor_view = _overlay_view(LAYER_FLOOR, "FloorCanvas")
	var origin := (VIEW_WORLD * 0.5 - VIEW_CENTER) * 0.5
	floor_view.canvas_transform = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, origin)
	upper_view = _overlay_view(LAYER_UPPER, "UpperCanvas")
	upper_view.canvas_transform = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, origin)
	layers.append(_overlay_plane(floor_view.get_texture(), 0.012, 0.0, 1.7))
	layers.append(_overlay_plane(upper_view.get_texture(), UPPER_HEIGHT, 0.0, 1.9))
	sky_plane = _overlay_plane(upper_view.get_texture(), SKY_HEIGHT, 0.0, 1.9)
	sky_plane.material_override.set_shader_parameter("cut", (SKY_LINE - VIEW_CENTER.y) / VIEW_WORLD.y + 0.5)
	sky_plane.visible = false

## Move the layers' window along the corridor by whole sprite pixels.
func _slide_layers(to: Vector2) -> void:
	to = to.snapped(Vector2.ONE * View.TEXEL_WORLD * 2.0)
	if to == slide:
		return
	for plane in layers:
		plane.position += to_3d(VIEW_CENTER + to) - to_3d(VIEW_CENTER + slide)
	slide = to
	var origin := (VIEW_WORLD * 0.5 - VIEW_CENTER - to) * 0.5
	floor_view.canvas_transform = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, origin)
	upper_view.canvas_transform = floor_view.canvas_transform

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
	_apply_canvas()

## The 2D canvas uses the same framing as the picture, so mouse aiming
## (get_global_mouse_position) stays exact under zoom and follow.
func _apply_canvas() -> void:
	arena.get_viewport().canvas_transform = Transform2D(0.0, Vector2(cam_scale, cam_scale), 0.0, SCREEN * 0.5 - cam_focus * cam_scale)

func kick(amount: float) -> void:
	shake = maxf(shake, amount)

## Hard white cut of a few frames, used where the framing jumps.
func cut_flash(frames: int = 2) -> void:
	cut_frames = maxi(cut_frames, frames)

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
		var blob: MeshInstance3D = shadows[actor]
		var wide := 1.5 if actor == arena.boss else 0.95
		var actor_hidden := false
		if actor == arena.boss and arena.boss.melee != null and arena.boss.state in [BossController.State.TELEGRAPH, BossController.State.ACTIVE]:
			var m_alpha: float = arena.boss.melee.visual_alpha
			var m_air: float = arena.boss.melee.visual_air_height
			actor_hidden = m_alpha <= 0.05
			if not actor_hidden and m_air > 0.5:
				wide *= clampf(1.0 - m_air / 700.0, 0.28, 1.0)
		card.visible = actor.visible and not actor_hidden
		blob.position = to_3d(foot) + Vector3(0.0, 0.02, 0.0)
		blob.scale = Vector3(wide, 1.0, wide * 0.62)
		blob.visible = actor.visible and not actor_hidden
	var intro_age := -1.0
	if arena.intro_left > 0.0:
		intro_age = arena.INTRO_DURATION - arena.intro_left
	room["boot"] = intro_age
	room["ai"] = _ai_reveal()
	RenderingServer.global_shader_parameter_set("ai_wipe", room["ai"])
	if arena.boss.state in [BossController.State.TRANSITION, BossController.State.DEFEATED] or room["ai"] <= 0.0:
		RenderingServer.global_shader_parameter_set("ai_origin", to_3d(arena.boss.position, 0.0))
	Classroom.animate(room, arena, time, delta)
	var walking: bool = arena.hall != null and arena.hall.on
	if walking:
		arena.hall.light(room["env"], time)
	var ai: float = room["ai"]
	grade.set_shader_parameter("vignette", lerpf(0.42, 0.22, ai))
	grade.set_shader_parameter("shadow_tone", Vector3(0.05, 0.07, 0.16).lerp(Vector3(0.12, 0.16, 0.26), ai))
	var decay_rate := 1.9 if shake > 1.25 else 2.6
	shake = move_toward(shake, 0.0, delta * decay_rate)
	# Play framing: the fight floor, optionally drawn toward the student and the teacher.
	var target := VIEW_CENTER
	if walking:
		target = arena.hall.look()
	elif follow > 0.0:
		var anchor: Vector2 = arena.player.position if arena.boss.is_vanished() else arena.player.position.lerp(arena.boss.position, 0.35)
		var mid: Vector2 = anchor + Vector2(0.0, -50.0)
		target = VIEW_CENTER.lerp(mid, follow)
	var play := whole_scale(zoom)
	focus = _clamp_focus(focus.lerp(target, 1.0 - exp(-delta * 5.0)), play)
	var at := focus
	var scale_now := play
	if intro_age >= 0.0:
		var shot := _intro_shot(intro_age)
		at = Vector2(shot.x, shot.y)
		# Holds land on whole screen pixels; only the pull-back glides between them.
		scale_now = shot.z if _intro_pulling(intro_age) else whole_scale(shot.z)
	elif cine.z > 0.0:
		at = Vector2(cine.x, cine.y)
		scale_now = whole_scale(cine.z)
	cam_scale = scale_now
	cam_focus = _clamp_focus(at, scale_now)
	_slide_layers(cam_focus - VIEW_CENTER if walking else Vector2.ZERO)
	_apply_canvas()
	# Render on the texel grid; the leftover fraction slides the finished image, so motion is
	# smooth and the pixels never swim. Shake moves whole texels (S 1, M 2, L 3).
	var snapped := (cam_focus / View.TEXEL_WORLD).round() * View.TEXEL_WORLD
	var frac := cam_focus - snapped
	var t := camera_home
	# Just above the tallest wall: a short path through the fog keeps the picture clear.
	t.origin = to_3d(snapped) + Vector3(0.0, CAMERA_HEIGHT, 0.0)
	var texel := View.TEXEL_WORLD * S
	var steps := 0 if shake <= 0.0 else (1 if shake < 0.38 else (2 if shake < 0.75 else (3 if shake < 1.12 else (4 if shake < 1.45 else (5 if shake < 1.80 else (6 if shake < 2.15 else 7))))))
	if steps == 0:
		shake_offset = Vector2i.ZERO
	elif Engine.get_process_frames() % 2 == 0:
		shake_offset = Vector2i(randi_range(-steps, steps), randi_range(-steps, steps))
	t.origin += (t.basis.x * shake_offset.x + t.basis.y * shake_offset.y) * texel
	camera.transform = t
	var ppt := View.TEXEL_WORLD * cam_scale
	display.scale = Vector2(ppt, ppt)
	var place := SCREEN * 0.5 - (Vector2(render_size) * 0.5 + frac / View.TEXEL_WORLD) * ppt
	# Land the image on whole window pixels; sub-texel motion then steps one screen pixel.
	var final := get_viewport().get_final_transform()
	var window_scale := final.get_scale().y
	display.position = ((place * window_scale + final.origin).round() - final.origin) / window_scale
	grade.set_shader_parameter("px_per_texel", ppt * window_scale)
	var white := 0.0
	if cut_frames > 0:
		cut_frames -= 1
		white = 0.85
	grade.set_shader_parameter("cut", white)

func set_wild(on: bool) -> void:
	grade.set_shader_parameter("wild", 1.0 if on else 0.0)

## The nearest scale at which one texel covers a whole number of window pixels (at least 2),
## so the picture stays crisp in a maximized window, at 720p and at 1080p alike.
func whole_scale(scale_wanted: float) -> float:
	var window_scale := get_viewport().get_final_transform().get_scale().y
	if window_scale <= 0.0:
		return scale_wanted
	var px := maxf(2.0, roundf(View.TEXEL_WORLD * scale_wanted * window_scale))
	return px / (View.TEXEL_WORLD * window_scale)

func _intro_pulling(age: float) -> bool:
	var pull: float = arena.INTRO_DURATION - 1.45
	return age >= pull and age < pull + 0.6

## Keep the view inside the room.
func _clamp_focus(p: Vector2, scale_now: float) -> Vector2:
	var half := SCREEN * 0.5 / scale_now
	var room_view: Rect2 = arena.hall.view_rect() if arena.hall != null and arena.hall.on else View.ROOM_VIEW
	var lo := room_view.position + half
	var hi := room_view.end - half
	return Vector2(clampf(p.x, lo.x, hi.x) if lo.x <= hi.x else room_view.get_center().x,
		clampf(p.y, lo.y, hi.y) if lo.y <= hi.y else room_view.get_center().y)

## How far the white AI room has replaced the night lab, on the same clock as the 2D room.
func _ai_reveal() -> float:
	var boss: BossController = arena.boss
	if boss.phase != 2:
		return 0.0
	if arena.session.state == GameSession.State.VICTORY:
		return 1.0 - smoothstep(Finale.SHATTER, Finale.HOME, arena.ending_age)
	if boss.state == BossController.State.TRANSITION:
		return smoothstep(arena.DOMAIN_PULSE, 5.26, boss.domain_beat())
	return 1.0

## Opening framing: (focus x, focus y in world pixels, screen pixels per world pixel).
## Holds use whole pixel scales (8, 6, 4 screen pixels per sprite pixel); the only
## continuous move is the 0.6 s pull-back to the play framing.
func _intro_shot(age: float) -> Vector3:
	var head: Vector2 = arena.boss.position + Vector2(0.0, -100.0)
	var pull: float = arena.INTRO_DURATION - 1.45
	if age >= pull:
		var out := smoothstep(pull, pull + 0.6, age)
		var at := Vector2(head.x - 260.0, head.y + 60.0).lerp(focus, out)
		return Vector3(at.x, at.y, lerpf(whole_scale(4.0 / 3.0), whole_scale(zoom), out))
	if age >= 3.2:
		return Vector3(head.x - 260.0, head.y + 60.0, 4.0 / 3.0)
	if age >= 1.9:
		return Vector3(head.x, head.y + 30.0, 2.0)
	return Vector3(head.x, head.y + 40.0, 8.0 / 3.0)
