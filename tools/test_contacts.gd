extends SceneTree
const Contact = preload("res://collision.gd")
var failures = 0


func check(ok, label):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func _initialize():
	call_deferred("run")


func run():
	var g = load("res://Lanka.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var a = g.units[0]
	var b = g.units[1]
	check(a.moves.size() >= 30 and b.moves.size() >= 30, "32 command entries for each fighter")
	for f in g.units:
		var valid = true
		for key in f.moves:
			var m = f.moves[key]
			valid = (
				valid
				and f.anim.has_animation(m.clip)
				and m.startup > 0
				and m.active > 0
				and m.recovery > 0
			)
			f.move = key
			for frame in [
				0, m.startup, m.startup + m.active, m.startup + m.active + m.recovery - 1
			]:
				f.frame = frame
				f.pose()
				for box in f.hurtboxes():
					valid = valid and box[0].is_finite() and box[1].is_finite()
		check(valid, "all move poses and skeletal capsules finite for fighter %d" % f.id)
	check(
		not (
			Contact
			. sweep(
				[Vector3(-2, 1, 0), Vector3(-2, 1, 0)],
				[Vector3(2, 1, 0), Vector3(2, 1, 0)],
				[[Vector3(0, 0.5, 0), Vector3(0, 1.5, 0), 0.2, "torso"]],
				0.04
			)
			. is_empty()
		),
		"projectile sweep crosses torso between frames"
	)
	check(
		(
			Contact
			. sweep(
				[Vector3(-2, 1, 1), Vector3(-2, 1, 1)],
				[Vector3(2, 1, 1), Vector3(2, 1, 1)],
				[[Vector3(0, 0.5, 0), Vector3(0, 1.5, 0), 0.2, "torso"]],
				0.04
			)
			. is_empty()
		),
		"sidestep misses swept arrow"
	)
	for reversed in [false, true]:
		a.reset()
		b.reset()
		a.move = "cross"
		b.move = "cross"
		a.frame = a.data().startup
		b.frame = b.data().startup
		var c1 = {"a": a, "b": b, "move": "cross", "state": b.defense_snapshot()}
		var c2 = {"a": b, "b": a, "move": "cross", "state": a.defense_snapshot()}
		g.commit_contacts([c2, c1] if reversed else [c1, c2])
		check(
			a.hp == 87 and b.hp == 90,
			"asymmetric fighter damage trades in either order %s" % reversed
		)
	a.reset()
	b.reset()
	b.guard = true
	check(b.receive(a, "cross") == "GUARD" and b.hp == 100, "standing guard")
	a.reset()
	b.reset()
	b.guard = true
	b.low = true
	check(b.receive(a, "d+kick") == "GUARD" and b.hp == 100, "low guard")
	b.reset()
	b.escape = 10
	check(b.receive(a, "throw") == "ESCAPE", "throw break")
	a.reset()
	b.reset()
	b.parry = 4
	check(
		b.receive(a, "cross") == "PARRY" and b.hp == 100 and a.stun > 0,
		"timed parry creates punish opportunity"
	)
	a.reset()
	b.reset()
	a.meter = 100
	a.tick(b, 0, 0, false, "special")
	check(a.move == "ultimate" and a.meter == 0, "ultimate consumes full meter")
	# Separation alone can never produce a hit. Contact must follow the displayed
	# bone segment during the active window, independent of fighter order.
	a.reset()
	b.reset()
	a.move = "jab"
	a.frame = a.data().startup
	a.position.x = -4
	b.position.x = 4
	a.pose()
	b.pose()
	a.previous_strike = a.strike_segment()
	check(Contact.gather([a, b]).is_empty(), "no remote melee hit")
	var contacts = 0
	for separation in [0.6, 0.75, 0.9]:
		a.reset()
		b.reset()
		a.position.x = 0
		b.position.x = separation
		a.move = "cross"
		for frame in range(a.data().startup, a.data().startup + a.data().active):
			a.previous_strike = a.strike_segment()
			a.frame = frame
			a.pose()
			b.pose()
			contacts += Contact.gather([a, b]).size()
	check(contacts > 0, "displayed punch reaches an actual hurt capsule")
	for f in g.units:
		f.reset()
		f.position.x += 3.0
		for i in 20:
			f.pose()
		check(
			(
				absf(f.bone("LeftFoot").x - f.position.x) < 0.9
				and absf(f.bone("RightFoot").x - f.position.x) < 0.9
			),
			"foot locks release after reposition for fighter %d" % f.id
		)
	a.reset()
	b.reset()
	g.ai_state = [{}, {}]
	a.move = "jab"
	for i in 10:
		g.ticks = i
		g.think(b, a)
	check(g.ai_state[1].memory.get("jab", 0) == 1, "AI counts one observed attack once")
	a.move = ""
	g.ticks += 1
	g.think(b, a)
	a.move = "jab"
	g.ticks += 1
	g.think(b, a)
	check(g.ai_state[1].memory.get("jab", 0) == 2, "AI counts a repeated attack after neutral")
	print("CONTACT_TEST_FAILURES ", failures)
	g.queue_free()
	await process_frame
	quit(failures)
