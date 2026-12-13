extends Node3D

const GlbVisual = preload("res://scripts/characters/glb_visual.gd")
## MAIN MENU (Section 2): animated 3D backdrop — Rama vs Ravana procedural
## models facing off in Ayodhya court, orbiting camera, gold/saffron/crimson UI.
## Options: Fight vs CPU, Online (LAN) MP, Story, Training, Arcade,
## Survival, Encyclopedia, Settings, Exit. (No shared-keyboard 2P: both
## online players use the identical WASD+U/I/J/K/L binding on their own PC.)

var rama_model: Node3D
var ravana_model: Node3D
var cam_pivot: Node3D
var _encyclopedia: PanelContainer
var _settings_panel: PanelContainer
var _help_panel: PanelContainer
var _t: float = 0.0

const GOLD := Color(0.92, 0.7, 0.28)
const SAFFRON := Color(0.95, 0.55, 0.12)

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_scene()
	_build_ui()
	AudioMan.play("ult", 0.5)

func _build_scene() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.1, 0.08)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.4, 0.28)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.4, 0.22)
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.5
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.88, 0.66)
	sun.light_energy = 1.5
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-30), 0)
	sun.shadow_enabled = true
	add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(1.0, 0.5, 0.18)
	rim.light_energy = 0.5
	rim.rotation = Vector3(deg_to_rad(-18), deg_to_rad(150), 0)
	add_child(rim)
	var built := ArenaBuilder.build("Ayodhya", float(Game.settings.get("particles", 1.0)))
	add_child(built["root"])
	# Rama left (gold/saffron), Ravana right (crimson) facing each other.
	# Upgraded MPFB GLB models when available; procedural puppets are fallback.
	rama_model = GlbVisual.create("rama")
	if rama_model == null:
		var _proc := ProceduralModel.new()
		_proc.build(CharacterDatabase.get_def("rama"))
		_proc.set_meta("procedural", true)
		rama_model = _proc
	add_child(rama_model)
	rama_model.position = Vector3(-3.4, 0.1, 0)
	rama_model.rotation.y = PI ## face +X toward Ravana (see GlbVisual facing note)
	ravana_model = GlbVisual.create("ravana")
	if ravana_model == null:
		var _proc2 := ProceduralModel.new()
		_proc2.build(CharacterDatabase.get_def("ravana"))
		_proc2.set_meta("procedural", true)
		ravana_model = _proc2
	add_child(ravana_model)
	ravana_model.position = Vector3(3.4, 0.1, 0)
	ravana_model.rotation.y = 0.0 ## face -X toward Rama
	# braziers
	for x in [-6.0, 6.0]:
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.25; cm.height = 0.8; cm.radial_segments = 10
		b.mesh = cm
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.45, 0.3, 0.15); m.metallic = 0.7; m.roughness = 0.4
		b.material_override = m
		b.position = Vector3(x, 0.4, -3.5)
		add_child(b)
		var fl := OmniLight3D.new()
		fl.light_color = Color(1, 0.65, 0.3); fl.light_energy = 1.4; fl.omni_range = 8.0
		fl.position = Vector3(x, 1.4, -3.5)
		add_child(fl)
	cam_pivot = Node3D.new()
	add_child(cam_pivot)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.current = true
	cam.position = Vector3(0, 2.6, 10.5)
	cam.rotation = Vector3(deg_to_rad(-10), 0, 0)
	cam_pivot.add_child(cam)

func _process(delta: float) -> void:
	_t += delta
	if rama_model and rama_model.has_meta("procedural"):
		(rama_model as ProceduralModel).animate(delta, "idle", 0.0, "", 0.0, _t)
	if ravana_model and ravana_model.has_meta("procedural"):
		(ravana_model as ProceduralModel).animate(delta, "idle", 0.0, "", 0.0, _t * 0.9 + 2.0)
	if cam_pivot:
		cam_pivot.rotation.y = sin(_t * 0.14) * 0.22
		cam_pivot.rotation.x = sin(_t * 0.1) * 0.03

func _label(text: String, size: int, color: Color = Color(0.95, 0.9, 0.8)) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE ## labels must never eat button clicks
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

func _btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(330, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", Color(0.1, 0.06, 0.02))
	b.add_theme_color_override("font_hover_color", Color(0.2, 0.05, 0.02))
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0.12, 0.09, 0.06, 0.88)
	n.border_color = GOLD; n.set_border_width_all(1)
	n.corner_radius_top_left = 6; n.corner_radius_top_right = 6; n.corner_radius_bottom_left = 6; n.corner_radius_bottom_right = 6
	var hov := StyleBoxFlat.new()
	hov.bg_color = GOLD
	hov.corner_radius_top_left = 6; hov.corner_radius_top_right = 6; hov.corner_radius_bottom_left = 6; hov.corner_radius_bottom_right = 6
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hov)
	b.add_theme_stylebox_override("pressed", hov)
	b.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: print("[UI-CLICK] button='", b.text, "'"); AudioMan.click())
	return b

func _panel(title: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.visible = false
	# FIX (measured bug): bare PRESET_CENTER left offsets at 0, so the panel
	# was anchored atits top-left on screen-center and grew off-screen down-
	# right (measured origin ~(622,626) on 1280x720). Anchor all sides at
	# 0.5 with symmetric offsets so min-size 620x520 is truly centered.
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.offset_left = -310; p.offset_right = 310; p.offset_top = -260; p.offset_bottom = 260
	p.custom_minimum_size = Vector2(620, 520)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.045, 0.035, 0.95)
	sb.border_color = GOLD; sb.set_border_width_all(2)
	sb.corner_radius_top_left = 10; sb.corner_radius_top_right = 10; sb.corner_radius_bottom_left = 10; sb.corner_radius_bottom_right = 10
	sb.content_margin_left = 18; sb.content_margin_right = 18; sb.content_margin_top = 14; sb.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", sb)
	return p

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	# left gradient scrim (menu over dramatic scene)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.01, 0.55)
	scrim.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	scrim.custom_minimum_size = Vector2(430, 0)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(scrim)
	var v := VBoxContainer.new()
	v.position = Vector2(38, 30)
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_theme_constant_override("separation", 7)
	layer.add_child(v)
	var title := _label("DHARMAYUDHA", 54, GOLD)
	v.add_child(title)
	var tag := _label("When Dharma Rises, Adharma Falls.", 17, SAFFRON)
	v.add_child(tag)
	var sub := _label("Tekken-style combat · Ramayana campaign · Godot 4.8", 13, Color(0.8, 0.75, 0.65))
	v.add_child(sub)
	v.add_child(_spacer(14))
	var items := [
		["⚔  FIGHT vs COMPUTER", func() -> void: Game.go_select("cpu")],
		["🌐  ONLINE MULTIPLAYER (LAN · 2 PCs)", func() -> void: Game.go_select("lan")],
		["📜  STORY MODE", func() -> void: Game.go_story()],
		["🎯  TRAINING", func() -> void: Game.go_select("training")],
		["🏆  ARCADE TOURNAMENT", func() -> void: Game.go_select("arcade")],
		["💀  SURVIVAL", func() -> void: Game.go_select("survival")],
		["📖  CHARACTER ENCYCLOPEDIA (43)", func() -> void: _toggle(_encyclopedia)],
		["⚙  SETTINGS", func() -> void: _toggle(_settings_panel)],
		["❓  CONTROLS / HELP", func() -> void: _toggle(_help_panel)],
		["✕  EXIT", func() -> void: get_tree().quit()],
	]
	var menu_buttons: Array = []
	for it in items:
		var b := _btn(String(it[0]))
		var cb: Callable = it[1]
		b.pressed.connect(func() -> void: cb.call())
		v.add_child(b)
		menu_buttons.append(b)
	# keyboard navigation: vertical focus chain (Tab + arrows) + initial focus
	for i in menu_buttons.size():
		var bb: Button = menu_buttons[i]
		if i > 0:
			bb.focus_neighbor_top = menu_buttons[i - 1].get_path()
		if i < menu_buttons.size() - 1:
			bb.focus_neighbor_bottom = menu_buttons[i + 1].get_path()
	if menu_buttons.size() > 0:
		(menu_buttons[0] as Button).call_deferred("grab_focus")
	var stats: Dictionary = SaveSystem.data.get("stats", {})
	var foot := _label("Progress: Ch %d/10 · Matches %d · Wins %d" % [SaveSystem.get_chapter(), int(stats.get("matches", 0)), int(stats.get("wins", 0))], 13, Color(0.75, 0.7, 0.6))
	v.add_child(foot)

	_build_encyclopedia(layer)
	_build_settings(layer)
	_build_help(layer)

func _spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(1, h)
	return c

func _toggle(p: PanelContainer) -> void:
	var was := p.visible
	_encyclopedia.visible = false
	_settings_panel.visible = false
	_help_panel.visible = false
	p.visible = not was

func _close_row(panel: PanelContainer, vbox: VBoxContainer) -> void:
	var b := _btn("CLOSE")
	b.pressed.connect(func() -> void: panel.visible = false)
	vbox.add_child(b)

func _build_encyclopedia(layer: CanvasLayer) -> void:
	_encyclopedia = _panel("Encyclopedia")
	layer.add_child(_encyclopedia)
	var v := VBoxContainer.new()
	_encyclopedia.add_child(v)
	v.add_child(_label("CHARACTER ENCYCLOPEDIA — 43 WARRIORS", 22, GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(580, 380)
	v.add_child(scroll)
	var text := RichTextLabel.new()
	text.fit_content = true
	text.custom_minimum_size = Vector2(570, 0)
	text.bbcode_enabled = true
	var s := ""
	for d in CharacterDatabase.get_all():
		var col := "#f2b83c" if d.faction == "Dharma" else ("#e5484d" if d.faction == "Adharma" else "#d9c27a")
		s += "[b][color=%s]%s[/color][/b] · %s · %s\n%s · %s\nSpecial: %s / %s · Ultimate: %s\n\n" % [col, d.display_name, d.faction, d.archetype, d.weapon, d.biography, d.special_1, d.special_2, d.ultimate_name]
	text.text = s
	text.add_theme_color_override("default_color", Color(0.92, 0.88, 0.78))
	scroll.add_child(text)
	_close_row(_encyclopedia, v)

func _build_settings(layer: CanvasLayer) -> void:
	_settings_panel = _panel("Settings")
	layer.add_child(_settings_panel)
	var v := VBoxContainer.new()
	_settings_panel.add_child(v)
	v.add_child(_label("SETTINGS", 22, GOLD))
	var q := _btn("QUALITY: %s (click to cycle)" % _qname())
	q.pressed.connect(func() -> void:
		Game.cycle_quality()
		q.text = "QUALITY: " + _qname() + " (click to cycle)")
	v.add_child(q)
	var fps := _btn("FPS COUNTER: %s" % ("ON" if bool(Game.settings.get("show_fps", true)) else "OFF"))
	fps.pressed.connect(func() -> void:
		Game.settings["show_fps"] = not bool(Game.settings.get("show_fps", true))
		Game._store_settings()
		fps.text = "FPS COUNTER: " + ("ON" if bool(Game.settings.get("show_fps", true)) else "OFF"))
	v.add_child(fps)
	var vol := _btn("VOLUME: %d%%" % int(float(Game.settings.get("volume", 0.8)) * 100.0))
	vol.pressed.connect(func() -> void:
		var cur := float(Game.settings.get("volume", 0.8))
		cur = 0.4 if cur > 0.75 else (0.8 if cur > 0.5 else 1.0)
		Game.settings["volume"] = cur
		Game.apply_quality()
		Game._store_settings()
		vol.text = "VOLUME: %d%%" % int(cur * 100.0))
	v.add_child(vol)
	var binds := _btn("KEY BINDS: %s" % Game.bind_preset_name())
	binds.pressed.connect(func() -> void:
		Game.cycle_bind_preset()
		binds.text = "KEY BINDS: " + Game.bind_preset_name())
	v.add_child(binds)
	var altc := _btn("ALT COMBO CHORDS: %s" % ("ON" if bool(Game.settings.get("alt_combos", false)) else "OFF"))
	altc.pressed.connect(func() -> void:
		Game.settings["alt_combos"] = not bool(Game.settings.get("alt_combos", false))
		Game._store_settings()
		altc.text = "ALT COMBO CHORDS: " + ("ON" if bool(Game.settings.get("alt_combos", false)) else "OFF"))
	v.add_child(altc)
	v.add_child(_label("Quality affects shadows, particles & resolution scale.\nOptimised for 4GB VRAM @ 1080p (RTX 3050 class).\nAll settings saved locally (user://).\nAlt chords (laptop ghosting): J+K Surge · U+K Throw1 · I+J Throw2.", 14))
	var rst := _btn("RESET SAVE DATA")
	rst.pressed.connect(func() -> void:
		SaveSystem.data = SaveSystem.defaults()
		SaveSystem.save_game()
		rst.text = "SAVE RESET ✓")
	v.add_child(rst)
	_close_row(_settings_panel, v)

func _qname() -> String:
	return ["LOW", "MEDIUM", "HIGH"][int(Game.settings.get("quality", 1))]

func _build_help(layer: CanvasLayer) -> void:
	_help_panel = _panel("Help")
	layer.add_child(_help_panel)
	var v := VBoxContainer.new()
	_help_panel.add_child(v)
	v.add_child(_label("CONTROLS", 22, GOLD))
	var t := _label("""COMBAT — identical on both PCs (vs CPU & LAN)
WASD (toward opponent auto-reverses) · U left punch · I right punch
J left kick · K right kick · L Final Astra (full meter)
Hold Back = standing guard · Down+Back = crouch guard (no block button)
Tap W / tap S = sidestep · Hold S = crouch · Double-tap fwd/back = dash
W+direction = jump · In air: U/I/J/K air moves
U+J throw · I+K alt throw · I+J Divine Surge, again in Surge = Divine Burst
Esc pause · 30-move list per fighter (Training: H)

STORY EXPLORATION
WASD move · Mouse camera (captured; C toggles) · Space jump · Shift sprint
F interact · Tab switch warrior · Esc release mouse / menu""", 15)
	v.add_child(t)
	_close_row(_help_panel, v)
