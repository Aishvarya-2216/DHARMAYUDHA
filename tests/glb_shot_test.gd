extends Node
## Stage E verification: Rama (GLB) vs Ravana (GLB) in the real fight scene.
## Captures a windowed frame to %TEMP%/kilo/glb_shot.png and prints numeric
## facing checks (head->toe direction vs Fighter.facing_dir). Run windowed:
##   godot --path . res://tests/glb_shot_test.tscn

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	Game.current_match = {"mode": "cpu", "p1": "rama", "p2": "ravana", "arena": "Lanka Battlefield", "difficulty": 2, "fmt": 1}
	var fight = load("res://scenes/combat/fight.tscn").instantiate()
	add_child(fight)
	await get_tree().create_timer(1.4).timeout
	var p1: Fighter = fight.p1
	var p2: Fighter = fight.p2
	p1.global_position = Vector3(-1.25, 0.05, 0)
	p2.global_position = Vector3(1.25, 0.05, 0)
	p1.velocity = Vector3.ZERO
	p2.velocity = Vector3.ZERO
	await get_tree().create_timer(0.6).timeout
	_report_facing(p1)
	_report_facing(p2)
	p1.start_move_by_button(1, "n", "stand")
	await get_tree().create_timer(0.18).timeout
	print("[CLIP] p1 anim=", p1._glb_anim.current_animation if p1._glb_anim else "none",
		" p2 anim=", p2._glb_anim.current_animation if p2._glb_anim else "none",
		" fps=", Engine.get_frames_per_second())
	await get_tree().create_timer(0.12).timeout
	var img := get_viewport().get_texture().get_image()
	var out := "C:/Users/aish1/AppData/Local/Temp/kilo/glb_shot.png"
	img.save_png(out)
	print("[SHOT] saved ", out, " size=", img.get_size())
	await get_tree().create_timer(0.3).timeout
	get_tree().quit()

func _report_facing(f: Fighter) -> void:
	if f == null or f._glb_visual == null:
		print("[FACE] ", f.def.char_id if f else "?", " no GLB visual")
		return
	var skel = f._glb_visual.find_child("Skeleton3D", true, false)
	if skel == null:
		print("[FACE] ", f.def.char_id, " no Skeleton3D")
		return
	var head_i = skel.find_bone("head")
	var ball_i = skel.find_bone("ball_r")
	var foot_i = skel.find_bone("foot_r")
	if head_i < 0 or ball_i < 0 or foot_i < 0:
		print("[FACE] ", f.def.char_id, " bones missing head/ball/foot")
		return
	var toe_w: Vector3 = skel.global_transform * skel.get_bone_global_pose(ball_i).origin
	var foot_w: Vector3 = skel.global_transform * skel.get_bone_global_pose(foot_i).origin
	var head_w: Vector3 = skel.global_transform * skel.get_bone_global_pose(head_i).origin
	var fwd := (toe_w - foot_w)
	fwd.y = 0
	fwd = fwd.normalized()
	var want = f.facing_dir()
	print("[FACE] ", f.def.char_id, " model_fwd=", fwd, " fighter_fwd=", want,
		" dot=", snappedf(fwd.dot(want), 0.01), " head_y=", snappedf(head_w.y, 2))
