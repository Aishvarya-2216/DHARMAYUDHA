class_name ExplorationController
extends Node
## Third-person exploration controller (Section 10), separate from the duel
## controller. Drives a Fighter body camera-relative: WASD/arrows move relative
## to camera yaw, Shift sprint, Space jump, mouse/Q-E rotate camera rig.
## In story mode Fighter delegates locomotion here while combat_active == false.

var cam_yaw: float = 0.0
var cam_pitch: float = -0.32
var rig: Node3D = null ## SpringArm rig, reparented/moved by StoryManager
var dist: float = 7.0
var _mouse_captured: bool = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _mouse_captured:
		cam_yaw -= event.relative.x * 0.0035
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.0025, -1.1, 0.25)
	if event is InputEventKey and event.pressed and event.keycode == KEY_C:
		_mouse_captured = not _mouse_captured
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _mouse_captured else Input.MOUSE_MODE_VISIBLE

func step(body: CharacterBody3D, inp: Dictionary, delta: float) -> void:
	# camera-relative wish direction
	var fwd_in := float(inp.get("expl_fwd", inp.get("fwd", 0.0)))
	var side_in := float(inp.get("expl_side", inp.get("side", 0.0)))
	# StoryManager feeds camera-relative axes via expl_* when active player;
	# keyboard fallback: raw WASD relative to cam_yaw.
	if body.get("control_mode") == "player1":
		if Input.is_key_pressed(KEY_Q):
			cam_yaw += delta * 1.8
		if Input.is_key_pressed(KEY_E) and not inp.get("interact", false):
			pass # E is secondary/interact context; camera via mouse/Q only in explore
		if fwd_in == 0.0 and side_in == 0.0:
			if Input.is_key_pressed(KEY_W): fwd_in += 1.0
			if Input.is_key_pressed(KEY_S): fwd_in -= 1.0
			if Input.is_key_pressed(KEY_A): side_in -= 1.0
			if Input.is_key_pressed(KEY_D): side_in += 1.0
	var cam_basis := Basis(Vector3.UP, cam_yaw)
	var wish: Vector3 = (cam_basis * Vector3(side_in, 0, -fwd_in))
	if wish.length() > 1.0:
		wish = wish.normalized()
	var sprint := bool(inp.get("sprint", false)) or Input.is_key_pressed(KEY_SHIFT)
	var speed := 5.0 * (1.6 if sprint else 1.0)
	var fighter = body
	if fighter.get("def") != null:
		speed = float(fighter.def.move_speed) * (1.5 if sprint else 0.95)
	body.velocity.x = wish.x * speed
	body.velocity.z = wish.z * speed
	if wish.length() > 0.1:
		var target_yaw := atan2(-wish.x, -wish.z)
		body.rotation.y = lerp_angle(body.rotation.y, target_yaw, delta * 10.0)
	if bool(inp.get("jump", false)) and body.is_on_floor():
		fighter.set("_vel_y", 9.0)
	# camera rig follow
	if rig != null and is_instance_valid(rig):
		rig.global_position = body.global_position + Vector3(0, 1.6, 0)
		rig.rotation = Vector3(cam_pitch, cam_yaw, 0)

func make_rig(parent: Node) -> Node3D:
	rig = Node3D.new()
	rig.name = "StoryCameraRig"
	var arm := SpringArm3D.new()
	arm.spring_length = dist
	arm.margin = 0.3
	arm.rotation.x = cam_pitch
	rig.add_child(arm)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.current = true
	arm.add_child(cam)
	parent.add_child(rig)
	return rig
