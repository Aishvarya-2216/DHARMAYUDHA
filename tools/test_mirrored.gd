extends SceneTree


func _initialize():
	call_deferred("run")


func run():
	var failures = 0
	for id in 2:
		var rig = (
			load(
				[
					"res://fighters/Rama_Kodanda_Arrow_Mobile.glb",
					"res://fighters/Ravana_TenHeads_Sword_Mobile.glb"
				][id]
			)
			. instantiate()
		)
		root.add_child(rig)
		var sk = rig.find_children("*", "Skeleton3D", true, false)[0]
		var a = rig.find_children("*", "AnimationPlayer", true, false)[0]
		a.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		a.add_animation_library(
			"Mirrored", load("res://animations/" + ["rama", "ravana"][id] + "_mirrored.res")
		)
		var reflect = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
		var worst = 0.0
		for clip in ["Mma Kick", "Leg Sweep", "Martelo 2", "Surprise Uppercut"]:
			for phase in [0.15, 0.35, 0.55, 0.8]:
				a.play(clip)
				a.seek(a.current_animation_length * phase, true)
				a.advance(0)
				var expected = {}
				for target in ["LeftHand", "RightHand", "LeftFoot", "RightFoot"]:
					var other = target.replace("Left", "Other").replace("Right", "Left").replace(
						"Other", "Right"
					)
					var i = sk.find_bone("mixamorig_" + target)
					var j = sk.find_bone("mixamorig_" + other)
					expected[i] = (
						reflect
						* sk.get_bone_global_pose(j)
						* sk.get_bone_global_rest(j).affine_inverse()
						* reflect
						* sk.get_bone_global_rest(i)
					)
				a.play("Mirrored/" + clip)
				a.seek(a.current_animation_length * phase, true)
				a.advance(0)
				for i in expected:
					worst = maxf(
						worst, expected[i].origin.distance_to(sk.get_bone_global_pose(i).origin)
					)
		print("MIRROR_ERROR ", id, " ", worst)
		if worst > 0.008:
			failures += 1
		rig.queue_free()
		await process_frame
	quit(failures)
