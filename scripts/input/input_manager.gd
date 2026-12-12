class_name InputManager
extends RefCounted
## UNIFIED PC KEYBOARD INPUT (combat overhaul §1-2, §8).
## Every human player — local vs CPU, LAN host, LAN guest — uses the IDENTICAL
## mapping on their own machine: WASD directions + U/I/J/K attacks + L astra.
## No numpad, no shared-keyboard 2P, no gamepads.
##
## Raw schema returned here is SCREEN-relative:
##   {sx:-1..1 (A/D + arrows), up:bool (W), down:bool (S),
##    p1,p2,k3,k4:bool (U/I/J/K or rebound preset), astra:bool (L)}
## Fighter translates sx into opponent-relative commands (auto side-reverse).
## Legacy story fields (fwd/side/sprint/jump/interact/switch) kept for the
## exploration controller, which has its own WASD+mouse scheme (§7).
## AI produces cmd_* command dicts instead (see Fighter._process_commands).

static func empty() -> Dictionary:
	return {"sx": 0.0, "up": false, "down": false,
		"p1": false, "p2": false, "k3": false, "k4": false, "astra": false,
		"fwd": 0.0, "side": 0.0, "sprint": false, "jump": false,
		"interact": false, "switch": false}

static func keyboard() -> Dictionary:
	var s := empty()
	# directions (WASD primary; arrows as travel-friendly alternates)
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): s["sx"] += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): s["sx"] -= 1.0
	s["up"] = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	s["down"] = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	# four-button attacks + astra (rebindable via Game bind presets)
	s["p1"] = Input.is_action_pressed("fight_p1")
	s["p2"] = Input.is_action_pressed("fight_p2")
	s["k3"] = Input.is_action_pressed("fight_k3")
	s["k4"] = Input.is_action_pressed("fight_k4")
	s["astra"] = Input.is_action_pressed("fight_astra")
	# story/exploration legacy fields
	if Input.is_key_pressed(KEY_W): s["fwd"] += 1.0
	if Input.is_key_pressed(KEY_S): s["fwd"] -= 1.0
	if Input.is_key_pressed(KEY_A): s["side"] -= 1.0
	if Input.is_key_pressed(KEY_D): s["side"] += 1.0
	s["sprint"] = Input.is_key_pressed(KEY_SHIFT)
	s["jump"] = Input.is_key_pressed(KEY_SPACE)
	s["interact"] = Input.is_key_pressed(KEY_F)
	s["switch"] = Input.is_key_pressed(KEY_TAB)
	return s

static func p1() -> Dictionary:
	return keyboard()

static func p2() -> Dictionary:
	# Identical mapping by design (§1): P2 identity is a network/CPU slot,
	# never a second local keyboard scheme.
	return keyboard()

static func pack(s: Dictionary) -> Array:
	return [float(s.get("sx", 0.0)), bool(s.get("up", false)), bool(s.get("down", false)),
		bool(s.get("p1", false)), bool(s.get("p2", false)), bool(s.get("k3", false)),
		bool(s.get("k4", false)), bool(s.get("astra", false))]

static func unpack(a: Array) -> Dictionary:
	var s := empty()
	if a.size() >= 8:
		s["sx"] = float(a[0]); s["up"] = bool(a[1]); s["down"] = bool(a[2])
		s["p1"] = bool(a[3]); s["p2"] = bool(a[4]); s["k3"] = bool(a[5])
		s["k4"] = bool(a[6]); s["astra"] = bool(a[7])
	return s
