extends SceneTree


func _initialize():
	call_deferred("run")


func run():
	var rows = []
	for file in DirAccess.get_files_at("res://motion_sources"):
		if not file.ends_with(".fbx"):
			continue
		var rig = load("res://motion_sources/" + file).instantiate()
		root.add_child(rig)
		var sk = rig.find_children("*", "Skeleton3D", true, false)[0]
		var ap = rig.find_children("*", "AnimationPlayer", true, false)[0]
		var bones = []
		for i in sk.get_bone_count():
			bones.append({"name": sk.get_bone_name(i), "rest": str(sk.get_bone_global_rest(i))})
		var clips = []
		for name in ap.get_animation_list():
			var a = ap.get_animation(name)
			var paths = []
			for t in mini(4, a.get_track_count()):
				paths.append(str(a.track_get_path(t)))
			clips.append(
				{"name": name, "seconds": a.length, "tracks": a.get_track_count(), "paths": paths}
			)
		rows.append(
			{
				"file": file,
				"skeleton_transform": str(sk.global_transform),
				"bones": bones,
				"clips": clips
			}
		)
		rig.free()
	FileAccess.open("/workspace/upload-motion-audit.json", FileAccess.WRITE).store_string(
		JSON.stringify(rows, "  ")
	)
	quit()
