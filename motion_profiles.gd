extends RefCounted


# Reviewed source windows prevent later strikes in a combination FBX from
# being displayed as part of a single-hit move. Frame data stays in moves.gd.
static func apply(id, moves):
	var original_limb = {
		"Lead Jab": "LeftHand",
		"Cross Punch": "RightHand",
		"Hook": "LeftHand",
		"Mma Kick": "RightFoot",
		"Roundhouse Kick": "RightFoot",
		"Leg Sweep": "RightFoot",
		"Meia Lua De Frente": "LeftFoot",
		"Martelo 2": "LeftFoot",
		"Surprise Uppercut": "RightHand"
	}
	for key in moves:
		var m = moves[key]
		if m.kind != "limb" or key == "throw":
			continue
		var desired = m.limb
		if key.ends_with("jab"):
			desired = "LeftHand"
		elif key.ends_with("cross"):
			desired = "RightHand"
		elif key.ends_with("kick"):
			desired = "LeftFoot"
		elif key.ends_with("round"):
			desired = "RightFoot"
		if original_limb.has(m.clip) and desired != original_limb[m.clip]:
			m.clip = "Mirrored/" + m.clip
		m.limb = desired
	var selected = {
		"kick": ["Kicking", "LeftFoot", .12, .292, .35],
		"round": ["Roundhouse Kick (2)", "RightFoot", .19, .433, .66],
		"d+jab": ["Body Jab Cross", "LeftHand", .08, .20, .285],
		"d+cross": ["Body Jab Cross (1)", "RightHand", .32, .442, .59]
	}
	if id == 1:
		selected.merge(
			{
				"b+cross": ["Great Sword Attack", "sword", .12, .44, .77],
				"ss+cross": ["Great Sword Slash", "sword", .31, .50, .68],
				"special": ["Great Sword Attack", "sword", .05, .44, .88],
				"d+special": ["Great Sword Slash", "sword", .10, .217, .33],
				"ultimate": ["Great Sword Slash", "sword", .29, .50, .78],
				"air+round": ["Drop Kick", "RightFoot", .24, .483, .65]
			},
			true
		)
	for key in selected:
		var row = selected[key]
		moves[key].clip = "Uploaded/" + row[0]
		moves[key].limb = row[1]
		moves[key].clip_in = row[2]
		moves[key].clip_peak = row[3]
		moves[key].clip_out = row[4]
		if row[0] == "Great Sword Attack" or (id == 1 and key == "d+special"):
			moves[key].left_lead = true
	# These body punches already crouch their hips. Keep their original low
	# guard rules, without adding the legacy artificial low-punch offset.
	for key in ["d+jab", "d+cross"]:
		moves[key].authored_crouch = true
	# The selected first sword slash is a body-level cut.
	if id == 1:
		moves["d+special"].height = "mid"
