extends SceneTree
var game
var output = "user://detail-captures"


func _initialize():
	call_deferred("run")


func settle(frames = 3):
	for i in frames:
		game.hud.queue_redraw()
		game.stage.track(game.units[0].position, game.units[1].position, "", false)
		await process_frame
	await RenderingServer.frame_post_draw


func hold_pose(f):
	for i in 6:
		f.pose()


func capture(name):
	var image = root.get_texture().get_image()
	image.save_png(output.path_join(name + ".png"))
	print(
		"DETAIL_CAPTURE ",
		name,
		" ",
		image.get_size(),
		" scale=",
		root.scaling_3d_scale,
		" backend=",
		RenderingServer.get_current_rendering_method()
	)


func run():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--detail-output="):
			output = arg.trim_prefix("--detail-output=")
	output = ProjectSettings.globalize_path(output)
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1920, 1080)
	game = load("res://Lanka.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.stage.quality(2)
	root.scaling_3d_scale = 1.0
	root.msaa_3d = Viewport.MSAA_4X
	root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	game.change("fight")
	game.training = true
	game.units[0].position = Vector3(-0.9, 0, 0)
	game.units[1].position = Vector3(0.9, 0, 0)
	for f in game.units:
		f.foot_locks.clear()
		hold_pose(f)
	await settle(4)
	capture("01-native-stance")
	game.units[0].move = "cross"
	game.units[0].frame = game.units[0].data().startup + 2
	hold_pose(game.units[0])
	await settle()
	capture("02-native-cross")
	game.units[0].reset()
	game.units[1].move = "special"
	game.units[1].frame = game.units[1].data().startup + 4
	hold_pose(game.units[1])
	await settle()
	capture("03-native-sword")
	game.units[1].reset()
	game.units[0].move = "special"
	game.units[0].frame = game.units[0].data().startup - 1
	hold_pose(game.units[0])
	await settle()
	capture("04-native-bow")
	game.units[0].reset()
	game.units[1].reset()
	game.units[0].move = "kick"
	game.units[0].frame = game.units[0].data().startup + 2
	hold_pose(game.units[0])
	await settle()
	capture("05-native-left-kick")
	game.units[0].reset()
	game.units[0].move = "d+cross"
	game.units[0].frame = game.units[0].data().startup + 2
	hold_pose(game.units[0])
	await settle()
	capture("06-native-body-cross")
	var meta = {
		"window": str(root.size),
		"render_target": str(root.get_texture().get_size()),
		"internal_scale": root.scaling_3d_scale,
		"backend": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"type": "posed detail review, not a performance benchmark",
		"msaa": "4x",
		"upscaled": false
	}
	var file = FileAccess.open(output.path_join("capture-settings.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(meta, "\t"))
	game.sound.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
