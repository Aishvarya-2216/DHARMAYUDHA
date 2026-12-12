class_name CharacterSwitcher
extends Node
## GTA-STYLE SWITCHING (Section 9). Party fighters persist in-world.
## Switch: slow-mo (offline) → wheel UI → camera fly → transfer input →
## previous character to AI (ally_ai follow/attack) → restore speed.
## Canonical missions restrict party to MissionDatabase.playable_ids().

signal switched(fighter: Fighter)

var party: Array = []
var active: Fighter = null
var wheel_panel: PanelContainer
var _switching: bool = false
var story_ref: Node = null

func setup(p_party: Array, p_active: Fighter, p_story: Node) -> void:
	party = p_party
	active = p_active
	story_ref = p_story
	for f in party:
		if f == active:
			f.control_mode = "player1"
		elif f.control_mode == "player1":
			f.control_mode = "ally_ai"

func party_names() -> Array:
	var out: Array = []
	for f in party:
		out.append(f.def.display_name)
	return out

func open_wheel() -> void:
	if _switching:
		return
	_switching = true
	Engine.time_scale = 0.22
	if story_ref and story_ref.has_method("_on_switch_wheel_open"):
		story_ref._on_switch_wheel_open()
	if wheel_panel:
		wheel_panel.visible = true

func close_wheel() -> void:
	if wheel_panel:
		wheel_panel.visible = false
	Engine.time_scale = 1.0
	_switching = false

func choose(fighter: Fighter) -> void:
	if fighter == null or fighter == active or fighter._defeated:
		close_wheel()
		return
	var prev := active
	# transfer control
	active = fighter
	fighter.control_mode = "player1"
	fighter.exploration_mode = prev.exploration_mode
	fighter.combat_active = prev.combat_active
	if prev:
		prev.control_mode = "ally_ai"
		prev.exploration_mode = prev.exploration_mode
		# give previous an AI brain if it hasn't one
		_ensure_ai(prev)
		_ensure_ai(fighter, false)
	# retarget opponents/explorer camera through story manager
	if story_ref and story_ref.has_method("_on_character_switched"):
		story_ref._on_character_switched(prev, fighter)
	Engine.time_scale = 1.0
	_switching = false
	if wheel_panel:
		wheel_panel.visible = false
	switched.emit(fighter)
	AudioMan.play("ult", 0.7)

func _ensure_ai(f: Fighter, enable: bool = true) -> void:
	for ch in f.get_children():
		if ch is AIController:
			ch.setup(f, 2)
			return
	if enable:
		var ai := AIController.new()
		f.get_parent().add_child(ai)
		ai.setup(f, 2)

func is_switching() -> bool:
	return _switching
