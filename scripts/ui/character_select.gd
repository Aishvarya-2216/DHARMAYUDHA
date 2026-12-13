extends Node3D

const GlbVisual = preload("res://scripts/characters/glb_visual.gd")
## CHARACTER SELECT (Section 3/7): 43 selectable fighters, format filters
## (Dharma vs Adharma / Free / Mirror), 13 arenas, 5 difficulties, LAN lobby
## (host/join/ready/sync), live 3D previews of P1 vs P2, bios & combos.
## Local mode removed in overhaul: vs-CPU picks your fighter + CPU opponent;
## LAN picks only YOUR fighter (opponent synced from lobby, identical binds).

var sel_p1: String = "rama"
var sel_p2: String = "ravana"
var selecting_p2: bool = false
var selected_arena: String = "Lanka Battlefield"
var selected_diff: int = 2
var selected_format: String = "Dharma vs Adharma"
var mode: String = "cpu"

var preview1: Node3D
var preview2: Node3D
var bio_label: Label
var warn_label: Label
var grid: GridContainer
var net_status: Label
var ip_edit: LineEdit
var ready_btn: Button
var _t: float = 0.0
var _char_buttons: Dictionary = {}

const GOLD := Color(0.92, 0.7, 0.28)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	mode = Game.pending_mode
	print("[UI] character_select ready mode=", mode)
	selected_format = String(Game.current_match.get("format", "Dharma vs Adharma"))
	_build_scene()
	_build_ui()
	_refresh_previews()
	Net.lobby_changed.connect(_on_lobby_changed)
	Net.match_started.connect(_on_match_started)
	_on_lobby_changed()

func _build_scene() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.09, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.4, 0.28)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color(0.55, 0.4, 0.22)
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1, 0.88, 0.66); sun.light_energy = 1.4
	sun.rotation = Vector3(deg_to_rad(-50), deg_to_rad(-30), 0)
	sun.shadow_enabled = true
	add_child(sun)
	var built := ArenaBuilder.build("Ayodhya", 0.7)
	add_child(built["root"])
	# Preview holders: _refresh_previews() swaps GLB visuals (or procedural
	# fallback) into these fixed transforms. Face +X / -X (see GlbVisual).
	preview1 = Node3D.new(); add_child(preview1)
	preview1.position = Vector3(-3.2, 0.1, 0); preview1.rotation.y = PI
	preview2 = Node3D.new(); add_child(preview2)
	preview2.position = Vector3(3.2, 0.1, 0); preview2.rotation.y = 0.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.4, 10.5)
	cam.rotation = Vector3(deg_to_rad(-9), 0, 0)
	cam.fov = 55.0
	cam.current = true
	add_child(cam)

func _process(delta: float) -> void:
	_t += delta
	if preview1 and preview1.has_meta("procedural"):
		(preview1 as ProceduralModel).animate(delta, "idle", 0.0, "", 0.0, _t)
	if preview2 and preview2.has_meta("procedural"):
		(preview2 as ProceduralModel).animate(delta, "idle", 0.0, "", 0.0, _t + 1.7)

func _refresh_previews() -> void:
	_swap_preview(preview1, sel_p1)
	var p2id := sel_p1 if selected_format == "Mirror Match" else sel_p2
	_swap_preview(preview2, p2id)
	_update_bio(sel_p2 if selecting_p2 else sel_p1)
	_update_mirror_lock()

## Replace a preview holder's child with the upgraded GLB visual for the
## character (procedural puppet only if no GLB exists). GLB idle self-plays.
func _swap_preview(holder: Node3D, char_id: String) -> void:
	for c in holder.get_children():
		c.queue_free()
	var vis := GlbVisual.create(char_id)
	if vis == null:
		var proc := ProceduralModel.new()
		proc.build(CharacterDatabase.get_def(char_id))
		proc.set_meta("procedural", true)
		holder.add_child(proc)
		holder.set_meta("procedural", true)
	else:
		holder.add_child(vis)
		holder.remove_meta("procedural")

func _update_mirror_lock() -> void:
	for id in _char_buttons.keys():
		var b: Button = _char_buttons[id]
		var d: CharacterDef = CharacterDatabase.get_def(id)
		var is_p1: bool = id == sel_p1
		var p2id := sel_p1 if selected_format == "Mirror Match" else sel_p2
		var is_p2: bool = id == p2id
		b.text = ("◀ " if is_p1 else "") + d.display_name + (" ▶" if is_p2 else "")
		var allowed := _allowed_for_current(d)
		b.disabled = not allowed
		if is_p1 or is_p2:
			b.add_theme_color_override("font_color", Color(0.1, 0.06, 0.02))
		else:
			b.add_theme_color_override("font_color", Color(0.92, 0.85, 0.65))

func _allowed_for_current(d: CharacterDef) -> bool:
	if mode == "lan":
		return true ## LAN sync decides slots; format applied at start
	if selected_format == "Dharma vs Adharma":
		if selecting_p2:
			return d.faction == "Adharma"
		return d.faction in ["Dharma", "Independent"]
	if selected_format == "Mirror Match" and selecting_p2:
		return d.char_id == sel_p1
	return true

func _label(text: String, size: int, color: Color = Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE ## labels must never eat clicks
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _btn(text: String, minw: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: print("[UI-CLICK] select btn='", text, "'"))
	if minw > 0:
		b.custom_minimum_size = Vector2(minw, 38)
	b.add_theme_font_size_override("font_size", 15)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.12, 0.09, 0.06, 0.9)
	n.border_color = GOLD; n.set_border_width_all(1)
	n.corner_radius_top_left = 5; n.corner_radius_top_right = 5; n.corner_radius_bottom_left = 5; n.corner_radius_bottom_right = 5
	var hov := n.duplicate() as StyleBoxFlat
	hov.bg_color = GOLD
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	b.add_theme_color_override("font_hover_color", Color(0.1, 0.06, 0.02))
	b.add_theme_color_override("font_disabled_color", Color(0.35, 0.32, 0.28))
	return b

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var title := _label("SELECT YOUR WARRIOR", 34, GOLD)
	title.position = Vector2(30, 16)
	layer.add_child(title)
	var slot_btn := _btn("Selecting: PLAYER 1 — click to switch", 300)
	if mode == "lan":
		slot_btn.text = "LAN: pick YOUR fighter (opponent syncs in lobby)"
		slot_btn.disabled = true
	slot_btn.position = Vector2(30, 64)
	slot_btn.pressed.connect(func() -> void:
		selecting_p2 = not selecting_p2
		slot_btn.text = "Selecting: " + ("PLAYER 2" if selecting_p2 else "PLAYER 1") + " — click to switch"
		_update_mirror_lock()
		_update_bio(sel_p2 if selecting_p2 else sel_p1))
	layer.add_child(slot_btn)
	var rand_btn := _btn("RANDOM", 120)
	rand_btn.position = Vector2(340, 64)
	rand_btn.pressed.connect(func() -> void:
		var ids := CharacterDatabase.get_all_ids()
		var pick: String = ids[randi() % ids.size()]
		_pick(pick))
	layer.add_child(rand_btn)

	# roster scroll (right side, previews stay visible left-center)
	var panel := PanelContainer.new()
	panel.position = Vector2(920, 16)
	panel.custom_minimum_size = Vector2(340, 560)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.03, 0.88)
	sb.border_color = GOLD; sb.set_border_width_all(1)
	sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)
	var pv := VBoxContainer.new()
	panel.add_child(pv)
	pv.add_child(_label("ROSTER (43)", 16, GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 500)
	pv.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for d in CharacterDatabase.get_all():
		var b := _btn(d.display_name, 150)
		b.custom_minimum_size = Vector2(150, 34)
		var cid := String(d.char_id)
		b.pressed.connect(func() -> void: _pick(cid))
		grid.add_child(b)
		_char_buttons[cid] = b
		# faction tint strip via font color handled in refresh

	# format / arena / difficulty row (bottom-left)
	var row := HBoxContainer.new()
	row.position = Vector2(30, 560)
	row.add_theme_constant_override("separation", 10)
	layer.add_child(row)
	var fmt_opt := OptionButton.new()
	for f in ["Dharma vs Adharma", "Free Battle", "Mirror Match"]:
		fmt_opt.add_item(f)
	fmt_opt.select(["Dharma vs Adharma", "Free Battle", "Mirror Match"].find(selected_format))
	fmt_opt.custom_minimum_size = Vector2(220, 38)
	fmt_opt.item_selected.connect(func(idx: int) -> void:
		selected_format = fmt_opt.get_item_text(idx)
		_refresh_previews()
		_push_lan())
	row.add_child(fmt_opt)
	var arena_opt := OptionButton.new()
	for a in ArenaDatabase.ids():
		arena_opt.add_item(a)
	arena_opt.select(maxi(ArenaDatabase.ids().find(selected_arena), 0))
	arena_opt.custom_minimum_size = Vector2(220, 38)
	arena_opt.item_selected.connect(func(idx: int) -> void:
		selected_arena = arena_opt.get_item_text(idx)
		_push_lan())
	row.add_child(arena_opt)
	var diff_opt := OptionButton.new()
	for dn in Game.DIFFICULTIES:
		diff_opt.add_item(dn)
	diff_opt.select(selected_diff)
	diff_opt.custom_minimum_size = Vector2(150, 38)
	diff_opt.item_selected.connect(func(idx: int) -> void: selected_diff = idx)
	row.add_child(diff_opt)

	bio_label = _label("", 14)
	bio_label.position = Vector2(30, 610)
	bio_label.custom_minimum_size = Vector2(620, 90)
	bio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layer.add_child(bio_label)
	warn_label = _label("", 15, Color(1, 0.6, 0.4))
	warn_label.position = Vector2(30, 520)
	layer.add_child(warn_label)

	var start_btn := _btn("▶  START MATCH", 240)
	start_btn.custom_minimum_size = Vector2(240, 48)
	start_btn.add_theme_font_size_override("font_size", 19)
	start_btn.position = Vector2(30, 700)
	start_btn.pressed.connect(_on_start)
	start_btn.call_deferred("grab_focus")
	layer.add_child(start_btn)
	var back_btn := _btn("BACK", 120)
	back_btn.position = Vector2(285, 700)
	back_btn.pressed.connect(func() -> void: Game.go_menu())
	layer.add_child(back_btn)

	if mode == "lan":
		_build_lan_panel(layer)
	_update_bio(sel_p1)

func _build_lan_panel(layer: CanvasLayer) -> void:
	var p := PanelContainer.new()
	p.position = Vector2(470, 560)
	p.custom_minimum_size = Vector2(420, 180)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.05, 0.92)
	sb.border_color = Color(0.5, 0.6, 1.0); sb.set_border_width_all(1)
	sb.corner_radius_top_left = 8; sb.corner_radius_top_right = 8; sb.corner_radius_bottom_left = 8; sb.corner_radius_bottom_right = 8
	p.add_theme_stylebox_override("panel", sb)
	layer.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(_label("LAN MULTIPLAYER (ENet)", 16, Color(0.7, 0.85, 1)))
	var hrow := HBoxContainer.new()
	v.add_child(hrow)
	var host_b := _btn("HOST", 110)
	host_b.pressed.connect(func() -> void:
		Net.my_char = sel_p1; Net.my_arena = selected_arena; Net.my_format = selected_format
		var err := Net.host_game()
		warn_label.text = "Hosting on port 47811 — opponent joins your IP." if err == OK else "Host failed: %d (port busy?)" % err
		_push_lan()
		_on_lobby_changed())
	hrow.add_child(host_b)
	ip_edit = LineEdit.new()
	ip_edit.text = "127.0.0.1"
	ip_edit.custom_minimum_size = Vector2(140, 38)
	hrow.add_child(ip_edit)
	var join_b := _btn("JOIN", 110)
	join_b.pressed.connect(func() -> void:
		Net.my_char = sel_p1; Net.my_arena = selected_arena; Net.my_format = selected_format
		var err := Net.join_game(ip_edit.text.strip_edges())
		warn_label.text = "Joining %s…" % ip_edit.text if err == OK else "Join failed: %d" % err
		_on_lobby_changed())
	hrow.add_child(join_b)
	ready_btn = _btn("READY", 140)
	ready_btn.pressed.connect(func() -> void:
		var r := not Net.my_ready_flag
		Net.set_my(sel_p1, selected_arena, r, selected_format)
		ready_btn.text = "READY ✓" if r else "READY"
		_on_lobby_changed())
	v.add_child(ready_btn)
	var start_b := _btn("START (host)", 200)
	start_b.pressed.connect(func() -> void:
		var msg := Net.try_start_from_lobby()
		if msg != "":
			warn_label.text = msg)
	v.add_child(start_b)
	net_status = _label("", 13)
	v.add_child(net_status)

func _push_lan() -> void:
	if mode == "lan" and Net.active:
		Net.set_my(sel_p1, selected_arena, Net.my_ready_flag, selected_format)

func _on_lobby_changed() -> void:
	if net_status:
		var s := Net.status_text() + "\n"
		for pid in Net.lobby.keys():
			var e: Dictionary = Net.lobby[pid]
			s += "P%s %s %s%s\n" % [str(pid), String(e.get("char_id", "?")), "READY" if bool(e.get("ready", false)) else "…", " (you)" if (Net.is_host and int(pid) == 1) or (Net.is_client and int(pid) == multiplayer.get_unique_id()) else ""]
		net_status.text = s
		if Net.is_client and Net.lobby.has(1):
			var host_e: Dictionary = Net.lobby[1]
			sel_p2 = String(host_e.get("char_id", sel_p2))
			selected_arena = String(host_e.get("arena", selected_arena))
			_refresh_previews()

func _on_match_started(cfg: Dictionary) -> void:
	# begin_match RPC already changed scene; safety no-op here
	pass

func _pick(cid: String) -> void:
	AudioMan.click()
	if mode == "lan":
		sel_p1 = cid ## LAN: only your own fighter is picked locally
	elif selecting_p2:
		sel_p2 = cid
	else:
		sel_p1 = cid
		if selected_format == "Mirror Match":
			sel_p2 = cid
	_refresh_previews()
	_push_lan()

func _update_bio(cid: String) -> void:
	var d: CharacterDef = CharacterDatabase.get_def(cid)
	if d == null or bio_label == null:
		return
	bio_label.text = "%s · %s · %s\n%s\n%s / %s · Ultimate: %s\nHP %d · DMG %.0f · SPD %.1f · %s" % [
		d.display_name, d.faction, d.weapon, d.biography, d.special_1, d.special_2, d.ultimate_name,
		int(d.max_health), d.attack_damage, d.move_speed, d.ai_style + " AI"]

func _on_start() -> void:
	if mode == "lan":
		var msg := Net.try_start_from_lobby()
		if msg != "":
			warn_label.text = msg + " (Use HOST/JOIN + READY above.)"
		return
	var cfg := {"mode": mode, "p1": sel_p1, "p2": sel_p1 if selected_format == "Mirror Match" else sel_p2,
		"arena": selected_arena, "difficulty": selected_diff, "format": selected_format}
	AudioMan.ult()
	Game.start_match(cfg)
