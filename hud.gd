extends Control
const TITLE = preload("res://Cinzel.ttf")
const GOLD = Color("ffd48a")
const PAPER = Color("fff3d3")
const DARK = Color("140d13ed")
const RED = Color("93271e")
const NAMES = ["Rama", "Ravana"]
var game


func box(x, y, w, h, c):
	draw_rect(Rect2(x, y, w, h), c)


func line(text, x, y, size, color = PAPER, center = false, display = false):
	var font = TITLE if display else ThemeDB.fallback_font
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos = Vector2(x - w * 0.5 if center else x, y)
	draw_string(
		font, pos + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.8)
	)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func diamond(x, y, s, c):
	draw_colored_polygon(
		PackedVector2Array(
			[Vector2(x - s, y), Vector2(x, y - s), Vector2(x + s, y), Vector2(x, y + s)]
		),
		c
	)


func rule(x, y, w):
	box(x, y, w, 2, GOLD)
	diamond(x, y, 5, GOLD)
	diamond(x + w, y, 5, GOLD)
	diamond(x + w / 2, y, 9, GOLD)


func options(items, x, y):
	for i in items.size():
		var yy = y + 78 * i
		if game.cursor == i:
			box(x, yy - 47, 475, 68, Color("821c19eb"))
			box(x, yy - 47, 4, 68, GOLD)
			diamond(x + 33, yy - 13, 9, GOLD)
		line(items[i], x + 62, yy, 32, GOLD if i == game.cursor else PAPER, false, true)


func veil():
	for i in 96:
		box(i * 10, 0, 11, 1080, Color(0.04, 0.02, 0.036, 0.94 * smoothstep(94, 38, i)))


func _draw():
	if not game:
		return
	var g = game
	match g.mode:
		"menu", "select":
			veil()
			line("D H A R M A   W I L L   R I S E", 100, 223, 22, GOLD)
			line("Dharmayudha", 88, 332, 78, PAPER, false, true)
			rule(100, 372, 615)
			if g.mode == "menu":
				options(["Fight vs CPU", "Training", "Settings", "Exit"], 100, 515)
			else:
				line("CHOOSE YOUR WARRIOR", 100, 489, 25, GOLD)
				line("‹   " + NAMES[g.human] + "   ›", 100, 599, 65, PAPER, false, true)
				line(
					["Kodanda   /   Divine arrows", "Chandrahasa   /   Heavy sword"][g.human],
					100,
					672,
					29,
					GOLD
				)
				line("Lanka • The Golden Citadel", 100, 745, 28, PAPER, false, true)
				line(
					(
						"↑ / ↓   "
						+ ["Initiate", "Warrior", "Master", "Legend", "Divine"][g.difficulty]
					),
					100,
					817,
					25,
					GOLD
				)
				line(
					(
						"32 techniques  /  "
						+ ["Precision & ranged control", "Heavy pressure & sword arcs"][g.human]
					),
					100,
					872,
					22,
					PAPER
				)
			if g.mode == "select":
				box(100, 903, 475, 64, RED)
				line("ENTER LANKA", 160, 945, 29, GOLD, false, true)
			line("ARROWS    Navigate        ENTER    Select", 100, 988, 21, GOLD)
		"settings":
			box(0, 0, 1920, 1080, Color("0b060be9"))
			line("Settings", 960, 104, 58, GOLD, true, true)
			var c = g.controls
			var rows = [
				"Graphics                         " + ["Low", "Medium", "High", "Ultra"][c.quality]
			]
			for i in c.keys.size():
				rows.append(c.ACTIONS[i].capitalize())
			rows.append("Back")
			for i in rows.size():
				var y = 184 + 50 * i
				if g.cursor == i:
					box(425, y - 37, 1070, 51, RED)
				line(rows[i], 462, y, 28)
				if i > 0 and i <= c.keys.size():
					line(OS.get_keycode_string(c.keys[i - 1]), 850, y, 27, GOLD)
					line("Gamepad   " + str(c.pads[i - 1]), 1180, y, 26)
			line(
				(
					"Press a key or gamepad button"
					if g.waiting
					else "ENTER   Change binding or quality        ESC   Back"
				),
				960,
				1023,
				24,
				GOLD,
				true
			)
		_:
			for f in g.units:
				var x = 83 if f.id == 0 else 1067
				var v = f.hp * 7.7
				box(x - 3, 66, 776, 40, GOLD)
				box(x, 69, 770, 34, DARK)
				box(x if f.id == 0 else x + 770 - v, 69, v, 34, Color("c73727"))
				box(x if f.id == 0 else x + 770 - v, 69, v, 6, Color("ff9471"))
				var left = x if not f.id else x + 460
				box(left, 122, 310, 11, DARK)
				box(left, 122, 3.1 * f.meter, 11, GOLD if f.meter < 100 else Color.WHITE)
				line(
					(
						NAMES[f.id]
						+ (
							"   /   P1"
							if g.human == f.id
							else (
								(
									"   /   "
									+ ["Initiate", "Warrior", "Master", "Legend", "Divine"][
										g.difficulty
									]
								)
								if not g.training
								else "   /   Practice"
							)
						)
					),
					x,
					54,
					32,
					PAPER,
					false,
					true
				)
				for j in 2:
					diamond(
						x + (735 - j * 36 if not f.id else 35 + j * 36),
						129,
						12,
						GOLD if f.wins > j else DARK
					)
			diamond(960, 84, 82, GOLD)
			diamond(960, 84, 78, DARK)
			line("∞" if g.training else str(ceili(g.timer / 60.0)), 960, 108, 61, GOLD, true)
			if g.mode in ["intro", "ko"]:
				var msg = (
					"Round  " + str(1 + g.units[0].wins + g.units[1].wins)
					if g.countdown > 30
					else "Fight"
				)
				if g.mode == "ko":
					msg = "K.O." if g.timer else "Time"
				line(msg, 960, 557, 108, GOLD, true, true)
			if g.flash_time > 0 and g.mode == "fight":
				line(g.flash, 960, 276, 43, GOLD, true, true)
			for f in g.units:
				if g.mode == "fight" and f.move != "" and f.data().kind in ["arrow", "sword"]:
					line(f.data().name, 960, 905 + f.id * 48, 34, GOLD, true, true)
			if g.mode in ["pause", "finish"]:
				box(0, 0, 1920, 1080, Color("0e080bce"))
				line(
					(
						"Paused"
						if g.mode == "pause"
						else (NAMES[g.winner] + " wins" if g.winner >= 0 else "Draw")
					),
					960,
					398,
					79,
					GOLD,
					true,
					true
				)
				rule(690, 453, 540)
				options(["Resume" if g.mode == "pause" else "Rematch", "Main menu"], 730, 578)
			if g.training:
				var keys = g.controls.keys.map(func(k): return OS.get_keycode_string(k))
				line(
					(
						"%s / %s   Punch      %s / %s   Kick      %s   Throw      %s   Special      %s   Jump      %s   Pause"
						% [keys[4], keys[5], keys[6], keys[7], keys[10], keys[8], keys[9], keys[11]]
					),
					960,
					1040,
					24,
					PAPER,
					true
				)

	if g.training and g.mode == "fight" and g.move_page:
		box(55, 190, 790, 750, Color("120b12ed"))
		line("TECHNIQUES   •   TAB to close", 85, 238, 27, GOLD)
		var fighter = g.units[g.human]
		var row = 0
		for key in fighter.moves:
			var m = fighter.moves[key]
			line(key, 85, 275 + row * 19, 16, GOLD)
			line(m.name, 265, 275 + row * 19, 16, PAPER)
			line("%d / %d / %d" % [m.startup, m.active, m.recovery], 655, 275 + row * 19, 16, GOLD)
			row += 1


func _gui_input(e):
	if not game or game.waiting:
		return
	if not (e is InputEventMouseButton or e is InputEventMouseMotion):
		return
	var p = e.position
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed
	var idx = -1
	if game.mode == "menu":
		for i in 4:
			if Rect2(100, 515 + 78 * i - 47, 475, 68).has_point(p):
				idx = i
	elif game.mode in ["pause", "finish"]:
		for i in 2:
			if Rect2(730, 578 + 78 * i - 47, 475, 68).has_point(p):
				idx = i
	elif game.mode == "settings":
		for i in game.controls.ACTIONS.size() + 2:
			if Rect2(425, 184 + 50 * i - 37, 1070, 51).has_point(p):
				idx = i
	elif game.mode == "select" and click:
		if Rect2(100, 535, 615, 100).has_point(p):
			game.human = 1 - game.human
		elif Rect2(100, 780, 615, 65).has_point(p):
			game.difficulty = posmod(game.difficulty + 1, 5)
		elif Rect2(100, 903, 475, 64).has_point(p):
			game.menu_action()
		queue_redraw()
	if idx < 0:
		return
	game.cursor = idx
	queue_redraw()
	if click:
		game.menu_action()
