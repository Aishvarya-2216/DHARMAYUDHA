class_name GlbVisual
extends RefCounted
## Shared loader for the MPFB-generated GLB fighters outside combat
## (main-menu backdrop, character-select previews). Returns a wrapper
## Node3D whose child is the instanced GLB with the sidecar yaw applied
## and the looping idle clip playing, or null when no GLB exists (callers
## fall back to ProceduralModel). In fight, Fighter uses the same pattern
## via _try_load_glb_visual().
##
## Facing cheat-sheet (measured, see tests/glb_shot_test): the wrapper's
## sidecar yaw (PI) makes the model face Godot +X. So a preview that must
## face +X uses rotation.y = PI; facing -X uses rotation.y = 0.

static func create(char_id: String) -> Node3D:
	var base := "res://assets/models/characters/" + char_id
	if not ResourceLoader.exists(base + ".glb"):
		return null
	var packed = load(base + ".glb") as PackedScene
	if packed == null:
		push_warning("GlbVisual: load failed for " + base + ".glb")
		return null
	var inst = packed.instantiate()
	var wrapper := Node3D.new()
	wrapper.name = "GlbVisual_" + char_id
	wrapper.add_child(inst)
	var yaw := 0.0
	if FileAccess.file_exists(base + ".json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		if j is Dictionary:
			yaw = float(j.get("yaw_offset_rad", 0.0))
	wrapper.rotation.y = yaw
	var anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim != null and anim.has_animation("idle"):
		var clip = anim.get_animation("idle")
		if clip != null:
			clip.loop_mode = Animation.LOOP_LINEAR
		anim.play("idle")
	return wrapper
