extends Node
## Verifies every roster fighter loads its GLB visual with the core clip set.
## Run headless: godot --headless res://tests/glb_all_test.tscn

func _ready() -> void:
	var fighters: Array = []
	for cid in CharacterDatabase.get_all_ids():
		fighters.append(CharacterDatabase.get_def(cid))
	var passed := 0
	var failed := 0
	for def in fighters:
		var f: Fighter = Fighter.new()
		add_child(f)
		f.setup(def, "ai")
		await get_tree().process_frame
		await get_tree().process_frame
		var ok := f._glb_visual != null and f._glb_anim != null
		var clips: PackedStringArray = []
		if ok:
			clips = f._glb_anim.get_animation_list()
			for need in ["idle", "punch_r", "punch_l", "kick_r", "kick_l", "guard", "crouch", "hit", "ult", "victory", "defeat"]:
				if not clips.has(need):
					ok = false
		var skel_ok := false
		if ok:
			var skel = f._glb_visual.find_child("Skeleton3D", true, false)
			skel_ok = skel != null and skel.find_bone("head") >= 0 and skel.find_bone("hand_r") >= 0
			ok = ok and skel_ok
		print(("PASS " if ok else "FAIL ") + str(def.char_id) + " clips=" + str(clips.size()) + " skeleton=" + str(skel_ok))
		if ok:
			passed += 1
		else:
			failed += 1
		f.queue_free()
		await get_tree().process_frame
	print("== GLB ALL RESULT: %d passed, %d failed (of %d) ==" % [passed, failed, fighters.size()])
	get_tree().quit(0 if failed == 0 else 1)
