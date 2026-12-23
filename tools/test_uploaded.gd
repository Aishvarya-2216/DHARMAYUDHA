extends SceneTree
var failures = 0


func _initialize():
	call_deferred("run")


func check(ok, label):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func run():
	for id in 2:
		var f = preload("res://warrior.gd").new()
		root.add_child(f)
		f.setup(id)
		var valid = true
		var worst_length = 0.0
		var clips = 0
		for name in f.anim.get_animation_list():
			if not name.begins_with("Uploaded/"):
				continue
			clips += 1
			for phase in [.0, .2, .4, .6, .8, .999]:
				f.present(name, phase)
				f.skeleton.force_update_all_bone_transforms()
				for i in f.skeleton.get_bone_count():
					var pose = f.skeleton.get_bone_pose(i)
					valid = valid and pose.is_finite() and absf(pose.basis.determinant() - 1) < .001
					if f.skeleton.get_bone_parent(i) >= 0:
						worst_length = maxf(
							worst_length,
							absf(pose.origin.length() - f.skeleton.get_bone_rest(i).origin.length())
						)
		check(
			valid and clips == 38 and worst_length < .0001,
			(
				"38 uploaded clips preserve finite poses and bone lengths for fighter %d (error %.8f)"
				% [id, worst_length]
			)
		)
		f.reset()
		if id == 0:
			f.play("Standing Draw Arrow", .8)
			check(f.bow.visible and f.arrow.visible, "entrance draw equips the bow and arrow")
			f.move = "kick"
			f.frame = 0
			f.pose()
			check(
				not f.bow.visible and not f.arrow.visible and not f.strings[0].visible,
				"buffered skeletal-only kick hides the previous bow and strings"
			)
			f.reset()
		var expected = "LeftFoot"
		for key in ["kick", "f+kick", "b+kick", "d+kick", "ss+kick", "ws+kick"]:
			check(
				f.moves[key].limb == expected,
				"left kick collision follows left foot " + str(id) + " " + key
			)
		if id == 1:
			var right_error = 0.0
			var left_error = 0.0
			var blade_error = 0.0
			for key in ["special", "d+special", "ultimate", "b+cross", "ss+cross"]:
				f.reset()
				f.move = key
				for frame in range(f.data().startup + f.data().active):
					f.frame = frame
					f.pose()
					right_error = maxf(
						right_error,
						(
							(
								f.sword.global_transform
								* Vector3(
									.15, 0, 3.24 if f.data().get("left_lead", false) else 2.22
								)
							)
							. distance_to(f.bone("RightHand"))
						)
					)
					left_error = maxf(
						left_error,
						(
							(
								f.sword.global_transform
								* Vector3(
									.15, 0, 2.22 if f.data().get("left_lead", false) else 3.24
								)
							)
							. distance_to(f.bone("LeftHand"))
						)
					)
					blade_error = maxf(
						blade_error,
						(f.sword.global_transform * Vector3(0, 0, -2.9)).distance_to(
							f.strike_segment()[1]
						)
					)
			check(right_error < .005, "visible sword hilt follows right hand (%.6fm)" % right_error)
			check(left_error < .02, "left hand reaches secondary sword grip (%.6fm)" % left_error)
			check(blade_error < .005, "swept tip follows visible blade (%.6fm)" % blade_error)
			f.present("Uploaded/Victory Idle", .5)
			check(
				not f.sword.visible and not f.sword_source.visible,
				"victory clears the previous attack sword"
			)
			f.present("Sword Ready Preview", .85)
			check(
				f.sword.visible and not f.sword_source.visible,
				"entrance equips one corrected sword"
			)
		f.free()
	print("UPLOADED_TEST_FAILURES ", failures)
	quit(failures)
