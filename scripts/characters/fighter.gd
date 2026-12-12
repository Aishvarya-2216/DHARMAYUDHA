class_name Fighter
extends CharacterBody3D
## TEKKEN-STYLE FIGHTER (Sections 4-5). FSM: idle/move/attack/block/dodge/air/
## hitstun/defeat/victory. CharacterBody3D + gravity, opponent auto-facing,
## sidestep, buffered inputs, combo chains with damage scaling, hitbox/hurtbox
## Area3Ds (authoritative strike resolved at active frames, deduped per attack),
## projectiles, grapples, parry, i-frames, stamina, ultimates, slow-mo hooks.
## Control modes: player1 | player2 | ai | ally_ai | remote | none | training_dummy
## Exploration: when exploration_mode, an Explorer child drives movement.

signal health_changed(f: Fighter, current: float, maximum: float)
signal defeated(f: Fighter)
signal attacked(f: Fighter, kind: String)
signal took_hit(f: Fighter, dmg: float, blocked: bool)
signal input_logged(text: String)

enum State {IDLE, MOVE, ATTACK, BLOCK, DODGE, AIR, HITSTUN, DEFEAT, VICTORY}

var def: CharacterDef
var model: ProceduralModel
var explorer: Node = null ## ExplorationController child (story mode)
var opponent: Fighter = null
var control_mode: String = "none"
var health: float = 1000.0
var stamina: float = 100.0
var ult_meter: float = 0.0
var state: int = State.IDLE
var state_t: float = 0.0
var is_blocking: bool = false
var block_tap_t: float = -9.0 ## parry: block pressed within 0.15s before hit
var iframes: float = 0.0
var invisible_t: float = 0.0 ## Meghnad concealment
var combo_taken: int = 0
var combo_dealt: int = 0
var total_damage_dealt: float = 0.0
var hits_landed: int = 0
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
var _buffer: Dictionary = {} ## action -> time buffered
var _hitbox: Area3D
var _hurtbox: Area3D
var _hitbox_mesh: MeshInstance3D
var _hit_ids: Dictionary = {} ## attack_id -> true (single-hit guarantee)
var _time: float = 0.0
var _dash_dir: Vector3 = Vector3.ZERO
var _dash_t: float = 0.0
var _grounded_prev: bool = true
var _counter_stance_t: float = 0.0
var exploration_mode: bool = false
var combat_active: bool = true
var bounds_radius: float = 15.0
var training_mode: bool = false
var show_hitboxes: bool = false

const GRAVITY := 24.0
const BUFFER_TIME := 0.22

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
	# collision capsule
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.95, 0)
	add_child(col)
	# hurtbox (monitorable, layer 4)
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
	# hitbox (weapon arc in front)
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
	# procedural model
	model = ProceduralModel.new()
	add_child(model)
	model.build(def)
	_prev_input = InputManager.empty()
	_cur_input = InputManager.empty()
	_wishlist = InputManager.empty()
	_remote_input = InputManager.empty()
	health_changed.emit(self, health, def.max_health)

func set_opponent(o: Fighter) -> void:
	opponent = o

func set_wishlist(s: Dictionary) -> void:
	_wishlist = s

func set_remote_input(s: Dictionary) -> void:
	_remote_input = s

func is_defeated() -> bool:
	return _defeated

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
	_hurtbox.visible = true
	if model:
		model.root.rotation = Vector3.ZERO
		model.root.position = Vector3.ZERO
	_face_toward(face_pos)
	health_changed.emit(self, health, def.max_health)

func _face_toward(p: Vector3) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() > 0.05:
		rotation.y = atan2(-d.x, -d.z) ## model forward is +Z after -Z? fighter -Z is facing; align -Z to target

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
		model.visible = (int(_time * 10.0) % 2 == 0) ## concealment flicker (no modulate on Node3D)
	_counter_stance_t = maxf(_counter_stance_t - delta, 0.0)
	_combo_window_t = maxf(_combo_window_t - delta, 0.0)
	if _combo_window_t <= 0.0:
		_combo_step = 0
		combo_dealt = 0
	for k in _cooldowns.keys():
		_cooldowns[k] = maxf(float(_cooldowns[k]) - delta, 0.0)
	stamina = minf(stamina + delta * (14.0 if state != State.ATTACK else 5.0), def.max_stamina)
	ult_meter = minf(ult_meter + delta * 1.1, 100.0)

	_cur_input = _read_input()
	if state == State.DEFEAT or state == State.VICTORY:
		velocity = Vector3.ZERO
		_apply_gravity_and_move(delta)
		_animate_model(delta)
		return

	# input buffering: remember pressed actions briefly
	for a in ["light", "heavy", "special", "secondary", "ult", "jump", "dodge"]:
		if _pressed(a):
			_buffer[a] = _time
	for k in _buffer.keys():
		if _time - float(_buffer[k]) > BUFFER_TIME:
			_buffer.erase(k)

	if exploration_mode and not combat_active:
		_exploration_step(delta)
		_animate_model(delta)
		_prev_input = _cur_input.duplicate(true)
		return

	# opponent auto-facing (Tekken style) when grounded & not attacking/hit
	if opponent != null and is_instance_valid(opponent) and state in [State.IDLE, State.MOVE, State.BLOCK]:
		_face_toward(opponent.global_position)

	_handle_state(delta)
	_apply_gravity_and_move(delta)
	# clamp to arena
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > bounds_radius:
		var c := flat.normalized() * bounds_radius
		global_position.x = c.x
		global_position.z = c.y
	_animate_model(delta)
	_prev_input = _cur_input.duplicate(true)

func _read_input() -> Dictionary:
	match control_mode:
		"player1":
			return InputManager.p1()
		"player2":
			return InputManager.p2()
		"ai", "ally_ai", "training_dummy":
			return _wishlist.duplicate(true) if not _wishlist.is_empty() else InputManager.empty()
		"remote":
			return _remote_input.duplicate(true) if not _remote_input.is_empty() else InputManager.empty()
		_:
			return InputManager.empty()

func _pressed(a: String) -> bool:
	return bool(_cur_input.get(a, false)) and not bool(_prev_input.get(a, false))

func _buffered(a: String) -> bool:
	return _buffer.has(a)

func _consume_buffer(a: String) -> void:
	_buffer.erase(a)

func _handle_state(delta: float) -> void:
	match state:
		State.HITSTUN:
			if state_t > _attack_dur: ## reuse dur as stun length
				_set_state(State.IDLE)
				combo_taken = 0
		State.ATTACK:
			_attack_t += delta
			_update_attack()
			if _attack_t >= _attack_dur:
				_set_state(State.IDLE)
		State.DODGE:
			if state_t > 0.28:
				_set_state(State.IDLE)
		State.BLOCK:
			is_blocking = bool(_cur_input.get("block", false))
			if not is_blocking:
				_set_state(State.IDLE)
			elif _pressed("dodge"):
				_start_dodge()
		_:
			_idle_or_move(delta)

	if state in [State.IDLE, State.MOVE]:
		# block held (edge -> parry window)
		if _pressed("block"):
			block_tap_t = _time
			_set_state(State.BLOCK)
			is_blocking = true
			velocity.x = 0; velocity.z = 0
			return
		if bool(_cur_input.get("block", false)):
			_set_state(State.BLOCK)
			is_blocking = true
			return
		# actions (fresh presses or buffered during recovery)
		if _pressed("ult") or _buffered("ult"):
			if try_ultimate() and _pressed("ult"):
				_consume_buffer("ult")
				return
		if _pressed("dodge"):
			_start_dodge(); return
		if _pressed("jump") and is_on_floor():
			_vel_y = 9.5
			AudioMan.play("jump")
			_set_state(State.AIR)
			return
		if _pressed("special") or _buffered("special"):
			if _try_special():
				_consume_buffer("special"); return
		if _pressed("secondary") or _buffered("secondary"):
			if _try_secondary():
				_consume_buffer("secondary"); return
		if _pressed("heavy") or _buffered("heavy"):
			_consume_buffer("heavy")
			var kind := "heavy"
			if float(_cur_input.get("fwd", 0.0)) < -0.3:
				kind = "high"
			_start_attack(kind)
			return
		if _pressed("light") or _buffered("light"):
			_consume_buffer("light")
			var lk := "light"
			if float(_cur_input.get("fwd", 0.0)) < -0.3:
				lk = "low"
			_start_attack(lk)
			return

func _idle_or_move(delta: float) -> void:
	var fwd := float(_cur_input.get("fwd", 0.0))
	var side := float(_cur_input.get("side", 0.0))
	var sprint := bool(_cur_input.get("sprint", false)) and stamina > 5.0 and fwd > 0.3
	if sprint:
		stamina = maxf(stamina - delta * 12.0, 0.0)
	var speed := def.move_speed * (1.35 if sprint else 1.0)
	if stamina <= 1.0:
		speed *= 0.55
	var fdir := facing_dir()
	var rdir := fdir.cross(Vector3.UP).normalized()
	if rdir.length() < 0.1:
		rdir = Vector3.RIGHT
	var wish := (fdir * fwd + rdir * side)
	if wish.length() > 1.0:
		wish = wish.normalized()
	velocity.x = wish.x * speed + _knockback.x
	velocity.z = wish.z * speed + _knockback.z
	_knockback = _knockback.move_toward(Vector3.ZERO, delta * 30.0)
	var moving := wish.length() > 0.1 or _knockback.length() > 0.5
	_set_state(State.MOVE if moving else State.IDLE, true)
	if not is_on_floor():
		_vel_y -= GRAVITY * delta

func _set_state(s: int, keep_t: bool = false) -> void:
	if state != s:
		state = s
		if not keep_t:
			state_t = 0.0
		if s == State.ATTACK:
			model.set_aura(false) if model else null

func _start_dodge() -> void:
	if stamina < 12.0:
		return
	stamina -= 12.0
	var side := float(_cur_input.get("side", 0.0))
	if absf(side) < 0.1:
		side = 1.0 if randf() > 0.5 else -1.0
	var rdir := facing_dir().cross(Vector3.UP).normalized()
	if rdir.length() < 0.1:
		rdir = Vector3.RIGHT
	_dash_dir = rdir * signf(side)
	_dash_t = 0.28
	iframes = maxf(iframes, 0.3)
	_set_state(State.DODGE)
	spawn_particles(6, Color(1, 0.85, 0.4), global_position + Vector3(0, 0.4, 0))

func _start_attack(kind: String) -> void:
	# grapple: heavy at very close range
	if kind == "heavy" and opponent != null and is_instance_valid(opponent):
		var d := global_position.distance_to(opponent.global_position)
		if d < 1.7 and is_on_floor() and opponent.state != State.AIR:
			_start_attack_internal("grapple", 0.45, def.attack_damage * 1.6, 1.9, 18.0)
			return
	var stats := attack_stats(kind)
	_start_attack_internal(kind, stats["dur"], stats["dmg"], stats["range"], stats["cost"])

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

func _start_attack_internal(kind: String, dur: float, dmg: float, rng: float, cost: float) -> void:
	if stamina < cost * 0.4:
		return
	stamina = maxf(stamina - cost, 0.0)
	_attack_kind = kind
	_attack_t = 0.0
	_attack_dur = dur
	_attack_started = false
	_attack_hit_done = false
	_attack_id += 1
	_hit_ids[_attack_id] = false
	_pending_damage = dmg
	_pending_range = rng
	_pending_kind = kind
	_set_state(State.ATTACK)
	attacked.emit(self, kind)
	if kind == "light" or kind == "heavy" or kind == "grapple":
		AudioMan.slash()
	input_logged.emit(_log_name(kind))

var _pending_damage: float = 0.0
var _pending_range: float = 2.0
var _pending_kind: String = ""

func _log_name(kind: String) -> String:
	return def.display_name + ": " + kind + ("" if _combo_step == 0 else " x%d" % (_combo_step + 1))

func _update_attack() -> void:
	var stats := attack_stats(_attack_kind) if _attack_kind in ["light", "heavy", "high", "low"] else {"startup": 0.12}
	var startup := float(stats.get("startup", 0.12)) if not _attack_kind in ["special", "ult", "grapple"] else (0.12 if _attack_kind == "grapple" else 0.15)
	if _attack_t < startup:
		velocity.x = 0; velocity.z = 0
		return
	if not _attack_started:
		_attack_started = true
		_hitbox.monitoring = true
		_hitbox.global_position = global_position + facing_dir() * (_pending_range * 0.55) + Vector3(0, 1.25, 0)
		_hitbox_mesh.visible = show_hitboxes
		if _pending_kind == "grapple":
			_resolve_strike(true)
		elif _attack_kind in ["special2_charge"]:
			pass
	if _attack_t >= startup + 0.14:
		_hitbox.monitoring = false
		_hitbox_mesh.visible = false

func _resolve_strike(is_grapple: bool = false) -> void:
	if _attack_hit_done or opponent == null or not is_instance_valid(opponent) or opponent._defeated:
		return
	_attack_hit_done = true
	_hit_ids[_attack_id] = true
	var dist := global_position.distance_to(opponent.global_position)
	var to_opp := (opponent.global_position - global_position)
	to_opp.y = 0
	var ang_ok := true
	if to_opp.length() > 0.1:
		ang_ok = facing_dir().dot(to_opp.normalized()) > 0.25
	if dist <= _pending_range + 0.5 and ang_ok:
		var kd := Vector3.ZERO
		if _pending_kind == "low":
			kd = Vector3(0, -1, 0)
		opponent.take_hit(_pending_damage, _pending_kind, facing_dir(), self, is_grapple)
		if _pending_kind == "light":
			_combo_step = mini(_combo_step + 1, 3)
			_combo_window_t = 0.9
		elif _pending_kind == "heavy":
			_combo_step = 0

func _on_hitbox_area(area: Area3D) -> void:
	if not _attack_started or _attack_hit_done or opponent == null:
		return
	var p = area.get_parent()
	if p == opponent:
		_resolve_strike(_pending_kind == "grapple")

## Called by Projectile and melee resolution. Returns damage actually dealt.
func take_hit(raw: float, kind: String, from_dir: Vector3, attacker: Fighter, is_grapple: bool = false) -> bool:
	if _defeated or iframes > 0.0:
		return false
	var parried := false
	var blocked := false
	if not is_grapple and kind != "ult":
		if _time - block_tap_t < 0.15 and is_blocking:
			parried = true
		elif is_blocking and state == State.BLOCK:
			blocked = true
	var dmg := raw
	# combo damage scaling on defender side: later hits in a juggle do less
	if combo_taken > 0:
		dmg *= maxf(1.0 - 0.08 * float(combo_taken), 0.55)
	if parried:
		dmg = 0.0
		if attacker != null and is_instance_valid(attacker):
			attacker._enter_hitstun(0.45, -from_dir)
		spawn_particles(10, Color(1, 0.85, 0.3), global_position + Vector3(0, 1.3, 0))
		AudioMan.block()
		took_hit.emit(self, 0.0, true)
		return true
	if blocked:
		dmg = raw * 0.1
		stamina = maxf(stamina - raw * 0.8, 0.0)
		spawn_particles(6, Color(0.8, 0.85, 1), global_position + Vector3(0, 1.3, 0))
		AudioMan.block()
		_knockback = from_dir * 3.0 * (1.0 - def.knockback_resist)
		took_hit.emit(self, dmg, true)
		_apply_damage(dmg, attacker)
		return true
	if _counter_stance_t > 0.0 and attacker != null:
		# Baali/Ravana-style counter stance: negate + punish
		spawn_particles(12, Color(1, 0.7, 0.2), global_position + Vector3(0, 1.3, 0))
		attacker.take_hit(raw * 0.8, "heavy", -from_dir, self)
		return true
	dmg *= (1.0 - def.defence)
	if kind == "low" and state == State.BLOCK:
		dmg *= 1.5 ## lows break guard stance pressure
	combo_taken += 1
	ult_meter = minf(ult_meter + dmg * 0.12, 100.0)
	if attacker != null and is_instance_valid(attacker):
		attacker.ult_meter = minf(attacker.ult_meter + dmg * 0.09, 100.0)
		attacker.combo_dealt += 1
		attacker.total_damage_dealt += dmg
		attacker.hits_landed += 1
		attacker._combo_window_t = 0.9
	_enter_hitstun(0.38 if kind != "heavy" else 0.55, from_dir)
	spawn_particles(10 if kind != "heavy" else 18, Color(1, 0.75, 0.3), global_position + Vector3(0, 1.3, 0))
	AudioMan.hit()
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.25 if kind != "heavy" else 0.5)
	took_hit.emit(self, dmg, false)
	_apply_damage(dmg, attacker)
	return true

func _enter_hitstun(dur: float, from_dir: Vector3) -> void:
	if _defeated:
		return
	_set_state(State.HITSTUN)
	_attack_dur = dur
	_attack_t = 0.0
	_hitbox.monitoring = false
	_hitbox_mesh.visible = false
	_knockback = from_dir * (7.0 * (1.0 - def.knockback_resist)) + Vector3(0, 2.0, 0)
	if _pending_kind == "high":
		_vel_y = 6.0

func _apply_damage(dmg: float, attacker: Fighter) -> void:
	if training_mode:
		health = def.max_health ## training dummy never dies mid-drill
		health_changed.emit(self, health, def.max_health)
		return
	health = maxf(health - dmg, 0.0)
	health_changed.emit(self, health, def.max_health)
	if health <= 0.0 and not _defeated:
		_defeated = true
		_set_state(State.DEFEAT)
		_hitbox.monitoring = false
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
	t.take_hit(dmg, kind, dir, self)

func _try_special() -> bool:
	if float(_cooldowns.get("special", 0.0)) > 0.0 or stamina < 18.0:
		return false
	stamina -= 18.0
	_cooldowns["special"] = cooldown_for("special")
	attacked.emit(self, "special")
	match def.char_id:
		&"rama":
			_fire_volley(3, 0.14, "arrow")
		&"lakshmana":
			_fire_volley(5, 0.09, "arrow")
		&"hanuman":
			_leap_slam()
		&"sugriva":
			_dash_flurry()
		&"baali":
			_counter_stance_t = 1.2
			spawn_particles(10, Color(1, 0.65, 0.2), global_position + Vector3(0, 1, 0))
		&"ravana":
			_fire_volley(3, 0.12, "maya")
		&"meghnad":
			_meghnad_illusion()
		&"kumbhakarna":
			_shockwave(3.2, def.attack_damage * 1.8)
		_:
			match def.archetype:
				"archer": _fire_volley(3, 0.12, "arrow")
				"grappler": _dash_flurry()
				"grappler2": _dash_flurry()
				"illusion": _meghnad_illusion()
				"heavy": _shockwave(3.0, def.attack_damage * 1.7)
				"gada": _leap_slam()
				"spear": _spear_lunge()
				"agile": _dash_flurry()
				_: _dash_flurry()
	_set_state(State.ATTACK)
	_attack_kind = "special"
	_attack_t = 0.0
	_attack_dur = 0.45
	return true

func _try_secondary() -> bool:
	if float(_cooldowns.get("secondary", 0.0)) > 0.0 or stamina < 14.0:
		return false
	stamina -= 14.0
	_cooldowns["secondary"] = cooldown_for("secondary")
	attacked.emit(self, "secondary")
	match def.char_id:
		&"rama":
			_fire_volley(1, 0.0, "charged") ## charged = heavy single arrow
		&"lakshmana":
			_counter_stance_t = 1.0
			spawn_particles(8, Color(0.8, 0.9, 1), global_position + Vector3(0, 1, 0))
		&"hanuman":
			_leap_slam()
		&"baali":
			_start_attack("grapple")
			return true
		&"ravana":
			_fire_volley(2, 0.1, "maya")
		&"meghnad":
			_fire_volley(2, 0.1, "arrow")
		&"kumbhakarna":
			_start_attack("grapple")
			return true
		_:
			match def.archetype:
				"archer": _fire_volley(1, 0.0, "charged")
				"grappler": _start_attack("grapple"); return true
				"heavy": _shockwave(2.6, def.attack_damage * 1.4)
				"illusion": _meghnad_illusion()
				_: _counter_stance_t = 1.0
	_set_state(State.ATTACK)
	_attack_kind = "special"
	_attack_t = 0.0
	_attack_dur = 0.4
	return true

func try_ultimate() -> bool:
	if ult_meter < 100.0 or _defeated:
		return false
	ult_meter = 0.0
	attacked.emit(self, "ult")
	AudioMan.ult()
	slow_motion_pulse(0.35, 0.8)
	if model:
		model.set_aura(true)
	_set_state(State.ATTACK)
	_attack_kind = "ult"
	_attack_t = 0.0
	_attack_dur = 0.9
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.8)
	spawn_particles(40, def.secondary_color, global_position + Vector3(0, 1.4, 0))
	match def.char_id:
		&"rama": _fire_volley(1, 0.0, "brahmastra", def.attack_damage * 4.0)
		&"lakshmana": _fire_volley(7, 0.08, "arrow", def.attack_damage * 1.4)
		&"hanuman": _leap_slam(true)
		&"sugriva": _dash_flurry(true)
		&"baali": _shockwave(4.0, def.attack_damage * 3.0)
		&"ravana": _fire_volley(10, 0.07, "maya", def.attack_damage * 1.5)
		&"meghnad": _meghnad_illusion(true); _fire_volley(5, 0.1, "arrow")
		&"kumbhakarna": _shockwave(5.0, def.attack_damage * 3.2)
		_:
			match def.archetype:
				"archer": _fire_volley(5, 0.09, "arrow", def.attack_damage * 1.6)
				"heavy", "gada": _shockwave(4.2, def.attack_damage * 2.6)
				"grappler": _dash_flurry(true)
				"illusion": _fire_volley(6, 0.08, "maya", def.attack_damage * 1.4)
				_: _dash_flurry(true)
	get_tree().create_timer(0.9).timeout.connect(_hide_aura)
	return true

func _hide_aura() -> void:
	if model:
		model.set_aura(false)

func cooldown_for(k: String) -> float:
	return 2.2 if k == "special" else 3.5

func _fire_volley(count: int, gap: float, kind: String, dmg_override: float = -1.0) -> void:
	AudioMan.shoot()
	for i in count:
		var p := Projectile.new()
		var dmg := (def.attack_damage * 1.3 if kind == "charged" else def.attack_damage * 0.9) if dmg_override < 0.0 else dmg_override
		if kind == "brahmastra":
			dmg = def.attack_damage * 4.0
		p.setup(self, opponent, dmg, kind, 30.0 if kind != "brahmastra" else 20.0)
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
	if _defeated:
		return
	_shockwave(3.4 if not big else 4.6, def.attack_damage * (2.4 if big else 1.6))

func _shockwave(radius: float, dmg: float) -> void:
	spawn_particles(26, Color(0.95, 0.7, 0.35), global_position + Vector3(0, 0.25, 0))
	AudioMan.hit()
	if opponent != null and is_instance_valid(opponent):
		var d := global_position.distance_to(opponent.global_position)
		if d <= radius and absf(global_position.y - opponent.global_position.y) < 2.5:
			opponent.take_hit(dmg, "heavy", facing_dir(), self)
	var cam = get_tree().get_first_node_in_group("combat_camera")
	if cam and cam.has_method("add_shake"):
		cam.add_shake(0.6)

func _spear_lunge() -> void:
	_dash_dir = facing_dir()
	_dash_t = 0.2
	if opponent != null and is_instance_valid(opponent):
		if global_position.distance_to(opponent.global_position) < def.attack_range + 0.8:
			opponent.take_hit(def.attack_damage * 1.6, "heavy", facing_dir(), self)

func _meghnad_illusion(big: bool = false) -> void:
	invisible_t = 1.1 if not big else 1.8
	iframes = maxf(iframes, 0.6)
	# decoy clone (visual only, fades via tween)
	var decoy := ProceduralModel.new()
	get_parent().add_child(decoy)
	decoy.global_position = global_position + Vector3(1.5, 0, 0.8)
	decoy.build(def)
	decoy.rotation.y = rotation.y
	var tw := create_tween()
	tw.tween_property(decoy, "scale", Vector3.ONE * 0.05, 1.2)
	tw.tween_callback(decoy.queue_free)
	# teleport to a side position (concealment reposition)
	if opponent != null and is_instance_valid(opponent):
		var away := global_position - opponent.global_position
		away.y = 0
		global_position += away.normalized() * 2.0 + Vector3(0, 0, 0)
	spawn_particles(16, Color(0.7, 0.4, 1), global_position + Vector3(0, 1.2, 0))

func slow_motion_pulse(scale: float, dur: float) -> void:
	Engine.time_scale = scale
	await get_tree().create_timer(dur, true, false, true).timeout
	Engine.time_scale = 1.0

func spawn_particles(count: int, color: Color, pos: Vector3) -> void:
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
		_vel_y -= GRAVITY * delta
	else:
		if _vel_y < 0.0:
			_vel_y = 0.0
		if state == State.AIR:
			_set_state(State.IDLE)
			spawn_particles(5, Color(0.9, 0.8, 0.6), global_position + Vector3(0, 0.1, 0))
	velocity.y = _vel_y
	move_and_slide()

func _exploration_step(delta: float) -> void:
	# Delegates locomotion to the Explorer child (story mode, Section 10).
	if explorer == null:
		var sc = load("res://scripts/characters/explorer.gd")
		explorer = sc.new()
		add_child(explorer)
	explorer.step(self, _cur_input, delta)
	# facing = movement heading handled inside explorer

func _animate_model(delta: float) -> void:
	if model == null:
		return
	var sname := "idle"
	match state:
		State.MOVE: sname = "move"
		State.BLOCK: sname = "block"
		State.HITSTUN: sname = "hit"
		State.AIR: sname = "air"
		State.DEFEAT: sname = "defeat"
		State.VICTORY: sname = "victory"
		State.ATTACK:
			sname = "ult" if _attack_kind == "ult" else "attack"
		State.DODGE: sname = "move"
	var spd := Vector2(velocity.x, velocity.z).length()
	var at := clampf(_attack_t / maxf(_attack_dur, 0.01), 0.0, 1.0) if state == State.ATTACK else 0.0
	var akind := _attack_kind
	if akind == "grapple":
		akind = "grapple"
	elif _pending_kind == "low":
		akind = "low"
	elif _attack_kind == "light":
		akind = "light"
	model.animate(delta, sname, spd, akind, at, _time)
	if invisible_t <= 0.0:
		model.visible = true

func mark_victory() -> void:
	if not _defeated:
		_set_state(State.VICTORY)
