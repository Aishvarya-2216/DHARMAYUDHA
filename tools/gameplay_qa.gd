extends Node
# Runs the actual game through its regular rendering and physics callbacks.
# Benchmark and recording passes are separate. No simulated FPS is reported.
var game
var output = "user://qa-results"
var preset = 1
var round_count = 0
var target_rounds = 3
var previous_mode = ""
var frames = []
var frame_file: FileAccess
var event_file: FileAccess
var started = 0
var last_frame = 0
var seen = {}
var completed = false
var run_frames = 0
var action_frames = {}
var last_action = ["", ""]
var driver = ""


func setup(g):
	game = g
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa-output="):
			output = arg.trim_prefix("--qa-output=")
		if arg.begins_with("--qa-preset="):
			preset = clampi(int(arg.trim_prefix("--qa-preset=")), 0, 3)
		if arg.begins_with("--qa-rounds="):
			target_rounds = maxi(3, int(arg.trim_prefix("--qa-rounds=")))
	output = ProjectSettings.globalize_path(output)
	DirAccess.make_dir_recursive_absolute(output)
	frame_file = FileAccess.open(output.path_join("frames.csv"), FileAccess.WRITE)
	event_file = FileAccess.open(output.path_join("events.jsonl"), FileAccess.WRITE)
	if frame_file == null or event_file == null:
		push_error("QA output is not writable: " + output)
		get_tree().quit(3)
		return
	(
		frame_file
		. store_line(
			"frame,elapsed_s,frame_ms,engine_fps,static_bytes,render_memory_bytes,draw_calls,primitives,mode"
		)
	)
	driver = RenderingServer.get_current_rendering_method()
	game.controls.quality = preset
	game.stage.quality(preset)
	game.rng.seed = 118
	game.bot_match = true
	game.training = false
	game.start()
	started = Time.get_ticks_usec()
	last_frame = started
	log_event(
		"start",
		{
			"preset": preset,
			"rendering_method": driver,
			"os": OS.get_name(),
			"adapter": RenderingServer.get_video_adapter_name(),
			"resolution": str(get_window().size),
			"godot": Engine.get_version_info().string
		}
	)


func log_event(kind, details = {}):
	event_file.store_line(
		JSON.stringify(
			{
				"event": kind,
				"wall_s": (Time.get_ticks_usec() - started) / 1000000.0,
				"round": round_count if kind == "round_complete" else round_count + 1,
				"details": details
			}
		)
	)
	event_file.flush()


func screenshot(label):
	if DisplayServer.get_name() == "headless" or seen.has(label) or run_frames < 3:
		return
	seen[label] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(label + ".png"))
	log_event("screenshot", {"label": label})


func _process(_dt):
	if game == null or completed:
		return
	var now = Time.get_ticks_usec()
	var ms = (now - last_frame) / 1000.0
	last_frame = now
	run_frames += 1
	var elapsed = (now - started) / 1000000.0
	if elapsed > 3.0 and previous_mode == "fight" and game.mode == "fight":
		frames.append(ms)
	frame_file.store_line(
		(
			"%d,%.6f,%.5f,%.2f,%d,%d,%d,%d,%s"
			% [
				run_frames,
				elapsed,
				ms,
				Engine.get_frames_per_second(),
				OS.get_static_memory_usage(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
				RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME
				),
				RenderingServer.get_rendering_info(
					RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME
				),
				game.mode
			]
		)
	)
	if run_frames % 60 == 0:
		frame_file.flush()
	if game.mode == "intro":
		screenshot("entrance")
	if game.mode == "fight":
		for f in game.units:
			var prefix = "rama_" if f.id == 0 else "ravana_"
			if f.walk:
				screenshot(prefix + "movement")
			if f.guard or f.block:
				screenshot(prefix + "guard")
			if f.chain > 1:
				screenshot(prefix + "combo")
			if f.move != "" and f.move != last_action[f.id]:
				log_event(
					"attack", {"fighter": f.id, "move": f.move, "simulation_tick": game.ticks}
				)
			last_action[f.id] = f.move
			if f.move != "" and f.frame >= f.MOVES[f.move][1]:
				screenshot(prefix + f.move)
	if game.mode == "ko" and previous_mode != "ko":
		round_count += 1
		log_event(
			"round_complete",
			{
				"winner": game.winner,
				"hp": [game.units[0].hp, game.units[1].hp],
				"remaining_ticks": game.timer
			}
		)
		screenshot("round_%d_ko" % round_count)
	if game.mode == "finish" and round_count < target_rounds:
		game.start()
	if round_count >= target_rounds and game.mode in ["intro", "finish"]:
		finish()
	previous_mode = game.mode
	if elapsed > 900:
		log_event("timeout")
		finish(4)


func finish(code = 0):
	completed = true
	var sorted = frames.duplicate()
	sorted.sort()
	var total = 0.0
	for value in sorted:
		total += value
	var worst = 0.0
	var count = maxi(1, ceili(sorted.size() * 0.01))
	for i in count:
		if not sorted.is_empty():
			worst += sorted[sorted.size() - 1 - i]
	var summary = {
		"status": "complete" if code == 0 else "timeout",
		"rounds": round_count,
		"rendered_frames": run_frames,
		"sampled_fight_frames": sorted.size(),
		"resolution": str(get_window().size),
		"internal_3d_scale": get_viewport().scaling_3d_scale,
		"msaa_3d": get_viewport().msaa_3d,
		"movie_recording": OS.get_cmdline_args().has("--write-movie"),
		"preset": preset,
		"rendering_method": driver,
		"adapter": RenderingServer.get_video_adapter_name(),
		"wall_seconds": (Time.get_ticks_usec() - started) / 1000000.0,
		"fps": 1000 * sorted.size() / total if total > 0 else 0,
		"one_percent_low_fps": 1000 * count / worst if worst > 0 else 0,
		"frame_ms_median": sorted[sorted.size() / 2] if not sorted.is_empty() else 0,
		"frame_ms_p99":
		sorted[mini(sorted.size() - 1, int(sorted.size() * 0.99))] if not sorted.is_empty() else 0,
		"engine_static_bytes": OS.get_static_memory_usage(),
		"engine_render_memory_bytes":
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"coverage": seen.keys(),
		"measurement":
		(
			"offline movie render throughput, not real-time FPS"
			if OS.get_cmdline_args().has("--write-movie")
			else "wall time between rendered frames, excludes warmup and round transitions, includes capture overhead"
		)
	}
	var f = FileAccess.open(output.path_join("summary.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(summary, "\t"))
	log_event("finished", summary)
	frame_file.close()
	event_file.close()
	print("GRAPHICAL_QA ", JSON.stringify(summary))
	game.sound.stop_all()
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().quit(code)
