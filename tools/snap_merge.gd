extends SceneTree
## Pictures of the joined version: combo, ambush, leap, adrenaline, stick words. Windowed.
## <engine> --path . --script tools/snap_merge.gd [-- --wild]
const DT := 1.0 / 60.0
var game: Node
var boss: BossController
var player: PlayerController
var n := 0
var wild := OS.get_cmdline_user_args().has("--wild")

func _initialize() -> void:
	run.call_deferred()

func wait(ticks: int) -> void:
	for i in ticks:
		await physics_frame
		player.hp = 100

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("build/look25d/merge-%s%02d-%s.png" % ["w-" if wild else "", n, label])
	n += 1

func start(id: StringName, at: Vector2) -> void:
	boss.global_position = Vector2(960, 470)
	player.global_position = at
	player.rise_grace = 0.0
	boss.force_pattern_for_test(id)

func until(age: float) -> void:
	while boss.melee != null and (boss.state != BossController.State.ACTIVE or boss.melee.age < age):
		await wait(1)

func run() -> void:
	change_scene_to_file("res://arena.tscn")
	await scene_changed
	game = current_scene
	game.pause_on_focus_loss = false
	boss = game.boss
	player = game.player
	game.set_mode(3 if wild else 1)
	game.reset_round()
	await wait(20)
	boss.set_active_enabled(false)
	player.global_position = boss.global_position + Vector2(140, 150)
	await wait(100)
	await snap("filling")
	player.adrenaline = 99.9
	await wait(12)
	await snap("shout")
	await wait(60)
	await snap("lit")
	player.adrenaline_buff_timer = 0.0
	player.adrenaline = 0.0
	boss.set_active_enabled(true)
	boss.apply_damage(boss.PHASE_THRESHOLD, 9000)
	while boss.state == BossController.State.TRANSITION:
		await wait(1)
	start(&"combo_slash", Vector2(960, 690))
	await wait(30)
	await snap("combo-warn")
	await until(0.03)
	await snap("combo-cut1")
	await until(0.45)
	await snap("combo-wait2")
	await until(1.2)
	await snap("combo-wait3")
	await until(1.38)
	await snap("combo-thrust")
	start(&"shadow_step", Vector2(1250, 700))
	await until(0.6)
	await snap("shadow-follow")
	await until(1.5 - boss.melee.lead + 0.15)
	await snap("shadow-mark")
	await until(1.7)
	await snap("shadow-out")
	start(&"afterimage_rend", Vector2(1300, 720))
	await wait(70)
	await snap("rend")
	start(&"leap_slam", Vector2(1100, 700))
	await wait(100)
	Pad.on = true
	await snap("leap-warn")
	await until(0.3)
	await snap("leap-wave")
	start(&"red_shift", Vector2(1300, 720))
	await wait(25)
	await snap("rush")
	quit()
