class_name InputManager
extends RefCounted
## Builds a uniform input-state Dictionary consumed by Fighter:
## {fwd:-1..1, side:-1..1, sprint:bool, light,heavy,special,secondary,ult,
##  block,dodge,jump,switch, interact}
## Sources: P1 keyboard/gamepad0, P2 arrows+numpad/gamepad1, AI wishlist, LAN remote.
## Fighters compute *edges* (just-pressed) against their previous state, which
## also powers input buffering. Held movement comes from held keys/axes.

static func empty() -> Dictionary:
	return {"fwd": 0.0, "side": 0.0, "sprint": false, "light": false, "heavy": false,
		"special": false, "secondary": false, "ult": false, "block": false,
		"dodge": false, "jump": false, "switch": false, "interact": false}

static func p1() -> Dictionary:
	var s := empty()
	if Input.is_key_pressed(KEY_W): s["fwd"] += 1.0
	if Input.is_key_pressed(KEY_S): s["fwd"] -= 1.0
	if Input.is_key_pressed(KEY_A): s["side"] -= 1.0
	if Input.is_key_pressed(KEY_D): s["side"] += 1.0
	s["sprint"] = Input.is_key_pressed(KEY_SHIFT) and Input.is_key_pressed(KEY_W)
	var ax := Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)
	var ax2 := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
	if absf(ax) > 0.25: s["fwd"] = -ax
	if absf(ax2) > 0.25: s["side"] = ax2
	s["light"] = Input.is_action_pressed("p1_light")
	s["heavy"] = Input.is_action_pressed("p1_heavy")
	s["special"] = Input.is_action_pressed("p1_special")
	s["secondary"] = Input.is_action_pressed("p1_secondary")
	s["ult"] = Input.is_action_pressed("p1_ultimate")
	s["block"] = Input.is_action_pressed("p1_block")
	s["dodge"] = Input.is_action_pressed("p1_dodge")
	s["jump"] = Input.is_action_pressed("p1_jump")
	s["switch"] = Input.is_action_pressed("p1_switch")
	s["interact"] = Input.is_key_pressed(KEY_E) and _e_is_interact()
	# E doubles as secondary in duel; story mode reads interact separately via key F too.
	s["interact"] = Input.is_key_pressed(KEY_F)
	return s

static func _e_is_interact() -> bool:
	return false

static func p2() -> Dictionary:
	var s := empty()
	if Input.is_key_pressed(KEY_UP): s["fwd"] += 1.0
	if Input.is_key_pressed(KEY_DOWN): s["fwd"] -= 1.0
	if Input.is_key_pressed(KEY_LEFT): s["side"] -= 1.0
	if Input.is_key_pressed(KEY_RIGHT): s["side"] += 1.0
	s["sprint"] = Input.is_key_pressed(KEY_KP_4) and Input.is_key_pressed(KEY_UP)
	var ax := Input.get_joy_axis(1, JOY_AXIS_LEFT_Y)
	var ax2 := Input.get_joy_axis(1, JOY_AXIS_LEFT_X)
	if absf(ax) > 0.25: s["fwd"] = -ax
	if absf(ax2) > 0.25: s["side"] = ax2
	s["light"] = Input.is_action_pressed("p2_light")
	s["heavy"] = Input.is_action_pressed("p2_heavy")
	s["special"] = Input.is_action_pressed("p2_special")
	s["secondary"] = Input.is_action_pressed("p2_secondary")
	s["ult"] = Input.is_action_pressed("p2_ultimate")
	s["block"] = Input.is_action_pressed("p2_block")
	s["dodge"] = Input.is_action_pressed("p2_dodge")
	s["jump"] = Input.is_action_pressed("p2_jump")
	s["switch"] = Input.is_action_pressed("p2_switch")
	s["interact"] = Input.is_key_pressed(KEY_KP_ENTER)
	return s

static func pack(s: Dictionary) -> Array:
	return [float(s.get("fwd", 0.0)), float(s.get("side", 0.0)), bool(s.get("sprint", false)),
		bool(s.get("light", false)), bool(s.get("heavy", false)), bool(s.get("special", false)),
		bool(s.get("secondary", false)), bool(s.get("ult", false)), bool(s.get("block", false)),
		bool(s.get("dodge", false)), bool(s.get("jump", false))]

static func unpack(a: Array) -> Dictionary:
	var s := empty()
	if a.size() >= 11:
		s["fwd"] = float(a[0]); s["side"] = float(a[1]); s["sprint"] = bool(a[2])
		s["light"] = bool(a[3]); s["heavy"] = bool(a[4]); s["special"] = bool(a[5])
		s["secondary"] = bool(a[6]); s["ult"] = bool(a[7]); s["block"] = bool(a[8])
		s["dodge"] = bool(a[9]); s["jump"] = bool(a[10])
	return s
