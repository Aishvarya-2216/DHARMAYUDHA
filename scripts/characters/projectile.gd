class_name Projectile
extends Area3D
## Homing-lite arrow/astra. Host/event-driven: applies damage once via id set.
signal hit_target(target: Fighter)

var damage: float = 12.0
var speed: float = 26.0
var direction: Vector3 = Vector3.FORWARD
var target: Fighter
var owner_fighter: Fighter
var kind: String = "arrow"
var life: float = 3.0
var _hit_done: bool = false
var _spin: float = 0.0

func setup(p_owner: Fighter, p_target: Fighter, p_damage: float, p_kind: String, p_speed: float) -> void:
	owner_fighter = p_owner
	target = p_target
	damage = p_damage
	kind = p_kind
	speed = p_speed
	collision_layer = 8
	collision_mask = 4
	monitoring = true
	monitorable = false
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.45 if kind != "brahmastra" else 0.8
	col.shape = sph
	add_child(col)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	var r := 0.09 if kind != "brahmastra" else 0.28
	sm.radius = r; sm.height = r * 2.0; sm.radial_segments = 10; sm.rings = 6
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.8, 0.3) if kind != "maya" else Color(0.7, 0.3, 1.0)
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if kind == "arrow":
		var shaft := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.015; cm.bottom_radius = 0.015; cm.height = 0.7; cm.radial_segments = 6
		shaft.mesh = cm
		shaft.material_override = m
		shaft.rotation.x = PI / 2.0
		add_child(shaft)
	var light := OmniLight3D.new()
	light.light_color = m.albedo_color
	light.light_energy = 1.2
	light.omni_range = 3.0
	light.shadow_enabled = false
	add_child(light)
	body_entered.connect(_on_body)
	area_entered.connect(_on_area)

func _physics_process(delta: float) -> void:
	if _hit_done:
		return
	life -= delta
	if life <= 0.0 or global_position.y < -2.0:
		queue_free()
		return
	var aim := direction
	if is_instance_valid(target) and not target._defeated:
		var to: Vector3 = (target.global_position + Vector3(0, 1.2, 0)) - global_position
		var homing := 2.2 if kind != "arrow" else 1.1
		if kind == "brahmastra":
			homing = 3.2
		aim = (direction * (1.0 - homing * delta) + to.normalized() * homing * delta).normalized()
	direction = aim
	global_position += direction * speed * delta
	if direction.length_squared() > 0.001:
		look_at(global_position + direction, Vector3.UP)
	_spin += delta * 18.0
	if is_instance_valid(target) and global_position.distance_to(target.global_position + Vector3(0, 1.1, 0)) < 0.85:
		_apply(target)

func _on_body(b: Node3D) -> void:
	if b is Fighter and b != owner_fighter:
		_apply(b)

func _on_area(a: Area3D) -> void:
	var p = a.get_parent()
	if p is Fighter and p != owner_fighter:
		_apply(p)

func _apply(t: Fighter) -> void:
	if _hit_done or t == null or t._defeated:
		return
	_hit_done = true
	hit_target.emit(t)
	if is_instance_valid(owner_fighter):
		owner_fighter.apply_projectile_damage(t, damage, kind, global_position)
	queue_free()
