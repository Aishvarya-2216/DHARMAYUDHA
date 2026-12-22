extends Node3D
var cam = Camera3D.new()
var sun = DirectionalLight3D.new()
var sky = TextureRect.new()
var env = Environment.new()
var shake = 0.0
var ash = GPUParticles3D.new()
var noise = RandomNumberGenerator.new()


func _ready():
	var back = CanvasLayer.new()
	back.layer = -1
	add_child(back)
	sky.texture = preload("res://lanka.png")
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.add_child(sky)
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = -1
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.84, 1)
	env.ambient_light_energy = 0.65
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	cam.fov = 34
	cam.position = Vector3(0, 1.44, 5.25)
	add_child(cam)
	sun.rotation_degrees = Vector3(-39, -36, 0)
	sun.light_color = Color("ffdbac")
	sun.light_energy = 1.02
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 20
	add_child(sun)
	var rim = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-19, 133, 0)
	rim.light_color = Color("ff9244")
	rim.light_energy = 2.1
	add_child(rim)
	var ground = MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(38, 16)
	ground.position.z = 3.8
	var stone = StandardMaterial3D.new()
	stone.albedo_texture = preload("res://diff.jpg")
	stone.normal_enabled = true
	stone.normal_texture = preload("res://nor_gl.jpg")
	stone.uv1_scale = Vector3(9.5, 4, 1)
	stone.albedo_color = Color("926549")
	stone.roughness = 0.63
	ground.material_override = stone
	add_child(ground)
	ash.position = Vector3(0, 0, -1.5)
	ash.amount = 260
	ash.lifetime = 5
	ash.preprocess = 4
	ash.visibility_aabb = AABB(Vector3(-10, -1, -4), Vector3(20, 7, 8))
	var p = ParticleProcessMaterial.new()
	p.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.12, 2)
	p.gravity = Vector3(0.09, 0.23, 0)
	p.direction = Vector3(0.3, 1, 0)
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.6
	p.scale_min = 0.25
	p.scale_max = 1
	ash.process_material = p
	var q = QuadMesh.new()
	q.size = Vector2(0.013, 0.022)
	q.material = glow(Color("ff8527"))
	ash.draw_pass_1 = q
	add_child(ash)


func glow(tint):
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint * 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


func quality(level):
	sun.shadow_enabled = level > 0
	ash.visible = level > 0
	env.glow_enabled = level > 0
	env.glow_intensity = 0.36
	env.ssao_enabled = level >= 2
	env.ssr_enabled = level >= 3
	get_viewport().scaling_3d_scale = [0.67, 0.85, 1.0, 1.0][level]


func track(a, b, cinema, menu):
	var distance = abs(a.x - b.x)
	var depth = maxf(a.z, b.z)
	var z = maxf(5.85, (distance + 2.25) / 1.03) + depth
	if cinema:
		z = maxf(z - 0.43, (distance + 1.6) / 1.03 + depth)
	var center = (a.x + b.x) * 0.5
	var target = Vector3(center, 1.47 + maxf(a.y, b.y) * 0.39, z)
	if menu:
		target = Vector3(-0.88, 1.38, 5.8)
	cam.position = cam.position.lerp(target, 0.16)
	cam.v_offset = noise.randf_range(-shake, shake)
	shake *= 0.76
	var seam = 540 + 1766 * cam.position.y / (cam.position.z + 4.2)
	sky.size = Vector2(2030, seam + 10)
	sky.position = Vector2(-55 - center * 7, 0)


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


func slash(source, target, ultimate):
	# Connect the falling blade to its energy reach with a tapering arc.
	var previous = source.position + Vector3(0, 2.68, 0.23)
	var end = target.position + Vector3(0, 1.19, 0.25)
	var control = Vector3(end.x, previous.y - 0.1, previous.z)
	for i in range(1, 17):
		var t = float(i) / 16
		var point = previous
		var origin = source.position + Vector3(0, 2.68, 0.23)
		point = origin.lerp(control, t).lerp(control.lerp(end, t), t)
		for layer in 2:
			var color = Color("ff361d") if layer else Color("ffb364")
			var ray = streak(
				previous, point, color, t * (0.09 if layer else 0.024) * (1.8 if ultimate else 1.0)
			)
			var fade = create_tween()
			fade.tween_property(ray, "transparency", 1.0, 0.10 + t * 0.16)
			fade.tween_callback(ray.queue_free)
		previous = point
