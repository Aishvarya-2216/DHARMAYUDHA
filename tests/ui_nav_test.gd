extends Node
## Per-button navigation test: clicks ONE main-menu button (user arg =
## substring) with real viewport picking, records pressed-fired to a file
## synchronously (before the deferred scene change frees this test), quits.
## Outer loop checks stdout [UI-GO] line per button.

var _menu: Node
var _target: String = "FIGHT"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_target = args[0]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().root.size = Vector2i(1280, 720)
	_menu = load("res://scenes/main_menu/main_menu.tscn").instantiate()
	get_tree().root.add_child.call_deferred(_menu)
	for i in 14:
		await get_tree().process_frame
	var fired := [false]
	var b := _find(_target)
	if b == null:
		print("NAV_FAIL no button matching ", _target)
		get_tree().quit(2)
		return
	b.pressed.connect(func() -> void: fired[0] = true)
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
	# write result synchronously — scene change is deferred to frame end
	var f := FileAccess.open("user://ui_nav_result.txt", FileAccess.WRITE)
	if f:
		f.store_string("target=%s fired=%s mouse_mode=%d" % [_target, str(fired[0]), Input.mouse_mode])
		f.close()
	print("NAV_RESULT target=", _target, " fired=", fired[0])
	get_tree().quit(0 if fired[0] else 3)

func _find(part: String) -> Button:
	var stack: Array = [_menu]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and String((n as Button).text).contains(part):
			return n
		for ch in n.get_children():
			stack.append(ch)
	return null
