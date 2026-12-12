extends Node3D
## FIGHT SCENE / MATCH MANAGER (Sections 4,6,12 + arcade/survival/LAN).
## Builds environment+arena, spawns fighters, HUD, round system (best of 3,
## 99s timer, timeout decision), slow-mo KO, training tools, pause/settings,
## arcade ladder & survival waves, LAN host-authoritative sync hooks.

var cfg: Dictionary = {}
var p1: Fighter
var p2: Fighter
var ai2: AIController
var cam: CombatCamera
var mode: String = "cpu"
var round_num: int = 1
var wins: Dictionary = {"p1": 0, "p2": 0}
var timer: float = 99.0
var round_over: bool = false
var paused_flag: bool = false
var survival_wave: int = 1
var arcade_index: int = 0
var arcade_ladder: Array = []
var _sync_t: float = 0.0
var _remote_packed: Array = []
var _net_client_state: Array = []
var _hit_flash_t: float = 0.0

# HUD refs
var hp1: ProgressBar
var hp2: ProgressBar
var ult1: ProgressBar
var ult2: ProgressBar
var stamina1: ProgressBar
var stamina2: ProgressBar
var name1: Label
var name2: Label
var timer_label: Label
var combo_label: Label
var announce: Label
var hint_label: Label
var pause_panel: PanelContainer
var training_panel: Label
var fps_label: Label
var net_label: Label
var _input_history: Array = []
var _training_dummy_passive: bool = true
var _show_training: bool = false
var _last_move_text: String = ""
var _challenge_active: bool = false
var _challenge_t: float = 0.0
var _challenge_best: int = 0
var _ping_t: float = 0.0

const GOLD := Color(0.92, 0.7, 0.28)
const CRIMSON := Color(0.75, 0.12, 0.12)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cfg = Game.current_match.duplicate(true)
	mode = String(cfg.get("mode", "cpu"))
	if mode == "training":
		cfg["difficulty"] = int(cfg.get("difficulty", 2))
	_build_environment()
	var arena_id := String(cfg.get("arena", "Lanka Battlefield"))
	var built := ArenaBuilder.build(arena_id, float(Game.settings.get("particles", 1.0)))
	add_child(built["root"])
	_spawn_fighters(built)
	_build_hud()
	_build_pause()
	if mode == "arcade":
		arcade_ladder = _make_ladder()
		arcade_index = 0
		_announce("ARCADE · Fight 1 of 5 — " + p2.def.display_name, 2.5)
	elif mode == "survival":
		_announce("SURVIVAL · Wave 1", 2.5)
	elif mode == "training":
		_announce("TRAINING · H move list · Backspace reset", 3.0)
	elif mode == "lan":
		_setup_lan()
	cam.setup(p1, p2)
	Net.fight_ref = self
	_reset_round(false)
	_announce("ROUND 1", 1.6)
	_sync_hud()

func _make_ladder() -> Array:
	var ids := CharacterDatabase.get_all_ids()
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345 + arcade_index
	for i in 5:
		var id := String(ids[rng.randi_range(0, ids.size() - 1)])
		while out.has(id):
			id = String(ids[rng.randi_range(0, ids.size() - 1)])
		out.append(id)
	return out

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.22, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.32)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.6, 0.45, 0.25)
	env.fog_density = 0.008
	env.glow_enabled = int(Game.settings.get("quality", 1)) > 0
	env.glow_intensity = 0.4
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 1.35
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	var q := int(Game.settings.get("shadows", 1))
	sun.shadow_enabled = q > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q == 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.55, 0.2)
	rim.light_energy = 0.35
	rim.rotation = Vector3(deg_to_rad(-20), deg_to_rad(140), 0)
	rim.shadow_enabled = false
	add_child(rim)
	cam = CombatCamera.new()
	add_child(cam)

func _spawn_fighters(built: Dictionary) -> void:
	var d1: CharacterDef = CharacterDatabase.get_def(String(cfg.get("p1", "rama")))
	var d2: CharacterDef = CharacterDatabase.get_def(String(cfg.get("p2", "ravana")))
	p1 = Fighter.new()
	p1.setup(d1, "player1" if mode != "lan" else "player1")
	add_child(p1)
	p1.global_position = built["spawn1"]
	p2 = Fighter.new()
	var m2 := "ai" ## vs CPU / arcade / survival / legacy-local all resolve to AI (no shared-keyboard 2P)
	if mode == "training":
		m2 = "training_dummy"
	elif mode == "lan":
		m2 = "remote"
	p2.setup(d2, m2)
	add_child(p2)
	p2.global_position = built["spawn2"]
	p1.set_opponent(p2)
	p2.set_opponent(p1)
	p1.training_mode = mode == "training"
	p2.training_mode = mode == "training"
	ai2 = AIController.new()
	add_child(ai2)
	if mode in ["cpu", "arcade", "survival", "local"]:
		ai2.setup(p2, int(cfg.get("difficulty", 2)))
	elif mode == "training":
		ai2.setup(p2, int(cfg.get("difficulty", 2)), _training_dummy_passive)
	p1.defeated.connect(_on_fighter_defeated)
	p2.defeated.connect(_on_fighter_defeated)
	p1.health_changed.connect(func(_f: Fighter, _c: float, _m: float) -> void: _sync_hud())
	p2.health_changed.connect(func(_f: Fighter, _c: float, _m: float) -> void: _sync_hud())
	p1.took_hit.connect(_on_took_hit)
	p2.took_hit.connect(_on_took_hit)
	p1.input_logged.connect(_log_input)
	p2.input_logged.connect(_log_input)
	p1.move_started.connect(_on_move_started)
	p2.move_started.connect(_on_move_started)
	if mode == "lan":
		Net.peer_gone.connect(_on_peer_gone)

func _on_peer_gone(_id: int) -> void:
	if mode != "lan":
		return
	_announce("OPPONENT DISCONNECTED", 3.0)
	Net.ping_ms = -1.0
	if not paused_flag:
		_set_pause(true)

func _on_move_started(f: Fighter, move_id: String) -> void:
	var m := f._cur_move
	if not m.is_empty():
		_last_move_text = MoveDatabase.frame_data_text(m)
	if training_panel:
		_update_training_panel()

func _on_took_hit(_f: Fighter, dmg: float, blocked: bool) -> void:
	if dmg > 0.0 and not blocked:
		_hit_flash_t = 0.12

func _log_input(text: String) -> void:
	_input_history.append(text)
	if _input_history.size() > 6:
		_input_history.pop_front()
	if training_panel:
		_update_training_panel()

func _reset_round(reset_wins: bool = true) -> void:
	if reset_wins:
		wins = {"p1": 0, "p2": 0}
		round_num = 1
	round_over = false
	timer = 99.0
	p1.reset_for_round(Vector3(-4.5, 0.1, 0), p2.global_position)
	p2.reset_for_round(Vector3(4.5, 0.1, 0), p1.global_position)
	# survival: soften (health already partial handled by keeping ult)
	if mode == "survival" and round_num > 1:
		p1.health = minf(p1.health + p1.def.max_health * 0.25, p1.def.max_health)
		p1.ult_meter = maxf(p1.ult_meter, 30.0)
	cam.snap()
	_sync_hud()
	if mode == "lan":
		Net.round_event.rpc("round_start", {"round": round_num})

func _on_fighter_defeated(f: Fighter) -> void:
	if round_over or mode == "training":
		if mode == "training":
			# respawn dummy after brief pause, keep drilling
			await get_tree().create_timer(0.8).timeout
			if is_instance_valid(f):
				f.reset_for_round(f.global_position, p1.global_position if f == p2 else p2.global_position)
		return
	round_over = true
	var p1_won := f == p2
	Engine.time_scale = 0.3
	await get_tree().create_timer(1.1, true, false, true).timeout
	Engine.time_scale = 1.0
	var winner: Fighter = p1 if p1_won else p2
	winner.mark_victory()
	if p1_won:
		wins["p1"] = int(wins["p1"]) + 1
	else:
		wins["p2"] = int(wins["p2"]) + 1
	if mode == "lan":
		Net.round_event.rpc("round_end", {"p1_won": p1_won, "wins": wins})
	_end_round_visual(p1_won, winner)

func _end_round_visual(p1_won: bool, winner: Fighter) -> void:
	_announce(winner.def.display_name.to_upper() + " WINS ROUND " + str(round_num), 2.2)
	AudioMan.play("ult")
	await get_tree().create_timer(2.0).timeout
	if int(wins["p1"]) >= 2 or int(wins["p2"]) >= 2:
		_match_end(p1_won)
	else:
		round_num += 1
		_announce("ROUND " + str(round_num), 1.4)
		_reset_round(false)

func _match_end(p1_won: bool) -> void:
	SaveSystem.record_match(p1.def.display_name if p1_won else p2.def.display_name,
		p2.def.display_name if p1_won else p1.def.display_name, mode, p1_won)
	if mode == "arcade":
		if p1_won:
			arcade_index += 1
			SaveSystem.data["stats"]["arcade_wins"] = int(SaveSystem.data["stats"].get("arcade_wins", 0)) + 1
			SaveSystem.save_game()
			if arcade_index >= 5:
				_announce("ARCADE CHAMPION!", 3.0)
				_show_end_panel("ARCADE CHAMPION\nYou conquered the ladder.", true)
				return
			# next opponent, escalating difficulty
			var nd: CharacterDef = CharacterDatabase.get_def(String(arcade_ladder[arcade_index]))
			p2.def = nd
			p2.queue_free()
			await get_tree().create_timer(0.2).timeout
			p2 = Fighter.new()
			p2.setup(nd, "ai")
			add_child(p2)
			p2.global_position = Vector3(4.5, 0.1, 0)
			p1.set_opponent(p2)
			p2.set_opponent(p1)
			p2.defeated.connect(_on_fighter_defeated)
			p2.health_changed.connect(func(_f: Fighter, _c: float, _m: float) -> void: _sync_hud())
			ai2.setup(p2, mini(int(cfg.get("difficulty", 2)) + arcade_index, 4))
			cam.target_b = p2
			round_num = 1
			_reset_round(true)
			_announce("FIGHT " + str(arcade_index + 1) + " — " + nd.display_name, 2.0)
			return
		else:
			_show_end_panel("DEFEATED IN ARCADE\nThe ladder awaits another try.", false)
			return
	if mode == "survival":
		if p1_won:
			survival_wave += 1
			SaveSystem.data["stats"]["max_survival_waves"] = maxi(int(SaveSystem.data["stats"].get("max_survival_waves", 0)), survival_wave)
			SaveSystem.save_game()
			round_num = 1
			_reset_round(true)
			_announce("SURVIVAL · WAVE " + str(survival_wave), 2.0)
			return
		_show_end_panel("SURVIVED %d WAVES" % (survival_wave - 1), false)
		return
	var title := (p1.def.display_name + " WINS!") if p1_won else (p2.def.display_name + " WINS!")
	_show_end_panel(title + "\n\nDamage dealt: %d · Hits: %d" % [int(p1.total_damage_dealt), p1.hits_landed], p1_won)

func _show_end_panel(text: String, _won: bool) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var center := VBoxContainer.new()
	center.anchor_left = 0.5; center.anchor_right = 0.5; center.anchor_top = 0.5; center.anchor_bottom = 0.5
	center.offset_left = -280; center.offset_right = 280; center.offset_top = -90; center.offset_bottom = 90
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(center)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", GOLD)
	center.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(row)
	var b_rematch := _gold_button("REMATCH (R)")
	b_rematch.pressed.connect(func() -> void:
		layer.queue_free()
		if mode == "lan":
			Net.round_event.rpc("rematch", {})
		_reset_round(true))
	row.add_child(b_rematch)
	var b_menu := _gold_button("MAIN MENU")
	b_menu.pressed.connect(func() -> void: Game.go_menu())
	row.add_child(b_menu)

# ---------------- HUD ----------------
func _bar(maxv: float) -> ProgressBar:
	var b := ProgressBar.new()
	b.min_value = 0; b.max_value = maxv; b.value = maxv
	b.custom_minimum_size = Vector2(420, 22)
	b.show_percentage = false
	return b

func _style_bar(b: ProgressBar, fill: Color) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.06, 0.05, 0.9)
	bg.border_color = GOLD
	bg.set_border_width_all(2)
	bg.corner_radius_top_left = 4; bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4; bg.corner_radius_bottom_right = 4
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill
	fg.corner_radius_top_left = 4; fg.corner_radius_top_right = 4
	fg.corner_radius_bottom_left = 4; fg.corner_radius_bottom_right = 4
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)

func _gold_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(200, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color(0.08, 0.05, 0.02))
	var n := StyleBoxFlat.new()
	n.bg_color = GOLD
	n.corner_radius_top_left = 6; n.corner_radius_top_right = 6; n.corner_radius_bottom_left = 6; n.corner_radius_bottom_right = 6
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(1.0, 0.82, 0.4)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	return b

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24; top.offset_right = -24; top.offset_top = 14
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(top)
	var left := VBoxContainer.new()
	top.add_child(left)
	name1 = _hud_label(p1.def.display_name, 20)
	left.add_child(name1)
	hp1 = _bar(p1.def.max_health); _style_bar(hp1, Color(0.9, 0.6, 0.15)); left.add_child(hp1)
	stamina1 = _bar(p1.def.max_stamina); _style_bar(stamina1, Color(0.35, 0.75, 0.35)); stamina1.custom_minimum_size = Vector2(420, 8); left.add_child(stamina1)
	ult1 = _bar(100.0); _style_bar(ult1, Color(1.0, 0.3, 0.2)); ult1.custom_minimum_size = Vector2(420, 10); left.add_child(ult1)
	timer_label = _hud_label("99", 40)
	timer_label.custom_minimum_size = Vector2(90, 50)
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(timer_label)
	var right := VBoxContainer.new()
	top.add_child(right)
	name2 = _hud_label(p2.def.display_name, 20)
	name2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.add_child(name2)
	hp2 = _bar(p2.def.max_health); _style_bar(hp2, CRIMSON); hp2.fill_mode = 1; right.add_child(hp2)
	stamina2 = _bar(p2.def.max_stamina); _style_bar(stamina2, Color(0.35, 0.75, 0.35)); stamina2.custom_minimum_size = Vector2(420, 8); right.add_child(stamina2)
	ult2 = _bar(100.0); _style_bar(ult2, Color(1.0, 0.3, 0.2)); ult2.custom_minimum_size = Vector2(420, 10); ult2.fill_mode = 1; right.add_child(ult2)

	combo_label = _hud_label("", 26)
	combo_label.position = Vector2(36, 150)
	layer.add_child(combo_label)
	announce = _hud_label("", 52)
	announce.set_anchors_preset(Control.PRESET_CENTER)
	announce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce.add_theme_color_override("font_color", GOLD)
	layer.add_child(announce)
	hint_label = _hud_label("", 14)
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_label.offset_bottom = -10
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.text = "WASD move (facing opp.) · U/I/J/K punches+kicks · Hold back/crouch-back guard · U+J / I+K throws · I+J Surge · L Astra · Esc pause"
	layer.add_child(hint_label)
	fps_label = _hud_label("", 13)
	fps_label.position = Vector2(10, 8)
	layer.add_child(fps_label)
	net_label = _hud_label("", 13)
	net_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	net_label.offset_right = -12; net_label.offset_bottom = -34
	layer.add_child(net_label)
	if mode == "training":
		training_panel = _hud_label("", 12)
		training_panel.position = Vector2(24, 130)
		layer.add_child(training_panel)
		_show_training = true
		_update_training_panel()
	# vignette flash on big hits
	_hit_flash = ColorRect.new()
	_hit_flash.color = Color(1, 0.3, 0.1, 0.0)
	_hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hit_flash)

var _hit_flash: ColorRect

func _hud_label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE ## HUD labels never eat clicks (pause/end panels stay clickable)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _sync_hud() -> void:
	if hp1 == null:
		return
	hp1.value = p1.health; hp2.value = p2.health
	stamina1.value = p1.stamina; stamina2.value = p2.stamina
	ult1.value = p1.ult_meter; ult2.value = p2.ult_meter
	if p1.combo_dealt > 1:
		combo_label.text = "%d HITS!" % p1.combo_dealt
	elif p2.combo_dealt > 1:
		combo_label.text = "%d HITS!" % p2.combo_dealt
	else:
		combo_label.text = "ULT READY! (L)" if p1.ult_meter >= 100.0 else ""

func _announce(text: String, dur: float) -> void:
	if announce == null:
		return
	announce.text = text
	var tw := create_tween()
	announce.modulate = Color(1, 1, 1, 1)
	tw.tween_interval(dur)
	tw.tween_property(announce, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func() -> void: announce.text = "")

func _build_pause() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	# centered via symmetric offsets (bare PRESET_CENTER grew offscreen; see main_menu fix)
	pause_panel.anchor_left = 0.5; pause_panel.anchor_right = 0.5; pause_panel.anchor_top = 0.5; pause_panel.anchor_bottom = 0.5
	pause_panel.offset_left = -190; pause_panel.offset_right = 190; pause_panel.offset_top = -180; pause_panel.offset_bottom = 180
	pause_panel.custom_minimum_size = Vector2(360, 320)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.03, 0.92)
	sb.border_color = GOLD; sb.set_border_width_all(2)
	sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	pause_panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(pause_panel)
	var v := VBoxContainer.new()
	pause_panel.add_child(v)
	v.add_theme_constant_override("separation", 10)
	var t := _hud_label("PAUSED", 30)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var b_resume := _gold_button("RESUME")
	b_resume.pressed.connect(func() -> void: _set_pause(false))
	v.add_child(b_resume)
	var b_rematch := _gold_button("RESTART MATCH")
	b_rematch.pressed.connect(func() -> void:
		_set_pause(false)
		_reset_round(true))
	v.add_child(b_rematch)
	var b_quality := _gold_button("QUALITY: %s" % _quality_name())
	b_quality.pressed.connect(func() -> void:
		Game.cycle_quality()
		b_quality.text = "QUALITY: " + _quality_name())
	v.add_child(b_quality)
	if mode == "training":
		var b_dummy := _gold_button("DUMMY: %s" % _dummy_mode_name())
		b_dummy.pressed.connect(func() -> void:
			ai2.dummy_mode = (ai2.dummy_mode + 1) % 3
			ai2.passive = ai2.dummy_mode == 0
			_training_dummy_passive = ai2.dummy_mode == 0
			b_dummy.text = "DUMMY: " + _dummy_mode_name())
		v.add_child(b_dummy)
		var b_moves := _gold_button("MOVE LIST / FRAME DATA: %s" % ("ON" if _show_training else "OFF"))
		b_moves.pressed.connect(func() -> void:
			_show_training = not _show_training
			b_moves.text = "MOVE LIST / FRAME DATA: " + ("ON" if _show_training else "OFF")
			_update_training_panel())
		v.add_child(b_moves)
		var b_chal := _gold_button("COMBO CHALLENGE (5 hits / 15s)")
		b_chal.pressed.connect(func() -> void:
			_start_challenge())
		v.add_child(b_chal)
		var b_hit := _gold_button("HITBOXES: %s" % ("ON" if p1.show_hitboxes else "OFF"))
		b_hit.pressed.connect(func() -> void:
			p1.show_hitboxes = not p1.show_hitboxes
			p2.show_hitboxes = p1.show_hitboxes
			b_hit.text = "HITBOXES: " + ("ON" if p1.show_hitboxes else "OFF"))
		v.add_child(b_hit)
		var b_ult := _gold_button("REFILL ULTIMATE")
		b_ult.pressed.connect(func() -> void:
			p1.ult_meter = 100.0
			p2.ult_meter = 100.0)
		v.add_child(b_ult)
	var b_menu := _gold_button("QUIT TO MENU")
	b_menu.pressed.connect(func() -> void:
		_set_pause(false)
		if mode == "lan":
			Net.close_peer()
		Game.go_menu())
	v.add_child(b_menu)
	var help := _hud_label("WASD vs opponent · U LP · I RP · J LK · K RK · hold Back guard · down-back crouch-guard\nU+J throw · I+K throw2 · I+J Divine Surge/Burst · L Final Astra · Esc pause", 13)
	v.add_child(help)

func _quality_name() -> String:
	return ["LOW", "MEDIUM", "HIGH"][int(Game.settings.get("quality", 1))]

var _saved_modes: Dictionary = {}

func _set_pause(on: bool) -> void:
	# NOTE: we do NOT use get_tree().paused (buttons would freeze). Instead we
	# suspend fighter control + AI while physics settles; timer gated by flag.
	paused_flag = on
	pause_panel.visible = on
	if on:
		_saved_modes = {"p1": p1.control_mode, "p2": p2.control_mode}
		p1.control_mode = "none"
		p2.control_mode = "none"
		p2.set_wishlist(InputManager.empty())
	else:
		p1.control_mode = String(_saved_modes.get("p1", "player1"))
		p2.control_mode = String(_saved_modes.get("p2", "ai"))

func _dummy_mode_name() -> String:
	if ai2 == null:
		return "PASSIVE"
	return ["PASSIVE", "BLOCKING", "AGGRESSIVE"][ai2.dummy_mode]

func _start_challenge() -> void:
	_challenge_active = true
	_challenge_t = 15.0
	_challenge_best = 0
	p1.combo_dealt = 0
	p2.reset_for_round(p2.global_position, p1.global_position)
	_set_pause(false)
	_announce("COMBO CHALLENGE: 5 hits in 15s!", 2.0)

func _update_training_panel() -> void:
	if training_panel == null:
		return
	if not _show_training:
		training_panel.text = ""
		return
	var hist := "\n".join(_input_history)
	var moves_text := ""
	if _show_training:
		var lines: Array = []
		for m in MoveDatabase.get_moves(String(p1.def.char_id)):
			lines.append("%s %s — %d dmg · %s" % [String(m.get("notation", "")), String(m.get("name", "")), int(round(float(m.get("dmg", 0.0)))), String(m.get("level", ""))])
		moves_text = "\n".join(lines)
	var chal := ""
	if _challenge_active:
		chal = "\nCHALLENGE %.0fs · best %d/5 hits" % [ceilf(_challenge_t), _challenge_best]
	training_panel.text = "DMG %d · HITS %d · %s%s\nINPUT: %s\nFRAME: %s\nMOVES (30):\n%s" % [
		int(p1.total_damage_dealt), p1.hits_landed, p1.def.display_name, chal,
		hist, _last_move_text, moves_text]

func _process(delta: float) -> void:
	if paused_flag:
		return
	if mode == "lan" and Net.is_client:
		# client sends input; state arrives via Net.sync_state (identical binding on both PCs)
		Net.client_send_input(InputManager.pack(InputManager.p1()))
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 2.0
			Net.send_ping()
	if _challenge_active:
		_challenge_t -= delta
		_challenge_best = maxi(_challenge_best, p1.combo_dealt)
		if _challenge_best >= 5:
			_challenge_active = false
			_announce("CHALLENGE CLEAR! +ULT REFILL", 2.0)
			p1.ult_meter = 100.0
		elif _challenge_t <= 0.0:
			_challenge_active = false
			_announce("CHALLENGE FAILED (%d/5)" % _challenge_best, 2.0)
		if training_panel:
			_update_training_panel()
	if mode == "lan" and Net.is_host and fight_ref_is_self():
		_sync_t -= delta
		if _sync_t <= 0.0:
			_sync_t = 0.08
			Net.host_broadcast(_net_rows())
	if not round_over and mode != "training":
		timer -= delta
		if timer <= 0.0:
			timer = 0.0
			round_over = true
			var p1_won := p1.health >= p2.health
			_announce("TIME UP — " + (p1.def.display_name if p1_won else p2.def.display_name) + " WINS", 2.0)
			if p1_won:
				wins["p1"] = int(wins["p1"]) + 1
			else:
				wins["p2"] = int(wins["p2"]) + 1
			if int(wins["p1"]) >= 2 or int(wins["p2"]) >= 2:
				await get_tree().create_timer(1.6).timeout
				_match_end(p1_won)
			else:
				round_num += 1
				await get_tree().create_timer(1.6).timeout
				_reset_round(false)
	if timer_label:
		timer_label.text = str(ceili(timer))
	_sync_hud()
	if _hit_flash_t > 0.0:
		_hit_flash_t -= delta
		_hit_flash.color.a = clampf(_hit_flash_t * 2.0, 0.0, 0.25)
	else:
		_hit_flash.color.a = 0.0
	if bool(Game.settings.get("show_fps", true)) and fps_label:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	if net_label:
		net_label.text = Net.status_text() if mode == "lan" else ""

func fight_ref_is_self() -> bool:
	return Net.fight_ref == self

func _input(_event: InputEvent) -> void:
	if _event.is_action_pressed("ui_cancel"):
		if mode == "lan" and paused_flag:
			pass
		_set_pause(not paused_flag)
	if mode == "training":
		if _event is InputEventKey and _event.pressed:
			if _event.keycode == KEY_BACKSPACE:
				_reset_round(false)
				p1.health = p1.def.max_health; p2.health = p2.def.max_health
			if _event.keycode == KEY_H:
				_show_training = not _show_training
				_update_training_panel()
	if _event is InputEventKey and _event.pressed and _event.keycode == KEY_R:
		if round_over and not paused_flag:
			pass # rematch handled by end panel

# ---- LAN hooks ----
func _setup_lan() -> void:
	if Net.is_client:
		p1.control_mode = "none" # driven by sync (host simulates both; client local fighter is p2-visual)
		# client plays as p2 slot: rewire control so local input goes to p2 via Net
		p1.control_mode = "none"
		p2.control_mode = "none"
	_announce("LAN MATCH — " + Net.status_text(), 2.0)

func apply_remote_input(packed: Array) -> void:
	# host applies guest input to p2
	p2.set_remote_input(InputManager.unpack(packed))
	p2.control_mode = "remote"

func _net_rows() -> Array:
	return [
		[p1.global_position, p1.rotation.y, p1.health, p1.ult_meter, p1.stamina, int(p1.state), p1.surge_t],
		[p2.global_position, p2.rotation.y, p2.health, p2.ult_meter, p2.stamina, int(p2.state), p2.surge_t],
	]

func apply_net_state(rows: Array) -> void:
	if rows.size() < 2:
		return
	_apply_row(p1, rows[0])
	_apply_row(p2, rows[1])
	_sync_hud()

func _apply_row(f: Fighter, row: Array) -> void:
	if row.size() < 6 or f == null:
		return
	f.global_position = row[0]
	f.rotation.y = float(row[1])
	f.health = float(row[2])
	f.ult_meter = float(row[3])
	f.stamina = float(row[4])
	if row.size() >= 7:
		f.surge_t = float(row[6])
	# keep physics velocity sane on client
	f.velocity = Vector3.ZERO

func on_net_round_event(kind: String, data: Dictionary) -> void:
	if kind == "round_start":
		round_num = int(data.get("round", round_num))
		round_over = false
		timer = 99.0
		_announce("ROUND " + str(round_num), 1.4)
	elif kind == "round_end":
		round_over = true
		wins = data.get("wins", wins)
		_announce("ROUND END", 1.5)
	elif kind == "rematch":
		_reset_round(true)
