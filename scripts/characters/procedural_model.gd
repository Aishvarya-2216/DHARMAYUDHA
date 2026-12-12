class_name ProceduralModel
extends Node3D
## Procedural humanoid rig (Section 13). Built from primitives — distinct
## silhouettes per character (height/bulk/crown/tail/weapons/heads).
## Replacement interface: Fighter only talks to this node (animate()); swap
## this subtree for a GLB AnimationPlayer rig later without touching gameplay.
## Limbs are pivot Node3Ds so animation is rotation-only, cheap at 60fps.

var def: CharacterDef
var root: Node3D
var hips: Node3D
var torso: Node3D
var head_pivot: Node3D
var arm_r: Node3D
var arm_l: Node3D
var fore_r: Node3D
var fore_l: Node3D
var leg_r: Node3D
var leg_l: Node3D
var shin_r: Node3D
var shin_l: Node3D
var weapon_mount: Node3D
var aura: MeshInstance3D
var _walk_phase: float = 0.0
var _mats: Dictionary = {}

func _mat(c: Color, metallic: float = 0.0, rough: float = 0.65) -> StandardMaterial3D:
	var k := str(c) + str(metallic)
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	_mats[k] = m
	return m

func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = size; return b

func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 12; s.rings = 8; return s

func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = h; c.radial_segments = 10; return c

func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = rt; c.bottom_radius = rb; c.height = h; c.radial_segments = 12; return c

func build(p_def: CharacterDef) -> void:
	def = p_def
	for ch in get_children():
		remove_child(ch)
		ch.queue_free()
	var bulk: float = def.bulk
	var hs: float = def.height_scale
	scale = Vector3.ONE * hs
	root = Node3D.new(); add_child(root)
	var skin := _mat(def.skin_tone)
	var cloth := _mat(def.cloth_color, 0.05, 0.8)
	var armor := _mat(def.primary_color, 0.55, 0.45)
	var gold := _mat(def.secondary_color, 0.85, 0.3)
	var dark := _mat(Color(0.16, 0.1, 0.08), 0.2, 0.7)

	hips = Node3D.new(); hips.position = Vector3(0, 0.95, 0); root.add_child(hips)
	# dhoti / skirt cone + belt
	_mesh(hips, _cyl(0.24 * bulk, 0.34 * bulk, 0.5), cloth, Vector3(0, -0.18, 0))
	_mesh(hips, _cyl(0.27 * bulk, 0.27 * bulk, 0.12), gold, Vector3(0, 0.08, 0))

	torso = Node3D.new(); torso.position = Vector3(0, 0.12, 0); hips.add_child(torso)
	_mesh(torso, _cyl(0.2 * bulk, 0.27 * bulk, 0.62), armor, Vector3(0, 0.32, 0))
	_mesh(torso, _sphere(0.21 * bulk), armor, Vector3(0, 0.6, 0), Vector3(1.15, 0.55, 0.9))
	# chest sash diagonal trim (sacred thread / armor strap)
	_mesh(torso, _box(Vector3(0.09, 0.7, 0.05)), gold, Vector3(0, 0.36, 0.24 * bulk), Vector3.ONE, Vector3(0, 0, 0.6))
	# shoulder pads
	_mesh(torso, _sphere(0.13 * bulk), gold, Vector3(-0.3 * bulk, 0.58, 0), Vector3(1, 0.7, 1))
	_mesh(torso, _sphere(0.13 * bulk), gold, Vector3(0.3 * bulk, 0.58, 0), Vector3(1, 0.7, 1))

	head_pivot = Node3D.new(); head_pivot.position = Vector3(0, 0.72, 0); torso.add_child(head_pivot)
	_build_head(head_pivot, def, bulk)

	arm_r = _build_arm(torso, 1, bulk, skin, armor, true)
	arm_l = _build_arm(torso, -1, bulk, skin, armor, false)
	# expose forearm pivots created inside _build_arm via groups
	fore_r = arm_r.get_node("Fore")
	fore_l = arm_l.get_node("Fore")
	weapon_mount = fore_r.get_node("Hand")
	_build_weapon(def, weapon_mount, gold, dark)

	leg_r = _build_leg(hips, 1, bulk, skin, cloth)
	leg_l = _build_leg(hips, -1, bulk, skin, cloth)
	shin_r = leg_r.get_node("Shin")
	shin_l = leg_l.get_node("Shin")

	if def.has_tail:
		_build_tail(hips, skin)
	# divine aura shell (ult charge), shader-driven
	aura = MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 1.05; sm.height = 2.4; sm.radial_segments = 16; sm.rings = 10
	aura.mesh = sm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://shaders/divine_aura.gdshader")
	sh.set_shader_parameter("aura_color", def.secondary_color)
	aura.material_override = sh
	aura.position = Vector3(0, 1.25, 0)
	aura.visible = false
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura)

func _build_head(parent: Node3D, d: CharacterDef, bulk: float) -> void:
	var skin := _mat(d.skin_tone)
	var gold := _mat(d.secondary_color, 0.85, 0.3)
	var hair := _mat(Color(0.09, 0.07, 0.06), 0.0, 0.9)
	var dark := _mat(Color(0.1, 0.08, 0.07))
	_mesh(parent, _sphere(0.19), skin, Vector3(0, 0.22, 0), Vector3(0.92, 1.08, 0.98))
	# eyes (small dark spheres, front +Z local forward of model)
	_mesh(parent, _sphere(0.022), dark, Vector3(-0.07, 0.24, 0.16))
	_mesh(parent, _sphere(0.022), dark, Vector3(0.07, 0.24, 0.16))
	# hair cap
	_mesh(parent, _sphere(0.195), hair, Vector3(0, 0.27, -0.015), Vector3(0.95, 1.0, 1.0))
	match d.crown_style:
		1: # royal mukut: tall gold crown + jewel
			_mesh(parent, _cyl(0.09, 0.2, 0.3), gold, Vector3(0, 0.52, 0))
			_mesh(parent, _sphere(0.05), _mat(Color(0.8, 0.1, 0.15), 0.4, 0.25), Vector3(0, 0.7, 0))
			_mesh(parent, _box(Vector3(0.34, 0.07, 0.34)), gold, Vector3(0, 0.38, 0))
		2: # warrior band + crest
			_mesh(parent, _cyl(0.21, 0.22, 0.1), _mat(d.primary_color, 0.4, 0.6), Vector3(0, 0.34, 0))
			_mesh(parent, _box(Vector3(0.05, 0.22, 0.3)), _mat(Color(0.75, 0.12, 0.1)), Vector3(0, 0.48, -0.02))
		3: # Ravana: crown + arc of nine extra small heads
			_mesh(parent, _cyl(0.1, 0.21, 0.26), gold, Vector3(0, 0.5, 0))
			for i in 9:
				var a := lerpf(-1.15, 1.15, float(i) / 8.0)
				var p := Vector3(sin(a) * 0.34, 0.42 + cos(a) * 0.14, -0.08 - absf(a) * 0.05)
				_mesh(parent, _sphere(0.1), skin, p)
				_mesh(parent, _cyl(0.02, 0.1, 0.14), gold, p + Vector3(0, 0.12, 0))
		4: # ascetic topknot
			_mesh(parent, _sphere(0.09), hair, Vector3(0, 0.42, 0))
		_: # hair bun ruins ascetic
			_mesh(parent, _sphere(0.08), hair, Vector3(0, 0.4, -0.05))
	if d.has_tail:
		# vanara: brow ridge + ears
		_mesh(parent, _box(Vector3(0.26, 0.06, 0.08)), skin, Vector3(0, 0.3, 0.14))
		_mesh(parent, _sphere(0.05), skin, Vector3(-0.19, 0.24, 0))
		_mesh(parent, _sphere(0.05), skin, Vector3(0.19, 0.24, 0))

func _build_arm(parent: Node3D, side: int, bulk: float, skin: Material, armor: Material, _is_r: bool) -> Node3D:
	var sh := Node3D.new()
	sh.name = "Shoulder"
	sh.position = Vector3(0.3 * bulk * side, 0.56, 0)
	parent.add_child(sh)
	_mesh(sh, _capsule(0.075 * bulk, 0.42), skin, Vector3(0, -0.18, 0))
	var fore := Node3D.new()
	fore.name = "Fore"
	fore.position = Vector3(0, -0.38, 0)
	sh.add_child(fore)
	_mesh(fore, _capsule(0.062 * bulk, 0.38), skin, Vector3(0, -0.16, 0))
	_mesh(fore, _cyl(0.075 * bulk, 0.075 * bulk, 0.14), _mat(Color(0.85, 0.68, 0.25), 0.8, 0.35), Vector3(0, -0.06, 0))
	var hand := Node3D.new()
	hand.name = "Hand"
	hand.position = Vector3(0, -0.34, 0)
	fore.add_child(hand)
	_mesh(hand, _sphere(0.075 * bulk), skin, Vector3.ZERO)
	return sh

func _build_leg(parent: Node3D, side: int, bulk: float, skin: Material, cloth: Material) -> Node3D:
	var hip := Node3D.new()
	hip.name = "Hip"
	hip.position = Vector3(0.13 * bulk * side, -0.05, 0)
	parent.add_child(hip)
	_mesh(hip, _capsule(0.09 * bulk, 0.46), skin, Vector3(0, -0.22, 0))
	var shin := Node3D.new()
	shin.name = "Shin"
	shin.position = Vector3(0, -0.44, 0)
	hip.add_child(shin)
	_mesh(shin, _capsule(0.07 * bulk, 0.42), skin, Vector3(0, -0.2, 0))
	_mesh(shin, _box(Vector3(0.11, 0.07, 0.24)), _mat(Color(0.4, 0.25, 0.12)), Vector3(0, -0.42, 0.05))
	return hip

func _build_tail(parent: Node3D, skin: Material) -> void:
	var seg := Node3D.new()
	seg.position = Vector3(0, -0.05, -0.2)
	seg.rotation = Vector3(0.7, 0, 0)
	parent.add_child(seg)
	var pos := Vector3.ZERO
	for i in 4:
		var n := Node3D.new()
		n.position = pos
		n.rotation = Vector3(0.55, 0, 0.12 * sin(float(i)))
		seg.add_child(n)
		_mesh(n, _capsule(0.045, 0.3), skin, Vector3(0, 0.1, 0))
		pos = Vector3(0, 0.26, -0.1)
		seg = n
	_mesh(seg, _sphere(0.07), _mat(Color(0.25, 0.18, 0.12)), Vector3(0, 0.22, 0))

func _build_weapon(d: CharacterDef, mount: Node3D, gold: Material, dark: Material) -> void:
	var steel := _mat(Color(0.75, 0.78, 0.85), 0.9, 0.25)
	var wood := _mat(Color(0.42, 0.28, 0.14), 0.0, 0.8)
	var b := d.bulk
	match d.archetype:
		"archer":
			var bow := MeshInstance3D.new()
			var tor := TorusMesh.new(); tor.inner_radius = 0.55 * b; tor.outer_radius = 0.68 * b; tor.rings = 20; tor.ring_segments = 8
			bow.mesh = tor
			bow.material_override = gold
			bow.position = Vector3(0.1, 0.1, 0.35)
			bow.scale = Vector3(0.45, 1.35, 1.0)
			bow.rotation = Vector3(0, 0, 0.2)
			mount.add_child(bow)
			_mesh(mount, _box(Vector3(0.015, 1.45 * b, 0.015)), _mat(Color(0.9, 0.9, 0.85)), Vector3(0.1, 0.1, 0.36))
			_mesh(mount, _cyl(0.015, 0.015, 0.8), wood, Vector3(0.05, 0.05, 0.5), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
		"gada":
			_mesh(mount, _cyl(0.03, 0.035, 0.55), gold, Vector3(0, 0.2, 0))
			_mesh(mount, _sphere(0.16 * b), steel, Vector3(0, 0.55, 0))
			for i in 6:
				var a := TAU * float(i) / 6.0
				_mesh(mount, _box(Vector3(0.05, 0.12, 0.05)), gold, Vector3(cos(a) * 0.16 * b, 0.55 + sin(a) * 0.16 * b, 0), Vector3.ONE, Vector3(0, 0, a))
		"grappler", "agile":
			_mesh(mount, _sphere(0.1 * b), skin_mat(d), Vector3(0, 0.02, 0.05))
			_mesh(mount, _cyl(0.08 * b, 0.09 * b, 0.1), gold, Vector3(0, -0.03, 0))
		"illusion":
			_mesh(mount, _cyl(0.025, 0.03, 0.5), dark, Vector3(0, 0.18, 0))
			_mesh(mount, _sphere(0.09), _mat(Color(0.55, 0.2, 0.9), 0.3, 0.3), Vector3(0, 0.48, 0))
		"heavy":
			_mesh(mount, _cyl(0.035, 0.04, 0.6), wood, Vector3(0, 0.22, 0))
			_mesh(mount, _sphere(0.19 * b), dark, Vector3(0, 0.62, 0))
			_mesh(mount, _box(Vector3(0.1, 0.2, 0.1)), steel, Vector3(0, 0.82, 0))
		"spear":
			if d.char_id == &"parashurama":
				_mesh(mount, _cyl(0.03, 0.035, 0.85), wood, Vector3(0, 0.3, 0))
				_mesh(mount, _box(Vector3(0.05, 0.4, 0.3)), steel, Vector3(0, 0.72, 0.12))
			else:
				_mesh(mount, _cyl(0.025, 0.03, 1.15), wood, Vector3(0, 0.35, 0))
				_mesh(mount, _cyl(0.001, 0.05, 0.3), steel, Vector3(0, 1.05, 0))
		_: # swordsman
			_mesh(mount, _box(Vector3(0.05, 0.22, 0.05)), dark, Vector3(0, 0.05, 0))
			_mesh(mount, _box(Vector3(0.18, 0.04, 0.04)), gold, Vector3(0, 0.17, 0))
			_mesh(mount, _box(Vector3(0.035, 0.85, 0.09)), steel, Vector3(0, 0.62, 0))
			_mesh(mount, _cyl(0.001, 0.04, 0.15), steel, Vector3(0, 1.1, 0))
	if d.char_id == &"hanuman":
		_mesh(mount, _sphere(0.11), gold, Vector3(0, -0.05, 0))

func skin_mat(d: CharacterDef) -> Material:
	return _mat(d.skin_tone)

## Procedural animation. state_name: idle/move/attack/block/hit/air/victory/defeat/ult
## attack_kind: light/heavy/low/high/special/punch/shoot; attack_t: 0..1 progress.
func animate(delta: float, state_name: String, speed2d: float, attack_kind: String, attack_t: float, time: float) -> void:
	if root == null:
		return
	var moving := speed2d > 0.4
	if moving:
		_walk_phase += delta * (4.0 + speed2d * 1.4)
	else:
		_walk_phase = lerpf(_walk_phase, 0.0, delta * 8.0)
	var sw := sin(_walk_phase) * (0.55 if moving else 0.0)
	leg_r.rotation.x = sw
	leg_l.rotation.x = -sw
	shin_r.rotation.x = maxf(0.0, -sw) * 0.7 + 0.06
	shin_l.rotation.x = maxf(0.0, sw) * 0.7 + 0.06
	var bob := absf(cos(_walk_phase)) * 0.05 if moving else sin(time * 2.0) * 0.015
	hips.position.y = 0.95 + bob + (sin(time * 2.0) * 0.01 if not moving else 0.0)
	arm_l.rotation.x = -sw * 0.7 if moving else sin(time * 2.0) * 0.06
	arm_l.rotation.z = 0.12
	arm_r.rotation.z = -0.12
	fore_l.rotation.x = -0.25 - (maxf(0.0, sw) * 0.3 if moving else 0.0)
	fore_r.rotation.x = -0.25 - (maxf(0.0, -sw) * 0.3 if moving else 0.0)
	head_pivot.rotation.x = 0.03
	match state_name:
		"idle", "move":
			arm_r.rotation.x = sw * 0.7 if moving else sin(time * 2.0 + 1.0) * 0.06
			torso.rotation.x = 0.06 if moving else 0.0
		"crouch":
			hips.position.y = lerpf(hips.position.y, 0.62, delta * 12.0)
			leg_r.rotation.x = -1.1; leg_l.rotation.x = -0.9
			shin_r.rotation.x = 1.5; shin_l.rotation.x = 1.3
			torso.rotation.x = 0.35
			arm_r.rotation.x = -0.7; arm_l.rotation.x = -0.5
			head_pivot.rotation.x = 0.1
		"block":
			arm_r.rotation.x = -1.25; fore_r.rotation.x = -0.7
			arm_l.rotation.x = -1.15; fore_l.rotation.x = -0.85
			torso.rotation.x = 0.18
			leg_r.rotation.x = 0.25; leg_l.rotation.x = -0.3
		"hit":
			torso.rotation.x = -0.3
			head_pivot.rotation.x = -0.45
			arm_r.rotation.x = 0.7; arm_l.rotation.x = 0.5
		"air":
			leg_r.rotation.x = 0.5; leg_l.rotation.x = -0.35
			arm_r.rotation.x = -2.4; arm_l.rotation.x = -0.9
			fore_r.rotation.x = -0.4
		"downed":
			root.rotation.x = lerpf(root.rotation.x, -PI / 2.1, delta * 7.0)
			arm_r.rotation.x = 1.2; arm_l.rotation.x = -0.9
			leg_r.rotation.x = 0.2; leg_l.rotation.x = -0.15
			torso.rotation.x = 0.1
		"attack":
			_play_attack(attack_kind, attack_t)
		"ult":
			arm_r.rotation.x = -2.9; arm_l.rotation.x = -2.6
			torso.rotation.x = -0.12
		"victory":
			arm_r.rotation.x = -3.0 + sin(time * 5.0) * 0.15
			arm_l.rotation.x = -0.6
			head_pivot.rotation.x = -0.18
			hips.position.y = 0.95 + absf(sin(time * 5.0)) * 0.08
		"defeat":
			root.rotation.x = lerpf(root.rotation.x, -PI / 2.15, delta * 5.0)
			arm_r.rotation.x = 0.4; arm_l.rotation.x = -0.5
		_:
			torso.rotation.x = lerpf(torso.rotation.x, 0.0, delta * 10.0)
	if state_name != "defeat" and state_name != "downed":
		root.rotation.x = lerpf(root.rotation.x, 0.0, delta * 8.0)

func _play_attack(kind: String, t: float) -> void:
	var wind := sin(clampf(t, 0.0, 1.0) * PI) # 0->1->0 swing envelope
	match kind:
		"shoot", "special", "ult":
			arm_l.rotation.x = -1.5 * wind - 0.2
			fore_l.rotation.x = -0.2
			arm_r.rotation.x = -1.1 * wind + 0.5 * (1.0 - wind)
			fore_r.rotation.x = -1.2 * wind
			torso.rotation.y = -0.35 * wind
		"punch_l":
			arm_l.rotation.x = -1.6 * wind
			fore_l.rotation.x = -0.1 * wind
			arm_r.rotation.x = 0.4 * wind
			torso.rotation.y = 0.3 * wind
			torso.rotation.x = 0.12 * wind
		"punch_r":
			arm_r.rotation.x = -1.6 * wind
			fore_r.rotation.x = -0.1 * wind
			arm_l.rotation.x = 0.4 * wind
			torso.rotation.y = -0.3 * wind
			torso.rotation.x = 0.12 * wind
		"kick_l":
			leg_l.rotation.x = -1.5 * wind
			shin_l.rotation.x = 0.3 * wind
			arm_r.rotation.x = 0.6 * wind
			torso.rotation.x = -0.15 * wind
		"kick_r":
			leg_r.rotation.x = -1.5 * wind
			shin_r.rotation.x = 0.3 * wind
			arm_l.rotation.x = 0.6 * wind
			torso.rotation.x = -0.15 * wind
		"launcher":
			arm_r.rotation.x = -2.6 * wind
			fore_r.rotation.x = -0.3 * wind
			leg_r.rotation.x = -0.9 * wind
			torso.rotation.x = -0.25 * wind
		"throw", "grapple":
			arm_r.rotation.x = -1.4 * wind; arm_l.rotation.x = -1.4 * wind
			fore_r.rotation.x = -0.3; fore_l.rotation.x = -0.3
			torso.rotation.x = 0.45 * wind
			leg_r.rotation.x = -0.4 * wind; leg_l.rotation.x = 0.3 * wind
		"weapon":
			arm_r.rotation.x = lerpf(0.9, -2.1, clampf(t * 2.2, 0.0, 1.0)) if t < 0.5 else lerpf(-2.1, -0.8, (t - 0.5) / 0.5)
			fore_r.rotation.x = -0.4
			arm_l.rotation.x = 0.5 * wind
			torso.rotation.y = -0.4 * wind
			torso.rotation.x = 0.25 * wind
		"heavy", "overhead":
			arm_r.rotation.x = lerpf(0.8, -2.2, clampf(t * 2.2, 0.0, 1.0)) if t < 0.45 else lerpf(-2.2, -0.7, (t - 0.45) / 0.55)
			fore_r.rotation.x = -0.5
			torso.rotation.x = 0.35 * wind
		"low", "sweep":
			arm_r.rotation.x = -0.7; torso.rotation.x = 0.55 * wind
			leg_r.rotation.x = -0.8 * wind; leg_l.rotation.x = 0.4 * wind
		_: # light punch / slash
			arm_r.rotation.x = -1.5 * wind
			fore_r.rotation.x = -0.15 * wind
			arm_l.rotation.x = 0.5 * wind
			torso.rotation.y = -0.3 * wind
			torso.rotation.x = 0.15 * wind

func set_aura(on: bool) -> void:
	if aura:
		aura.visible = on
