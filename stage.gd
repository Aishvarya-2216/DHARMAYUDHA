extends Node3D
var cam = Camera3D.new()
var sun = DirectionalLight3D.new()
var env = Environment.new()
var shake = 0.0
var noise = RandomNumberGenerator.new()
var batches = {}
var materials = {}
var geometry = {}
var ash = GPUParticles3D.new()
var fires = []
var debug_mesh: MeshInstance3D
var detail = []
var focal = Vector3.ZERO
var base_camera = Vector3(0, 1.7, 6.6)
var level = 1
var charge: MeshInstance3D


func material(name, color, metal = 0.0, rough = 0.7):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.metallic = metal
	m.roughness = rough
	materials[name] = m
	return m


func instance(kind, mat, at, size, turn = 0.0):
	var key = kind + "/" + mat
	if not batches.has(key):
		batches[key] = []
	batches[key].append(Transform3D(Basis(Vector3.UP, turn).scaled(size), at))


func cube(mat, at, size, turn = 0.0):
	instance("fragment" if mat == "rubble" else "cube", mat, at, size, turn)


func cylinder(mat, at, r, h):
	instance("column", mat, at, Vector3(r, h, r))


func ring(mat, at, r, h):
	instance("ring", mat, at, Vector3(r, h, r))


func pillar(x, z, h, ruined = false):
	cube("stone", Vector3(x, 0.25, z), Vector3(0.95, 0.5, 0.95))
	cube("gold", Vector3(x, 0.52, z), Vector3(0.75, 0.08, 0.75))
	cylinder("stone", Vector3(x, h / 2 + 0.55, z), 0.26, h)
	for i in 8:
		var angle = i * TAU / 8
		cylinder(
			"gold",
			Vector3(x + cos(angle) * 0.245, h / 2 + 0.55, z + sin(angle) * 0.245),
			0.024,
			h * 0.88
		)
	for y in [0.64, h * 0.35, h * 0.72, h + 0.46]:
		ring("gold", Vector3(x, y, z), 0.3, 0.07)
	cube("stone", Vector3(x, h + 0.65, z), Vector3(0.8, 0.2, 0.8))
	if not ruined:
		cube("gold", Vector3(x, h + 0.8, z), Vector3(0.95, 0.12, 0.95))


func tower(x, z, h, width):
	cube("stone", Vector3(x, h * 0.25, z), Vector3(width, h * 0.5, width * 0.65))
	for tier in 6:
		var y = h * 0.5 + tier * h * 0.075
		var w = width * (1 - tier * 0.125)
		cube("stone", Vector3(x, y, z), Vector3(w, h * 0.07, w * 0.66))
		cube("gold", Vector3(x, y + h * 0.036, z), Vector3(w * 1.06, h * 0.009, w * 0.71))
		for side in [-1, 1]:
			for i in 5:
				var xx = x + (i - 2) * w * 0.18
				cube(
					"dark",
					Vector3(xx, y, z + side * w * 0.337),
					Vector3(w * 0.07, h * 0.035, 0.025)
				)
				cylinder(
					"gold", Vector3(xx, y + h * 0.055, z + side * w * 0.32), w * 0.025, h * 0.06
				)
	cylinder("gold", Vector3(x, h * 1.0, z), width * 0.095, h * 0.13)
	instance("dome", "gold", Vector3(x, h * 1.07, z), Vector3(width * 0.14, h * 0.08, width * 0.14))
	cylinder("gold", Vector3(x, h * 1.15, z), 0.06, h * 0.12)


func _ready():
	noise.seed = 5002
	material("stone", "695546", 0.12, 0.82)
	material("gold", "bb8b40", 0.68, 0.34)
	material("dark", "231d21", 0.25, 0.65)
	material("rubble", "58483c", 0.0, 0.94)
	material("mountain", "272b39", 0.0, 1.0)
	material("floor", "9c8675", 0.13, 0.7)
	materials.floor.albedo_texture = preload("res://diff.jpg")
	materials.floor.normal_enabled = true
	materials.floor.normal_texture = preload("res://nor_gl.jpg")
	materials.floor.uv1_scale = Vector3(8, 5, 1)
	materials.floor.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	materials.stone.albedo_texture = preload("res://diff.jpg")
	materials.stone.normal_enabled = true
	materials.stone.normal_texture = preload("res://nor_gl.jpg")
	materials.stone.uv1_triplanar = true
	materials.stone.uv1_scale = Vector3.ONE * 0.75
	materials.stone.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	materials.stone.albedo_color = Color("62584c")
	materials.rubble.albedo_texture = preload("res://diff.jpg")
	materials.rubble.uv1_triplanar = true
	materials.rubble.uv1_scale = Vector3.ONE * 0.9
	materials.rubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var box = BoxMesh.new()
	box.size = Vector3.ONE
	geometry.cube = box
	geometry.fragment = preload("res://tools/architecture.gd").fragment()
	var col = CylinderMesh.new()
	col.top_radius = 1
	col.bottom_radius = 1
	col.height = 1
	col.radial_segments = 24
	geometry.column = col
	var torus = TorusMesh.new()
	torus.inner_radius = 0.994
	torus.outer_radius = 1.0
	torus.rings = 24
	torus.ring_segments = 6
	geometry.ring = torus
	var dome = SphereMesh.new()
	dome.radius = 1
	dome.height = 2
	dome.radial_segments = 24
	dome.rings = 12
	geometry.dome = dome
	geometry.arch = preload("res://tools/architecture.gd").arch(false)
	geometry.spandrel = preload("res://tools/architecture.gd").arch(true)
	instance("arch", "gold", Vector3(0, 0, -14.2), Vector3.ONE)
	instance("spandrel", "stone", Vector3(0, 0, -14.5), Vector3.ONE)
	var floor = MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(40, 22)
	floor.position.z = 0.5
	floor.material_override = materials.floor
	add_child(floor)
	var terrain = MeshInstance3D.new()
	terrain.mesh = PlaneMesh.new()
	terrain.mesh.size = Vector2(220, 180)
	terrain.position = Vector3(0, -0.08, -50)
	terrain.material_override = materials.stone
	add_child(terrain)
	# The whole palace is modeled geometry. Individual stone courses and gold
	# moldings are batched by material and mesh to keep draw calls bounded.
	for side in [-1, 1]:
		tower(side * 12, -20, 14, 9)
		tower(side * 25, -29, 20, 11)
		for i in 6:
			var x = side * (5 + i * 3.4)
			cube("stone", Vector3(x, 3.5, -13), Vector3(3.5, 7, 2.0))
			cube("gold", Vector3(x, 7.1, -13), Vector3(3.55, 0.18, 2.2))
			for course in 7:
				cube("dark", Vector3(x, 0.4 + course * 0.9, -11.96), Vector3(3.3, 0.025, 0.025))
			for inset in 4:
				var at = Vector3(x + (inset - 1.5) * 0.82, 1.2, -11.95)
				for petal in 8:
					var angle = petal * TAU / 8
					instance(
						"dome",
						"gold",
						at + Vector3(cos(angle) * 0.16, sin(angle) * 0.16, 0),
						Vector3(0.05, 0.07, 0.015)
					)
			for merlon in 4:
				cube("gold", Vector3(x + (merlon - 1.5) * 0.8, 7.6, -13), Vector3(0.5, 0.7, 1.2))
			for k in 5:
				cube("dark", Vector3(x + (k - 2) * 0.6, 3.8, -11.98), Vector3(0.25, 2.6, 0.035))
	# Gate leaves a visible opening through to the central sanctum.
	for side in [-1, 1]:
		cube("stone", Vector3(side * 4, 4.8, -17), Vector3(3, 9.6, 5))
		for k in 4:
			cube("gold", Vector3(side * 4, k * 2.5 + 0.7, -14.42), Vector3(3.05, 0.13, 0.2))
	cube("stone", Vector3(0, 9.0, -17), Vector3(8, 2, 5))
	for k in 5:
		cube("stone", Vector3(0, 10.4 + k * 1.15, -17), Vector3(10 - k * 1.7, 1.05, 5 - k * 0.6))
		cube(
			"gold", Vector3(0, 10.98 + k * 1.15, -17), Vector3(10.3 - k * 1.7, 0.14, 5.2 - k * 0.6)
		)
	tower(0, -39, 24, 12)
	for side in [-1, 1]:
		cube("stone", Vector3(side * 6.45, 0.45, 0), Vector3(0.4, 0.9, 4.5))
		cube("gold", Vector3(side * 6.45, 0.93, 0), Vector3(0.46, 0.05, 4.6))
	for x in [-9, -6, 6, 9]:
		pillar(x, -5, 4.3, x == -6)
	for side in [-1, 1]:
		for j in 3:
			pillar(side * 8.2, -1 - j * 3.5, 3.5 - j * 0.6, j == 1)
		cube("stone", Vector3(side * 7.9, 0.42, -2), Vector3(0.8, 0.84, 7))
	# Inlaid circular fighting court and etched radial rays.
	for radius in [2.7, 3.1, 5.8, 6.0]:
		ring("gold", Vector3(0, 0.012, 0), radius, 0.012)
	for i in 32:
		var angle = i * TAU / 32
		cube(
			"gold",
			Vector3(cos(angle) * 5.65, 0.012, sin(angle) * 3.2),
			Vector3(0.018, 0.012, 0.21),
			-angle
		)
	for i in 130:
		var x = noise.randf_range(-20, 20)
		var z = noise.randf_range(-10, -3.6)
		var size = noise.randf_range(0.08, 0.5)
		cube(
			"rubble",
			Vector3(x, size * 0.4, z),
			Vector3(size * 1.6, size, size),
			noise.randf_range(0, TAU)
		)
	for i in 11:
		var x = (i - 5) * 8.2
		instance(
			"dome",
			"mountain",
			Vector3(x, -4, -59 - noise.randf_range(0, 12)),
			Vector3(8, noise.randf_range(10, 19), 9)
		)
	for side in [-1, 1]:
		for z in [-2.3, -7.5]:
			var at = Vector3(side * 6.7, 0, z)
			cylinder("dark", at + Vector3(0, 0.45, 0), 0.36, 0.9)
			ring("gold", at + Vector3(0, 0.95, 0), 0.53, 0.12)
			make_fire(at + Vector3(0, 1.0, 0))
	for key in batches:
		var pieces = key.split("/")
		var mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = geometry[pieces[0]]
		mm.instance_count = batches[key].size()
		for i in mm.instance_count:
			var transform = batches[key][i]
			if transform.origin.z < -11 and pieces[1] != "mountain":
				transform.origin *= Vector3(1.35, 0.6, 1.8)
				transform.basis = Basis.from_scale(Vector3(1.35, 0.6, 1.2)) * transform.basis
			mm.set_instance_transform(i, transform)
		var inst = MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = materials[pieces[1]]
		add_child(inst)
		if pieces[1] == "rubble":
			detail.append(inst)
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sm = ShaderMaterial.new()
	sm.shader = preload("res://lanka_sky.gdshader")
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b6bedb")
	env.ambient_light_energy = 0.28
	env.reflected_light_source = 2
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color("635b70")
	env.fog_density = 0.003
	env.fog_sky_affect = 0.05
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.rotation_degrees = Vector3(-23, -48, 0)
	sun.light_color = Color("ffce91")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 35
	add_child(sun)
	var fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-48, 137, 0)
	fill.light_color = Color("94a7d0")
	fill.light_energy = 0.4
	add_child(fill)
	cam.fov = 38
	cam.position = base_camera
	cam.current = true
	add_child(cam)
	cam.look_at(Vector3(0, 1.25, 0))
	var camera_attr = CameraAttributesPractical.new()
	cam.attributes = camera_attr
	make_embers()
	charge = MeshInstance3D.new()
	charge.mesh = SphereMesh.new()
	charge.mesh.radius = 0.15
	charge.mesh.height = 0.3
	charge.mesh.radial_segments = 12
	charge.mesh.rings = 6
	charge.material_override = glow(Color("ffd383"))
	add_child(charge)
	charge.visible = false


func make_fire(at):
	var p = GPUParticles3D.new()
	p.position = at
	p.amount = 35
	p.lifetime = 0.7
	p.preprocess = 1
	p.visibility_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 3, 2))
	var proc = ParticleProcessMaterial.new()
	proc.direction = Vector3.UP
	proc.spread = 16
	proc.initial_velocity_min = 0.7
	proc.initial_velocity_max = 1.5
	proc.gravity = Vector3(0, 0.5, 0)
	proc.scale_min = 0.08
	proc.scale_max = 0.2
	var ramp = Gradient.new()
	ramp.set_color(0, Color(1, 0.7, 0.15, 0.8))
	ramp.set_color(1, Color(0.6, 0.03, 0, 0))
	var tex = GradientTexture1D.new()
	tex.gradient = ramp
	proc.color_ramp = tex
	p.process_material = proc
	var mesh = QuadMesh.new()
	mesh.size = Vector2(1, 1.8)
	var flame = ShaderMaterial.new()
	flame.shader = preload("res://flame.gdshader")
	mesh.material = flame
	p.draw_pass_1 = mesh
	add_child(p)
	fires.append(p)
	var smoke = GPUParticles3D.new()
	smoke.position = at + Vector3(0, 0.4, 0)
	smoke.amount = 10
	smoke.lifetime = 4
	var drift = ParticleProcessMaterial.new()
	drift.direction = Vector3.UP
	drift.initial_velocity_min = 0.25
	drift.initial_velocity_max = 0.55
	drift.gravity = Vector3(0.08, 0.02, 0)
	drift.scale_min = 0.3
	drift.scale_max = 1.0
	smoke.process_material = drift
	var cloud = QuadMesh.new()
	cloud.size = Vector2(1.1, 1.4)
	var shader = ShaderMaterial.new()
	shader.shader = preload("res://smoke.gdshader")
	cloud.material = shader
	smoke.draw_pass_1 = cloud
	add_child(smoke)
	detail.append(smoke)
	var light = OmniLight3D.new()
	light.position = at + Vector3(0, 0.6, 0)
	light.light_color = Color("ff8b38")
	light.light_energy = 2
	light.omni_range = 4
	add_child(light)


func make_embers():
	ash.position = Vector3(0, 0, -2)
	ash.amount = 160
	ash.lifetime = 6
	ash.preprocess = 3
	var p = ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(8, 0.1, 4)
	p.direction = Vector3.UP
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0.1, 0.1, 0)
	p.scale_min = 0.5
	p.scale_max = 1
	ash.process_material = p
	var q = QuadMesh.new()
	q.size = Vector2(0.015, 0.02)
	q.material = glow(Color("ffb357"))
	ash.draw_pass_1 = q
	add_child(ash)


func quality(value):
	level = value
	var advanced = RenderingServer.get_current_rendering_method() == "forward_plus"
	sun.shadow_enabled = value > 0
	ash.visible = value > 0
	env.glow_enabled = value > 0
	env.glow_intensity = 0.25
	env.ssao_enabled = advanced and value >= 2
	env.ssr_enabled = advanced and value == 3
	env.volumetric_fog_enabled = advanced and value >= 2
	env.volumetric_fog_density = 0.004
	get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0, 1.0][value]
	get_viewport().msaa_3d = [
		Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X
	][value]
	for d in detail:
		d.visible = value > 0
	for f in fires:
		f.amount_ratio = [0.3, 0.55, 0.8, 1.0][value]
	if cam.attributes:
		cam.attributes.dof_blur_far_enabled = advanced and value == 3
		cam.attributes.dof_blur_far_distance = 21
		cam.attributes.dof_blur_far_transition = 12


func track(a, b, cinematic, menu):
	var midpoint = (a + b) * 0.5
	var distance = absf(a.x - b.x)
	var z = maxf(6.0, (distance + 2.1) / 1.2) + maxf(a.z, b.z)
	var target = Vector3(midpoint.x, 1.75 + maxf(a.y, b.y) * 0.4, z)
	focal = Vector3(midpoint.x, 1.18 + maxf(a.y, b.y) * 0.4, midpoint.z)
	if menu:
		target = Vector3(-1.1, 1.8, 5.6)
		focal = Vector3(0, 1.2, -0.3)
	if cinematic == "ko":
		target += Vector3(0, 0.15, -0.25)
	base_camera = base_camera.lerp(target, 0.12)
	cam.position = base_camera
	cam.look_at(focal)
	cam.v_offset = noise.randf_range(-shake, shake)
	shake *= 0.77


func cinema(kind, actor, _other):
	if charge:
		charge.visible = (
			kind in ["brahmastra", "nightfall"]
			and actor.move != ""
			and actor.frame < actor.data().startup
		)
		if charge.visible:
			charge.global_position = actor.bone("RightHand")
			charge.scale = Vector3.ONE * (0.2 + actor.frame * 0.022)
			charge.material_override.albedo_color = (
				Color("ffdf9a") * 2 if actor.id == 0 else Color("f82d13") * 2
			)
	if kind in ["brahmastra", "nightfall"] and actor.frame < actor.data().startup:
		var t = float(actor.frame) / actor.data().startup
		var target = actor.position + Vector3(-actor.face * 1.2, 1.9, 3.4)
		if kind == "nightfall":
			target = actor.position + Vector3(actor.face * 0.4, 1.0, 3.6)
		cam.position = cam.position.lerp(target, sin(t * PI) * 0.15)
		cam.look_at(actor.position + Vector3(0, 1.35, 0))
	elif kind == "entrance":
		cam.position = cam.position.lerp(
			actor.position + Vector3(-actor.face * 1.2, 1.8, 4.7), 0.05
		)
		cam.look_at(actor.position + Vector3(0, 1.3, 0))


func blade_trail(previous, current, ultimate):
	if previous.size() != 2:
		return
	for i in 4:
		var t = float(i) / 3
		var a = previous[0].lerp(previous[1], t)
		var b = current[0].lerp(current[1], t)
		if a.distance_to(b) < 0.01:
			continue
		var ray = streak(a, b, Color("e94427") if ultimate else Color("ffe2af"), 0.01 + 0.018 * t)
		var tween = create_tween()
		tween.tween_property(ray, "transparency", 1.0, 0.13)
		tween.tween_callback(ray.queue_free)


func clear_contacts():
	if debug_mesh:
		debug_mesh.visible = false


func contacts(units):
	if debug_mesh == null:
		debug_mesh = MeshInstance3D.new()
		add_child(debug_mesh)
	var mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, glow(Color("53ffc9")))
	for f in units:
		for box in f.hurtboxes():
			mesh.surface_add_vertex(box[0])
			mesh.surface_add_vertex(box[1])
		if f.active():
			var segment = f.strike_segment()
			mesh.surface_add_vertex(segment[0])
			mesh.surface_add_vertex(segment[1])
	mesh.surface_end()
	debug_mesh.mesh = mesh
	debug_mesh.visible = true


func glow(tint):
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint * 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


func streak(start, finish, tint, width):
	var mesh = MeshInstance3D.new()
	var quad = QuadMesh.new()
	quad.size = Vector2(start.distance_to(finish), width)
	quad.material = glow(tint)
	mesh.mesh = quad
	mesh.position = (start + finish) / 2
	mesh.rotation.z = atan2(finish.y - start.y, finish.x - start.x)
	add_child(mesh)
	return mesh


func burst(at, tint, heavy):
	shake = 0.07 if heavy else 0.023
	var sprite = Sprite3D.new()
	sprite.texture = (
		preload("res://effects/kenney/star_04.png")
		if heavy
		else preload("res://effects/kenney/spark_02.png")
	)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.0028 if heavy else 0.0018
	sprite.modulate = tint
	sprite.position = at
	sprite.no_depth_test = false
	add_child(sprite)
	var dissolve = create_tween().set_parallel(true)
	dissolve.tween_property(sprite, "modulate:a", 0.0, 0.18)
	dissolve.tween_property(sprite, "scale", Vector3.ONE * 1.35, 0.18)
	dissolve.chain().tween_callback(sprite.queue_free)
	var flare = OmniLight3D.new()
	flare.light_color = tint
	flare.position = at + Vector3(0, 0, 0.45)
	flare.light_energy = 5
	flare.omni_range = 2
	add_child(flare)
	var fade = create_tween()
	fade.tween_property(flare, "light_energy", 0.0, 0.16)
	fade.tween_callback(flare.queue_free)
	for i in 36 if heavy else 15:
		var v = (
			Vector3.RIGHT.rotated(Vector3.BACK, noise.randf_range(0, TAU))
			* noise.randf_range(0.22, 1.25 if heavy else 0.69)
		)
		var ray = streak(
			at, at + v * 0.46, tint if i % 3 else Color.WHITE, noise.randf_range(0.006, 0.03)
		)
		var tw = create_tween()
		tw.tween_property(ray, "position", at + v, 0.21).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		tw.parallel().tween_property(ray, "scale", Vector3.ZERO, 0.22)
		tw.tween_callback(ray.queue_free)
