class_name AIController
extends Node
## CPU brain (Section 6). Decision tick scaled by difficulty:
## Easy..Divine alter reaction time, block/parry/dodge probability, aggression,
## combo execution and projectile avoidance. Strategies by def.ai_style:
## archer keeps range & fires, grappler rushes & throws, heavy trades blows,
## agile sidesteps/counters, illusion teleports, balanced mixes.
## Evaluates distance, both healths, stamina, cooldowns, incoming attack state.

var fighter: Fighter
var difficulty: int = 2
var style: String = "balanced"
var tick_t: float = 0.0
var _plan: Dictionary = {}
var _side_pref: float = 1.0
var passive: bool = false ## training dummy passive

func setup(p_fighter: Fighter, diff: int, p_passive: bool = false) -> void:
	fighter = p_fighter
	difficulty = clampi(diff, 0, 4)
	style = fighter.def.ai_style if fighter.def else "balanced"
	passive = p_passive
	tick_t = randf_range(0.0, 0.2)

func _params() -> Dictionary:
	# reaction, aggression(0..1), block_p, dodge_p, combo_p, projectile_dodge_p
	match difficulty:
		0: return {"react": 0.55, "aggro": 0.35, "block": 0.25, "dodge": 0.15, "combo": 0.2, "pdodge": 0.1}
		1: return {"react": 0.35, "aggro": 0.5, "block": 0.45, "dodge": 0.3, "combo": 0.45, "pdodge": 0.3}
		2: return {"react": 0.22, "aggro": 0.65, "block": 0.6, "dodge": 0.45, "combo": 0.65, "pdodge": 0.5}
		3: return {"react": 0.13, "aggro": 0.8, "block": 0.78, "dodge": 0.62, "combo": 0.85, "pdodge": 0.7}
		_: return {"react": 0.07, "aggro": 0.95, "block": 0.9, "dodge": 0.8, "combo": 0.97, "pdodge": 0.9}

func _physics_process(delta: float) -> void:
	if fighter == null or fighter.def == null or not is_instance_valid(fighter):
		return
	if fighter.control_mode not in ["ai", "ally_ai", "training_dummy"]:
		return
	if fighter._defeated:
		fighter.set_wishlist(InputManager.empty())
		return
	tick_t -= delta
	var par: Dictionary = _params()
	# continuous defensive reactions (block incoming) run faster than plan ticks
	if _threatens(fighter) and not passive:
		var w := InputManager.empty()
		w["fwd"] = -0.4
		if randf() < float(par["block"]):
			w["block"] = true
		if randf() < float(par["dodge"]) * 0.4:
			w["dodge"] = true
			w["side"] = _side_pref
		elif randf() < float(par["pdodge"]) * 0.3:
			w["side"] = _side_pref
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
	if o.state == Fighter.State.ATTACK and f.state in [Fighter.State.IDLE, Fighter.State.MOVE]:
		var d := f.global_position.distance_to(o.global_position)
		return d < o.def.attack_range + 1.6
	return false

func _decide(par: Dictionary) -> Dictionary:
	var w := InputManager.empty()
	var f := fighter
	var o = f.opponent
	if passive:
		w["fwd"] = 0.0
		return w
	if o == null or not is_instance_valid(o):
		return w
	var dist := f.global_position.distance_to(o.global_position)
	var my_hp: float = f.health / maxf(f.def.max_health, 1.0)
	var foe_hp: float = o.health / maxf(o.def.max_health, 1.0)
	var stam_ok := f.stamina > 25.0
	var ult_ready := f.ult_meter >= 100.0
	if randf() < 0.06:
		_side_pref = -_side_pref

	var want_range := 2.6
	match style:
		"archer": want_range = 7.0
		"grappler": want_range = 1.5
		"heavy": want_range = 2.2
		"agile": want_range = 3.0
		"illusion": want_range = 5.0
		_: want_range = 3.0

	# movement toward/away preferred band
	if dist > want_range + 0.7:
		w["fwd"] = 1.0
	elif dist < want_range - 0.9:
		w["fwd"] = -1.0
	else:
		w["fwd"] = 0.0
	if style == "agile" and randf() < 0.3:
		w["side"] = _side_pref
		if randf() < float(par["dodge"]) * 0.5:
			w["dodge"] = true

	# low-health desperation / leads play safer
	var defensive: bool = my_hp < 0.3 and foe_hp > my_hp
	if defensive and randf() < float(par["block"]):
		w["block"] = true
		w["fwd"] = -0.5
		return w

	# ultimate when opponent is mid-range and vulnerable, or foe low HP
	if ult_ready and stam_ok:
		if dist < 11.0 and (o.state in [Fighter.State.HITSTUN, Fighter.State.IDLE] or foe_hp < 0.35):
			if randf() < 0.85:
				w["ult"] = true
				return w
	# special/projectile play for archers & illusionists
	if stam_ok and float(f._cooldowns.get("special", 0.0)) <= 0.0:
		if style in ["archer", "illusion"]:
			if dist > 3.2 and randf() < float(par["aggro"]) * 0.7:
				w["special"] = true
				return w
		elif dist < 3.4 and randf() < float(par["aggro"]) * 0.25:
			w["special"] = true
			return w
	# grapple at point blank
	if style == "grappler" and dist < 1.8 and stam_ok and randf() < 0.6:
		w["heavy"] = true
		return w
	# attack in range
	var reach := f.def.attack_range + 0.4
	if dist <= reach and stam_ok and f.state in [Fighter.State.IDLE, Fighter.State.MOVE]:
		var roll := randf()
		if roll < float(par["aggro"]):
			# combo chains: light xN then heavy finisher at higher difficulties
			if o.state == Fighter.State.HITSTUN and randf() < float(par["combo"]):
				w["light"] = true
			elif randf() < 0.62:
				w["light"] = true
			elif randf() < 0.5:
				w["heavy"] = true
			else:
				w["fwd"] = -1.0
				w["light"] = randf() < 0.5 ## low sweep / high launcher via back-input
				if not w["light"]:
					w["heavy"] = true
			return w
	# approach when out of range
	if dist > reach:
		w["fwd"] = 1.0
		if style == "archer" and dist < 9.0 and randf() < 0.3 and stam_ok:
			w["special"] = true
	# stamina recovery: back off briefly
	if f.stamina < 15.0:
		w["fwd"] = -1.0
		w["block"] = randf() < 0.5
	return w
