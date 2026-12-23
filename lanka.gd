extends Node3D
const Warrior = preload("res://warrior.gd")
const Contact = preload("res://collision.gd")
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
var qa
var pending_contacts = []
var difficulty = 2
var debug_contacts = false
var ko_clock = 0
var move_page = 0
var round_history = []
var ai_state = [{}, {}]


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
	if "--qa" in OS.get_cmdline_user_args():
		qa = preload("res://tools/gameplay_qa.gd").new()
		add_child(qa)
		qa.setup(self)


func change(next):
	mode = next
	cursor = 0
	action = ""
	if mode == "menu":
		clear_shots()
		for f in units:
			f.reset()
		units[0].position = Vector3(0.35, 0, 0)
		units[1].position = Vector3(2.2, 0, -0.35)
		for f in units:
			f.foot_locks.clear()
	if mode == "intro":
		for f in units:
			f.reset()
		clear_shots()
		timer = 3600
		countdown = 160
		freeze = 0
		step = 0
		flash_time = 0
		winner = -1
		ai_state = [{}, {}]
		sound.play("gong")
	if mode == "finish":
		sound.play("gong")


func clear_shots():
	for s in shots:
		s.node.queue_free()
	shots.clear()


func menu_action():
	if waiting:
		return
	if mode == "menu":
		if cursor < 2:
			training = cursor == 1
			change("select")
		elif cursor == 2:
			change("settings")
		else:
			get_tree().quit()
	elif mode == "settings":
		if cursor == 0:
			controls.quality = posmod(controls.quality + 1, 4)
			controls.apply()
			stage.quality(controls.quality)
		elif cursor > controls.ACTIONS.size():
			change("menu")
		else:
			waiting = true
	elif mode == "select":
		start()
	elif cursor == 1:
		change("menu")
	elif mode == "pause":
		change("fight")
	else:
		start()


func start():
	for f in units:
		f.wins = 0
	change("intro")


func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and not waiting:
		if e.keycode == KEY_F11:
			get_window().mode = (
				Window.MODE_WINDOWED
				if get_window().mode == Window.MODE_FULLSCREEN
				else Window.MODE_FULLSCREEN
			)
			return
		if e.keycode == KEY_F2:
			debug_contacts = not debug_contacts
			return
		if e.keycode == KEY_TAB and mode == "fight" and training:
			move_page = 1 - move_page
			return
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	if waiting:
		controls.bind(cursor - 1, e)
		waiting = false
		return
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel") and mode != "fight":
		if mode == "fight":
			change("pause")
		elif mode == "pause":
			change("fight")
		elif mode in ["settings", "select", "finish"]:
			change("menu")
		return
	if mode == "fight":
		if e.is_action_pressed("step"):
			step = 15
			step_dir = -1
		if e.is_action_pressed("step_back"):
			step = 15
			step_dir = 1
		for key in ["jab", "cross", "kick", "round", "special", "jump", "throw", "parry"]:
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
		if side:
			human = 1 - human
		if d:
			difficulty = posmod(difficulty + d, 5)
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
		menu_action()


func think(f, o):
	# Decisions use a delayed observation. Higher levels react faster and choose
	# guaranteed recovery punishes; none reads future inputs or bypasses recovery.
	var distance = Vector2(f.position.x - o.position.x, f.position.z - o.position.z).length()
	var state = ai_state[f.id]
	var interval = [30, 23, 17, 12, 8][difficulty]
	var memory = state.get("memory", {})
	var last_seen = state.get("last_seen", "")
	var first_decision = not state.has("x")
	if o.move != "" and o.move != last_seen:
		memory[o.move] = memory.get(o.move, 0) + 1
	last_seen = o.move
	state.memory = memory
	state.last_seen = last_seen
	if ticks % interval == f.id or first_decision:
		state = {
			"x": f.face if distance > 0.85 else 0,
			"z":
			signf(o.position.z - f.position.z) if absf(o.position.z - f.position.z) > 0.12 else 0,
			"low": false,
			"key": ""
		}
		if (
			o.move != ""
			and distance < 1.75
			and rng.randf() < [0.12, 0.27, 0.45, 0.67, 0.82][difficulty]
		):
			if o.frame < o.data().startup + o.data().active:
				state.x = -f.face
				state.low = o.data().height == "low"
			elif o.data().recovery >= 15 and difficulty >= 2:
				state.x = f.face
				state.key = "cross"
		if f.move != "" and f.spent and f.data().cancel and difficulty > 0:
			state.key = "cross" if f.move == "jab" else "f+cross"
		elif f.move == "" and not f.stun and rng.randf() < 0.76:
			if distance < 1.2:
				state.key = ["jab", "cross", "kick", "round", "d+kick", "f+cross", "throw"][
					rng.randi_range(0, 6)
				]
				if f.id == 1 and rng.randf() < 0.31:
					state.key = "special"
				if f.meter >= 100:
					state.key = "special"
			elif f.id == 0 and distance < 4.2 and rng.randf() < 0.26:
				state.key = "special"
		if difficulty >= 2 and memory.get(o.move, 0) >= 3:
			if o.move != "" and o.data().kind == "arrow":
				state.z = 1 if f.position.z < 0 else -1
			elif o.move != "" and o.data().height == "low":
				state.low = true
				state.x = -f.face
		if f.id == 0 and distance < 0.7 and not f.stun and f.move == "":
			state.x = -f.face
		state.memory = memory
		state.last_seen = last_seen
		ai_state[f.id] = state
	var key = state.key
	state.key = ""
	f.tick(o, state.x, state.z, state.low, key)


func impact(a, b, attack, state = {}, at = Vector3.ZERO):
	var result = b.receive(a, attack, state)
	if result == "MISS":
		return false
	hits += 1
	var defended = result in ["GUARD", "ESCAPE", "PARRY"]
	var m = a.moves[attack]
	var heavy = m.damage >= 18 and not defended
	var tint = Color("6bd7ff") if defended else (Color("f64224") if a.id else Color("ffd483"))
	if at == Vector3.ZERO:
		at = b.bone("Spine1")
	stage.burst(at, tint, heavy)
	sound.play("guard" if defended else ("sword" if m.kind == "sword" else "strike"))
	if not defended:
		sound.play("grunt_ravana" if b.id else "grunt_rama")
	freeze = maxi(freeze, 6 if heavy else 3)
	flash_time = 32
	flash = result if result != "HIT" else ("%d HITS" % a.chain if a.chain > 1 else "")
	return true


func launch_arrow(a):
	var m = a.data()
	var origin = a.bone("LeftHand") + Vector3(a.face * 0.06, 0, 0)
	var tint = Color("6ad5ff") if a.move == "d+special" else Color("ffd784")
	var node = stage.streak(
		origin - Vector3(a.face * 0.5, 0, 0), origin, tint, 0.075 if a.move == "ultimate" else 0.02
	)
	if a.arrow:
		var shaft = a.arrow.duplicate()
		node.add_child(shaft)
		shaft.visible = true
		shaft.global_transform = a.arrow.global_transform
	shots.append({"node": node, "owner": a, "move": a.move, "tip": origin, "dir": a.face})
	a.spent = true
	shots_fired += 1
	sound.play("fire")


func projectiles():
	for s in shots.duplicate():
		var prev = s.tip
		var delta = Vector3(s.dir * 0.24, 0, 0)
		if s.move == "d+special":
			delta.y = clampf(0.35 - s.tip.y, -0.08, 0.08)
		s.tip += delta
		s.node.position += delta
		var target = units[1 - s.owner.id]
		var hit = Contact.sweep([prev, prev], [s.tip, s.tip], target.hurtboxes(), 0.045)
		if not hit.is_empty():
			pending_contacts.append(
				{
					"a": s.owner,
					"b": target,
					"move": s.move,
					"state": target.defense_snapshot(),
					"at": hit.at,
					"projectile": true
				}
			)
		if not hit.is_empty() or absf(s.tip.x) > 7:
			s.node.queue_free()
			shots.erase(s)


func commit_contacts(contacts):
	for c in contacts:
		if impact(c.a, c.b, c.move, c.state, c.get("at", Vector3.ZERO)):
			if not c.get("projectile", false):
				c.a.spent = true


func fight():
	if freeze:
		freeze -= 1
		return
	ticks += 1
	if not training:
		timer -= 1
	for f in units:
		var o = units[1 - f.id]
		if qa != null and qa.get("showcase") != null and qa.showcase:
			qa.drive(f, o)
		elif bot_match or (f.id != human and not training):
			think(f, o)
		elif f.id == human:
			var x = Input.get_axis("left", "right")
			var z = step_dir if step > 0 else 0
			if step > 0:
				step -= 1
			if Input.get_connected_joypads().size():
				var joy = Input.get_connected_joypads()[0]
				var analog = Input.get_joy_axis(joy, JOY_AXIS_LEFT_X)
				if absf(analog) > 0.2:
					x = analog
				var depth = Input.get_joy_axis(joy, JOY_AXIS_LEFT_Y)
				if absf(depth) > 0.3:
					z = depth
			f.tick(o, x, z, Input.is_action_pressed("crouch"), action)
		else:
			f.tick(o, 0, 0, false, "")
	action = ""
	# Symmetric body separation in the stage plane. Attacks never rotate a body
	# through its opponent, and the same boundary rules apply to both actors.
	var a = units[0]
	var b = units[1]
	var delta = Vector2(b.position.x - a.position.x, b.position.z - a.position.z)
	if delta.length() < 0.76 and absf(a.position.y - b.position.y) < 0.8:
		var axis = delta.normalized() if delta.length() > 0.01 else Vector2.RIGHT
		var correction = axis * (0.76 - delta.length()) * 0.5
		a.position -= Vector3(correction.x, 0, correction.y)
		b.position += Vector3(correction.x, 0, correction.y)
	for f in units:
		f.pose()
	pending_contacts = Contact.gather(units)
	for f in units:
		if f.active() and f.data().kind == "arrow":
			launch_arrow(f)
		if f.move != "" and f.data().kind == "sword" and f.active():
			stage.blade_trail(f.previous_strike, f.strike_segment(), f.move == "ultimate")
	projectiles()
	commit_contacts(pending_contacts)
	for f in units:
		f.position.x = clampf(f.position.x, -6, 6)
	if debug_contacts:
		stage.contacts(units)
	else:
		stage.clear_contacts()
	if training:
		if a.hp * b.hp == 0:
			change("intro")
		return
	if timer <= 0 or a.hp == 0 or b.hp == 0:
		winner = 0 if a.hp > b.hp else (1 if b.hp > a.hp else -1)
		if winner >= 0:
			units[winner].wins += 1
		round_history.append({"winner": winner, "hp": [a.hp, b.hp], "ticks": 3600 - timer})
		countdown = 165
		ko_clock = 0
		change("ko")
		sound.play("gong")


func _physics_process(_dt):
	flash_time = maxi(0, flash_time - 1)
	match mode:
		"menu", "select", "settings":
			for f in units:
				f.pose()
		"intro":
			countdown -= 1
			for f in units:
				f.pose()
				f.present("Standing Draw Arrow" if f.id == 0 else "Sword Ready Preview", 0.85)
			if countdown <= 0:
				change("fight")
		"fight":
			fight()
		"ko", "finish":
			if mode == "ko":
				countdown -= 1
				ko_clock += 1
			for f in units:
				if f.id == winner:
					f.present(
						"Uploaded/Victory Idle" if f.id else "Uploaded/Victory Idle (1)",
						minf(ko_clock / 150.0, 0.98)
					)
				else:
					f.present(
						(
							"Uploaded/Standing Death Right 02"
							if f.id
							else "Uploaded/Standing Death Left 01"
						),
						clampf(ko_clock / 150.0, 0, 0.98)
					)
			if countdown <= 0 and mode == "ko":
				change("finish" if winner >= 0 and units[winner].wins >= 2 else "intro")
	var cinematic = ""
	var actor = units[0]
	for f in units:
		if f.move == "ultimate":
			cinematic = "brahmastra" if f.id == 0 else "nightfall"
			actor = f
	if mode == "intro":
		cinematic = "entrance"
		actor = units[0 if countdown > 80 else 1]
	if mode == "ko":
		cinematic = "ko"
	stage.track(
		units[0].position, units[1].position, cinematic, mode in ["menu", "select", "settings"]
	)
	stage.cinema(cinematic, actor, units[1 - actor.id])
	hud.queue_redraw()
