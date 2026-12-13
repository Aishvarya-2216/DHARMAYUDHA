class_name Fighter
extends CharacterBody3D
## TEKKEN-STYLE FIGHTER (combat overhaul). Unified cmd_* command schema:
## every human/AI/remote source is translated to opponent-relative commands
##   cmd_fwd (-1 back .. +1 forward, auto-reversed on side switch),
##   cmd_crouch, cmd_side (tap sidestep), cmd_jump,
##   cmd_dash_fwd / cmd_dash_back (double-tap), p1/p2/k3/k4 (U/I/J/K), astra (L).
## Directional guard: hold back = standing guard, down-back = crouch guard,
## no block button. Moves execute from MoveDatabase (30 per fighter) with
## startup/active/recovery, height levels, launchers, juggles, throws with
## breaks, wall bounce/splat, downed + wake-up attacks, Divine Surge (I+J),
## character Divine Burst during Surge, and Final Astra (L at full meter).
## Control modes: player1 | player2 | ai | ally_ai | remote | none | training_dummy.

signal health_changed(f: Fighter, current: float, maximum: float)
signal defeated(f: Fighter)
signal attacked(f: Fighter, kind: String)
signal took_hit(f: Fighter, dmg: float, blocked: bool)
signal input_logged(text: String)
signal move_started(f: Fighter, move_id: String)
signal counter_hit(attacker: Fighter, defender: Fighter)
signal throw_resolved(attacker: Fighter, defender: Fighter, broken: bool)
signal wall_splat(f: Fighter)
signal surge_started(f: Fighter)
signal surge_ended(f: Fighter)

enum State {IDLE, MOVE, ATTACK, BLOCK, DODGE, AIR, HITSTUN, DEFEAT, VICTORY, CROUCH, DOWNED}

const GRAVITY := 24.0
const BUFFER_TIME := 0.22
const BTN_KEYS := {1: "p1", 2: "p2", 3: "k3", 4: "k4"}
const STRING_MAP := {"1>2>4": "s124", "1>2": "s12", "2>4": "s24", "3>4": "s34", "4>4": "s44", "2>1": "s21"}

var def: CharacterDef
var model: ProceduralModel
var explorer: Node = null
var opponent: Fighter = null
var control_mode: String = "none"
var health: float = 1000.0
var stamina: float = 100.0
var ult_meter: float = 0.0
var state: int = State.IDLE
var state_t: float = 0.0
var is_blocking: bool = false
var block_tap_t: float = -9.0
var iframes: float = 0.0
var invisible_t: float = 0.0
var combo_taken: int = 0
var combo_dealt: int = 0
var total_damage_dealt: float = 0.0
var hits_landed: int = 0
var surge_t: float = 0.0
var is_crouching: bool = false
var exploration_mode: bool = false
var combat_active: bool = true
var bounds_radius: float = 15.0
var training_mode: bool = false
var show_hitboxes: bool = false

var _defeated: bool = false
var _vel_y: float = 0.0
var _knockback: Vector3 = Vector3.ZERO
var _attack_kind: String = ""
var _attack_t: float = 0.0
var _attack_dur: float = 0.4
var _attack_started: bool = false
var _attack_hit_done: bool = false
var _attack_id: int = 0
var _combo_step: int = 0
var _combo_window_t: float = 0.0
var _cooldowns: Dictionary = {}
var _prev_input: Dictionary = {}
var _cur_input: Dictionary = {}
var _wishlist: Dictionary = {}
var _remote_input: Dictionary = {}
var _buffer: Dictionary = {}
var _press_t: Dictionary = {} ## last press timestamp per button (survives buffer consumption; throw-break checks this)
var _hitbox: Area3D
var _hurtbox: Area3D
var _hitbox_mesh: MeshInstance3D
var _hit_ids: Dictionary = {}
var _time: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _dash_t: float = 0.0
var _counter_stance_t: float = 0.0
var _pending_damage: float = 0.0
var _pending_range: float = 2.0
var _pending_kind: String = ""
# --- overhaul move-execution state ---
var _cur_move: Dictionary = {}
var _move_id: String = ""
var _startup: float = 0.1
var _active_f: float = 0.08
var _recovery: float = 0.25
var _string_seq: Array = []
var _queued_move: Dictionary = {}
var _queued_string_id: String = ""
var _air_used: Dictionary = {}
var _surge_burst_used: bool = false
var _guard_stand: bool = false
var _guard_crouch: bool = false
var _blockstun_t: float = 0.0
var _downed_t: float = 0.0
var _wake_t: float = 0.0
var _bounced: bool = false
var _wall_pending: bool = false
var _jump_drift: Vector3 = Vector3.ZERO
var _cur_cmd: Dictionary = {}
var _prev_cmd: Dictionary = {}
var _down_prev: bool = false
var _down_press_t: float = -9.0
var _up_prev: bool = false
var _fwd_sign_prev: int = 0
var _fwd_tap_t: float = -9.0
var _back_tap_t: float = -9.0
# --- modular GLB visual (assets/models/characters/<id>.glb); procedural model remains fallback ---
var _glb_visual: Node3D = null
var _glb_anim: AnimationPlayer = null
var _glb_clip: String = ""

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 2
	floor_snap_length = 0.4

func setup(p_def: CharacterDef, p_mode: String) -> void:
	def = p_def
	control_mode = p_mode
	health = def.max_health
	stamina = def.max_stamina
	ult_meter = 25.0
	name = def.display_name
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.95, 0)
	add_child(col)
	_hurtbox = Area3D.new()
	_hurtbox.name = "Hurtbox"
	_hurtbox.collision_layer = 4
	_hurtbox.collision_mask = 0
	_hurtbox.monitoring = false
	var hc := CollisionShape3D.new()
	var hs := CapsuleShape3D.new(); hs.radius = 0.5; hs.height = 1.9
	hc.shape = hs; hc.position = Vector3(0, 1.0, 0)
	_hurtbox.add_child(hc)
	_hurtbox.set_meta("fighter", self)
	add_child(_hurtbox)
	_hitbox = Area3D.new()
	_hitbox.name = "Hitbox"
	_hitbox.collision_layer = 8
	_hitbox.collision_mask = 4
	_hitbox.monitoring = true
	var hb_col := CollisionShape3D.new()
	var bs := SphereShape3D.new(); bs.radius = 0.85
	hb_col.shape = bs
	hb_col.name = "HitShape"
	_hitbox.add_child(hb_col)
	_hitbox.position = Vector3(0, 1.25, -1.4)
	_hitbox.monitoring = false
	add_child(_hitbox)
	_hitbox_mesh = MeshInstance3D.new()
	var bm := SphereMesh.new(); bm.radius = 0.85; bm.height = 1.7; bm.radial_segments = 12; bm.rings = 8
	_hitbox_mesh.mesh = bm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 0.25, 0.15, 0.45)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hitbox_mesh.material_override = mm
	_hitbox_mesh.visible = false
	_hitbox_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hitbox.add_child(_hitbox_mesh)
	_hitbox.area_entered.connect(_on_hitbox_area)
	model = ProceduralModel.new()
	add_child(model)
	model.build(def)
	_try_load_glb_visual()
	_prev_input = InputManager.empty()
	_cur_input = InputManager.empty()
	_cur_cmd = _empty_cmd()
	_prev_cmd = _empty_cmd()
	_wishlist = {}
	_remote_input = {}
	health_changed.emit(self, health, def.max_health)

func set_opponent(o: Fighter) -> void:
	opponent = o

func set_wishlist(s: Dictionary) -> void:
	_wishlist = s

func set_remote_input(s: Dictionary) -> void:
	_remote_input = s

func is_defeated() -> bool:
	return _defeated

func surge_active() -> bool:
	return surge_t > 0.0

func reset_for_round(pos: Vector3, face_pos: Vector3) -> void:
	global_position = pos
	health = def.max_health
	stamina = def.max_stamina
	_defeated = false
	state = State.IDLE
	state_t = 0.0
	combo_taken = 0
	combo_dealt = 0
	_attack_kind = ""
	_cur_move = {}
	_move_id = ""
	_string_seq.clear()
	_queued_move = {}
	_buffer.clear()
	_press_t.clear()
	surge_t = 0.0
	_surge_burst_used = false
	_downed_t = 0.0
	_wake_t = 0.0
	_blockstun_t = 0.0
	_bounced = false
	_wall_pending = false
	is_crouching = false
	_guard_stand = false
	_guard_crouch = false
	is_blocking = false
	_vel_y = 0.0
	_knockback = Vector3.ZERO
	_dash_t = 0.0
	_cur_cmd = _empty_cmd()
	_prev_cmd = _empty_cmd()
	_glb_clip = ""
	_hurtbox.visible = true
	if _hitbox:
		_hitbox.monitoring = false
	if model:
		model.root.rotation = Vector3.ZERO
		model.root.position = Vector3.ZERO
		model.set_aura(false)
	_face_toward(face_pos)
	health_changed.emit(self, health, def.max_health)

func _face_toward(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.05:
		rotation.y = atan2(-d.x, -d.z)

func facing_dir() -> Vector3:
	return -global_transform.basis.z

func _physics_process(delta: float) -> void:
	if def == null:
		return
	_time += delta
	state_t += delta
	iframes = maxf(iframes - delta, 0.0)
	invisible_t = maxf(invisible_t - delta, 0.0)
	if model and invisible_t > 0.0:
		model.visible = (int(_time * 10.0) % 2 == 0)
	_counter_stance_t = maxf(_counter_stance_t - delta, 0.0)
	_combo_window_t = maxf(_combo_window_t - delta, 0.0)
	if _combo_window_t <= 0.0:
		_combo_step = 0
		combo_dealt = 0
	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(float(_cooldowns[k]) - delta, 0.0)
	stamina = minf(stamina + delta * (14.0 if state != State.ATTACK else 5.0), def.max_stamina)
	ult_meter = minf(ult_meter + delta * 1.1, 100.0)
	if surge_t > 0.0:
		surge_t = maxf(surge_t - delta, 0.0)
		if surge_t <= 0.0:
			if model and _move_id != "astra":
				model.set_aura(false)
			surge_ended.emit(self)
	_blockstun_t = maxf(_blockstun_t - delta, 0.0)
	if state == State.DOWNED:
		_downed_t = maxf(_downed_t - delta, 0.0)
	if _wake_t > 0.0:
		_wake_t = maxf(_wake_t - delta, 0.0)

	_cur_input = _read_input()
	var src_for_cmd := _cur_input
	_cur_cmd = _compute_cmd(src_for_cmd)
	_record_presses()
	for k in _buffer.keys():
		if _time - float(_buffer[k]) > BUFFER_TIME:
			_buffer.erase(k)

	if state == State.DEFEAT or state == State.VICTORY:
		velocity = Vector3.ZERO
		_apply_gravity_and_move(delta)
		_animate_model(delta)
		_prev_input = _cur_input.duplicate(true)
		_prev_cmd = _cur_cmd.duplicate(true)
		return

	if exploration_mode and not combat_active:
		_exploration_step(delta)
		_animate_model(delta)
		_prev_input = _cur_input.duplicate(true)
		_prev_cmd = _cur_cmd.duplicate(true)
		return

	if opponent != null and is_instance_valid(opponent) and state in [State.IDLE, State.MOVE, State.BLOCK, State.CROUCH]:
		_face_toward(opponent.global_position)

	_handle_state(delta)
	_apply_gravity_and_move(delta)
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > bounds_radius:
		var c := flat.normalized() * bounds_radius
		global_position.x = c.x
		global_position.z = c.y
		if _wall_pending and state == State.HITSTUN:
			_wall_pending = false
			_attack_dur = maxf(_attack_dur, 0.65)
			state_t = 0.0
			_vel_y = maxf(_vel_y, 3.5)
			wall_splat.emit(self)
			spawn_particles(16, Color(1, 0.75, 0.35), global_position + Vector3(0, 1.3, 0))
			AudioMan.hit()
	_animate_model(delta)
	_prev_input = _cur_input.duplicate(true)
	_prev_cmd = _cur_cmd.duplicate(true)

# ---------------- input translation ----------------
func _empty_cmd() -> Dictionary:
	return {"cmd_fwd": 0.0, "cmd_crouch": false, "cmd_side": 0.0, "cmd_jump": false,
		"cmd_dash_fwd": false, "cmd_dash_back": false,
		"p1": false, "p2": false, "k3": false, "k4": false, "astra": false}

func _read_input() -> Dictionary:
	match control_mode:
		"player1", "player2":
			return InputManager.keyboard()
		"ai", "ally_ai", "training_dummy":
			return _wishlist.duplicate(true) if not _wishlist.is_empty() else InputManager.empty()
		"remote":
			return _remote_input.duplicate(true) if not _remote_input.is_empty() else InputManager.empty()
		_:
			return InputManager.empty()

func _compute_cmd(src: Dictionary) -> Dictionary:
	if src.has("cmd_fwd") or src.has("cmd_crouch") or src.has("cmd_side"):
		var c := _empty_cmd()
		for k in c.keys():
			if src.has(k):
				c[k] = src[k]
		return c
	if src.has("sx"):
		return _raw_to_cmd(src)
	return _empty_cmd()

func _camera() -> Camera3D:
	var n = get_tree().get_first_node_in_group("combat_camera")
	if n != null and "cam" in n:
		return n.cam
	return null

func _depth_dir_away() -> Vector3:
	var cam := _camera()
	if cam != null:
		var f := -cam.global_transform.basis.z
		f.y = 0
		if f.length() > 0.1:
			return f.normalized()
	return Vector3(0, 0, -1)

func _side_sign() -> float:
	if opponent == null or not is_instance_valid(opponent):
		return 1.0
	var to := opponent.global_position - global_position
	to.y = 0
	if to.length() < 0.1:
		return 1.0
	var right := Vector3.RIGHT
	var cam := _camera()
	if cam != null:
		right = cam.global_transform.basis.x
		right.y = 0
		if right.length() < 0.1:
			right = Vector3.RIGHT
	return 1.0 if right.normalized().dot(to.normalized()) >= 0.0 else -1.0

func _raw_to_cmd(raw: Dictionary) -> Dictionary:
	var cmd := _empty_cmd()
	var sx := clampf(float(raw.get("sx", 0.0)), -1.0, 1.0)
	var fwd := sx * _side_sign()
	cmd["cmd_fwd"] = fwd
	var up := bool(raw.get("up", false))
	var down := bool(raw.get("down", false))
	if down and not _down_prev:
		_down_press_t = _time
	if not down and _down_prev:
		var held := _time - _down_press_t
		if held < 0.18 and held > 0.015:
			cmd["cmd_side"] = -1.0 ## tap S: sidestep toward camera
	_down_prev = down
	var any_btn := bool(raw.get("p1", false)) or bool(raw.get("p2", false)) or bool(raw.get("k3", false)) or bool(raw.get("k4", false))
	cmd["cmd_crouch"] = down and ((_time - _down_press_t > 0.12) or any_btn)
	var up_edge := up and not _up_prev
	_up_prev = up
	if up_edge:
		if absf(sx) > 0.3:
			cmd["cmd_jump"] = true ## W + direction: jump (fwd/back drift)
		else:
			cmd["cmd_side"] = 1.0 ## tap W: sidestep into screen
	var sign_now := 1 if fwd > 0.3 else (-1 if fwd < -0.3 else 0)
	if sign_now == 1 and _fwd_sign_prev != 1:
		if _time - _fwd_tap_t < 0.32:
			cmd["cmd_dash_fwd"] = true
		_fwd_tap_t = _time
	if sign_now == -1 and _fwd_sign_prev != -1:
		if _time - _back_tap_t < 0.32:
			cmd["cmd_dash_back"] = true
		_back_tap_t = _time
	_fwd_sign_prev = sign_now
	cmd["p1"] = bool(raw.get("p1", false))
	cmd["p2"] = bool(raw.get("p2", false))
	cmd["k3"] = bool(raw.get("k3", false))
	cmd["k4"] = bool(raw.get("k4", false))
	cmd["astra"] = bool(raw.get("astra", false))
	return cmd

func _cmd_pressed(key: String) -> bool:
	return bool(_cur_cmd.get(key, false)) and not bool(_prev_cmd.get(key, false))

func _record_presses() -> void:
	for btn in [1, 2, 3, 4]:
		var key := String(BTN_KEYS[btn])
		if _cmd_pressed(key):
			_buffer[key] = _time
			_press_t[key] = _time
			if state == State.ATTACK:
				_string_seq.append(btn)
	if _cmd_pressed("astra"):
		_buffer["astra"] = _time
		_press_t["astra"] = _time

func _buffered_key(key: String) -> bool:
	return _buffer.has(key)

func _buffered_btn(btn: int) -> bool:
	return _buffer.has(String(BTN_KEYS[btn]))

func _consume_key(key: String) -> void:
	_buffer.erase(key)

func _chord(ka: String, kb: String) -> bool:
	return (bool(_cur_cmd.get(ka, false)) and _cmd_pressed(kb)) or (bool(_cur_cmd.get(kb, false)) and _cmd_pressed(ka))

func _alt_combos() -> bool:
	return bool(Game.settings.get("alt_combos", false)) if Game != null else false

# ---------------- state machine ----------------
func _update_guards() -> void:
	var grounded := is_on_floor() or state == State.DOWNED
	var cf := float(_cur_cmd.get("cmd_fwd", 0.0))
	is_crouching = bool(_cur_cmd.get("cmd_crouch", false)) and is_on_floor() and state != State.AIR
	var was_guarding := _guard_stand or _guard_crouch
	_guard_crouch = grounded and is_crouching and cf < -0.3
	_guard_stand = grounded and not is_crouching and cf < -0.3
	is_blocking = _guard_stand or _guard_crouch or state == State.BLOCK
	if ( _guard_stand or _guard_crouch) and not was_guarding:
		block_tap_t = _time ## guard-start instant: parry window opens

func _handle_state(delta: float) -> void:
	_update_guards()
	match state:
		State.HITSTUN:
			if state_t > _attack_dur and is_on_floor():
				combo_taken = 0
				_bounced = false
				_set_state(State.IDLE)
		State.DOWNED:
			if _downed_t <= 0.0:
				_rise_from_down()
		State.ATTACK:
			_attack_t += delta
			_update_attack(delta)
			if state == State.ATTACK:
				_attack_input()
		State.DODGE:
			if _dash_t <= 0.0:
				_set_state(State.IDLE)
		State.BLOCK:
			if _blockstun_t > 0.0:
				velocity.x = 0; velocity.z = 0
			elif not (_guard_stand or _guard_crouch):
				_set_state(State.IDLE)
				_action_step(delta)
			else:
				_action_step(delta)
		_:
			_action_step(delta)

func _action_step(delta: float) -> void:
	if state == State.HITSTUN or state == State.DOWNED:
		return
	# chords first (throws / surge), then astra, jump, sidestep, dash, buttons
	var alt := _alt_combos()
	var throw13 := _chord("p1", "k3") or (alt and _chord("p1", "k4"))
	var throw24 := _chord("p2", "k4") or (alt and _chord("p2", "k3"))
	var surge_chord := _chord("p2", "k3") or (alt and _chord("k3", "k4"))
	if state != State.AIR and not is_crouching:
		if throw13 or throw24:
			var mid := "t13" if throw13 else "t24"
			if start_move_by_id(mid, "stand"):
				_consume_key("p1"); _consume_key("p2"); _consume_key("k3"); _consume_key("k4")
				return
		if surge_chord:
			_consume_key("p2"); _consume_key("k3"); _consume_key("k4")
			if surge_active():
				_try_surge_burst()
			else:
				try_divine_surge()
			return
	if _cmd_pressed("astra") or _buffered_key("astra"):
		if try_ultimate():
			_consume_key("astra")
			return
		elif _cmd_pressed("astra"):
			_consume_key("astra")
	if state == State.AIR:
		_air_step(delta)
		return
	if _dash_t > 0.0:
		return
	if bool(_cur_cmd.get("cmd_jump", false)) and is_on_floor() and not _is_attacking():
		_start_jump()
		return
	var cs := float(_cur_cmd.get("cmd_side", 0.0))
	if absf(cs) > 0.1 and _prev_cmd.get("cmd_side", 0.0) == 0.0 and is_on_floor():
		_start_sidestep(signf(cs))
		return
	if bool(_cur_cmd.get("cmd_dash_fwd", false)):
		_start_dash(1.0)
		return
	if bool(_cur_cmd.get("cmd_dash_back", false)):
		_start_dash(-1.0)
		return
	# single buttons (fresh edge or buffered)
	for btn in [1, 2, 3, 4]:
		var key := String(BTN_KEYS[btn])
		if _cmd_pressed(key) or _buffered_key(key):
			_consume_key(key)
			_string_seq = [btn]
			if start_move_by_button(btn, _current_dir(), _current_stance()):
				return
			_string_seq.clear()
	_idle_or_move(delta)

func _is_attacking() -> bool:
	return state == State.ATTACK

func _current_dir() -> String:
	var cf := float(_cur_cmd.get("cmd_fwd", 0.0))
	if cf > 0.3:
		return "f"
	if cf < -0.3:
		return "b"
	return "n"

func _current_stance() -> String:
	if not is_on_floor():
		return "air"
	if is_crouching:
		return "crouch"
	return "stand"

func _air_step(delta: float) -> void:
	# airborne drift + air moves (each button once per jump)
	var cf := float(_cur_cmd.get("cmd_fwd", 0.0))
	velocity.x = _jump_drift.x + facing_dir().x * cf * 2.0 + _knockback.x
	velocity.z = _jump_drift.z + facing_dir().z * cf * 2.0 + _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, delta * 30.0)
	for btn in [1, 2, 3, 4]:
		var key := String(BTN_KEYS[btn])
		if (_cmd_pressed(key) or _buffered_key(key)) and not _air_used.has(btn):
			_consume_key(key)
			_air_used[btn] = true
			_string_seq = [btn]
			if start_move_by_button(btn, "n", "air"):
				return
			_string_seq.clear()
	if is_on_floor():
		_set_state(State.IDLE)

func _start_jump() -> void:
	var cf := float(_cur_cmd.get("cmd_fwd", 0.0))
	_vel_y = 9.5
	_jump_drift = facing_dir() * cf * 3.2
	_air_used.clear()
	AudioMan.play("jump")
	_set_state(State.AIR)

func _start_sidestep(s: float) -> void:
	if stamina < 6.0:
		return
	stamina -= 6.0
	_dash_dir = _depth_dir_away() * s
	_dash_t = 0.2
	_set_state(State.DODGE)
	spawn_particles(5, Color(1, 0.85, 0.4), global_position + Vector3(0, 0.35, 0))

func _start_dash(fwd_sign: float) -> void:
	var cost := 8.0 if fwd_sign > 0.0 else 10.0
	if stamina < cost * 0.5:
		return
	stamina -= cost
	_dash_dir = facing_dir() * fwd_sign
	_dash_t = 0.3
	if fwd_sign < 0.0:
		iframes = maxf(iframes, 0.1)
	_set_state(State.DODGE)

func _idle_or_move(delta: float) -> void:
	if not is_on_floor():
		_vel_y -= GRAVITY * delta
		return
	if _dash_t > 0.0:
		return ## dash velocity applied in _apply_gravity_and_move
	var cf := float(_cur_cmd.get("cmd_fwd", 0.0))
	if is_crouching:
		velocity.x = 0; velocity.z = 0
		_set_state(State.CROUCH, true)
		_knockback = _knockback.move_toward(Vector3.ZERO, delta * 30.0)
		return
	if state == State.BLOCK and _blockstun_t <= 0.0 and not (_guard_stand or _guard_crouch):
		_set_state(State.IDLE, true)
	var speed := def.move_speed * (0.92 if cf < -0.3 else 1.0)
	if stamina <= 1.0:
		speed *= 0.55
	var cs := float(_cur_cmd.get("cmd_side", 0.0))
	var wish := facing_dir() * cf + _depth_dir_away() * cs * 0.7
	if wish.length() > 1.0:
		wish = wish.normalized()
	velocity.x = wish.x * speed + _knockback.x
	velocity.z = wish.z * speed + _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, delta * 30.0)
	var moving := wish.length() > 0.1 or _knockback.length() > 0.5
	if state != State.BLOCK:
		_set_state(State.MOVE if moving else State.IDLE, true)
	elif moving:
		_set_state(State.MOVE, true)

func _set_state(s: int, keep_t: bool = false) -> void:
	if state != s:
		state = s
		if not keep_t:
			state_t = 0.0
		if s == State.ATTACK:
			pass

func _rise_from_down() -> void:
	_set_state(State.CROUCH)
	_wake_t = 0.25
	_downed_t = 0.0
	_bounced = false
	iframes = maxf(iframes, 0.18)
	# wake-up attack if a button was buffered while down
	for btn in [1, 2, 3, 4]:
		if _buffered_btn(btn):
			_consume_key(String(BTN_KEYS[btn]))
			_string_seq = [btn]
			start_move_by_button(btn, "n", "stand")
			return

# ---------------- move execution ----------------
func _move_cost(m: Dictionary) -> float:
	if bool(m.get("astra", false)):
		return 0.0
	if bool(m.get("throw", false)):
		return 10.0
	if bool(m.get("surge_burst", false)):
		return 15.0
	var b = m.get("btn", 1)
	if b is int:
		var base: float = [0.0, 3.0, 5.0, 6.0, 8.0][clampi(int(b), 0, 4)]
		if bool(m.get("launcher", false)):
			base += 3.0
		return base
	return 6.0

func start_move_by_button(btn: int, dir: String = "n", stance: String = "stand") -> bool:
	if _defeated or state == State.DOWNED:
		return false
	var m := MoveDatabase.select_move(String(def.char_id), btn, dir, stance)
	if m.is_empty():
		return false
	return _start_move(m, stance)

func start_move_by_id(mid: String, stance: String = "stand") -> bool:
	if _defeated or state == State.DOWNED:
		return false
	var m := MoveDatabase.find_move(String(def.char_id), mid)
	if m.is_empty():
		return false
	return _start_move(m, stance)

func _start_move(m_in: Dictionary, stance: String) -> bool:
	var m := m_in.duplicate(true)
	var cost := _move_cost(m)
	if stamina < cost * 0.4:
		return false
	stamina = maxf(stamina - cost, 0.0)
	if stance == "crouch":
		m["ground_hit"] = true
	_cur_move = m
	_move_id = String(m.get("id", ""))
	_attack_kind = String(m.get("anim", "punch_r"))
	_pending_kind = String(m.get("level", "mid"))
	_pending_damage = float(m.get("dmg", def.attack_damage))
	if surge_active() and not bool(m.get("astra", false)):
		_pending_damage *= 1.15
	_pending_range = float(m.get("range", def.attack_range))
	_startup = float(m.get("startup", 0.1))
	_active_f = float(m.get("active", 0.08))
	_recovery = float(m.get("recovery", 0.25))
	_attack_dur = _startup + _active_f + _recovery
	_attack_t = 0.0
	_attack_started = false
	_attack_hit_done = false
	_attack_id += 1
	_hit_ids[_attack_id] = false
	_queued_move = {}
	_queued_string_id = ""
	_set_state(State.ATTACK)
	move_started.emit(self, _move_id)
	attacked.emit(self, _attack_kind)
	input_logged.emit(def.display_name + ": " + String(m.get("notation", _move_id)))
	if bool(m.get("vanish", false)):
		_do_vanish()
	if String(m.get("projectile", "")) != "" or bool(m.get("throw", false)) or bool(m.get("shock", false)):
		AudioMan.shoot() if String(m.get("projectile", "")) != "" else AudioMan.slash()
	else:
		AudioMan.slash()
	return true

func _meta_for_move() -> Dictionary:
	return {"level": String(_cur_move.get("level", "mid")),
		"launcher": bool(_cur_move.get("launcher", false)),
		"knockdown": bool(_cur_move.get("knockdown", false)),
		"groundbounce": bool(_cur_move.get("groundbounce", false)),
		"wallbounce": bool(_cur_move.get("wallbounce", false)),
		"counter_mul": float(_cur_move.get("counter_mul", 1.3)),
		"hitstun": float(_cur_move.get("hitstun", 0.34)),
		"blockstun": float(_cur_move.get("blockstun", 0.2)),
		"pushback": float(_cur_move.get("pushback", 3.0)),
		"ground_hit": bool(_cur_move.get("ground_hit", false)),
		"move_id": _move_id}

func _update_attack(delta: float) -> void:
	if _cur_move.is_empty():
		return
	if is_on_floor() and not bool(_cur_move.get("throw", false)):
		velocity.x = 0; velocity.z = 0
	elif bool(_cur_move.get("throw", false)) and _attack_t < _startup:
		velocity.x = facing_dir().x * 1.6
		velocity.z = facing_dir().z * 1.6
	if _attack_t < _startup:
		return
	if not _attack_started:
		_attack_started = true
		_on_move_active_start()
		if state == State.ATTACK and not _attack_hit_done and _is_melee_move():
			_hitbox.monitoring = true
			var cy := 1.25
			if _pending_kind == "low":
				cy = 0.7
			_hitbox.global_position = global_position + facing_dir() * (_pending_range * 0.55) + Vector3(0, cy, 0)
			_hitbox_mesh.visible = show_hitboxes
	if _is_melee_move() and not _attack_hit_done and _attack_t < _startup + _active_f:
		_resolve_strike(false)
	if _attack_t >= _startup + _active_f:
		_hitbox.monitoring = false
		_hitbox_mesh.visible = false
	if _attack_t >= _attack_dur:
		_finish_attack()

func _is_melee_move() -> bool:
	if _cur_move.is_empty():
		return false
	if bool(_cur_move.get("throw", false)) or bool(_cur_move.get("shock", false)):
		return false
	if String(_cur_move.get("projectile", "")) != "":
		return false
	if bool(_cur_move.get("astra", false)) or bool(_cur_move.get("surge_burst", false)):
		return false
	return true

func _attack_input() -> void:
	# string recognition from presses recorded during this attack
	if _string_seq.size() >= 2 and _move_id != _queued_string_id:
		var matched := _match_string()
		if not matched.is_empty() and String(matched.get("id", "")) != _move_id:
			_queued_move = matched
			_queued_string_id = String(matched.get("id", ""))
	# string cancel: landed hit -> next string step cancels recovery tail
	if not _queued_move.is_empty() and _attack_hit_done and _attack_t >= _startup + _active_f * 0.8:
		var q := _queued_move
		_queued_move = {}
		_start_move(q, _current_stance())

func _match_string() -> Dictionary:
	for ln in [3, 2]:
		if _string_seq.size() >= ln:
			var part: Array = _string_seq.slice(_string_seq.size() - ln)
			var key := ""
			for b in part:
				key += (">" if key != "" else "") + str(b)
			if STRING_MAP.has(key):
				return MoveDatabase.find_move(String(def.char_id), String(STRING_MAP[key]))
	return {}

func _finish_attack() -> void:
	_hitbox.monitoring = false if is_instance_valid(_hitbox) else null
	_hitbox_mesh.visible = false if is_instance_valid(_hitbox_mesh) else null
	if not _queued_move.is_empty():
		var q := _queued_move
		_queued_move = {}
		if _start_move(q, _current_stance()):
			return
	for btn in [1, 2, 3, 4]:
		if _buffered_btn(btn):
			_consume_key(String(BTN_KEYS[btn]))
			_string_seq = [btn]
			if start_move_by_button(btn, _current_dir(), _current_stance()):
				return
			_string_seq.clear()
	_string_seq.clear()
	_cur_move = {}
	_move_id = ""
	_set_state(State.AIR if not is_on_floor() else State.IDLE)

func _on_move_active_start() -> void:
	var m := _cur_move
	if bool(m.get("astra", false)):
		_astra_effect()
		_attack_hit_done = true
		return
	if bool(m.get("surge_burst", false)):
		_surge_burst_effect(m)
		_attack_hit_done = true
		return
	if bool(m.get("throw", false)):
		_resolve_throw(m)
		_attack_hit_done = true
		return
	if bool(m.get("shock", false)):
		_shockwave(_pending_range + 0.9, _pending_damage, "low" if _pending_kind == "low" else "mid")
		_attack_hit_done = true
		return
	var proj := String(m.get("projectile", ""))
	if proj != "":
		_fire_projectile_move(proj)
		_attack_hit_done = true
		return

func _resolve_strike(is_grapple: bool = false) -> void:
	if _attack_hit_done or opponent == null or not is_instance_valid(opponent) or opponent._defeated:
		return
	var dist := global_position.distance_to(opponent.global_position)
	var to_opp := opponent.global_position - global_position
	to_opp.y = 0
	var ang_ok := true
	if to_opp.length() > 0.1:
		ang_ok = facing_dir().dot(to_opp.normalized()) > 0.25
	if dist <= _pending_range + 0.55 and ang_ok:
		if _pending_kind == "high" and opponent.is_crouching:
			return ## highs whiff crouchers
		_attack_hit_done = true
		_hit_ids[_attack_id] = true
		opponent.take_hit(_pending_damage, _move_id, facing_dir(), self, is_grapple, _meta_for_move())
		_combo_step = mini(_combo_step + 1, 3)

func _on_hitbox_area(area: Area3D) -> void:
	if not _attack_started or _attack_hit_done or opponent == null:
		return
	var p = area.get_parent()
	if p == opponent:
		_resolve_strike(false)

func _break_pressed_for(btns: Array) -> bool:
	for b in btns:
		var key := String(BTN_KEYS.get(int(b), ""))
		if key == "":
			continue
		if _buffer.has(key) and _time - float(_buffer[key]) < 0.18:
			return true
		if _press_t.has(key) and _time - float(_press_t[key]) < 0.2:
			return true
		if _cmd_pressed(key):
			return true
	return false

func _resolve_throw(m: Dictionary) -> void:
	if opponent == null or not is_instance_valid(opponent) or opponent._defeated:
		return
	var dist := global_position.distance_to(opponent.global_position)
	var to_opp := opponent.global_position - global_position
	to_opp.y = 0
	var ang_ok := facing_dir().dot(to_opp.normalized()) > 0.2 if to_opp.length() > 0.1 else true
	if dist > _pending_range + 0.6 or not ang_ok or opponent.state == State.DOWNED:
		return
	if absf(global_position.y - opponent.global_position.y) > 1.2:
		return
	var break_btns: Array = m.get("break_btns", [1, 2])
	if opponent._break_pressed_for(break_btns):
		throw_resolved.emit(self, opponent, true)
		opponent._knockback = facing_dir() * 2.0
		spawn_particles(8, Color(0.85, 0.9, 1), opponent.global_position + Vector3(0, 1.2, 0))
		AudioMan.block()
		return
	var meta := _meta_for_move()
	meta["level"] = "throw"
	meta["knockdown"] = true ## a landed throw puts the foe on the ground
	opponent.take_hit(_pending_damage, "throw", facing_dir(), self, true, meta)
	throw_resolved.emit(self, opponent, false)
	spawn_particles(12, Color(1, 0.8, 0.35), opponent.global_position + Vector3(0, 1.1, 0))

# ---------------- damage / guard / hit reactions ----------------
func take_hit(raw: float, kind: String, from_dir: Vector3, attacker: Fighter, is_grapple: bool = false, meta: Dictionary = {}) -> bool:
	if _defeated or iframes > 0.0:
		return false
	var level := String(meta.get("level", ""))
	if level == "":
		if kind == "low" or kind == "sweep" or kind == "c1" or kind == "c3" or kind == "b3":
			level = "low"
		elif kind == "high" or kind == "1" or kind == "b1":
			level = "high"
		elif is_grapple or kind.begins_with("throw"):
			level = "throw"
		else:
			level = "mid"
	if state == State.DOWNED:
		if bool(meta.get("ground_hit", false)) or kind in ["c1", "c3", "c4"]:
			var gd := raw * 0.5 * (1.0 - def.defence)
			_downed_t = maxf(_downed_t, 0.7)
			spawn_particles(8, Color(1, 0.75, 0.3), global_position + Vector3(0, 0.5, 0))
			took_hit.emit(self, gd, false)
			_apply_damage(gd, attacker)
			return true
		return false ## grounded normals whiff a downed foe; use a crouching ground attack
	if level == "high" and is_crouching:
		return false ## highs whiff vs crouch
	# counter stance (Baali titan grip / Lakshmana guard): negate + punish, not vs throws
	if _counter_stance_t > 0.0 and attacker != null and is_instance_valid(attacker) and level != "throw":
		_counter_stance_t = 0.0
		spawn_particles(12, Color(1, 0.7, 0.2), global_position + Vector3(0, 1.3, 0))
		attacker.take_hit(raw * 0.8, "heavy", -from_dir, self)
		return true
	var g_stand := _guard_stand or state == State.BLOCK
	var g_crouch := _guard_crouch
	var blocked := false
	if level == "mid":
		blocked = g_stand or g_crouch
	elif level == "low":
		blocked = g_crouch
	elif level == "high":
		blocked = g_stand
	if level == "throw" or kind == "ult":
		blocked = false
	var parried := blocked and (_time - block_tap_t < 0.15)
	if parried:
		if attacker != null and is_instance_valid(attacker):
			attacker._enter_hitstun(0.45, -from_dir, 4.0)
		spawn_particles(10, Color(1, 0.85, 0.3), global_position + Vector3(0, 1.3, 0))
		AudioMan.block()
		took_hit.emit(self, 0.0, true)
		return true
	if blocked:
		var chip := raw * 0.1
		stamina = maxf(stamina - raw * 0.8, 0.0)
		spawn_particles(6, Color(0.8, 0.85, 1), global_position + Vector3(0, 1.3, 0))
		AudioMan.block()
		_knockback = from_dir * (float(meta.get("pushback", 3.0)) * 0.7) * (1.0 - def.knockback_resist)
		_blockstun_t = float(meta.get("blockstun", 0.2))
		_set_state(State.BLOCK)
		took_hit.emit(self, chip, true)
		_apply_damage(chip, attacker)
		if stamina <= 0.01 and not training_mode:
			spawn_particles(10, Color(1, 0.5, 0.3), global_position + Vector3(0, 1.3, 0))
			_enter_hitstun(0.5, from_dir, 5.0) ## guard crush
		return true
	var dmg := raw
	var is_counter := attacker != null and is_instance_valid(attacker) and state == State.ATTACK and _attack_t < _startup and level != "throw"
	if is_counter:
		dmg *= float(meta.get("counter_mul", 1.3))
		counter_hit.emit(attacker, self)
	dmg *= (1.0 - def.defence)
	if combo_taken > 0:
		dmg *= maxf(1.0 - 0.08 * float(combo_taken), 0.55)
	combo_taken += 1
	ult_meter = minf(ult_meter + dmg * 0.12, 100.0)
	if attacker != null and is_instance_valid(attacker):
		attacker.ult_meter = minf(attacker.ult_meter + dmg * 0.09, 100.0)
		attacker.combo_dealt += 1
		attacker.total_damage_dealt += dmg
		attacker.hits_landed += 1
		attacker._combo_window_t = 0.9
	var hitstun_d := float(meta.get("hitstun", 0.34)) if not meta.is_empty() else (0.5 if kind == "heavy" else 0.34)
	var push := float(meta.get("pushback", 3.0)) if not meta.is_empty() else 4.0
	var airborne := not is_on_floor()
	if bool(meta.get("knockdown", false)):
		_enter_downed(from_dir, push)
	elif bool(meta.get("launcher", false)) or (is_counter and bool(meta.get("launcher", false))):
		_enter_hitstun(hitstun_d + 0.12, from_dir, push)
		_vel_y = maxf(_vel_y, 7.5) if not airborne else maxf(_vel_y, 3.5)
	elif bool(meta.get("groundbounce", false)) and airborne and not _bounced:
		_bounced = true
		_enter_hitstun(maxf(hitstun_d, 0.4), from_dir, push)
		_vel_y = 5.5
	elif bool(meta.get("wallbounce", false)):
		_wall_pending = true
		_enter_hitstun(hitstun_d, from_dir, push + 3.0)
	else:
		_enter_hitstun(hitstun_d, from_dir, push)
		if airborne:
			_vel_y = maxf(_vel_y, 2.0) ## juggle sustain
	spawn_particles(10 if dmg < 18.0 else 18, Color(1, 0.75, 0.3), global_position + Vector3(0, 1.3, 0))
	AudioMan.hit()
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.25 if dmg < 18.0 else 0.5)
	if cam and cam.has_method("add_impact"):
		var impact := 0.15 if dmg < 18.0 else 0.3
		if is_counter:
			impact += 0.2
		if bool(meta.get("launcher", false)) or bool(meta.get("knockdown", false)):
			impact += 0.25
		cam.add_impact(minf(impact, 0.85), self)
	took_hit.emit(self, dmg, false)
	_apply_damage(dmg, attacker)
	return true

func _enter_hitstun(dur: float, from_dir: Vector3, push: float = 7.0) -> void:
	if _defeated:
		return
	_set_state(State.HITSTUN)
	_attack_dur = dur
	_attack_t = 0.0
	_hitbox.monitoring = false if is_instance_valid(_hitbox) else null
	_hitbox_mesh.visible = false if is_instance_valid(_hitbox_mesh) else null
	_cur_move = {}
	_move_id = ""
	_knockback = from_dir * (push * (1.0 - def.knockback_resist)) + Vector3(0, 0, 0)

func _enter_downed(from_dir: Vector3, push: float) -> void:
	_set_state(State.DOWNED)
	_downed_t = 1.15
	_bounced = false
	_hitbox.monitoring = false if is_instance_valid(_hitbox) else null
	_hitbox_mesh.visible = false if is_instance_valid(_hitbox_mesh) else null
	_cur_move = {}
	_move_id = ""
	_knockback = from_dir * (push * (1.0 - def.knockback_resist))
	if not is_on_floor():
		_vel_y = minf(_vel_y, -2.0)

func _apply_damage(dmg: float, attacker: Fighter) -> void:
	if training_mode:
		health = def.max_health
		health_changed.emit(self, health, def.max_health)
		return
	health = maxf(health - dmg, 0.0)
	health_changed.emit(self, health, def.max_health)
	if health <= 0.0 and not _defeated:
		_defeated = true
		_set_state(State.DEFEAT)
		_hitbox.monitoring = false if is_instance_valid(_hitbox) else null
		AudioMan.ko()
		defeated.emit(self)

func apply_projectile_damage(t: Fighter, dmg: float, kind: String, from_pos: Vector3) -> void:
	if t == null or not is_instance_valid(t):
		return
	var dir := (t.global_position - from_pos)
	dir.y = 0
	if dir.length() < 0.1:
		dir = facing_dir()
	else:
		dir = dir.normalized()
	t.take_hit(dmg, kind, dir, self, false, {"level": "mid", "hitstun": 0.4, "pushback": 4.0, "counter_mul": 1.2})

# ---------------- divine surge / burst / astra ----------------
func try_divine_surge() -> bool:
	if surge_active() or ult_meter < 40.0 or _defeated or state == State.DOWNED:
		return false
	ult_meter -= 40.0
	surge_t = 7.0
	_surge_burst_used = false
	if model:
		model.set_aura(true)
	surge_started.emit(self)
	spawn_particles(20, Color(1, 0.85, 0.3), global_position + Vector3(0, 1.3, 0))
	AudioMan.play("ult", 0.4)
	return true

func _try_surge_burst() -> bool:
	if not surge_active() or _surge_burst_used:
		return false
	_surge_burst_used = true
	return start_move_by_id("surge", "stand")

func try_ultimate() -> bool:
	if ult_meter < 100.0 or _defeated or state == State.DOWNED or state == State.ATTACK:
		return false
	if not start_move_by_id("astra", "stand"):
		return false
	ult_meter = 0.0
	AudioMan.ult()
	slow_motion_pulse(0.35, 0.8)
	if model:
		model.set_aura(true)
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.8)
	if cam and cam.has_method("add_impact"):
		cam.add_impact(0.6, self)
	spawn_particles(40, def.secondary_color, global_position + Vector3(0, 1.4, 0))
	get_tree().create_timer(0.9).timeout.connect(_hide_aura)
	return true

func _hide_aura() -> void:
	if model and not surge_active():
		model.set_aura(false)

func _astra_effect() -> void:
	attacked.emit(self, "ult")
	var big := def.attack_damage * 4.0
	match def.char_id:
		&"rama": _fire_volley(1, 0.0, "brahmastra", _pending_damage)
		&"lakshmana": _fire_volley(7, 0.08, "arrow", def.attack_damage * 1.4)
		&"hanuman": _leap_slam(true)
		&"sugriva": _dash_flurry(true)
		&"baali": _shockwave(4.0, big * 0.75, "mid")
		&"ravana": _fire_volley(10, 0.07, "maya", def.attack_damage * 1.5)
		&"meghnad": _meghnad_illusion(true); _fire_volley(5, 0.1, "arrow")
		&"kumbhakarna": _shockwave(5.0, big * 0.8, "mid")
		_:
			match def.archetype:
				"archer": _fire_volley(5, 0.09, "arrow", def.attack_damage * 1.6)
				"heavy", "gada": _shockwave(4.2, def.attack_damage * 2.6, "mid")
				"grappler": _dash_flurry(true)
				"illusion": _fire_volley(6, 0.08, "maya", def.attack_damage * 1.4)
				_: _dash_flurry(true)
	spawn_particles(30, def.secondary_color, global_position + Vector3(0, 1.4, 0))

func _surge_burst_effect(m: Dictionary) -> void:
	var style := MoveDatabase.style_of(def)
	var sig := String(style.get("surge", ""))
	match sig:
		"volley": _fire_volley(3, 0.12, "arrow", _pending_damage * 0.7)
		"piercing_volley": _fire_volley(5, 0.09, "arrow", _pending_damage * 0.6)
		"leap_slam": _leap_slam(true)
		"flurry": _dash_flurry(true)
		"titan_grip":
			_counter_stance_t = 1.2
			if opponent != null and is_instance_valid(opponent) and global_position.distance_to(opponent.global_position) < 2.6:
				opponent.take_hit(_pending_damage, "heavy", facing_dir(), self)
		"swordfall": _dash_flurry(true)
		"illusion_volley": _meghnad_illusion(true); _fire_volley(3, 0.1, "maya", _pending_damage * 0.6)
		"earthrend": _shockwave(4.2, _pending_damage, "mid")
		_:
			match def.archetype:
				"archer": _fire_volley(3, 0.12, "arrow", _pending_damage * 0.7)
				"heavy", "gada": _shockwave(3.6, _pending_damage, "mid")
				"illusion": _meghnad_illusion(true); _fire_volley(3, 0.1, "maya", _pending_damage * 0.6)
				_: _dash_flurry(true)
	spawn_particles(24, def.secondary_color, global_position + Vector3(0, 1.3, 0))

func _do_vanish() -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	invisible_t = 0.5
	spawn_particles(14, Color(0.7, 0.4, 1), global_position + Vector3(0, 1.2, 0))
	global_position = opponent.global_position - opponent.facing_dir() * 1.5 + Vector3(0, 0, 0)
	global_position.y = opponent.global_position.y
	_face_toward(opponent.global_position)
	iframes = maxf(iframes, 0.15)
	spawn_particles(14, Color(0.7, 0.4, 1), global_position + Vector3(0, 1.2, 0))

# ---------------- legacy hero helpers (used by move effects) ----------------
func cooldown_for(k: String) -> float:
	return 2.2 if k == "special" else 3.5

func _try_special() -> bool:
	return start_move_by_button(2, "f", "stand")

func _try_secondary() -> bool:
	return start_move_by_button(2, "b", "stand")

func attack_stats(kind: String) -> Dictionary:
	var m := def.attack_damage
	match kind:
		"light":
			var mult: float = [1.0, 0.9, 1.15, 1.5][mini(_combo_step, 3)]
			return {"dur": 0.32, "dmg": m * 0.75 * mult, "range": def.attack_range * 0.85, "cost": 4.0, "startup": 0.08}
		"heavy":
			return {"dur": 0.62, "dmg": m * 1.7, "range": def.attack_range, "cost": 12.0, "startup": 0.2}
		"high":
			return {"dur": 0.55, "dmg": m * 1.5, "range": def.attack_range * 1.05, "cost": 10.0, "startup": 0.16, "launcher": true}
		"low":
			return {"dur": 0.45, "dmg": m * 1.0, "range": def.attack_range * 0.9, "cost": 8.0, "startup": 0.14, "sweep": true}
		"grapple":
			return {"dur": 0.45, "dmg": m * 1.6, "range": 1.9, "cost": 16.0, "startup": 0.12}
	return {"dur": 0.4, "dmg": m, "range": def.attack_range, "cost": 6.0, "startup": 0.1}

func _fire_projectile_move(proj_kind: String) -> void:
	AudioMan.shoot()
	var p := Projectile.new()
	p.setup(self, opponent, _pending_damage, proj_kind, 30.0)
	if get_parent() != null:
		get_parent().add_child(p)
	p.global_position = global_position + facing_dir() * 1.2 + Vector3(0, 1.35, 0)
	p.direction = facing_dir()

func _fire_volley(count: int, gap: float, kind: String, dmg_override: float = -1.0) -> void:
	AudioMan.shoot()
	for i in count:
		var p := Projectile.new()
		var dmg := (def.attack_damage * 1.3 if kind == "charged" else def.attack_damage * 0.9) if dmg_override < 0.0 else dmg_override
		if kind == "brahmastra":
			dmg = def.attack_damage * 4.0
		p.setup(self, opponent, dmg, kind, 30.0 if kind != "brahmastra" else 20.0)
		if get_parent() != null:
			get_parent().add_child(p)
		p.global_position = global_position + facing_dir() * 1.2 + Vector3(0, 1.35, 0)
		p.direction = facing_dir()
		if i < count - 1:
			await get_tree().create_timer(gap).timeout

func _dash_flurry(big: bool = false) -> void:
	_dash_dir = facing_dir()
	_dash_t = 0.22
	iframes = maxf(iframes, 0.15)
	if opponent != null and is_instance_valid(opponent):
		var d := global_position.distance_to(opponent.global_position)
		if d < def.attack_range + 1.2:
			opponent.take_hit(def.attack_damage * (2.2 if big else 1.3), "heavy", facing_dir(), self)
	spawn_particles(8, Color(1, 0.8, 0.4), global_position + Vector3(0, 1, 0))

func _leap_slam(big: bool = false) -> void:
	_vel_y = 11.0
	_dash_dir = facing_dir()
	_dash_t = 0.38
	_set_state(State.AIR)
	call_delayed_slam(big)

func call_delayed_slam(big: bool) -> void:
	await get_tree().create_timer(0.38).timeout
	if _defeated or not is_inside_tree():
		return
	_shockwave(3.4 if not big else 4.6, def.attack_damage * (2.4 if big else 1.6), "mid")

func _shockwave(radius: float, dmg: float, level: String = "mid") -> void:
	spawn_particles(26, Color(0.95, 0.7, 0.35), global_position + Vector3(0, 0.25, 0))
	AudioMan.hit()
	if opponent != null and is_instance_valid(opponent):
		var d := global_position.distance_to(opponent.global_position)
		if d <= radius and absf(global_position.y - opponent.global_position.y) < 2.5:
			opponent.take_hit(dmg, "shock", facing_dir(), self, false, {"level": level, "hitstun": 0.45, "pushback": 5.0, "knockdown": level == "low"})
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.6)
	if cam and cam.has_method("add_impact"):
		cam.add_impact(0.35, opponent)

func _spear_lunge() -> void:
	_dash_dir = facing_dir()
	_dash_t = 0.2
	if opponent != null and is_instance_valid(opponent):
		if global_position.distance_to(opponent.global_position) < def.attack_range + 0.8:
			opponent.take_hit(def.attack_damage * 1.6, "heavy", facing_dir(), self)

func _meghnad_illusion(big: bool = false) -> void:
	invisible_t = 1.1 if not big else 1.8
	iframes = maxf(iframes, 0.6)
	var decoy := ProceduralModel.new()
	if get_parent() != null:
		get_parent().add_child(decoy)
	decoy.global_position = global_position + Vector3(1.5, 0, 0.8)
	decoy.build(def)
	decoy.rotation.y = rotation.y
	var tw := create_tween()
	tw.tween_property(decoy, "scale", Vector3.ONE * 0.05, 1.2)
	tw.tween_callback(decoy.queue_free)
	if opponent != null and is_instance_valid(opponent):
		var away := global_position - opponent.global_position
		away.y = 0
		if away.length() > 0.1:
			global_position += away.normalized() * 2.0
	spawn_particles(16, Color(0.7, 0.4, 1), global_position + Vector3(0, 1.2, 0))

func slow_motion_pulse(scale: float, dur: float) -> void:
	Engine.time_scale = scale
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0

func spawn_particles(count: int, color: Color, pos: Vector3) -> void:
	if get_parent() == null:
		return
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.9
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 70.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 5.0
	pm.gravity = Vector3(0, -6, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.1
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	p.draw_pass_1 = quad
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.5
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = m
	get_parent().add_child(p)
	p.global_position = pos
	p.emitting = true
	var t := get_tree().create_timer(0.9)
	t.timeout.connect(p.queue_free)

func _apply_gravity_and_move(delta: float) -> void:
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity.x = _dash_dir.x * 16.0
		velocity.z = _dash_dir.z * 16.0
	if not is_on_floor():
		var g := GRAVITY * (0.35 if state == State.HITSTUN else 1.0)
		_vel_y -= g * delta
		if state == State.HITSTUN:
			_vel_y = maxf(_vel_y, -3.0)
	else:
		if _vel_y < 0.0:
			_vel_y = 0.0
		if state == State.AIR:
			_set_state(State.IDLE)
			_air_used.clear()
			spawn_particles(5, Color(0.9, 0.8, 0.6), global_position + Vector3(0, 0.1, 0))
	velocity.y = _vel_y
	move_and_slide()

func _exploration_step(delta: float) -> void:
	if explorer == null:
		var sc = load("res://scripts/characters/explorer.gd")
		explorer = sc.new()
		add_child(explorer)
	explorer.step(self, _cur_input, delta)

func _animate_model(delta: float) -> void:
	if model == null:
		return
	var sname := "idle"
	match state:
		State.MOVE: sname = "move"
		State.BLOCK: sname = "block"
		State.CROUCH: sname = "block" if is_blocking else "crouch"
		State.HITSTUN: sname = "hit"
		State.DOWNED: sname = "downed"
		State.AIR: sname = "air"
		State.DEFEAT: sname = "defeat"
		State.VICTORY: sname = "victory"
		State.ATTACK:
			sname = "ult" if _move_id == "astra" else "attack"
		State.DODGE: sname = "move"
	var spd := Vector2(velocity.x, velocity.z).length()
	var at := clampf(_attack_t / maxf(_attack_dur, 0.01), 0.0, 1.0) if state == State.ATTACK else 0.0
	var akind := _attack_kind
	if not _cur_move.is_empty():
		akind = String(_cur_move.get("anim", _attack_kind))
		if String(_cur_move.get("projectile", "")) != "":
			akind = "shoot"
	if _glb_visual != null:
		_animate_glb(sname, akind, spd)
		return
	model.animate(delta, sname, spd, akind, at, _time)
	if invisible_t <= 0.0:
		model.visible = true

func mark_victory() -> void:
	if not _defeated:
		_set_state(State.VICTORY)

# ---------------- modular GLB visual (MPFB-generated models) ----------------
func _try_load_glb_visual() -> void:
	if def == null:
		return
	var base := "res://assets/models/characters/" + String(def.char_id)
	if not ResourceLoader.exists(base + ".glb"):
		return ## no generated model yet: procedural fallback stays visible
	var packed = load(base + ".glb") as PackedScene
	if packed == null:
		push_warning("GLB load failed, using procedural model: " + base + ".glb")
		return
	var inst = packed.instantiate()
	_glb_visual = Node3D.new()
	_glb_visual.name = "GlbVisual"
	add_child(_glb_visual)
	_glb_visual.add_child(inst)
	var yaw := 0.0
	if FileAccess.file_exists(base + ".json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
		if j is Dictionary:
			yaw = float(j.get("yaw_offset_rad", 0.0))
	_glb_visual.rotation.y = yaw
	model.visible = false
	_glb_anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	print("[GLB] ", def.char_id, " visual loaded; AnimationPlayer=", _glb_anim != null,
		" clips=", _glb_anim.get_animation_list() if _glb_anim else [])

func _animate_glb(sname: String, akind: String, spd: float) -> void:
	if _glb_anim == null:
		return
	var clip := ""
	match sname:
		"idle": clip = "idle"
		"move": clip = "dash" if state == State.DODGE else ("run" if spd > 4.5 else "walk")
		"block": clip = "guard"
		"crouch": clip = "crouch"
		"hit": clip = "hit"
		"air": clip = "air"
		"defeat": clip = "defeat"
		"victory": clip = "victory"
		"attack":
			if _move_id == "astra":
				clip = "ult"
			elif _move_id == "surge":
				clip = "surge"
			else:
				match akind:
					"punch_l": clip = "punch_l"
					"kick_l": clip = "kick_l"
					"kick_r", "low", "sweep": clip = "kick_r"
					"throw", "grapple": clip = "throw"
					_: clip = "punch_r"
	if clip == "" or not _glb_anim.has_animation(clip):
		return
	if _glb_clip != clip:
		_glb_clip = clip
		_glb_anim.play(clip)
	if state == State.ATTACK:
		var anim = _glb_anim.get_animation(clip)
		if anim != null and anim.length > 0.01:
			_glb_anim.speed_scale = clampf(anim.length / maxf(_attack_dur, 0.05), 0.5, 2.5)
	else:
		_glb_anim.speed_scale = 1.0
