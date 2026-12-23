extends SceneTree
const CLIPS = [
	"Lead Jab",
	"Cross Punch",
	"Hook",
	"Mma Kick",
	"Roundhouse Kick",
	"Leg Sweep",
	"Meia Lua De Frente",
	"Martelo 2",
	"Surprise Uppercut"
]


func _initialize():
	call_deferred("run")


func swapped(name):
	if "Left" in name:
		return name.replace("Left", "Right")
	if "Right" in name:
		return name.replace("Right", "Left")
	return name


func run():
	DirAccess.make_dir_recursive_absolute("res://animations")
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
		var anim = rig.find_children("*", "AnimationPlayer", true, false)[0]
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rest = []
		var counterparts = []
		for i in sk.get_bone_count():
			rest.append(sk.get_bone_global_rest(i))
			counterparts.append(sk.find_bone(swapped(sk.get_bone_name(i))))
		var reflection = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
		var library = AnimationLibrary.new()
		for name in CLIPS:
			var source = anim.get_animation(name)
			var skeleton_path = ""
			for track in source.get_track_count():
				if source.track_get_type(track) == Animation.TYPE_ROTATION_3D:
					skeleton_path = String(source.track_get_path(track)).get_slice(":", 0)
					break
			var clip = Animation.new()
			clip.length = source.length
			var tracks = []
			for i in sk.get_bone_count():
				var indices = []
				for type in [
					Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D
				]:
					var t = clip.add_track(type)
					clip.track_set_path(t, NodePath(skeleton_path + ":" + sk.get_bone_name(i)))
					indices.append(t)
				tracks.append(indices)
			anim.play(name)
			var count = ceili(source.length * 60)
			for sample in range(count + 1):
				var time = source.length * sample / count
				anim.seek(minf(time, source.length - 0.00001), true)
				anim.advance(0)
				var sampled = []
				var mirrored = []
				for i in sk.get_bone_count():
					sampled.append(sk.get_bone_global_pose(i))
				for i in sk.get_bone_count():
					var other = counterparts[i] if counterparts[i] >= 0 else i
					mirrored.append(
						(
							reflection
							* sampled[other]
							* rest[other].affine_inverse()
							* reflection
							* rest[i]
						)
					)
				for i in sk.get_bone_count():
					var parent = sk.get_bone_parent(i)
					var pose = (
						mirrored[parent].affine_inverse() * mirrored[i]
						if parent >= 0
						else mirrored[i]
					)
					clip.position_track_insert_key(tracks[i][0], time, pose.origin)
					clip.rotation_track_insert_key(
						tracks[i][1], time, pose.basis.orthonormalized().get_rotation_quaternion()
					)
					clip.scale_track_insert_key(tracks[i][2], time, pose.basis.get_scale())
			for track in source.get_track_count():
				var path = source.track_get_path(track)
				var is_bone = (
					path.get_subname_count() > 0 and sk.find_bone(String(path.get_subname(0))) >= 0
				)
				if not is_bone:
					source.copy_track(track, clip)
			library.add_animation(name, clip)
		var path = "res://animations/" + (["rama", "ravana"][id]) + "_mirrored.res"
		print("MIRROR_BAKE ", path, " ", ResourceSaver.save(library, path))
		rig.queue_free()
		await process_frame
	quit()
