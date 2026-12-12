extends Node
## Mouse delivery probe: tries every in-engine way to synthesize a click on the
## FIGHT button and reports which (if any) reaches GUI picking headlessly.

var _menu: Node
var _fight: Button
var _fired: int = 0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# Headless dummy window defaults to 64x64; canvas_items stretch then maps
	# screen->canvas coords x20, pushing synthetic clicks off-screen. Resize
	# to the project's base size so canvas coords == screen coords.
	get_tree().root.size = Vector2i(1280, 720)
	_menu = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_menu)
	for i in 14:
		await get_tree().process_frame
	_fight = _find("FIGHT vs COMPUTER")
	if _fight == null:
		print("PROBE no fight button")
		get_tree().quit(2)
		return
	_fight.pressed.connect(func() -> void: _fired += 1; print("PROBE pressed fired #", _fired))
	var center: Vector2 = _fight.get_global_rect().get_center()
	print("PROBE window_size=", get_tree().root.size, " center=", center)
	print("PROBE canvas_transform=", get_viewport().get_canvas_transform())
	# variant 1: parse_input_event motion (tracked pos?)
	var ev := InputEventMouseMotion.new()
	ev.position = center
	ev.global_position = center
	Input.parse_input_event(ev)
	await get_tree().process_frame
	print("PROBE after parse motion: mouse_pos=", get_viewport().get_mouse_position(), " hovered=", _name(get_viewport().gui_get_hovered_control()), " is_hovered=", _fight.is_hovered())
	# variant 2: viewport.push_input motion+click
	var ev2 := InputEventMouseMotion.new()
	ev2.position = center
	ev2.global_position = center
	get_viewport().push_input(ev2)
	await get_tree().process_frame
	print("PROBE after push motion: mouse_pos=", get_viewport().get_mouse_position(), " hovered=", _name(get_viewport().gui_get_hovered_control()))
	# variant 3: warp_mouse then parse click
	Input.warp_mouse(center)
	await get_tree().process_frame
	print("PROBE after warp: mouse_pos=", get_viewport().get_mouse_position(), " hovered=", _name(get_viewport().gui_get_hovered_control()))
	_click(center, true)
	print("PROBE parse click done, fired=", _fired)
	# variant 4: push_input click
	_click(center, false)
	print("PROBE push click done, fired=", _fired)
	print("PROBE RESULT fired=", _fired)
	get_tree().quit(0 if _fired > 0 else 3)

func _name(c) -> String:
	return c.name if c else "null"

func _click(pos: Vector2, parse: bool) -> void:
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = pressed
		ev.double_click = false
		ev.position = pos
		ev.global_position = pos
		if parse:
			Input.parse_input_event(ev)
		else:
			get_viewport().push_input(ev)

func _find(part: String) -> Button:
	var stack: Array = [_menu]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and String((n as Button).text).contains(part):
			return n
		for ch in n.get_children():
			stack.append(ch)
	return null
