class_name MoveDatabase
extends RefCounted
## MOVE LISTS (combat overhaul §3-4). Every fighter gets a full four-button
## move list generated from per-character style parameters:
##   stance variants (standing / crouching / airborne) x direction (n/f/b)
##   = 20 core moves + 6 button strings + 2 throws + surge burst + astra = 30.
## All entries are EXECUTABLE by Fighter's generic executor (frame data,
## height level, launcher/knockdown/bounce flags, projectile tags).
## The 8 priority heroes have signature parameter sets (fastest strings,
## projectile moves, vanish strike, shockwaves...) layered on the generator.

const HERO_STYLES := {
	"rama": {"startup_mul": 0.95, "dmg_mul": 1.0, "proj_f2": "arrow", "surge": "volley", "note": "Archery: f+2 looses a divine arrow; strings end in arrow volleys."},
	"lakshmana": {"startup_mul": 0.85, "dmg_mul": 0.95, "proj_f2": "arrow", "counter_mul": 1.35, "surge": "piercing_volley", "note": "Fastest hands in the roster; counterhits amplified."},
	"hanuman": {"startup_mul": 1.05, "dmg_mul": 1.25, "air_mul": 1.3, "anim2": "overhead", "surge": "leap_slam", "note": "Gada overheads; airborne moves hit hardest; meteor kicks bounce."},
	"sugriva": {"startup_mul": 0.92, "dmg_mul": 1.02, "string_mul": 1.15, "surge": "flurry", "note": "Blinding strings; chain finishers amplified."},
	"baali": {"startup_mul": 1.0, "dmg_mul": 1.3, "throw_mul": 1.45, "surge": "titan_grip", "note": "Heavy strikes and crushing throws."},
	"ravana": {"startup_mul": 1.0, "dmg_mul": 1.15, "proj_f2": "maya", "proj_b2": "maya", "surge": "swordfall", "note": "Sword combos backed by maya projectiles."},
	"meghnad": {"startup_mul": 0.95, "dmg_mul": 1.0, "proj_f2": "arrow", "vanish_b4": true, "surge": "illusion_volley", "note": "b+4 vanishes behind the foe; illusion volleys in surge."},
	"kumbhakarna": {"startup_mul": 1.25, "dmg_mul": 1.5, "shock_c3": true, "shock_f4": true, "surge": "earthrend", "note": "Slowest, hardest; sweeps become ground shockwaves."},
}

const ARCHETYPE_STYLES := {
	"archer": {"startup_mul": 1.0, "dmg_mul": 1.0, "proj_f2": "arrow", "anim2": "shoot"},
	"swordsman": {"startup_mul": 1.0, "dmg_mul": 1.05, "anim2": "weapon"},
	"gada": {"startup_mul": 1.12, "dmg_mul": 1.2, "anim2": "overhead"},
	"grappler": {"startup_mul": 1.0, "dmg_mul": 1.1, "throw_mul": 1.3},
	"illusion": {"startup_mul": 1.0, "dmg_mul": 0.95, "proj_b2": "maya", "anim2": "weapon"},
	"heavy": {"startup_mul": 1.2, "dmg_mul": 1.35, "shock_c3": true, "anim2": "overhead"},
	"agile": {"startup_mul": 0.9, "dmg_mul": 0.95},
	"spear": {"startup_mul": 1.05, "dmg_mul": 1.1, "range_mul": 1.2, "anim2": "weapon"},
}

static var _cache: Dictionary = {}

static func style_of(def: CharacterDef) -> Dictionary:
	var s: Dictionary = {"startup_mul": 1.0, "dmg_mul": 1.0, "range_mul": 1.0, "counter_mul": 1.0,
		"throw_mul": 1.0, "air_mul": 1.0, "string_mul": 1.0}
	var base: Dictionary = ARCHETYPE_STYLES.get(def.archetype, {})
	for k in base.keys():
		s[k] = base[k]
	var hero: Dictionary = HERO_STYLES.get(String(def.char_id), {})
	for k in hero.keys():
		s[k] = hero[k]
	return s

static func _m(id: String, name: String, btn, dir: String, notation: String, st: float, act: float, rec: float,
		dmg: float, rng: float, level: String, anim: String, extra: Dictionary = {}) -> Dictionary:
	var m := {"id": id, "name": name, "btn": btn, "dir": dir, "notation": notation,
		"startup": st, "active": act, "recovery": rec, "dmg": dmg, "range": rng,
		"level": level, "anim": anim, "launcher": false, "knockdown": false,
		"groundbounce": false, "wallbounce": false, "throw": false, "projectile": "",
		"hitstun": 0.34, "blockstun": 0.2, "pushback": 3.0, "counter_mul": 1.3, "chain_next": []}
	for k in extra.keys():
		m[k] = extra[k]
	return m

static func get_moves(char_id: String) -> Array:
	if _cache.has(char_id):
		return _cache[char_id]
	var def: CharacterDef = CharacterDatabase.get_def(char_id)
	if def == null:
		return []
	var st := style_of(def)
	var sm: float = float(st.get("startup_mul", 1.0))
	var dm: float = float(st.get("dmg_mul", 1.0))
	var rm: float = float(st.get("range_mul", 1.0))
	var base := def.attack_damage
	var rng := def.attack_range * rm
	var anim2 := String(st.get("anim2", "punch_r"))
	var moves: Array = []
	# ---- standing neutral (1/2/3/4) ----
	moves.append(_m("1", "Left Jab", 1, "n", "1 (U)", 0.09 * sm, 0.08, 0.2, base * 0.8 * dm, rng * 0.82, "high", "punch_l", {"chain_next": [2]}))
	moves.append(_m("2", "Right Cross", 2, "n", "2 (I)", 0.13 * sm, 0.09, 0.26, base * 1.0 * dm, rng * 0.88, "mid", anim2, {"chain_next": [4, 1]}))
	moves.append(_m("3", "Left Kick", 3, "n", "3 (J)", 0.16 * sm, 0.1, 0.3, base * 1.1 * dm, rng * 0.95, "mid", "kick_l", {"chain_next": [4]}))
	moves.append(_m("4", "Rising Right Kick", 4, "n", "4 (K)", 0.2 * sm, 0.11, 0.38, base * 1.25 * dm, rng * 0.95, "mid", "launcher", {"launcher": true, "hitstun": 0.42, "chain_next": [4]}))
	# ---- forward ----
	moves.append(_m("f1", "Forward Elbow", 1, "f", "f+1", 0.15 * sm, 0.09, 0.3, base * 1.1 * dm, rng * 0.9, "mid", "punch_l", {"pushback": 4.5}))
	moves.append(_m("f2", "Lunging Strike", 2, "f", "f+2", 0.2 * sm, 0.12, 0.42, base * 1.35 * dm, rng * 1.15, "mid", anim2, {"projectile": String(st.get("proj_f2", "")), "pushback": 5.0}))
	moves.append(_m("f3", "Front Kick", 3, "f", "f+3", 0.18 * sm, 0.1, 0.36, base * 1.3 * dm, rng * 1.05, "mid", "kick_r", {"wallbounce": true, "pushback": 5.0}))
	moves.append(_m("f4", "Rushing Kick", 4, "f", "f+4", 0.24 * sm, 0.12, 0.45, base * 1.6 * dm, rng * 1.1, "mid", "kick_r", {"launcher": true, "hitstun": 0.45, "shock": bool(st.get("shock_f4", false))}))
	# ---- backward ----
	moves.append(_m("b1", "Counter Jab", 1, "b", "b+1", 0.11 * sm, 0.08, 0.24, base * 0.9 * dm, rng * 0.85, "high", "punch_l", {"counter_mul": 1.6 * float(st.get("counter_mul", 1.0))}))
	moves.append(_m("b2", "Backfist", 2, "b", "b+2", 0.17 * sm, 0.1, 0.34, base * 1.3 * dm, rng * 0.9, "high", anim2, {"projectile": String(st.get("proj_b2", "")), "counter_mul": 1.3 * float(st.get("counter_mul", 1.0))}))
	moves.append(_m("b3", "Retreating Sweep", 3, "b", "b+3", 0.2 * sm, 0.1, 0.4, base * 1.1 * dm, rng, "low", "sweep", {"knockdown": true}))
	moves.append(_m("b4", "Turning Kick", 4, "b", "b+4", 0.22 * sm, 0.11, 0.42, base * 1.5 * dm, rng * 1.05, "mid", "kick_r", {"launcher": true, "vanish": bool(st.get("vanish_b4", false))}))
	# ---- crouching ----
	moves.append(_m("c1", "Crouch Jab", 1, "c", "c+1", 0.1 * sm, 0.08, 0.22, base * 0.75 * dm, rng * 0.8, "low", "sweep"))
	moves.append(_m("c2", "Rising Uppercut", 2, "c", "c+2", 0.16 * sm, 0.1, 0.36, base * 1.2 * dm, rng * 0.85, "mid", "launcher", {"launcher": true, "hitstun": 0.45}))
	moves.append(_m("c3", "Leg Sweep", 3, "c", "c+3", 0.22 * sm, 0.1, 0.44, base * 1.2 * dm, rng, "low", "sweep", {"knockdown": true, "shock": bool(st.get("shock_c3", false))}))
	moves.append(_m("c4", "Heel Drop", 4, "c", "c+4", 0.2 * sm, 0.11, 0.4, base * 1.4 * dm, rng * 0.92, "mid", "kick_l", {"groundbounce": true, "hitstun": 0.4}))
	# ---- airborne ----
	var am: float = float(st.get("air_mul", 1.0))
	moves.append(_m("a1", "Air Dive Punch", 1, "air", "air+1", 0.09 * sm, 0.12, 0.2, base * 1.0 * dm * am, rng * 0.85, "mid", "punch_l"))
	moves.append(_m("a2", "Air Uppercut", 2, "air", "air+2", 0.11 * sm, 0.12, 0.22, base * 1.1 * dm * am, rng * 0.85, "mid", "launcher"))
	moves.append(_m("a3", "Air Kick", 3, "air", "air+3", 0.13 * sm, 0.12, 0.24, base * 1.2 * dm * am, rng * 0.95, "mid", "kick_r"))
	moves.append(_m("a4", "Meteor Kick", 4, "air", "air+4", 0.16 * sm, 0.13, 0.3, base * 1.5 * dm * am, rng * 0.95, "mid", "kick_r", {"groundbounce": true, "hitstun": 0.42}))
	# ---- strings (button chains) ----
	var stm: float = float(st.get("string_mul", 1.0))
	moves.append(_m("s12", "Jab-Cross", "1>2", "str", "1,2", 0.1 * sm, 0.09, 0.26, base * 1.05 * dm * stm, rng * 0.9, "mid", anim2, {"chain_next": [4]}))
	moves.append(_m("s124", "Jab-Cross-Kick", "2>4", "str", "1,2,4", 0.16 * sm, 0.1, 0.4, base * 1.45 * dm * stm, rng, "mid", "kick_r", {"knockdown": true, "pushback": 5.0}))
	moves.append(_m("s24", "Cross-Rising Kick", "2>4b", "str", "2,4", 0.17 * sm, 0.1, 0.38, base * 1.35 * dm * stm, rng * 0.95, "mid", "launcher", {"launcher": true}))
	moves.append(_m("s34", "Kick-Kick", "3>4", "str", "3,4", 0.17 * sm, 0.1, 0.38, base * 1.4 * dm * stm, rng, "mid", "kick_r", {"wallbounce": true}))
	moves.append(_m("s44", "Twin Rising Kicks", "4>4", "str", "4,4", 0.15 * sm, 0.11, 0.4, base * 1.4 * dm * stm, rng * 0.95, "mid", "launcher", {"launcher": true, "groundbounce": true}))
	moves.append(_m("s21", "Cross-Jab Beat", "2>1", "str", "2,1", 0.1 * sm, 0.08, 0.28, base * 1.1 * dm * stm, rng * 0.9, "high", "punch_l", {"chain_next": [2]}))
	# ---- throws ----
	var tm: float = float(st.get("throw_mul", 1.0))
	moves.append(_m("t13", "Throw (1+3)", "1+3", "n", "1+3 (U+J)", 0.09, 0.1, 0.4, base * 1.4 * dm * tm, 1.9, "throw", "throw", {"throw": true, "break_btns": [1, 2], "hitstun": 0.5}))
	moves.append(_m("t24", "Throw (2+4)", "2+4", "n", "2+4 (I+K)", 0.09, 0.1, 0.4, base * 1.4 * dm * tm, 1.9, "throw", "throw", {"throw": true, "break_btns": [3, 4], "hitstun": 0.5}))
	# ---- divine ----
	moves.append(_m("surge", "Divine Burst", "surge", "n", "1+2 in Surge* (I+J)", 0.16 * sm, 0.12, 0.45, base * 1.8 * dm, rng * 1.2, "mid", "special", {"surge_burst": true}))
	moves.append(_m("astra", String(def.ultimate_name), "astra", "n", "L (full meter)", 0.25, 0.15, 0.6, base * 4.0 * dm, rng * 2.2, "mid", "ult", {"astra": true}))
	_cache[char_id] = moves
	return moves

static func count_for(char_id: String) -> int:
	return get_moves(char_id).size()

static func find_move(char_id: String, move_id: String) -> Dictionary:
	for m in get_moves(char_id):
		if String(m["id"]) == move_id:
			return m
	return {}

static func select_move(char_id: String, btn: int, dir: String, stance: String) -> Dictionary:
	# stance: "stand" | "crouch" | "air"; dir: "n" | "f" | "b"
	for m in get_moves(char_id):
		if int(m["btn"]) != btn:
			continue
		var d := String(m["dir"])
		if stance == "air" and d == "air":
			return m
		if stance == "crouch" and d == "c":
			return m
		if stance == "stand" and d == dir:
			return m
	return {}

static func frame_data(m: Dictionary) -> Dictionary:
	if m.is_empty():
		return {}
	return {"startup_f": int(round(float(m["startup"]) * 60.0)),
		"active_f": int(round(float(m["active"]) * 60.0)),
		"recovery_f": int(round(float(m["recovery"]) * 60.0)),
		"total_f": int(round((float(m["startup"]) + float(m["active"]) + float(m["recovery"])) * 60.0)),
		"on_hit_f": int(round((float(m["hitstun"]) - float(m["recovery"])) * 60.0)),
		"on_block_f": int(round((float(m["blockstun"]) - float(m["recovery"])) * 60.0))}

static func frame_data_text(m: Dictionary) -> String:
	var fd := frame_data(m)
	if fd.is_empty():
		return ""
	return "%s · start %df · active %df · rec %df · on-hit %+df · on-block %+df · dmg %d · %s" % [
		String(m.get("notation", "")), int(fd["startup_f"]), int(fd["active_f"]), int(fd["recovery_f"]),
		int(fd["on_hit_f"]), int(fd["on_block_f"]), int(round(float(m.get("dmg", 0.0)))), String(m.get("level", ""))]
