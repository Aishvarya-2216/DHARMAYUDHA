class_name ArenaBuilder
extends RefCounted
## Procedural arena construction (Section 11): ground + collision, invisible
## boundary walls, pillars/trees/palaces/mountains/water by config, torches
## (capped lights for 4GB VRAM), spawn markers, falling-petal particles.
## Returns {"spawn1":Vector3,"spawn2":Vector3,"root":Node3D}

static func build(arena_id: String, particle_ratio: float = 1.0) -> Dictionary:
	var cfg: Dictionary = ArenaDatabase.get_arena(arena_id)
	var root := Node3D.new()
	root.name = "Arena_" + arena_id.replace(" ", "_")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(arena_id)

	var ground_c: Color = cfg["ground"]
	var trim_c: Color = cfg["trim"]
	var gmat := _mat(ground_c, 0.0, 0.9)
	# main ground slab 40x40 with collision
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var gcol := CollisionShape3D.new()
	var gbox := BoxShape3D.new(); gbox.size = Vector3(40, 1, 40)
	gcol.shape = gbox; gcol.position = Vector3(0, -0.5, 0)
	body.add_child(gcol)
	root.add_child(body)
	_add_box(root, Vector3(40, 0.2, 40), Vector3(0, -0.05, 0), gmat, false)
	# inlay ring (gold trim circle approximated by torus flat)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new(); tor.inner_radius = 5.6; tor.outer_radius = 6.1; tor.rings = 40; tor.ring_segments = 6
	ring.mesh = tor
	ring.material_override = _mat(trim_c, 0.7, 0.35)
	ring.position = Vector3(0, 0.08, 0)
	ring.rotation.x = PI / 2.0
	root.add_child(ring)
	var ring2 := MeshInstance3D.new()
	ring2.mesh = tor
	ring2.material_override = ring.material_override
	ring2.position = Vector3(0, 0.08, 0)
	ring2.scale = Vector3.ONE * 2.3
	ring2.rotation.x = PI / 2.0
	root.add_child(ring2)
	# tile scatter (cheap detail, pooled count by arena size)
	for i in 40:
		var x := rng.randf_range(-17, 17)
		var z := rng.randf_range(-17, 17)
		if Vector2(x, z).length() < 6.5:
			continue
		_add_box(root, Vector3(rng.randf_range(0.8, 2.0), 0.06, rng.randf_range(0.8, 2.0)), Vector3(x, 0.03, z), _mat(ground_c.darkened(rng.randf_range(0.05, 0.25))), false)

	# invisible boundary walls at +-15 fighter bounds (+visual low parapet)
	_add_wall(root, Vector3(0, 2, -15.5), Vector3(32, 4, 0.8))
	_add_wall(root, Vector3(0, 2, 15.5), Vector3(32, 4, 0.8))
	_add_wall(root, Vector3(-15.5, 2, 0), Vector3(0.8, 4, 32))
	_add_wall(root, Vector3(15.5, 2, 0), Vector3(0.8, 4, 32))
	var parapet := _mat(trim_c.darkened(0.3), 0.3, 0.6)
	_add_box(root, Vector3(31, 0.5, 0.6), Vector3(0, 0.25, -15.2), parapet)
	_add_box(root, Vector3(31, 0.5, 0.6), Vector3(0, 0.25, 15.2), parapet)
	_add_box(root, Vector3(0.6, 0.5, 31), Vector3(-15.2, 0.25, 0), parapet)
	_add_box(root, Vector3(0.6, 0.5, 31), Vector3(15.2, 0.25, 0), parapet)

	# pillars ring
	var pillar_n := int(cfg.get("pillars", 0))
	for i in pillar_n:
		var a := TAU * float(i) / maxf(float(pillar_n), 1.0)
		var r := 12.5
		_pillar(root, Vector3(cos(a) * r, 0, sin(a) * r), trim_c)
	# trees
	var tree_n := int(cfg.get("trees", 0))
	for i in tree_n:
		var a := rng.randf_range(0, TAU)
		var r := rng.randf_range(13.5, 19.0)
		_tree(root, Vector3(cos(a) * r, 0, sin(a) * r), rng)
	# palace backdrop blocks with domes (outside walls, north side + corners)
	var pal_n := int(cfg.get("palace", 0))
	for i in pal_n:
		var x := -12.0 + float(i) * (24.0 / maxf(float(maxi(pal_n - 1, 1)), 1.0))
		_palace(root, Vector3(x, 0, -20.5 - rng.randf_range(0, 3)), trim_c, rng)
	# mountains far ring
	var mtn_n := int(cfg.get("mountains", 0))
	for i in mtn_n:
		var a := TAU * float(i) / maxf(float(mtn_n), 1.0) + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(30, 44)
		_mountain(root, Vector3(cos(a) * r, 0, sin(a) * r), rng, arena_id == "Himalayan Mountains")
	# water plane (river / ocean / Setu)
	if bool(cfg.get("water", false)):
		var w := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(90, 90)
		w.mesh = pm
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.15, 0.35, 0.55, 0.82)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.metallic = 0.6; wm.roughness = 0.15
		w.material_override = wm
		w.position = Vector3(0, -0.35, 0)
		root.add_child(w)
		if arena_id == "Rama Setu":
			# stone bridge causeway
			for i in 18:
				_add_box(root, Vector3(2.2, 0.5, 3.2), Vector3(-17 + float(i) * 2.0, 0.05, rng.randf_range(-0.4, 0.4)), _mat(Color(0.6, 0.52, 0.38), 0, 0.9), true)
	# torches (emissive + capped omni lights: max 4 lights)
	var torch_n := int(cfg.get("torches", 0))
	var lights_made := 0
	for i in torch_n:
		var a := TAU * float(i) / maxf(float(torch_n), 1.0) + 0.2
		var r := 10.5
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		_torch(root, pos, lights_made < 4)
		if lights_made < 4:
			lights_made += 1
	# banners (crimson/saffron cloth boxes on poles at sides)
	_banner(root, Vector3(-9, 0, -13), Color(0.8, 0.12, 0.1))
	_banner(root, Vector3(9, 0, -13), Color(0.95, 0.55, 0.1))
	# divine petal particles
	if particle_ratio > 0.05:
		var p := GPUParticles3D.new()
		p.amount = int(120 * particle_ratio)
		p.lifetime = 6.0
		p.position = Vector3(0, 7, 0)
		var pm2 := ParticleProcessMaterial.new()
		pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm2.emission_box_extents = Vector3(16, 1, 16)
		pm2.direction = Vector3(0, -1, 0)
		pm2.spread = 25.0
		pm2.initial_velocity_min = 0.4
		pm2.initial_velocity_max = 0.9
		pm2.gravity = Vector3(0, -0.25, 0)
		pm2.scale_min = 0.05; pm2.scale_max = 0.12
		p.process_material = pm2
		var q := QuadMesh.new(); q.size = Vector2(0.1, 0.14)
		var qm := StandardMaterial3D.new()
		qm.albedo_color = Color(1.0, 0.8, 0.35, 0.85)
		qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		q.material = qm
		p.draw_pass_1 = q
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(p)
	# spawn markers
	var s1 := Marker3D.new(); s1.name = "Spawn1"; s1.position = Vector3(-4.5, 0.1, 0); root.add_child(s1)
	var s2 := Marker3D.new(); s2.name = "Spawn2"; s2.position = Vector3(4.5, 0.1, 0); root.add_child(s2)
	return {"root": root, "spawn1": s1.position, "spawn2": s2.position, "config": cfg}

static func _mat(c: Color, metallic: float = 0.0, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	return m

static func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, with_collision: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if with_collision:
		var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sb := BoxShape3D.new(); sb.size = size
		cs.shape = sb
		b.add_child(cs)
		b.position = pos
		parent.add_child(b)
	return mi

static func _add_wall(parent: Node, pos: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sb := BoxShape3D.new(); sb.size = size
	cs.shape = sb
	b.add_child(cs)
	b.position = pos
	parent.add_child(b)

static func _pillar(parent: Node, pos: Vector3, trim: Color) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var stone := _mat(Color(0.75, 0.65, 0.5))
	var gold := _mat(trim, 0.6, 0.4)
	_add_box(n, Vector3(1.1, 0.5, 1.1), Vector3(0, 0.25, 0), stone, true)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.32; cm.bottom_radius = 0.42; cm.height = 4.6; cm.radial_segments = 10
	shaft.mesh = cm; shaft.material_override = stone; shaft.position = Vector3(0, 2.8, 0)
	n.add_child(shaft)
	_add_box(n, Vector3(1.2, 0.4, 1.2), Vector3(0, 5.2, 0), gold, false)
	_add_box(n, Vector3(0.9, 0.35, 0.9), Vector3(0, 5.55, 0), stone, false)

static func _tree(parent: Node, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.22; cm.bottom_radius = 0.38; cm.height = 3.2; cm.radial_segments = 8
	trunk.mesh = cm; trunk.material_override = _mat(Color(0.35, 0.22, 0.12)); trunk.position = Vector3(0, 1.6, 0)
	trunk.rotation.z = rng.randf_range(-0.08, 0.08)
	n.add_child(trunk)
	var leaf := _mat(Color(0.2, 0.45, 0.15).lerp(Color(0.45, 0.55, 0.15), rng.randf()))
	for i in 3:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = rng.randf_range(1.1, 1.8); sm.height = sm.radius * 2.0; sm.radial_segments = 10; sm.rings = 6
		s.mesh = sm; s.material_override = leaf
		s.position = Vector3(rng.randf_range(-0.9, 0.9), 3.4 + float(i) * 0.8, rng.randf_range(-0.9, 0.9))
		s.scale = Vector3(1, 0.75, 1)
		n.add_child(s)

static func _palace(parent: Node, pos: Vector3, trim: Color, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var wall := _mat(Color(0.8, 0.68, 0.48), 0.1, 0.7)
	var gold := _mat(trim, 0.7, 0.35)
	var w := rng.randf_range(5, 8)
	var h := rng.randf_range(4.5, 7.5)
	_add_box(n, Vector3(w, h, 3.5), Vector3(0, h * 0.5, 0), wall, false)
	# dome
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = w * 0.32; sm.height = sm.radius * 2.0; sm.radial_segments = 14; sm.rings = 8
	dome.mesh = sm; dome.material_override = gold; dome.position = Vector3(0, h + sm.radius * 0.4, 0)
	dome.scale = Vector3(1, 0.85, 1)
	n.add_child(dome)
	var finial := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.01; cm.bottom_radius = 0.12; cm.height = 1.0; cm.radial_segments = 8
	finial.mesh = cm; finial.material_override = gold; finial.position = Vector3(0, h + sm.radius * 1.15, 0)
	n.add_child(finial)
	# arched doorway (dark inset) + windows glow
	_add_box(n, Vector3(1.4, 2.6, 0.2), Vector3(0, 1.3, 1.8), _mat(Color(0.15, 0.1, 0.08)), false)
	for i in 3:
		_add_box(n, Vector3(0.7, 0.9, 0.15), Vector3(-w * 0.3 + float(i) * w * 0.3, h * 0.65, 1.8), _mat(Color(1.0, 0.8, 0.4), 0.2, 0.4), false)

static func _mountain(parent: Node, pos: Vector3, rng: RandomNumberGenerator, snowy: bool) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	var h := rng.randf_range(8, 18)
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.1; cm.bottom_radius = rng.randf_range(6, 11); cm.height = h; cm.radial_segments = 8
	cone.mesh = cm
	cone.material_override = _mat(Color(0.55, 0.55, 0.6) if snowy else Color(0.45, 0.4, 0.38))
	cone.position = Vector3(0, h * 0.5 - 0.5, 0)
	n.add_child(cone)
	if snowy:
		var cap := MeshInstance3D.new()
		var cm2 := CylinderMesh.new(); cm2.top_radius = 0.1; cm2.bottom_radius = 2.2; cm2.height = h * 0.3; cm2.radial_segments = 8
		cap.mesh = cm2; cap.material_override = _mat(Color(0.95, 0.96, 1.0))
		cap.position = Vector3(0, h * 0.85 - 0.5, 0)
		n.add_child(cap)

static func _torch(parent: Node, pos: Vector3, with_light: bool) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	_add_box(n, Vector3(0.22, 1.8, 0.22), Vector3(0, 0.9, 0), _mat(Color(0.4, 0.28, 0.14)), false)
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.22; sm.height = 0.44; sm.radial_segments = 10; sm.rings = 6
	flame.mesh = sm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.62, 0.15)
	fm.emission_enabled = true; fm.emission = Color(1.0, 0.55, 0.1); fm.emission_energy_multiplier = 3.0
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fm
	flame.position = Vector3(0, 2.0, 0)
	flame.scale = Vector3(1, 1.5, 1)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(flame)
	if with_light:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.35)
		l.light_energy = 1.1
		l.omni_range = 9.0
		l.shadow_enabled = false
		l.position = Vector3(0, 2.1, 0)
		n.add_child(l)

static func _banner(parent: Node, pos: Vector3, color: Color) -> void:
	var n := Node3D.new(); n.position = pos; parent.add_child(n)
	_add_box(n, Vector3(0.15, 4.2, 0.15), Vector3(0, 2.1, 0), _mat(Color(0.4, 0.28, 0.14)), false)
	_add_box(n, Vector3(1.6, 2.2, 0.06), Vector3(0.8, 3.0, 0), _mat(color, 0.0, 0.85), false)
	_add_box(n, Vector3(1.6, 0.18, 0.07), Vector3(0.8, 4.05, 0), _mat(Color(0.9, 0.72, 0.3), 0.7, 0.35), false)
