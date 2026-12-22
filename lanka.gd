extends Node3D
const Warrior = preload("res://warrior.gd")
var stage = preload("res://stage.gd").new()
var sound = preload("res://sound.gd").new()
var controls = preload("res://controls.gd").new()
var hud = preload("res://hud.gd").new()
var units = []
var shots = []
var mode = "menu"
var cursor = 0
var human = 0
var training = false
var timer = 3600
var countdown = 0
var winner = -1
var freeze = 0
var waiting = false
var bot_match = false
var rng = RandomNumberGenerator.new()
var action = ""
var step = 0
var step_dir = -1
var flash = ""
var flash_time = 0
var ticks = 0
var shots_fired = 0
var hits = 0
var captures = false
var qa
var pending_contacts = []


func _ready():
	add_child(stage)
	add_child(sound)
	stage.quality(controls.quality)
	for i in 2:
		var f = Warrior.new()
		add_child(f)
		f.setup(i)
		units.append(f)
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.game = self
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	change("menu")
	captures = "capture" in OS.get_cmdline_user_args()
	if "--qa" in OS.get_cmdline_user_args():
		qa = preload("res://tools/gameplay_qa.gd").new()
		add_child(qa)
		qa.setup(self)


func change(next):
	mode = next
	cursor = 0
	action = ""
	if mode == "menu":
		for s in shots:
			s.node.queue_free()
		shots.clear()
		for f in units:
			f.reset()
		units[0].position = Vector3(-0.49, 0, 0)
		units[1].position = Vector3(1.19, 0, 0)
		for f in units:
			f.face = 1 - f.id * 2
			f.rotation.y = f.face * 1.13
			if f.arrow:
				f.arrow.visible = true
	if mode == "intro":
		for f in units:
			f.reset()
		for s in shots:
			s.node.queue_free()
		shots.clear()
		timer = 3600
		countdown = 95
		freeze = 0
		step = 0
		flash_time = 0
		winner = -1
		sound.play("gong")
	if mode == "finish":
		sound.play("gong")


func start():
	for f in units:
		f.wins = 0
	change("intro")


func _input(e):
	if e is InputEventKey and e.keycode == KEY_F11 and e.pressed and not e.echo and not waiting:
		var window = get_window()
		window.mode = (
			Window.MODE_WINDOWED
			if window.mode == Window.MODE_FULLSCREEN
			else Window.MODE_FULLSCREEN
		)
		return
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	if waiting:
		controls.bind(cursor - 1, e)
		waiting = false
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") and mode != "fight":
		match mode:
			"fight":
				change("pause")
			"pause":
				change("fight")
			"settings", "select", "finish":
				change("menu")
		return
	if mode == "fight":
		if e.is_action_pressed("step"):
			step = 15
			step_dir = 1 if units[human].position.z < 0 else -1
		for key in ["jab", "cross", "kick", "round", "special", "jump", "throw"]:
			if e.is_action_pressed(key):
				action = key
		if Input.is_action_pressed("jab") and Input.is_action_pressed("kick"):
			action = "throw"
		return
	var confirm = e.is_action_pressed("ui_accept")
	var d = (
		int(e.is_action_pressed("ui_down") or e.is_action_pressed("crouch"))
		- int(e.is_action_pressed("ui_up") or e.is_action_pressed("step"))
	)
	var side = (
		int(e.is_action_pressed("ui_right") or e.is_action_pressed("right"))
		- int(e.is_action_pressed("ui_left") or e.is_action_pressed("left"))
	)
	if mode == "select":
		if side or d:
			human = 1 - human
		if confirm:
			start()
	elif mode == "settings":
		cursor = posmod(cursor + d, controls.ACTIONS.size() + 2)
		if cursor == 0 and (confirm or side):
			controls.quality = posmod(controls.quality + (side if side else 1), 4)
			controls.apply()
			stage.quality(controls.quality)
		elif confirm:
			if cursor > controls.ACTIONS.size():
				change("menu")
			else:
				waiting = true
	elif mode in ["menu", "pause", "finish"]:
		cursor = posmod(cursor + d, 4 if mode == "menu" else 2)
		if not confirm:
			return
		if mode == "menu":
			match cursor:
				0, 1:
					training = cursor == 1
					change("select")
				2:
					change("settings")
				3:
					get_tree().quit()
		elif cursor == 1:
			change("menu")
		elif mode == "pause":
			change("fight")
		else:
			start()


func think(f, o):
	var distance = abs(f.position.x - o.position.x)
	var z = signf(o.position.z - f.position.z) if abs(o.position.z - f.position.z) > 0.19 else 0
	var x = f.face if distance > 1.06 else 0
	var key = ""
	if o.move != "" and distance < 2.3 and (ticks / 18 + f.id) % 3 == 0:
		x = -f.face
	if ticks % 9 == f.id and not f.stun and f.move == "" and rng.randf() < 0.52:
		if distance < 1.4:
			key = ["jab", "cross", "kick", "round", "throw", "special"][rng.randi_range(0, 5)]
		elif distance < (6 if f.id == 0 else 2.3) and rng.randf() < 0.4:
			key = "special"
	f.tick(o, x, z, false, key)


func impact(a, b, move, state = {}):
	var result = b.receive(a, move, state)
	if result == "MISS":
		return false
	hits += 1
	var defended = result in ["GUARD", "ESCAPE"]
	var heavy = Warrior.MOVES[move][5] >= 18 and not defended
	var color = Color("71cdff") if defended else (Color("ff3218") if heavy else Color("ff962b"))
	var y = 0.39 if Warrior.MOVES[move][6] == "low" else 1.21
	if Warrior.MOVES[move][0] == "Great Sword Casting":
		stage.slash(a, b, move == "Nightfall")
	stage.burst(b.position + Vector3(-a.face * 0.23, y, 0.26), color, heavy)
	sound.play("guard" if defended else "strike")
	freeze = 6 if heavy else 3
	flash_time = 31
	flash = result if result != "HIT" else ("%d HITS" % a.chain if a.chain > 1 else "")
	return true


func resolve(a, b):
	if not a.active():
		return
	var m = Warrior.MOVES[a.move]
	if m[4] == 0:
		a.spent = true
		var from = a.position + Vector3(a.face * 0.93, 1.47, 0)
		var tint = Color("53aeff") if a.move == "Varunastra" else Color("ff9324")
		var node = stage.streak(
			from - Vector3.RIGHT * a.face * 0.75, from, tint, 0.075 if m[5] > 40 else 0.031
		)
		var shaft = a.arrow.duplicate()
		node.add_child(shaft)
		shaft.visible = true
		shaft.global_transform = a.arrow.global_transform
		shots.append({"node": node, "owner": a, "move": a.move, "tip": from, "dir": a.face})
		sound.play("fire")
		shots_fired += 1
		return
	var delta_pos = b.position - a.position
	if (
		abs(delta_pos.z) < (1.8 if m[4] > 3 else 0.59)
		and delta_pos.x * a.face >= 0
		and abs(delta_pos.x) <= m[4]
		and delta_pos.y < 1.18
	):
		# Freeze the defender state before any contact mutates either fighter.
		pending_contacts.append({"a": a, "b": b, "move": a.move, "state": b.defense_snapshot()})


func projectiles():
	for s in shots.duplicate():
		s.tip.x += s.dir * 0.21
		s.node.position.x += s.dir * 0.21
		var target = units[1 - s.owner.id]
		if s.move == "Varunastra":
			s.tip.y = move_toward(s.tip.y, 0.42, 0.18)
			s.node.position.y = s.tip.y
		var dist = target.position - s.tip
		var touch = abs(dist.x) < 0.37 and abs(dist.z) < 0.4 and dist.y <= 0 and dist.y >= -1.96
		if touch:
			pending_contacts.append(
				{
					"a": s.owner,
					"b": target,
					"move": s.move,
					"state": target.defense_snapshot(),
					"projectile": true
				}
			)
		if touch or abs(s.tip.x) > 7:
			s.node.queue_free()
			shots.erase(s)


func commit_contacts(contacts):
	# Discovery has finished for both fighters. A hit cannot cancel another
	# contact already confirmed on the same simulation frame.
	for contact in contacts:
		if impact(contact.a, contact.b, contact.move, contact.state):
			if not contact.get("projectile", false):
				contact.a.spent = true


func fight():
	if freeze:
		freeze -= 1
		return
	ticks += 1
	if not training:
		timer -= 1
	for f in units:
		var o = units[1 - f.id]
		if bot_match or (f.id != human and not training):
			think(f, o)
		elif f.id == human:
			var x = Input.get_axis("left", "right")
			var z = 0
			if step > 0:
				z = step_dir
				step -= 1
			f.tick(o, x, z, Input.is_action_pressed("crouch"), action)
		else:
			f.tick(o, 0, 0, false, "")
	action = ""
	var a = units[0]
	var b = units[1]
	if (
		abs(a.position.z - b.position.z) < 0.48
		and abs(a.position.x - b.position.x) < 0.89
		and abs(a.position.y - b.position.y) < 0.82
	):
		var mid = clampf((a.position.x + b.position.x) * 0.5, -5.55, 5.55)
		var dir = 1 if a.position.x <= b.position.x else -1
		a.position.x = mid - 0.445 * dir
		b.position.x = mid + 0.445 * dir
	for f in units:
		f.pose()
	pending_contacts.clear()
	for f in units:
		resolve(f, units[1 - f.id])
	projectiles()
	commit_contacts(pending_contacts)
	for f in units:
		f.position.x = clampf(f.position.x, -6, 6)
	if training:
		if b.hp * a.hp == 0:
			change("intro")
		return
	if not timer or not a.hp or not b.hp:
		winner = 0 if a.hp > b.hp else (1 if b.hp > a.hp else -1)
		if winner >= 0:
			units[winner].wins += 1
		countdown = 135
		change("ko")
		sound.play("gong")


func _physics_process(_dt):
	if flash_time > 0:
		flash_time -= 1
	match mode:
		"menu", "select", "settings":
			units[0].play("Standing Draw Arrow", 0.92 + 0.055 * sin(Time.get_ticks_msec() * 0.002))
			units[1].play("Sword Ready Preview")
		"intro":
			countdown -= 1
			for f in units:
				f.pose()
			if countdown <= 0:
				change("fight")
		"fight":
			fight()
		"ko", "finish":
			if mode == "ko":
				countdown -= 1
			for f in units:
				if f.id == winner:
					f.play("Golf Putt Victory")
				else:
					f.play("Defeat", clampf((135 - countdown) / 100.0, 0, 0.98))
			if countdown <= 0 and mode == "ko":
				change("finish" if winner >= 0 and units[winner].wins == 2 else "intro")
	var cinema = mode == "ko" or units[0].move == "Brahmastra" or units[1].move == "Nightfall"
	stage.track(
		units[0].position, units[1].position, cinema, mode in ["menu", "select", "settings"]
	)
	hud.queue_redraw()
	if captures:
		capture()


var capture_start = 0
var capture_tick = 0


func capture():
	capture_tick += 1
	if capture_tick == 5:
		capture_start = Time.get_ticks_usec()
	if capture_tick == 24:
		get_viewport().get_texture().get_image().save_png("user://Menu.png")
		start()
		change("fight")
		training = true
		action = "special"
	if capture_tick == 57:
		get_viewport().get_texture().get_image().save_png("user://Arrow.png")
	if capture_tick == 52:
		get_viewport().get_texture().get_image().save_png("user://Draw.png")
	if capture_tick == 64:
		get_viewport().get_texture().get_image().save_png("user://Lanka.png")
		start()
		change("fight")
		human = 1
		units[1].position.x = 0.53
		action = "special"
	if capture_tick == 89:
		get_viewport().get_texture().get_image().save_png("user://Sword.png")
		print("Elapsed microseconds for 84 fixed frames ", Time.get_ticks_usec() - capture_start)
		print(
			"Static memory ",
			OS.get_static_memory_usage(),
			" Video ",
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
		)
		get_tree().quit()
