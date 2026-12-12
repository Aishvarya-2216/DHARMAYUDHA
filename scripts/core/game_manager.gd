extends Node
## GAME STATE (autoload "Game")
## Owns: input registration (P1/P2 keyboard+gamepads), current match config,
## difficulty/settings, scene transitions, quality/perf application.
## ARCHITECTURE:
##  scenes/main_menu  scenes/combat  scenes/story  scenes/ui
##  scripts/core      scripts/combat scripts/ai      scripts/networking
##  scripts/characters scripts/story scripts/camera  scripts/input
const DIFFICULTIES := ["Easy", "Normal", "Hard", "Legendary", "Divine"]
const ARENAS := ["Ayodhya", "Mithila", "Dandaka Forest", "Panchavati", "Kishkindha",
	"Rishyamukha", "Ashoka Vatika", "Golden Lanka", "Rama Setu", "Nikumbhila",
	"Himalayan Mountains", "Lanka Battlefield", "Ravana's Royal Courtyard"]
const FORMATS := ["Dharma vs Adharma", "Free Battle", "Mirror Match"]

var current_match: Dictionary = {
	"mode": "cpu", "p1": "rama", "p2": "ravana", "arena": "Lanka Battlefield",
	"difficulty": 2, "format": "Dharma vs Adharma", "seed": 0,
}
var pending_mode: String = "cpu" ## set by main menu before character select
var story_chapter: int = 1
var settings: Dictionary = {"quality": 1, "shadows": 1, "particles": 1.0, "res_scale": 1.0, "show_fps": true, "volume": 0.8}
var paused_by_net_disconnect: bool = false

func _ready() -> void:
	setup_inputs()
	_load_settings()
	apply_quality()

func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _joy_btn(dev: int, idx: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = idx
	return e

func _add_action(action: String, events: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for ev in events:
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)

func setup_inputs() -> void:
	# Player 1: WASD move (W/S advance-retreat, A/D sidestep), J/K/L/E/R, Q block, Shift dodge, Space jump, Tab switch.
	_add_action("p1_light", [_key(KEY_J), _joy_btn(0, JOY_BUTTON_A)])
	_add_action("p1_heavy", [_key(KEY_K), _joy_btn(0, JOY_BUTTON_X)])
	_add_action("p1_special", [_key(KEY_L), _joy_btn(0, JOY_BUTTON_Y)])
	_add_action("p1_secondary", [_key(KEY_E), _joy_btn(0, JOY_BUTTON_B)])
	_add_action("p1_ultimate", [_key(KEY_R), _joy_btn(0, JOY_BUTTON_RIGHT_SHOULDER)])
	_add_action("p1_block", [_key(KEY_Q), _joy_btn(0, JOY_BUTTON_LEFT_SHOULDER)])
	_add_action("p1_dodge", [_key(KEY_SHIFT)])
	_add_action("p1_jump", [_key(KEY_SPACE), _joy_btn(0, JOY_BUTTON_START)])
	_add_action("p1_switch", [_key(KEY_TAB)])
	# Player 2: Arrows + numpad (KP1 light, KP2 heavy, KP3 special, KP5 secondary, KP6 ultimate,
	# KP0 block, KP4 dodge, KP Enter jump) + gamepad device 1.
	_add_action("p2_light", [_key(KEY_KP_1), _joy_btn(1, JOY_BUTTON_A)])
	_add_action("p2_heavy", [_key(KEY_KP_2), _joy_btn(1, JOY_BUTTON_X)])
	_add_action("p2_special", [_key(KEY_KP_3), _joy_btn(1, JOY_BUTTON_Y)])
	_add_action("p2_secondary", [_key(KEY_KP_5), _joy_btn(1, JOY_BUTTON_B)])
	_add_action("p2_ultimate", [_key(KEY_KP_6), _joy_btn(1, JOY_BUTTON_RIGHT_SHOULDER)])
	_add_action("p2_block", [_key(KEY_KP_0), _joy_btn(1, JOY_BUTTON_LEFT_SHOULDER)])
	_add_action("p2_dodge", [_key(KEY_KP_4)])
	_add_action("p2_jump", [_key(KEY_KP_ENTER), _joy_btn(1, JOY_BUTTON_START)])
	_add_action("p2_switch", [_key(KEY_KP_SUBTRACT)])

func difficulty_name(idx: int) -> String:
	return DIFFICULTIES[clampi(idx, 0, DIFFICULTIES.size() - 1)]

func start_match(cfg: Dictionary) -> void:
	print("[UI-GO] fight ", cfg)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	current_match = cfg.duplicate(true)
	var packed: PackedScene = load("res://scenes/combat/fight.tscn")
	get_tree().change_scene_to_packed(packed)

func go_menu() -> void:
	print("[UI-GO] main_menu")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")

func go_select(mode: String) -> void:
	print("[UI-GO] character_select mode=", mode)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pending_mode = mode
	get_tree().change_scene_to_file("res://scenes/ui/character_select.tscn")

func go_story(chapter: int = -1) -> void:
	print("[UI-GO] story chapter=", chapter if chapter > 0 else story_chapter)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if chapter > 0:
		story_chapter = chapter
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/story/story_mode.tscn")

func apply_quality() -> void:
	var q: int = int(settings.get("quality", 1))
	var scales := [0.75, 1.0, 1.0]
	get_tree().root.scaling_3d_scale = float(settings.get("res_scale", scales[q]))
	RenderingServer.directional_shadow_atlas_set_size(1024 if q > 0 else 512, true)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(settings.get("volume", 0.8)), 0.001)))

func cycle_quality() -> int:
	settings["quality"] = (int(settings.get("quality", 1)) + 1) % 3
	settings["shadows"] = int(settings["quality"])
	settings["particles"] = [0.4, 0.8, 1.0][int(settings["quality"])]
	settings["res_scale"] = [0.75, 1.0, 1.15][int(settings["quality"])]
	apply_quality()
	_store_settings()
	return int(settings["quality"])

func _load_settings() -> void:
	if SaveSystem != null and SaveSystem.data.has("settings"):
		settings.merge(SaveSystem.data["settings"], true)

func _store_settings() -> void:
	if SaveSystem != null:
		SaveSystem.data["settings"] = settings.duplicate(true)
		SaveSystem.save_game()
