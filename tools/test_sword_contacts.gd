extends SceneTree
const Contact = preload("res://collision.gd")


func _initialize():
	call_deferred("run")


func run():
	var a = preload("res://warrior.gd").new()
	var b = preload("res://warrior.gd").new()
	root.add_child(a)
	root.add_child(b)
	a.setup(1)
	b.setup(0)
	var failures = 0
	for key in ["special", "d+special", "ultimate", "b+cross", "ss+cross"]:
		var contacts = 0
		for distance in [.65, .85, 1.05, 1.25, 1.45, 1.65]:
			a.reset()
			b.reset()
			a.position.x = distance / 2
			b.position.x = -distance / 2
			b.pose()
			a.move = key
			var previous = a.strike_segment()
			for frame in range(a.data().startup + a.data().active):
				a.frame = frame
				a.pose()
				var current = a.strike_segment()
				if frame >= a.data().startup:
					if not (
						Contact.sweep(previous, current, b.hurtboxes(), a.data().radius).is_empty()
					):
						contacts += 1
				previous = current
		print(
			"PASS " if contacts > 0 else "FAIL ",
			key,
			" visible sword sweep contacts at ",
			contacts,
			" sampled active frames"
		)
		if contacts == 0:
			failures += 1
	a.free()
	b.free()
	quit(failures)
