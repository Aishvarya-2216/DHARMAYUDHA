extends SceneTree


func _initialize():
	call_deferred("run")


func run():
	var result = {}
	for id in 2:
		var f = preload("res://warrior.gd").new()
		root.add_child(f)
		f.setup(id)
		var clips = {}
		for clip in f.anim.get_animation_list():
			if not clip.begins_with("Uploaded/"): continue
			if not f.anim.has_animation(clip):
				continue
			var rows = []
			for i in 121:
				var t = i / 120.0
				f.present(clip, t)
				var row = {"t": t}
				for name in ["Hips", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
					var p = f.bone(name) - f.global_position
					row[name] = [p.x * f.face, p.y, p.z]
				rows.append(row)
			clips[clip] = {"length": f.anim.get_animation(clip).length, "samples": rows}
		result[str(id)] = clips
		f.queue_free()
		await process_frame
	var out = FileAccess.open("/workspace/uploaded-motion-analysis.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(result))
	quit()
