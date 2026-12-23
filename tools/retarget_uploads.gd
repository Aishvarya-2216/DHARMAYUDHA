extends SceneTree


# Bake skeletal rotations in rest space onto the existing fighters. Meshes and
# target bone lengths are never replaced. Source FBXs remain outside exports.
func _initialize():
	call_deferred("run")


func normalized(name):
	return String(name).trim_prefix("mixamorig_").trim_prefix("mixamorig:")


func run():
	var report = []
	for id in 2:
		var target = (
			load(
				[
					"res://fighters/Rama_Kodanda_Arrow_Mobile.glb",
					"res://fighters/Ravana_TenHeads_Sword_Mobile.glb"
				][id]
			)
			. instantiate()
		)
		root.add_child(target)
		var dst = target.find_children("*", "Skeleton3D", true, false)[0]
		var player = target.find_children("*", "AnimationPlayer", true, false)[0]
		var template = player.get_animation("Fighting Idle")
		var skeleton_path = String(template.track_get_path(0)).get_slice(":", 0)
		var dst_rot = dst.global_basis.orthonormalized()
		var library = AnimationLibrary.new()
		for file in DirAccess.get_files_at("res://motion_sources"):
			if not file.ends_with(".fbx"):
				continue
			var source = load("res://motion_sources/" + file).instantiate()
			root.add_child(source)
			var src = source.find_children("*", "Skeleton3D", true, false)[0]
			var ap = source.find_children("*", "AnimationPlayer", true, false)[0]
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			var lookup = {}
			for i in src.get_bone_count():
				lookup[normalized(src.get_bone_name(i))] = i
			var count = dst.get_bone_count()
			var mapping = []
			var tracks = []
			var clip = Animation.new()
			var original = ap.get_animation(ap.get_animation_list()[0])
			clip.length = original.length
			for i in count:
				mapping.append(lookup.get(normalized(dst.get_bone_name(i)), -1))
				var t = clip.add_track(Animation.TYPE_ROTATION_3D)
				clip.track_set_path(t, NodePath(skeleton_path + ":" + dst.get_bone_name(i)))
				tracks.append(t)
				var p = clip.add_track(Animation.TYPE_POSITION_3D)
				clip.track_set_path(p, NodePath(skeleton_path + ":" + dst.get_bone_name(i)))
				clip.position_track_insert_key(p, 0, dst.get_bone_rest(i).origin)
			var hip = lookup.Hips
			var dst_hip = dst.find_bone("mixamorig_Hips")
			var src_height = (src.global_transform * src.get_bone_global_rest(hip).origin).y
			var dst_height = (dst.global_transform * dst.get_bone_global_rest(dst_hip).origin).y
			var ratio = dst_height / src_height
			var root_track = clip.add_track(Animation.TYPE_POSITION_3D)
			# Reuse the existing root position track rather than introducing duplicates.
			clip.remove_track(root_track)
			root_track = dst_hip * 2 + 1
			ap.play(ap.get_animation_list()[0])
			var samples = ceili(clip.length * 60)
			var previous = []
			previous.resize(count)
			var max_root = 0.0
			for sample in samples + 1:
				var time = clip.length * sample / samples
				ap.seek(minf(time, clip.length - .00001), true)
				ap.advance(0)
				src.force_update_all_bone_transforms()
				var desired = []
				for i in count:
					var s = mapping[i]
					var basis = dst.get_bone_global_rest(i).basis.orthonormalized()
					if s >= 0:
						var rest = (
							(src.global_basis * src.get_bone_global_rest(s).basis).orthonormalized()
						)
						var pose = (
							(src.global_basis * src.get_bone_global_pose(s).basis).orthonormalized()
						)
						basis = dst_rot.inverse() * (pose * rest.inverse()) * dst_rot * basis
					desired.append(basis.orthonormalized())
				for i in count:
					var parent = dst.get_bone_parent(i)
					var local = desired[i] if parent < 0 else desired[parent].inverse() * desired[i]
					var q = local.get_rotation_quaternion().normalized()
					if previous[i] != null and previous[i].dot(q) < 0:
						q = -q
					previous[i] = q
					clip.rotation_track_insert_key(tracks[i], time, q)
				var delta = (
					src.global_basis
					* (src.get_bone_global_pose(hip).origin - src.get_bone_global_rest(hip).origin)
					* ratio
				)
				max_root = maxf(max_root, delta.length())
				var position = (
					dst.get_bone_rest(dst_hip).origin + dst.global_basis.inverse() * delta
				)
				clip.position_track_insert_key(root_track, time, position)
			var name = file.get_basename()
			library.add_animation(name, clip)
			report.append(
				{
					"fighter": id,
					"clip": name,
					"seconds": clip.length,
					"mapped_bones": mapping.filter(func(v): return v >= 0).size(),
					"root_excursion_m": max_root
				}
			)
			source.free()
		ResourceSaver.save(library, "res://animations/" + ["rama", "ravana"][id] + "_uploaded.res")
		target.free()
	FileAccess.open("/workspace/retarget-report.json", FileAccess.WRITE).store_string(
		JSON.stringify(report, "  ")
	)
	quit()
