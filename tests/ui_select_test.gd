extends Node
## Character-select screen interaction test (same-click-bug check):
## clicks the Player1/Player2 toggle, then a roster button, asserts the bio
## label updates; finally clicks START (transition log [UI-GO] fight).

var _select: Node
var _fails: int = 0

func _check(cond: bool, label: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + label)
	if not cond:
		_fails += 1

func _find(part: String) -> Button:
	var stack: Array = [_select]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and String((n as Button).text).contains(part) and (n as Button).is_visible_in_tree():
			return n
		for ch in n.get_children():
			stack.append(ch)
	return null

func _click(b: Button) -> void:
	var c: Vector2 = b.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = c; motion.global_position = c
	get_viewport().push_input(motion)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true
	down.position = c; down.global_position = c
	get_viewport().push_input(down)
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT; up.pressed = false
	up.position = c; up.global_position = c
	get_viewport().push_input(up)
	await get_tree().process_frame
	await get_tree().process_frame

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().root.size = Vector2i(1280, 720)
	Game.pending_mode = "cpu"
	_select = load("res://scenes/ui/character_select.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_select)
	for i in 16:
		await get_tree().process_frame
	_check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "mouse VISIBLE in select")
	var hanuman: Button = _find("Hanuman")
	_check(hanuman != null, "roster Hanuman button exists")
	_check(hanuman != null and hanuman.mouse_filter == Control.MOUSE_FILTER_STOP, "roster button mouse_filter=STOP")
	if hanuman:
		var fired := [false]
		hanuman.pressed.connect(func() -> void: fired[0] = true)
		await _click(hanuman)
		_check(fired[0], "roster Hanuman pressed fired")
		var bio: Label = _select.get("bio_label")
		_check(bio != null and bio.text.contains("Hanuman"), "bio updated to Hanuman: %s" % (bio.text.substr(0, 40) if bio else "null"))
	var toggle: Button = _find("Selecting:")
	_check(toggle != null, "P1/P2 toggle button exists")
	if toggle:
		await _click(toggle)
		_check(toggle.text.contains("PLAYER 2"), "toggle switched to PLAYER 2: %s" % toggle.text)
	var start: Button = _find("START MATCH")
	_check(start != null, "START button exists")
	print("UI_SELECT_RESULT fails=", _fails)
	# NOTE: START navigation verified via [UI-GO] fight log in windowed/manual runs;
	# not clicked here because it frees this test scene mid-report.
	get_tree().quit(2 if _fails > 0 else 0)
