extends Node3D
## STORY MODE (Sections 8-10): exploration <-> combat, 10-chapter framework,
## canonical party restrictions, GTA-style switching (Tab wheel, slow-mo,
## camera swoop, previous = AI), markers/dialogue/checkpoints/save-resume.
## Lanka Battlefield switching demo = Chapter 6 (also any combat mission).

var chapter_n: int = 1
var cfg: Dictionary = {}
var party: Array = []
var enemies: Array = []
var active: Fighter = null
var switcher: CharacterSwitcher
var ais: Dictionary = {} ## fighter -> AIController
var stage: int = 0
var combat: bool = false
var mission_done: bool = false
var failed: bool = false

var rig: Node3D
var rig_cam: Camera3D
var _prev_tab: bool = false
var _prev_interact: bool = false
var _cam_swoop: float = 0.0
var _phase: int = 1

var obj_label: Label
var title_label: Label
var dialogue_panel: PanelContainer
var dialogue_label: Label
var party_label: Label
var hint_label: Label
var marker: MeshInstance3D
var marker_pos: Vector3 = Vector3(0, 0, -10)
var _dialogue_queue: Array = []
var _dialogue_t: float = 0.0
var _wheel: PanelContainer
var _wheel_box: VBoxContainer

const GOLD := Color(0.92, 0.7, 0.28)
const MARKER_POINTS := [Vector3(0, 0, -10), Vector3(9, 0, -5), Vector3(-9, 0, 3), Vector3(8, 0, 8), Vector3(0, 0, 12)]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("[UI] story ready chapter=", Game.story_chapter)
	chapter_n = Game.story_chapter
	if SaveSystem.get_chapter() == chapter_n:
		stage = SaveSystem.get_objective()
	cfg = MissionDatabase.get_chapter(chapter_n)
	_build_environment()
	var built := ArenaBuilder.build(String(cfg.get("arena", "Ayodhya")), float(Game.settings.get("particles", 1.0)))
	add_child(built["root"])
	_build_camera()
	_build_hud()
	_spawn_party()
	switcher = CharacterSwitcher.new()
	add_child(switcher)
	switcher.setup(party, active, self)
	switcher.wheel_panel = _wheel
	_update_marker()
	_show_dialogue([["Narrator", String(cfg.get("intro", ""))], ["Objective", _objective_text()]])
	SaveSystem.set_checkpoint(chapter_n, stage)
	_refresh_hud()

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.3, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.3)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.46, 0.26)
	env.fog_density = 0.01
	env.glow_enabled = true
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1, 0.9, 0.7); sun.light_energy = 1.4
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-35), 0)
	sun.shadow_enabled = true
	add_child(sun)

func _build_camera() -> void:
	rig = Node3D.new()
	rig.name = "StoryRig"
	var arm := SpringArm3D.new()
	arm.spring_length = 7.5
	arm.margin = 0.35
	arm.name = "Arm"
	rig.add_child(arm)
	rig_cam = Camera3D.new()
	rig_cam.fov = 62.0
	rig_cam.current = true
	arm.add_child(rig_cam)
	add_child(rig)

func _spawn_party() -> void:
	var ids: Array = MissionDatabase.playable_ids(chapter_n)
	var i := 0
	for id in ids:
		var d: CharacterDef = CharacterDatabase.get_def(String(id))
		var f := Fighter.new()
		f.setup(d, "none")
		f.exploration_mode = true
		f.combat_active = false
		f.bounds_radius = 16.0
		add_child(f)
		f.global_position = Vector3(float(i) * 2.2 - 2.0, 0.1, 6.0)
		f.rotation.y = PI
		var ex := ExplorationController.new()
		f.explorer = ex
		f.add_child(ex)
		party.append(f)
		if i == 0:
			active = f
		i += 1
	if active == null:
		active = party[0]
	# AI brains for party (enabled in combat only)
	for f in party:
		var ai := AIController.new()
		add_child(ai)
		ai.setup(f, 2)
		ai.set_physics_process(false)
		ais[f] = ai
		if f == active:
			f.control_mode = "player1"
		else:
			f.control_mode = "ally_ai"
	# marker beacon
	marker = MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 0.7; cm.bottom_radius = 0.7; cm.height = 9.0; cm.radial_segments = 16
	marker.mesh = cm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.8, 0.25, 0.35)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.emission_enabled = true; mm.emission = Color(1, 0.75, 0.25); mm.emission_energy_multiplier = 0.8
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = mm
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)

func _objective_text() -> String:
	var objs: Array = cfg.get("objectives", [])
	if stage < objs.size():
		return "Chapter %d: %s — %s" % [chapter_n, String(cfg.get("title", "")), String(objs[stage])]
	return "Mission complete"

func _update_marker() -> void:
	marker_pos = MARKER_POINTS[mini(stage, MARKER_POINTS.size() - 1)]
	if marker:
		marker.global_position = marker_pos + Vector3(0, 4.5, 0)
		marker.visible = not combat and not mission_done

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	title_label = _label("", 24, GOLD)
	title_label.position = Vector2(24, 14)
	layer.add_child(title_label)
	obj_label = _label("", 17)
	obj_label.position = Vector2(24, 48)
	obj_label.custom_minimum_size = Vector2(700, 30)
	layer.add_child(obj_label)
	dialogue_panel = PanelContainer.new()
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE ## dialogue must not block wheel/combat input
	dialogue_panel.position = Vector2(180, 590)
	dialogue_panel.custom_minimum_size = Vector2(900, 84)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.03, 0.02, 0.88)
	sb.border_color = GOLD; sb.set_border_width_all(1)
	sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 16; sb.content_margin_top = 10; sb.content_margin_right = 16; sb.content_margin_bottom = 10
	dialogue_panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(dialogue_panel)
	dialogue_label = _label("", 17)
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_panel.add_child(dialogue_label)
	party_label = _label("", 15)
	party_label.position = Vector2(950, 600)
	layer.add_child(party_label)
	hint_label = _label("", 14, Color(0.95, 0.8, 0.5))
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_bottom = -8
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(hint_label)
	# switch wheel
	_wheel = PanelContainer.new()
	_wheel.visible = false
	_wheel.anchor_left = 0.5; _wheel.anchor_right = 0.5; _wheel.anchor_top = 0.5; _wheel.anchor_bottom = 0.5
	_wheel.offset_left = -190; _wheel.offset_right = 190; _wheel.offset_top = -115; _wheel.offset_bottom = 115
	_wheel.custom_minimum_size = Vector2(380, 230)
	var wsb := StyleBoxFlat.new()
	wsb.bg_color = Color(0.05, 0.04, 0.03, 0.95)
	wsb.border_color = GOLD; wsb.set_border_width_all(2)
	wsb.corner_radius_top_left = 12; wsb.corner_radius_top_right = 12; wsb.corner_radius_bottom_left = 12; wsb.corner_radius_bottom_right = 12
	_wheel.add_theme_stylebox_override("panel", wsb)
	layer.add_child(_wheel)
	_wheel_box = VBoxContainer.new()
	_wheel.add_child(_wheel_box)
	_wheel_box.add_child(_label("— SWITCH WARRIOR (1/2/3… or click) —", 16, GOLD))

func _label(text: String, size: int, color: Color = Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE ## labels never eat clicks
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _refresh_hud() -> void:
	title_label.text = "DHARMAYUDHA · Chapter %d — %s" % [chapter_n, String(cfg.get("title", ""))]
	obj_label.text = _objective_text() + ("   [COMBAT]" if combat else "")
	var s := ""
	for f in party:
		s += "%s %s · HP %d/100%%\n" % [("▶" if f == active else "·"), f.def.display_name, int(f.health / maxf(f.def.max_health, 1.0) * 100.0)]
	party_label.text = s

func _show_dialogue(lines: Array) -> void:
	_dialogue_queue = lines.duplicate(true)
	_dialogue_t = 0.0
	_advance_dialogue()

func _advance_dialogue() -> void:
	if _dialogue_queue.is_empty():
		dialogue_panel.visible = false
		return
	dialogue_panel.visible = true
	var line: Array = _dialogue_queue.pop_front()
	dialogue_label.text = "%s: %s" % [String(line[0]), String(line[1])] if line.size() >= 2 else String(line[0])
	_dialogue_t = 0.0

func _on_switch_wheel_open() -> void:
	# rebuild wheel buttons for current party (canonical restriction already applied at spawn)
	for ch in _wheel_box.get_children():
		if ch.name.begins_with("WBtn"):
			ch.queue_free()
	var idx := 1
	for f in party:
		if f._defeated:
			continue
		var b := Button.new()
		b.name = "WBtn%d" % idx
		b.text = "%d · %s — HP %d%s" % [idx, f.def.display_name, int(f.health), " (active)" if f == active else ""]
		b.custom_minimum_size = Vector2(340, 40)
		b.disabled = f == active
		var target: Fighter = f
		b.pressed.connect(func() -> void: switcher.choose(target))
		_wheel_box.add_child(b)
		idx += 1

func _on_character_switched(_prev: Fighter, new_f: Fighter) -> void:
	active = new_f
	# opponents retarget to nearest party member in combat
	_retarget_combat()
	_cam_swoop = 1.0
	_refresh_hud()

func _physics_process(_delta: float) -> void:
	if mission_done or failed or active == null:
		return
	# ally follow in exploration
	if not combat:
		_follow_allies()
	# keep party AIs in combat pointed at nearest enemy
	if combat:
		_retarget_combat()
	# clamp bounds
	for f in party:
		_clamp(f)
	for e in enemies:
		if is_instance_valid(e):
			_clamp(e)

func _clamp(f: Fighter) -> void:
	var flat := Vector2(f.global_position.x, f.global_position.z)
	if flat.length() > 15.0:
		var c := flat.normalized() * 15.0
		f.global_position.x = c.x
		f.global_position.z = c.y

func _follow_allies() -> void:
	var ex = active.explorer
	var yaw := float(ex.cam_yaw) if ex else 0.0
	var basis_cam := Basis(Vector3.UP, yaw)
	var idx := 0
	for f in party:
		if f == active or f._defeated:
			continue
		idx += 1
		var offset := basis_cam * Vector3(float(idx) * 2.4 - 2.4, 0, 2.2)
		var want: Vector3 = active.global_position + offset
		var d: Vector3 = want - f.global_position
		d.y = 0
		var dist := d.length()
		var w := InputManager.empty()
		if dist > 1.2:
			var dn := d.normalized()
			w["expl_fwd"] = -dn.dot(basis_cam.z.normalized())
			w["expl_side"] = dn.dot(basis_cam.x.normalized())
			w["sprint"] = dist > 7.0
			w["fwd"] = w["expl_fwd"]
			w["side"] = w["expl_side"]
		if f.explorer:
			f.explorer.cam_yaw = yaw
		f.set_wishlist(w)

func _retarget_combat() -> void:
	if not combat:
		return
	for f in party:
		var best: Fighter = null
		var bd := 1e9
		for e in enemies:
			if is_instance_valid(e) and not e._defeated:
				var dd: float = f.global_position.distance_to(e.global_position)
				if dd < bd:
					bd = dd
					best = e
		f.opponent = best
		if ais.has(f):
			ais[f].set_physics_process(true)
	for e in enemies:
		if is_instance_valid(e):
			var best2: Fighter = null
			var bd2 := 1e9
			for f in party:
				if not f._defeated:
					var dd2: float = e.global_position.distance_to(f.global_position)
					if dd2 < bd2:
						bd2 = dd2
						best2 = f
			e.opponent = best2

func _process(delta: float) -> void:
	if active == null or not is_instance_valid(active):
		return
	# dialogue auto-advance + F skip
	_dialogue_t += delta
	var interact := Input.is_key_pressed(KEY_F)
	var interact_edge := interact and not _prev_interact
	_prev_interact = interact
	if dialogue_panel.visible and _dialogue_t > 3.8:
		_advance_dialogue()
	if dialogue_panel.visible and interact_edge and _dialogue_t > 0.35:
		_advance_dialogue()
		return
	# Tab wheel open/close + number choice
	var tab := Input.is_key_pressed(KEY_TAB)
	if tab and not _prev_tab:
		if switcher.is_switching():
			switcher.close_wheel()
		else:
			switcher.open_wheel()
	_prev_tab = tab
	if switcher.is_switching():
		for i in party.size():
			if Input.is_key_pressed(KEY_1 + i):
				switcher.choose(party[i])
				break
	# mouse capture during free exploration/combat (dialogue & wheel need cursor)
	var want_mouse := not dialogue_panel.visible and not (switcher and switcher.is_switching())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if want_mouse else Input.MOUSE_MODE_VISIBLE
	if active.explorer:
		active.explorer._mouse_captured = want_mouse
	# camera follow (swoop = faster lerp right after switch)
	if rig:
		var ex = active.explorer
		var yaw := float(ex.cam_yaw) if ex else rig.rotation.y
		var pitch := float(ex.cam_pitch) if ex else -0.32
		var speed := 14.0 if _cam_swoop > 0.0 else 6.0
		_cam_swoop = maxf(_cam_swoop - delta, 0.0)
		rig.global_position = rig.global_position.lerp(active.global_position + Vector3(0, 1.7, 0), clampf(delta * speed, 0.0, 1.0))
		rig.rotation = Vector3(pitch, yaw, 0)
		var arm = rig.get_node("Arm") as SpringArm3D
		if arm and combat:
			arm.spring_length = lerpf(arm.spring_length, 9.5, delta * 3.0)
		elif arm:
			arm.spring_length = lerpf(arm.spring_length, 7.5, delta * 3.0)
	# marker pulse + interact
	if marker and marker.visible:
		marker.rotation.y += delta * 1.5
		var d := Vector2(active.global_position.x - marker_pos.x, active.global_position.z - marker_pos.z).length()
		hint_label.text = "Heavy golden beacon — press F to proceed (%dm)" % int(d) if d > 2.2 else "Press F — %s" % _objective_text()
		if d <= 2.4 and interact_edge:
			_trigger_stage()
	elif not combat:
		hint_label.text = "WASD move · Shift sprint · Space jump · Mouse/Q camera · F interact · Tab switch warrior · Esc menu"
		# ally proximity hint override
		for f in party:
			if f != active and not f._defeated and active.global_position.distance_to(f.global_position) < 3.0:
				hint_label.text = "Press Tab to switch to %s (he/she will follow as AI)" % f.def.display_name
				break
	_refresh_hud()
	_poll_death()
	# chapter 9 boss phases
	if combat and chapter_n == 9 and enemies.size() > 0 and is_instance_valid(enemies[0]):
		var hp_frac: float = enemies[0].health / maxf(enemies[0].def.max_health, 1.0)
		var ph := 3 if hp_frac < 0.35 else (2 if hp_frac < 0.7 else 1)
		if ph != _phase:
			_phase = ph
			_show_dialogue([["Narrator", "Phase %d — Ravana changes his assault! (L at 100%% meter)" % ph]])
			AudioMan.play("ult", 0.8)

func _trigger_stage() -> void:
	var objs: Array = cfg.get("objectives", [])
	var groups: Array = cfg.get("enemies", [])
	var dlg: Array = cfg.get("dialogue", [])
	# short stage dialogue (first lines rotate by stage, then objective line)
	var lines: Array = []
	if stage < dlg.size():
		lines.append(dlg[stage])
	lines.append(["Objective", String(objs[mini(stage, objs.size() - 1)]) if objs.size() > 0 else ""])
	_show_dialogue(lines)
	var group: Array = groups[mini(stage, groups.size() - 1)] if groups.size() > 0 else []
	if group.is_empty():
		_advance_stage()
		return
	_start_combat(group)

func _start_combat(group: Array) -> void:
	combat = true
	for f in party:
		f.combat_active = true
	enemies.clear()
	var i := 0
	for id in group:
		var d: CharacterDef = CharacterDatabase.get_def(String(id))
		var e := Fighter.new()
		e.setup(d, "ai")
		e.bounds_radius = 16.0
		add_child(e)
		e.global_position = marker_pos + Vector3(float(i) * 3.0 - 1.5, 0.1, -2.0)
		if chapter_n == 2 and String(id) == "ravana":
			e.health = d.max_health * 0.4 ## scripted honour duel (documented in mission data)
		if chapter_n == 9 and String(id) == "ravana":
			e.health = d.max_health * 1.8
			e.def.max_health = d.max_health * 1.8
		var ai := AIController.new()
		add_child(ai)
		ai.setup(e, 2)
		e.opponent = active
		e.defeated.connect(_on_enemy_defeated)
		enemies.append(e)
		i += 1
	active.opponent = enemies[0] if enemies.size() > 0 else null
	for f in party:
		if ais.has(f):
			ais[f].set_physics_process(true)
	if marker:
		marker.visible = false
	_spawn_effect(active.global_position)
	AudioMan.play("ult", 0.6)
	_refresh_hud()

func _on_enemy_defeated(f: Fighter) -> void:
	await get_tree().create_timer(0.6).timeout
	if f == null:
		return
	var all_dead := true
	for e in enemies:
		if is_instance_valid(e) and not e._defeated:
			all_dead = false
	if all_dead:
		_end_combat()

func _end_combat() -> void:
	combat = false
	enemies.clear()
	for f in party:
		f.combat_active = false
		f.health = minf(f.health + f.def.max_health * 0.15, f.def.max_health) ## rest between waves
		if ais.has(f):
			ais[f].set_physics_process(false)
			f.set_wishlist(InputManager.empty())
	_advance_stage()

func _advance_stage() -> void:
	stage += 1
	var objs: Array = cfg.get("objectives", [])
	if stage >= objs.size():
		_complete_mission()
		return
	SaveSystem.set_checkpoint(chapter_n, stage)
	_update_marker()
	if marker:
		marker.visible = true
	_show_dialogue([["Objective", _objective_text()]])
	_refresh_hud()

func _complete_mission() -> void:
	mission_done = true
	if marker:
		marker.visible = false
	SaveSystem.complete_chapter(chapter_n)
	_show_dialogue([["Narrator", "Chapter %d complete. %s" % [chapter_n, "The epic continues…" if chapter_n < 10 else "Dharma rises over Ayodhya."]]])
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var v := VBoxContainer.new()
	v.anchor_left = 0.5; v.anchor_right = 0.5; v.anchor_top = 0.5; v.anchor_bottom = 0.5
	v.offset_left = -330; v.offset_right = 330; v.offset_top = -90; v.offset_bottom = 90
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(v)
	var l := _label("CHAPTER %d COMPLETE\n%s" % [chapter_n, String(cfg.get("title", ""))], 34, GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	if chapter_n < 10:
		var b_next := Button.new()
		b_next.text = "NEXT CHAPTER ▶"
		b_next.custom_minimum_size = Vector2(240, 46)
		b_next.pressed.connect(func() -> void: Game.go_story(chapter_n + 1))
		row.add_child(b_next)
	var b_menu := Button.new()
	b_menu.text = "MAIN MENU"
	b_menu.custom_minimum_size = Vector2(200, 46)
	b_menu.pressed.connect(func() -> void: Game.go_menu())
	row.add_child(b_menu)
	var b_replay := Button.new()
	b_replay.text = "REPLAY CHAPTER"
	b_replay.custom_minimum_size = Vector2(200, 46)
	b_replay.pressed.connect(func() -> void: Game.go_story(chapter_n))
	row.add_child(b_replay)

func _check_active_death() -> void:
	if active._defeated:
		# auto-switch to next living warrior (GTA-style rescue)
		for f in party:
			if not f._defeated and f != active:
				switcher.choose(f)
				return
		_fail_mission()

func _fail_mission() -> void:
	failed = true
	Engine.time_scale = 0.4
	await get_tree().create_timer(1.0, true, false, true).timeout
	Engine.time_scale = 1.0
	_show_dialogue([["Narrator", "The party has fallen. The chapter resumes at its checkpoint."]])
	await get_tree().create_timer(1.2).timeout
	Game.go_story(chapter_n)

func _spawn_effect(pos: Vector3) -> void:
	if active:
		active.spawn_particles(24, GOLD, pos + Vector3(0, 1.2, 0))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE ## first Esc: release mouse (pause cursor)
			if active and active.explorer:
				active.explorer._mouse_captured = false
			return
		var was_switching: bool = switcher.is_switching() if switcher else false
		if was_switching:
			switcher.close_wheel()
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			Game.go_menu()
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		pass # handled above once
	# active death watch runs in _process-adjacent physics; check here on defeat events via polling in _physics
	_poll_death()

func _poll_death() -> void:
	if combat and active and active._defeated:
		_check_active_death()
