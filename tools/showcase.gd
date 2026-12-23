extends Node
var game
var showcase = true
var scenarios = [
	"movement",
	"punch",
	"kick",
	"sword",
	"arrow",
	"guard",
	"parry",
	"combo",
	"rama_ultimate",
	"ravana_ultimate",
	"throw",
	"sidestep"
]
var scene_id = -1
var tick = 0
var output = "/workspace/showcase"
var captured = {}
var preset = 1
var native = false


func _ready():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--showcase-preset="):
			preset = clampi(int(arg.trim_prefix("--showcase-preset=")), 0, 3)
		if arg == "--showcase-native":
			native = true
		if arg.begins_with("--showcase-output="):
			output = arg.trim_prefix("--showcase-output=")
	DirAccess.make_dir_recursive_absolute(output)
	game = load("res://Lanka.tscn").instantiate()
	add_child(game)
	game.qa = self
	game.training = true
	game.bot_match = false
	game.stage.quality(preset)
	if native:
		get_viewport().scaling_3d_scale = 1.0
	print(
		"SHOWCASE_RENDER ",
		get_viewport().size,
		" internal_scale=",
		get_viewport().scaling_3d_scale,
		" backend=",
		RenderingServer.get_current_rendering_method()
	)
	next_scene()


func next_scene():
	scene_id += 1
	tick = 0
	if scene_id >= scenarios.size():
		showcase = false
		game.set_physics_process(false)
		close_game()
		return
	game.start()
	game.change("fight")
	game.training = true
	game.units[0].position.x = -0.4
	game.units[1].position.x = 0.4
	var name = scenarios[scene_id]
	if name in ["movement", "sidestep", "arrow", "rama_ultimate"]:
		game.units[0].position.x = -1.4
		game.units[1].position.x = 1.4
	if name == "sword" or name == "ravana_ultimate":
		game.units[0].position.x = -0.55
		game.units[1].position.x = 0.55
	if name == "rama_ultimate":
		game.units[0].meter = 100
	if name == "ravana_ultimate":
		game.units[1].meter = 100
	print("SHOWCASE ", name)


func _physics_process(_dt):
	tick += 1
	if tick >= 125:
		next_scene()


func drive(f, o):
	if scene_id >= scenarios.size():
		return
	var name = scenarios[scene_id]
	var x = 0.0
	var z = 0.0
	var key = ""
	var crouch = false
	if name == "movement" and f.id == 0 and tick < 55:
		x = 0.8 if tick < 30 else -0.8
	if name == "sidestep" and f.id == 0 and tick < 60:
		z = -0.8 if tick < 30 else 0.8
	if name == "guard" and f.id == 1:
		x = 1
	if tick == 8:
		if name in ["punch", "guard", "combo", "parry"] and f.id == 0:
			key = "jab"
		if name == "kick" and f.id == 0:
			key = "kick"
		if name in ["arrow", "rama_ultimate"] and f.id == 0:
			key = "special"
		if name in ["sword", "ravana_ultimate"] and f.id == 1:
			key = "special"
		if name == "throw" and f.id == 1:
			key = "throw"
	if name == "parry" and f.id == 1 and tick == 13:
		key = "parry"
	if name == "combo" and f.id == 0:
		if tick == 25:
			key = "cross"
		if tick == 47:
			key = "f+cross"
	f.tick(o, x, z, crouch, key)


func _process(_dt):
	if scene_id < 0 or scene_id >= scenarios.size():
		return
	var name = scenarios[scene_id]
	var actor = game.units[1] if name in ["sword", "ravana_ultimate", "throw"] else game.units[0]
	if (
		not captured.has(name)
		and (
			(actor.move != "" and actor.frame >= actor.data().startup)
			or (tick >= 32 and tick < 50)
			or (name == "combo" and actor.chain > 1)
		)
	):
		captured[name] = true
		capture(name)


func capture(name):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name + ".png"))


func close_game():
	game.sound.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit()
