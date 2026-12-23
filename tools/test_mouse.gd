extends SceneTree
var failures = 0
var game


func _initialize():
	call_deferred("run")


func check(ok, label):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func click(at):
	var e = InputEventMouseButton.new()
	e.position = at
	e.global_position = at
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	root.push_input(e, true)
	e = e.duplicate()
	e.pressed = false
	root.push_input(e, true)


func run():
	game = load("res://Lanka.tscn").instantiate()
	root.add_child(game)
	game.stage.quality(0)
	for i in 8:
		await process_frame
	click(Vector2(200, 500))
	await process_frame
	check(game.mode == "select", "mouse opens fighter selection")
	var fighter = game.human
	click(Vector2(300, 590))
	await process_frame
	check(game.human != fighter, "mouse changes fighter")
	var difficulty = game.difficulty
	click(Vector2(300, 810))
	await process_frame
	check(game.difficulty != difficulty, "mouse changes difficulty")
	click(Vector2(300, 930))
	await process_frame
	check(game.mode == "intro", "mouse starts match")
	game.change("pause")
	await process_frame
	click(Vector2(800, 560))
	await process_frame
	check(game.mode == "fight", "mouse resumes paused match")
	game.change("settings")
	await process_frame
	var old = game.controls.quality
	click(Vector2(600, 175))
	await process_frame
	check(
		game.mode == "settings" and game.controls.quality != old,
		"mouse changes graphics without starting a match"
	)
	game.controls.quality = old
	game.controls.apply()
	click(Vector2(600, 225))
	await process_frame
	check(game.waiting, "mouse starts keyboard/gamepad remap")
	game.waiting = false
	click(Vector2(600, 184 + 50 * (game.controls.ACTIONS.size() + 1)))
	await process_frame
	check(game.mode == "menu", "mouse leaves settings")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/workspace/merged-menu.png")
	game.sound.stop_all()
	game.queue_free()
	await process_frame
	await process_frame
	print("MOUSE_TEST_FAILURES ", failures)
	quit(failures)
