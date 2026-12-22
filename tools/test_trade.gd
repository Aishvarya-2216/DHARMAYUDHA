extends SceneTree
var failures = 0


func _initialize():
	call_deferred("run")


func check(ok, label):
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func run():
	var game = load("res://Lanka.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var a = game.units[0]
	var b = game.units[1]
	for reverse in [false, true]:
		a.reset()
		b.reset()
		a.move = "cross"
		b.move = "cross"
		a.frame = 11
		b.frame = 11
		var aa = {"a": a, "b": b, "move": "cross", "state": b.defense_snapshot()}
		var bb = {"a": b, "b": a, "move": "cross", "state": a.defense_snapshot()}
		game.commit_contacts([bb, aa] if reverse else [aa, bb])
		check(a.hp == 90 and b.hp == 90, "equal active-frame trade, reversed=" + str(reverse))
		check(a.stun > 0 and b.stun > 0, "both reactions committed")
		a.reset()
		b.reset()
		a.move = "jab"
		b.move = "jab"
		a.frame = 2
		b.frame = 2
		aa = {"a": a, "b": b, "move": "cross", "state": b.defense_snapshot()}
		bb = {"a": b, "b": a, "move": "cross", "state": a.defense_snapshot()}
		game.commit_contacts([bb, aa] if reverse else [aa, bb])
		check(a.hp == 87 and b.hp == 87, "counter state frozen for both contacts")
	game.queue_free()
	await process_frame
	quit(failures)
