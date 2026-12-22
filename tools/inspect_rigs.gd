extends SceneTree


func _initialize():
	call_deferred("run")


func run():
	var out = {}
	for path in [
		"res://fighters/Rama_Kodanda_Arrow_Mobile.glb",
		"res://fighters/Ravana_TenHeads_Sword_Mobile.glb"
	]:
		var rig = load(path).instantiate()
		root.add_child(rig)
		var sk = rig.find_children("*", "Skeleton3D", true, false)[0]
		var anim = rig.find_children("*", "AnimationPlayer", true, false)[0]
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var clips = {}
		for clip in anim.get_animation_list():
			anim.play(clip)
			var a = anim.get_animation(clip)
			var bounds = AABB()
			var feet = []
			for sample in 31:
				anim.seek(a.length * sample / 30.0, true)
				anim.advance(0)
				for i in sk.get_bone_count():
					var p = sk.get_bone_global_pose(i).origin
					bounds = bounds.expand(p)
				if sample in [0, 15, 30]:
					feet.append(
						[
							str(sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftFoot")).origin),
							str(sk.get_bone_global_pose(sk.find_bone("mixamorig_RightFoot")).origin)
						]
					)
			clips[clip] = {
				"seconds": a.length,
				"tracks": a.get_track_count(),
				"bounds": str(bounds),
				"feet": feet
			}
		out[path] = {"bones": sk.get_bone_count(), "clips": clips}
		for i in sk.get_bone_count():
			print(i, " ", sk.get_bone_name(i), " ", sk.get_bone_global_rest(i).origin)
		rig.free()
	var f = FileAccess.open("res://evidence/animation_audit.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	quit()
