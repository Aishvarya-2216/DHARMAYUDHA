extends Node
## GAME STATE (autoload "Game")
## Owns: input registration (unified WASD+U/I/J/K/L, identical for both
## players), current match config,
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
var settings: Dictionary = {"quality": 1, "shadows": 1, "particles": 1.0, "res_scale": 1.0, "show_fps": true, "volume": 0.8, "bind_preset": 0, "alt_combos": false}
var paused_by_net_disconnect: bool = false

## Keyboard bind presets (§8 ghosting accommodation; identical for both players).
const BIND_PRESETS := [
	{"name": "WASD + U I J K L (Tekken)", "p1": KEY_U, "p2": KEY_I, "k3": KEY_J, "k4": KEY_K, "astra": KEY_L},
	{"name": "WASD + J K L ; ' (laptop cluster)", "p1": KEY_J, "p2": KEY_K, "k3": KEY_L, "k4": KEY_SEMICOLON, "astra": KEY_APOSTROPHE},
]

func _ready() -> void:
	_load_settings()
	setup_inputs()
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
	# Tekken four-button combat (§1): identical keyboard for every human player.
	# U=1 left punch, I=2 right punch, J=3 left kick, K=4 right kick, L=astra.
	# (Preset 1 rebinds the cluster for laptop ghosting; see cycle_bind_preset.)
	var preset: Dictionary = BIND_PRESETS[clampi(int(settings.get("bind_preset", 0)), 0, BIND_PRESETS.size() - 1)]
	_add_action("fight_p1", [_key(preset["p1"])])
	_add_action("fight_p2", [_key(preset["p2"])])
	_add_action("fight_k3", [_key(preset["k3"])])
	_add_action("fight_k4", [_key(preset["k4"])])
	_add_action("fight_astra", [_key(preset["astra"])])
	_add_action("fight_switch", [_key(KEY_TAB)])

func cycle_bind_preset() -> int:
	settings["bind_preset"] = (int(settings.get("bind_preset", 0)) + 1) % BIND_PRESETS.size()
	for a in ["fight_p1", "fight_p2", "fight_k3", "fight_k4", "fight_astra"]:
		if InputMap.has_action(a):
			InputMap.action_erase_events(a)
	setup_inputs()
	_store_settings()
	return int(settings["bind_preset"])

func bind_preset_name() -> String:
	return String(BIND_PRESETS[clampi(int(settings.get("bind_preset", 0)), 0, BIND_PRESETS.size() - 1)]["name"])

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
