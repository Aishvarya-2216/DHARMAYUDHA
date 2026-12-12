class_name AIController
extends Node
## CPU brain (combat overhaul). Emits opponent-relative cmd_* commands:
## cmd_fwd (+ toward opponent), cmd_crouch, cmd_side (sidestep pulse),
## cmd_jump, cmd_dash_fwd/back pulses, p1/p2/k3/k4 (U/I/J/K), astra (L).
## Difficulty scales reaction, aggression, directional guard quality,
## throw breaks, sidestep/jump reactions, combo/string execution.
## Dummy modes (training): 0 passive stand, 1 blocking practice
## (directional guard vs incoming level), 2 aggressive.

var fighter: Fighter
var difficulty: int = 2
var style: String = "balanced"
var tick_t: float = 0.0
var _plan: Dictionary = {}
var _side_pref: float = 1.0
var dummy_mode: int = 2
var passive: bool = false ## compat: true mirrors dummy_mode == 0

func setup(p_fighter: Fighter, diff: int, p_passive: bool = false) -> void:
	fighter = p_fighter
	difficulty = clampi(diff, 0, 4)
	style = fighter.def.ai_style if fighter.def else "balanced"
	passive = p_passive
	dummy_mode = 0 if p_passive else 2
	tick_t = randf_range(0.0, 0.2)

static func empty_cmd() -> Dictionary:
	return {"cmd_fwd": 0.0, "cmd_crouch": false, "cmd_side": 0.0, "cmd_jump": false,
		"cmd_dash_fwd": false, "cmd_dash_back": false,
		"p1": false, "p2": false, "k3": false, "k4": false, "astra": false}

func _params() -> Dictionary:
	# reaction, aggression(0..1), guard, sidestep, combo, break, jump_in
	match difficulty:
		0: return {"react": 0.55, "aggro": 0.35, "guard": 0.3, "side": 0.15, "combo": 0.2, "break": 0.1, "jump": 0.1}
		1: return {"react": 0.35, "aggro": 0.5, "guard": 0.5, "side": 0.3, "combo": 0.45, "break": 0.3, "jump": 0.25}
		2: return {"react": 0.22, "aggro": 0.65, "guard": 0.65, "side": 0.45, "combo": 0.65, "break": 0.5, "jump": 0.4}
		3: return {"react": 0.13, "aggro": 0.8, "guard": 0.8, "side": 0.62, "combo": 0.85, "break": 0.7, "jump": 0.55}
		_: return {"react": 0.07, "aggro": 0.95, "guard": 0.92, "side": 0.8, "combo": 0.97, "break": 0.9, "jump": 0.7}

func _physics_process(delta: float) -> void:
	if fighter == null or fighter.def == null or not is_instance_valid(fighter):
		return
	if fighter.control_mode not in ["ai", "ally_ai", "training_dummy"]:
		return
	if fighter._defeated:
		fighter.set_wishlist(empty_cmd())
		return
	tick_t -= delta
	var par: Dictionary = _params()
	# --- throw-break reaction (fast lane) ---
	if fighter.opponent != null and is_instance_valid(fighter.opponent):
		var o: Fighter = fighter.opponent
		if o.state == Fighter.State.ATTACK and bool(o._cur_move.get("throw", false)) and not fighter._defeated:
			if fighter.state != Fighter.State.DOWNED and randf() < float(par["break"]):
				var w := empty_cmd()
				var btns: Array = o._cur_move.get("break_btns", [1, 2])
				if btns.has(1):
					w["p1"] = true
				elif btns.has(3):
					w["k3"] = true
				fighter.set_wishlist(w)
				return
	# --- wake-up attack ---
	if fighter.state == Fighter.State.DOWNED:
		var w2 := empty_cmd()
		if randf() < float(par["combo"]) + 0.2:
			w2["p2"] = true
		fighter.set_wishlist(w2)
		return
	# --- defensive reaction lane: directional guard / sidestep vs incoming move ---
	if _threatens(fighter) and not (fighter.control_mode == "training_dummy" and dummy_mode == 0):
		var w := empty_cmd()
		var o2: Fighter = fighter.opponent
		var lvl := String(o2._cur_move.get("level", "mid")) if not o2._cur_move.is_empty() else "mid"
		var roll := randf()
		if roll < float(par["side"]) * 0.45:
			w["cmd_side"] = _side_pref
		elif randf() < float(par["guard"]):
			w["cmd_fwd"] = -1.0 ## hold back: guard (crouch-guard vs lows)
			if lvl == "low":
				w["cmd_crouch"] = true
		fighter.set_wishlist(w)
		return
	if tick_t > 0.0:
		return
	tick_t = float(par["react"]) * randf_range(0.7, 1.3)
	_plan = _decide(par)
	fighter.set_wishlist(_plan)

func _threatens(f: Fighter) -> bool:
	var o = f.opponent
	if o == null or not is_instance_valid(o):
		return false
	if o.state == Fighter.State.ATTACK and f.state in [Fighter.State.IDLE, Fighter.State.MOVE, Fighter.State.CROUCH, Fighter.State.BLOCK]:
		var d := f.global_position.distance_to(o.global_position)
		return d < o.def.attack_range + 1.6
	return false

func _decide(par: Dictionary) -> Dictionary:
	var w := empty_cmd()
	var f := fighter
	var o = f.opponent
	if f.control_mode == "training_dummy" and dummy_mode == 0:
		return w ## passive dummy: stand still
	if o == null or not is_instance_valid(o):
		return w
	var dist := f.global_position.distance_to(o.global_position)
	var my_hp: float = f.health / maxf(f.def.max_health, 1.0)
	var foe_hp: float = o.health / maxf(o.def.max_health, 1.0)
	var stam_ok := f.stamina > 25.0
	var ult_ready := f.ult_meter >= 100.0
	if randf() < 0.06:
		_side_pref = -_side_pref

	var want_range := 2.8
	match style:
		"archer": want_range = 7.0
		"grappler": want_range = 1.5
		"heavy": want_range = 2.2
		"agile": want_range = 3.0
		"illusion": want_range = 5.0
		_: want_range = 3.0

	if dist > want_range + 0.7:
		w["cmd_fwd"] = 1.0
	elif dist < want_range - 0.9:
		w["cmd_fwd"] = -1.0
	if style == "agile" and randf() < 0.3:
		w["cmd_side"] = _side_pref

	# low-health desperation: back-guard
	var defensive: bool = my_hp < 0.3 and foe_hp > my_hp
	if defensive and randf() < float(par["guard"]):
		w["cmd_fwd"] = -1.0
		return w

	# Final Astra (L) at full meter
	if ult_ready and f.state in [Fighter.State.IDLE, Fighter.State.MOVE, Fighter.State.CROUCH]:
		if dist < 11.0 and (o.state in [Fighter.State.HITSTUN, Fighter.State.IDLE] or foe_hp < 0.35):
			if randf() < 0.85:
				w["astra"] = true
				return w
	# Divine Surge (I+J) when meter allows and in fighting range
	if stam_ok and f.ult_meter >= 40.0 and dist <= f.def.attack_range + 1.5:
		if f.surge_active():
			if randf() < float(par["aggro"]) * 0.35:
				w["p2"] = true; w["k3"] = true ## Divine Burst chord
				return w
		elif randf() < float(par["aggro"]) * 0.18:
			w["p2"] = true; w["k3"] = true ## Surge chord
			return w

	var reach := f.def.attack_range + 0.4
	var can_act := f.state in [Fighter.State.IDLE, Fighter.State.MOVE, Fighter.State.CROUCH, Fighter.State.BLOCK]
	# downed opponent: crouch ground attack (low, hits downed)
	if o.state == Fighter.State.DOWNED and dist <= reach and stam_ok and can_act:
		if randf() < float(par["aggro"]):
			w["cmd_crouch"] = true
			w["k3"] = true
			return w
	# airborne opponent juggle / launcher
	if o.state == Fighter.State.AIR and dist <= reach + 0.6 and stam_ok and can_act:
		if randf() < float(par["aggro"]):
			w["k4"] = true ## rising kick launcher (U... K)
			return w
	# punish whiffed recovery
	if o.state == Fighter.State.ATTACK and o._attack_t > o._startup + o._active_f and dist <= reach and stam_ok:
		if randf() < float(par["combo"]):
			w["p1"] = true
			return w
	# throws at point blank (grapplers / heavy styles mostly)
	if dist < 1.9 and stam_ok and can_act and o.state != Fighter.State.AIR:
		var throw_chance := 0.55 if style in ["grappler"] else 0.22
		if randf() < throw_chance * float(par["aggro"]) + 0.1:
			if randf() < 0.5:
				w["p1"] = true; w["k3"] = true ## 1+3
			else:
				w["p2"] = true; w["k4"] = true ## 2+4
			return w
	# projectile/maya moves at range for archers & illusionists: f+2
	if stam_ok and can_act and style in ["archer", "illusion"]:
		if dist > 3.4 and dist < 11.0 and randf() < float(par["aggro"]) * 0.55:
			w["cmd_fwd"] = 1.0
			w["p2"] = true
			return w
	# jump-in (W+dir handled fighter-side via cmd_fwd + cmd_jump)
	if can_act and is_instance_valid(o) and dist > 3.0 and dist < 6.0 and stam_ok:
		if randf() < float(par["jump"]) * 0.3:
			w["cmd_fwd"] = 1.0
			w["cmd_jump"] = true
			return w
	# approach dash when far
	if dist > reach + 3.0:
		w["cmd_fwd"] = 1.0
		if randf() < float(par["aggro"]) * 0.4:
			w["cmd_dash_fwd"] = true
		return w
	# attack in range: buttons & directional moves
	if dist <= reach and stam_ok and can_act:
		var roll := randf()
		if roll < float(par["aggro"]):
			if o.state == Fighter.State.HITSTUN and randf() < float(par["combo"]):
				w["p2"] = true ## continue juggle/string
			elif randf() < 0.4:
				w["p1"] = true ## jab -> string starter
			elif randf() < 0.35:
				w["cmd_fwd"] = 1.0; w["k3"] = true ## f+3 wall bounce
			elif randf() < 0.45:
				w["k4"] = true ## launcher
			elif randf() < 0.5:
				w["cmd_crouch"] = true; w["k3"] = true ## low sweep
			else:
				w["cmd_fwd"] = -1.0; w["p1"] = true ## b+1 counter jab
			return w
		elif randf() < float(par["side"]) * 0.3:
			w["cmd_side"] = _side_pref
			return w
	# stamina recovery: back off (also guards)
	if f.stamina < 15.0:
		w["cmd_fwd"] = -1.0
	return w
