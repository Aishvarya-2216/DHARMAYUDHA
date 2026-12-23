extends RefCounted


static func install(anim: AnimationPlayer, sk: Skeleton3D, id: int):
	anim.play("Fighting Idle")
	anim.seek(0, true)
	anim.advance(0)
	var source = anim.get_animation("Fighting Idle")
	var library = AnimationLibrary.new()
	for kind in ["Recoil", "Throw", "Thrown", "Victory"]:
		var clip = Animation.new()
		clip.length = 0.6 if kind == "Recoil" else 1.0
		for track in source.get_track_count():
			if (
				source.track_get_type(track)
				not in [Animation.TYPE_ROTATION_3D, Animation.TYPE_POSITION_3D]
			):
				continue
			var path = source.track_get_path(track)
			var bone = String(path).get_slice(":", 1)
			var index = sk.find_bone(bone)
			if index < 0:
				continue
			if source.track_get_type(track) == Animation.TYPE_POSITION_3D:
				var position_track = clip.add_track(Animation.TYPE_POSITION_3D)
				clip.track_set_path(position_track, path)
				clip.position_track_insert_key(position_track, 0, sk.get_bone_pose_position(index))
				clip.position_track_insert_key(
					position_track, clip.length, sk.get_bone_pose_position(index)
				)
				continue
			var rest = sk.get_bone_pose_rotation(index)
			var offset = Vector3.ZERO
			if "Spine" in bone:
				offset.x = (
					(-0.18 if not id else -0.12)
					if kind == "Recoil"
					else (-0.5 if kind == "Thrown" else 0.02)
				)
			if "Head" in bone and kind == "Recoil":
				offset.x = -0.15 if not id else -0.1
			if "RightArm" in bone:
				if kind == "Throw":
					offset = Vector3(0.2, 0.2 if not id else -0.3, -0.45 if not id else -0.65)
				if kind == "Victory":
					offset = Vector3(-0.2, 0.1, -0.5 if not id else -0.8)
			if "LeftArm" in bone:
				if kind == "Throw":
					offset = Vector3(-0.1, 0.3, 0.4)
				if kind == "Victory":
					offset = Vector3(0.1, 0.2, 0.5 if not id else 0.8)
			if "Hips" in bone and kind == "Thrown":
				offset.x = -0.65
			var t = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(t, path)
			clip.rotation_track_insert_key(t, 0, rest)
			clip.rotation_track_insert_key(
				t, clip.length * 0.33, rest * Quaternion.from_euler(offset)
			)
			clip.rotation_track_insert_key(
				t,
				clip.length,
				rest if kind in ["Recoil", "Throw"] else rest * Quaternion.from_euler(offset)
			)
		library.add_animation(kind, clip)
	anim.add_animation_library("Dharma", library)
