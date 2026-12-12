extends Node
## UI INTERACTION TEST (menu-click bugfix regression).
## Instantiates the REAL main menu under the root viewport and clicks REAL
## buttons with synthetic viewport mouse events (push_input = same GUI
## picking pipeline as OS clicks; verified against a windowed OS-click test).
## Headless dummy window is 64x64 by default, which stretch-scales synthetic
## coords x20 off-screen — so resize to 1280x720 first (learned the hard way).
## Checks: hovered control, pressed signal, panel actually opens ON-SCREEN
## (regression for the offscreen PRESET_CENTER panel bug), CLOSE click,
## keyboard focus/Tab/Enter activation.

var _menu: Node
var _fails: int = 0

func _check(cond: bool, label: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + label)
	if not cond:
		_fails += 1

func _find_buttons(root: Node) -> Array:
	var out: Array = []
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.visible:
			out.append(n)
		for ch in n.get_children():
			stack.append(ch)
	return out

func _find_button(text_part: String, visible_only: bool = true) -> Button:
	var stack: Array = [_menu]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and String((n as Button).text).contains(text_part):
			if not visible_only or (n as Button).is_visible_in_tree():
				return n
		for ch in n.get_children():
			stack.append(ch)
	return null

func _visible_panels() -> Array:
	var out: Array = []
	var stack: Array = [_menu]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is PanelContainer and (n as PanelContainer).visible:
			out.append(n)
		for ch in n.get_children():
			stack.append(ch)
	return out

func _mouse_motion(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	get_viewport().push_input(ev)

func _click(pos: Vector2) -> void:
	# press and release must be in SEPARATE frames (same-frame parse loses it)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	get_viewport().push_input(down)

func _release(pos: Vector2) -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	get_viewport().push_input(up)

func _click_button(b: Button) -> void:
	var c: Vector2 = b.get_global_rect().get_center()
	_mouse_motion(c)
	_click(c)
	await get_tree().process_frame
	_release(c)
	await get_tree().process_frame
	await get_tree().process_frame

func _key(code: Key) -> void:
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().root.size = Vector2i(1280, 720)
	_menu = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_menu)
	for i in 16:
		await get_tree().process_frame
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "mouse mode VISIBLE in menu")
	_check(_find_buttons(_menu).size() >= 10, "menu buttons found")
	# initial keyboard focus (fix: menu grabs focus to first button)
	var owner0 = get_viewport().gui_get_focus_owner()
	_check(owner0 != null, "menu grabs initial keyboard focus (owner=%s)" % (owner0.name if owner0 else "null"))
	# hover picking on FIGHT
	var fight: Button = _find_button("FIGHT vs COMPUTER")
	_check(fight != null, "FIGHT button exists")
	if fight:
		_mouse_motion(fight.get_global_rect().get_center())
		await get_tree().process_frame
		_check(get_viewport().gui_get_hovered_control() == fight, "hovered control is FIGHT button")
		_check(fight.is_hovered(), "FIGHT is_hovered()")
		_check(fight.mouse_filter == Control.MOUSE_FILTER_STOP, "FIGHT mouse_filter=STOP")
	# ENCYCLOPEDIA click opens panel ON-SCREEN
	var enc: Button = _find_button("ENCYCLOPEDIA")
	var fired := [false]
	if enc:
		enc.pressed.connect(func() -> void: fired[0] = true)
		await _click_button(enc)
		_check(fired[0], "ENCYCLOPEDIA pressed fired on click")
		var panels := _visible_panels()
		_check(panels.size() == 1, "encyclopedia panel opened (%d visible)" % panels.size())
		if panels.size() == 1:
			var r: Rect2 = (panels[0] as Control).get_global_rect()
			print("panel rect=", r)
			_check(r.position.x >= 0 and r.position.y >= 0 and r.end.x <= 1282 and r.end.y <= 722, "panel fully on-screen (regression: was ~(622,626) offscreen)")
		var close_btn: Button = _find_button("CLOSE")
		_check(close_btn != null and close_btn.is_visible_in_tree(), "panel CLOSE visible")
		if close_btn:
			await _click_button(close_btn)
			_check(_visible_panels().is_empty(), "CLOSE click closed panel")
	# SETTINGS via click, then QUALITY button inside works
	var settings_btn: Button = _find_button("SETTINGS")
	if settings_btn:
		await _click_button(settings_btn)
		_check(_visible_panels().size() == 1, "SETTINGS panel opened by click")
		var q: Button = _find_button("QUALITY")
		_check(q != null, "QUALITY button inside settings")
		if q:
			var before := q.text
			await _click_button(q)
			_check(q.text != before, "QUALITY click cycled quality (%s -> %s)" % [before, q.text])
		var close2: Button = _find_button("CLOSE")
		if close2:
			await _click_button(close2)
	# keyboard: focus HELP button, Enter opens, Tab moves focus
	var help_btn: Button = _find_button("CONTROLS / HELP")
	_check(help_btn != null, "HELP button exists")
	if help_btn:
		help_btn.grab_focus()
		await get_tree().process_frame
		_check(get_viewport().gui_get_focus_owner() == help_btn, "focus on HELP")
		_key(KEY_ENTER)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(_visible_panels().size() == 1, "Enter opened HELP panel")
		_key(KEY_TAB)
		await get_tree().process_frame
		var owner = get_viewport().gui_get_focus_owner()
		_check(owner != null and owner != help_btn, "Tab moved focus from HELP")
	print("UI_TEST_RESULT fails=", _fails)
	get_tree().quit(2 if _fails > 0 else 0)
