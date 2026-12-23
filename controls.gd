extends RefCounted
const ACTIONS = [
	"left",
	"right",
	"step",
	"crouch",
	"jab",
	"cross",
	"kick",
	"round",
	"special",
	"jump",
	"throw",
	"pause",
	"step_back",
	"parry"
]
var keys = [
	KEY_A,
	KEY_D,
	KEY_W,
	KEY_S,
	KEY_U,
	KEY_I,
	KEY_J,
	KEY_K,
	KEY_L,
	KEY_SPACE,
	KEY_H,
	KEY_ESCAPE,
	KEY_Q,
	KEY_O
]
var pads = [13, 14, 11, 12, 2, 3, 0, 1, 10, 9, 4, 6, 7, 8]
var quality = 1


func _init():
	var file = ConfigFile.new()
	if file.load("user://bindings.cfg") == OK:
		keys = file.get_value("input", "keys", keys)
		pads = file.get_value("input", "pads", pads)
		quality = file.get_value("video", "quality", 1)
	if keys.size() < 13:
		keys.append(KEY_Q)
	if keys.size() < 14:
		keys.append(KEY_O)
	if pads.size() < 13:
		pads.append(7)
	if pads.size() < 14:
		pads.append(8)
	apply()


func apply():
	for i in ACTIONS.size():
		var action = ACTIONS[i]
		if InputMap.has_action(action):
			InputMap.erase_action(action)
		InputMap.add_action(action)
		var k = InputEventKey.new()
		k.keycode = keys[i]
		InputMap.action_add_event(action, k)
		var p = InputEventJoypadButton.new()
		p.button_index = pads[i]
		InputMap.action_add_event(action, p)
	var file = ConfigFile.new()
	file.set_value("input", "keys", keys)
	file.set_value("input", "pads", pads)
	file.set_value("video", "quality", quality)
	file.save("user://bindings.cfg")


func bind(index, event):
	var keyboard = event is InputEventKey
	var list = keys if keyboard else pads
	var code = event.keycode if keyboard else event.button_index
	var old = list.find(code)
	if old >= 0:
		list[old] = list[index]
	list[index] = code
	apply()
