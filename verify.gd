extends SceneTree
var failures = 0


func check(ok, msg):
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", msg)


func _initialize():
	call_deferred("run")


func run():
	var g = load("res://Lanka.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var a = g.units[0]
	var b = g.units[1]
	for f in g.units:
		var sk = f.rig.find_children("*", "Skeleton3D", true, false)[0]
		check(
			sk.get_bone_count() >= 65 and f.anim.has_animation("Fighting Idle"),
			"skeleton %d and idle" % f.id
		)
		for move in f.MOVES:
			if move in ["Chandrahasa", "Nightfall", "Quake"] and f.id == 0:
				continue
			check(f.anim.has_animation(f.MOVES[move][0]), "clip " + move)
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ENTER
	g._input(key)
	check(g.mode == "select", "menu to fighter selection")
	key.keycode = KEY_RIGHT
	g._input(key)
	check(g.human == 1, "select Ravana")
	key.keycode = KEY_ENTER
	g._input(key)
	check(g.mode == "intro", "confirm selection")
	g.change("fight")
	key.keycode = KEY_ESCAPE
	g._input(key)
	check(g.mode == "pause", "pause")
	g._input(key)
	check(g.mode == "fight", "resume")
	g.human = 0
	g.training = true
	g.start()
	g.change("fight")
	g.action = "special"
	for i in 29:
		g.fight()
	check(g.shots.size() == 1 and not a.arrow.visible, "arrow release on frame 28")
	for i in 15:
		g.fight()
	check(b.hp == 86 and g.shots.is_empty(), "arrow contact")
	g.start()
	g.change("fight")
	g.human = 1
	b.position.x = 0.2
	g.action = "special"
	for i in 24:
		g.fight()
	check(a.hp == 80, "sword contact")
	a.reset()
	b.reset()
	b.tick(a, 1, 0, false, "")
	check(b.receive(a, "cross") == "GUARD" and b.hp == 100, "back guard")
	b.reset()
	b.tick(a, 1, 0, true, "")
	check(b.receive(a, "sweep") == "GUARD", "low guard")
	b.reset()
	b.tick(a, 0, 0, false, "jab")
	check(b.receive(a, "jab") == "COUNTER", "interrupt startup")
	b.reset()
	b.command("throw", 0, false)
	check(b.receive(a, "throw") == "ESCAPE", "throw escape")
	g.start()
	g.change("fight")
	g.human = 0
	a.position.x = 0.55
	g.action = "jab"
	for i in 31:
		if i == 13:
			g.action = "cross"
		g.fight()
	check(a.chain == 2, "jab to cross")
	g.start()
	g.change("fight")
	g.step = 15
	for i in 15:
		g.fight()
	check(abs(a.position.z) > 0.6, "sidestep")
	a.meter = 100
	a.tick(b, 0, 0, false, "special")
	check(a.move == "Brahmastra" and a.meter == 0, "ultimate spends meter")
	g.start()
	g.rng.seed = 118
	g.training = false
	g.bot_match = true
	for i in 20000:
		g._physics_process(1.0 / 60)
		if g.mode == "finish":
			break
	print(
		"wins ", a.wins, "/", b.wins, " ticks ", g.ticks, " hits ", g.hits, " shots ", g.shots_fired
	)
	check(g.mode == "finish" and maxi(a.wins, b.wins) == 2, "full CPU match")
	check(
		abs(g.stage.cam.position.x - (a.position.x + b.position.x) / 2) < 1,
		"camera follows midpoint"
	)
	print("failures ", failures)
	g.queue_free()
	await process_frame
	quit(failures)
