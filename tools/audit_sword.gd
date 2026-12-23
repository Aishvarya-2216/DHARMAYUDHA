extends SceneTree


func _initialize():
	call_deferred("run")


func run():
	var f = preload("res://warrior.gd").new()
	root.add_child(f)
	f.setup(1)
	for key in ["special", "d+special", "ultimate", "b+cross", "ss+cross"]:
		f.reset()
		f.move = key
		for frame in range(f.data().startup + f.data().active):
			f.frame = frame
			f.pose()
			if frame >= f.data().startup:
				var tip = f.strike_segment()[1] - f.global_position
				var right = f.bone("RightHand") - f.global_position
				var left = f.bone("LeftHand") - f.global_position
				print(
					key,
					" ",
					frame,
					" tipforward ",
					tip.x * f.face,
					" tipheight ",
					tip.y,
					" right ",
					right.x * f.face,
					" left ",
					left.x * f.face
				)
	f.free()
	quit()
