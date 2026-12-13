class_name CombatCamera
extends Node3D
## Side-view Tekken camera: frames both fighters, FOV widens with distance,
## smooth follow, impact shake, optional slow cinematic pull-back on ultimates.
## Add to group "combat_camera" (Fighter looks it up for shake).
## Action response (intensity/FOV punch/dolly toward the struck fighter) adapted
## from ActionCamera in github.com/clintcan/3d-fighter (MIT, Clint Christopher
## Canada) — see ASSET_LICENSES.md. Neutral framing at zero intensity is unchanged.

var target_a: Node3D
var target_b: Node3D
var cam: Camera3D
var follow_speed: float = 4.5
var _shake: float = 0.0
var _noise_t: float = 0.0
var _base_pos: Vector3 = Vector3(0, 3.2, 10)
var _intensity: float = 0.0
var _strength: float = 0.0
var _focus: Node3D = null
var _fov_punch: float = 0.0

func _ready() -> void:
	add_to_group("combat_camera")
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.current = true
	add_child(cam)

func setup(a: Node3D, b: Node3D) -> void:
	target_a = a
	target_b = b
	snap()

func snap() -> void:
	_intensity = 0.0
	_strength = 0.0
	_fov_punch = 0.0
	_focus = null
	if is_instance_valid(target_a) and is_instance_valid(target_b):
		var mid := (target_a.global_position + target_b.global_position) * 0.5
		global_position = _desired_pos(mid, target_a.global_position.distance_to(target_b.global_position))
		_look(mid)
	elif cam:
		cam.global_position = _base_pos
		cam.look_at(Vector3(0, 1.2, 0), Vector3.UP)

func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount, 1.2)

## Action-camera impact: builds intensity toward the struck fighter; heavy
## impacts also punch the FOV in briefly. Purely cosmetic.
func add_impact(amount: float, focus_node: Node3D = null) -> void:
	_intensity = minf(_intensity + amount, 1.0)
	if focus_node != null:
		_focus = focus_node
	if amount >= 0.25:
		_fov_punch = 1.0

func _desired_pos(mid: Vector3, dist: float) -> Vector3:
	var d := clampf(dist * 0.85 + 4.5, 8.0, 17.0)
	# side view perpendicular to the fighter axis (X-dominant arena axis)
	var axis := Vector3.RIGHT
	if is_instance_valid(target_a) and is_instance_valid(target_b):
		var v: Vector3 = target_b.global_position - target_a.global_position
		v.y = 0
		if v.length() > 0.1:
			axis = v.normalized()
	var side := axis.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3(0, 0, 1)
	# keep camera on +Z side for consistent coaching view
	if side.z < 0:
		side = -side
	return mid + side * d * (1.0 - 0.18 * _strength) + Vector3(0, 2.6 + dist * 0.06, 0)

func _look(at: Vector3) -> void:
	if cam:
		cam.look_at(at + Vector3(0, 1.1, 0), Vector3.UP)

func _process(delta: float) -> void:
	if cam == null:
		return
	_noise_t += delta * 30.0
	_intensity = move_toward(_intensity, 0.0, 0.8 * delta)
	var target_strength := smoothstep(0.05, 1.0, _intensity)
	var rate := 8.0 if target_strength > _strength else 2.5
	_strength = lerpf(_strength, target_strength, 1.0 - exp(-rate * delta))
	_fov_punch = move_toward(_fov_punch, 0.0, 4.0 * delta)
	if is_instance_valid(target_a) and is_instance_valid(target_b):
		var mid := (target_a.global_position + target_b.global_position) * 0.5
		var dist := target_a.global_position.distance_to(target_b.global_position)
		var want := _desired_pos(mid, dist)
		global_position = global_position.lerp(want, clampf(delta * follow_speed, 0.0, 1.0))
		var offset := Vector3.ZERO
		if _shake > 0.001:
			offset = Vector3(sin(_noise_t * 1.7), cos(_noise_t * 2.3), sin(_noise_t * 1.3)) * _shake * 0.12
			_shake = maxf(_shake - delta * 2.2, 0.0)
		cam.global_position = global_position + offset
		cam.fov = lerpf(cam.fov, clampf(50.0 + dist * 1.1, 52.0, 72.0) - 3.0 * _fov_punch, delta * 3.0)
		var look_at_point := mid
		if _focus != null and is_instance_valid(_focus) and _strength > 0.01:
			look_at_point = mid.lerp(_focus.global_position, 0.35 * _strength)
		_look(look_at_point)
