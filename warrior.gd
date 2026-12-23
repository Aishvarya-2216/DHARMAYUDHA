extends Node3D
const MoveDB = preload("res://moves.gd")
var MOVES = {}
var moves = {}
var id = 0
var rig: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var bones = {}
var hp = 100
var meter = 0
var wins = 0
var face = 1
var target_yaw = PI / 2
var move = ""
var frame = 0
var stun = 0
var block = 0
var chain = 0
var vertical = 0.0
var guard = false
var low = false
var spent = false
var down = false
var buffer = ""
var ttl = 0
var escape = 0
var parry = 0
var parry_cooldown = 0
var walk = 0.0
var velocity = Vector2.ZERO
var last_x = 0
var dash_tap = 0
var dash = 0
var step_ticks = 0
var stood = 0
var was_low = false
var arrow: Node3D
var bow: Node3D
var strings = []
var sword: Node3D
var sword_source: Node3D
var sword_anchor: BoneAttachment3D
var sword_segment = []
var previous_strike = [Vector3.ZERO, Vector3.ZERO]
var clip_peaks = {}
var previous_pose = []
var transition_from = []
var neutral_pose = []
var reaction_clip = "Uploaded/Hit To Body"
var transition = 0.0
var pose_state = ""
var gait = 0.0
var cloth_t = 0.0
var reaction_t = 0
var foot_locks = {}
var trails = []
var bone_origins = {}


func setup(index):
	id = index
	moves = MoveDB.build(id)
	for key in moves:
		var m = moves[key]
		MOVES[key] = [
			m.clip,
			m.startup,
			m.active,
			m.recovery,
			0 if m.kind == "arrow" else 1,
			m.damage,
			m.height,
			m.stun
		]
	rig = (
		load(
			[
				"res://fighters/Rama_Kodanda_Arrow_Mobile.glb",
				"res://fighters/Ravana_TenHeads_Sword_Mobile.glb"
			][id]
		)
		. instantiate()
	)
	add_child(rig)
	anim = rig.find_children("*", "AnimationPlayer", true, false)[0]
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skeleton = rig.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		bones[skeleton.get_bone_name(i).trim_prefix("mixamorig_")] = i
	arrow = rig.find_child("Kodanda_Arrow_Visibility", true, false)
	bow = rig.find_child("Kodanda_Bow_Visibility", true, false)
	if arrow:
		for name in ["Upper", "Lower"]:
			strings.append(rig.find_child("Kodanda_String_" + name, true, false))
	sword = rig.find_child("Crystal_Sword_Prototype_Visibility", true, false)
	if sword:
		sword_source = sword
		sword = sword_source.duplicate()
		sword.name = "ChandrahasaVisual"
		sword.transform = Transform3D.IDENTITY
		sword_anchor = BoneAttachment3D.new()
		sword_anchor.bone_name = skeleton.get_bone_name(bones.RightHand)
		skeleton.add_child(sword_anchor)
		sword_anchor.add_child(sword)
		sword_source.hide()
	for clip in [
		"Fighting Idle",
		"Standing Walk Forward",
		"Standing Walk Back",
		"Crouch Idle",
		"Sword Ready Preview"
	]:
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	preload("res://tools/add_reactions.gd").install(anim, skeleton, id)
	anim.add_animation_library(
		"Uploaded", load("res://animations/" + ["rama", "ravana"][id] + "_uploaded.res")
	)
	anim.add_animation_library(
		"Mirrored", load("res://animations/" + ["rama", "ravana"][id] + "_mirrored.res")
	)
	moves["throw"].clip = "Dharma/Throw"
	MOVES["throw"][0] = "Dharma/Throw"
	calibrate()
	play("Fighting Idle", 0)
	for i in skeleton.get_bone_count():
		neutral_pose.append(skeleton.get_bone_pose(i))
	reset()


func data():
	return moves.get(move, moves.jab)


func bone(name):
	return skeleton.global_transform * skeleton.get_bone_global_pose(bones[name]).origin


func calibrate():
	# Locate the actual limb extension in every used source clip. Root translation
	# is removed before scoring, keeping the attack aligned with its logical body.
	for key in moves:
		var m = moves[key]
		var limb = m.limb
		if limb in ["arrow", "sword"]:
			continue
		var cache = m.clip + m.limb
		if clip_peaks.has(cache):
			continue
		var best = -INF
		var peak = 0.45
		anim.play(m.clip)
		for i in range(4, 26):
			var t = i / 30.0
			anim.seek(anim.current_animation_length * t, true)
			anim.advance(0)
			var p = bone(limb) - bone("Hips")
			# Imported actors face +Z before their wrapper turns toward the opponent.
			var score = p.z
			if score > best:
				best = score
				peak = t
		clip_peaks[cache] = peak


func reset():
	hp = 100
	meter = 0
	position = Vector3(-1.4 if id == 0 else 1.4, 0, 0)
	face = 1 - id * 2
	rotation.y = face * PI / 2
	target_yaw = rotation.y
	move = ""
	frame = 0
	stun = 0
	block = 0
	chain = 0
	vertical = 0.0
	guard = false
	low = false
	down = false
	spent = false
	ttl = 0
	escape = 0
	parry = 0
	parry_cooldown = 0
	walk = 0
	dash = 0
	dash_tap = 0
	velocity = Vector2.ZERO
	foot_locks.clear()
	pose_state = ""
	previous_pose.clear()
	reaction_t = 0
	pose()
	previous_strike = strike_segment()


func play(clip, progress = -1.0):
	# Uploaded skeletal-only clips have no weapon scale keys. Explicit visibility
	# prevents a drawn bow from leaking into a buffered punch or kick.
	if bow:
		var equipped = "Arrow" in clip or "Bow" in clip
		bow.visible = equipped
		arrow.visible = equipped
		for part in strings:
			part.visible = equipped
	if anim.current_animation != clip:
		anim.play(clip, 0)
	if progress >= 0:
		anim.seek(anim.current_animation_length * clampf(progress, 0, 0.999), true)
	anim.advance(1.0 / 60 if progress < 0 else 0)


func pose():
	skeleton.clear_bones_global_pose_override()
	rotation.y = lerp_angle(rotation.y, target_yaw, 0.18)
	rig.position = Vector3.ZERO
	var state = "idle"
	var clip = "Fighting Idle"
	var t = -1.0
	if stun > 0:
		state = "down" if down else "hit"
		clip = "Dharma/Thrown" if down else reaction_clip
		t = (
			clampf(0.25 + float(reaction_t - stun) / maxi(1, reaction_t) * 0.43, 0.25, 0.85)
			if down
			else lerpf(0.12, 0.68, 1.0 - float(stun) / maxi(1, reaction_t))
		)
	elif block > 0 or guard or parry > 0:
		state = "guard"
		clip = "Crouch Idle" if low else "Standing Block Start"
		t = 0.57
	elif move != "":
		var m = data()
		state = move
		clip = m.clip
		var peak = m.get(
			"clip_peak", clip_peaks.get(clip + m.limb, 0.53 if m.kind == "sword" else 0.94)
		)
		var start = m.get("clip_in", 0.0 if m.kind == "arrow" else maxf(0, peak - 0.28))
		var end = m.get("clip_out", 0.999 if m.kind == "arrow" else minf(0.999, peak + 0.32))
		var contact_start = maxf(start, peak - 0.045)
		var contact_end = minf(end, peak + 0.065)
		if frame <= m.startup:
			t = lerpf(start, contact_start, float(frame) / m.startup)
		elif frame < m.startup + m.active:
			t = lerpf(contact_start, contact_end, float(frame - m.startup) / m.active)
		else:
			t = lerpf(contact_end, end, float(frame - m.startup - m.active) / m.recovery)
	elif position.y > 0.1:
		state = "jump"
		clip = "Jumping"
		t = 0.46
	elif low:
		state = "crouch"
		clip = "Crouch Idle"
	elif velocity.length() > 0.008:
		state = "walk"
		clip = "Standing Walk Forward" if velocity.x * face >= 0 else "Standing Walk Back"
		gait += velocity.length() / 1.3
		t = fposmod(gait, 1.0)
	if state != pose_state:
		transition_from = previous_pose.duplicate()
		transition = 0
		pose_state = state
	transition = minf(1.0, transition + 0.23)
	play(clip, t)
	# Blend sampled bone poses across state boundaries, including attack recovery.
	if transition_from.size() == skeleton.get_bone_count() and transition < 1:
		for i in skeleton.get_bone_count():
			skeleton.set_bone_pose(
				i,
				transition_from[i].interpolate_with(
					skeleton.get_bone_pose(i), smoothstep(0, 1, transition)
				)
			)
	skeleton.force_update_all_bone_transforms()
	if move != "" and neutral_pose.size() == skeleton.get_bone_count():
		var recovery = float(frame - data().startup - data().active) / data().recovery
		var weight = smoothstep(0.55, 1.0, recovery)
		if weight > 0:
			for i in skeleton.get_bone_count():
				skeleton.set_bone_pose(
					i, skeleton.get_bone_pose(i).interpolate_with(neutral_pose[i], weight)
				)
			skeleton.force_update_all_bone_transforms()
	# Source clips include large unintentional root travel. Keep hip XZ aligned.
	var hip = bone("Hips") - global_position
	rig.position -= global_basis.inverse() * Vector3(hip.x, 0, hip.z)
	if (
		move != ""
		and data().height == "low"
		and "Hand" in data().limb
		and not data().get("authored_crouch", false)
	):
		var crouch_weight = minf(
			float(frame) / maxi(1, data().startup),
			1.0 - float(maxi(0, frame - data().startup - data().active)) / data().recovery
		)
		rig.position.y -= 0.43 * smoothstep(0, 1, crouch_weight)

	if stun > 0 and not down:
		var spine = bones.Spine1
		var rot = skeleton.get_bone_pose_rotation(spine)
		var recoil = sin(minf(1, float(stun) / maxi(1, reaction_t)) * PI / 2)
		skeleton.set_bone_pose_rotation(
			spine, rot * Quaternion(Vector3.RIGHT, (0.18 if not id else 0.10) * recoil)
		)
	# Analytic two-bone foot placement on the level fight surface. Locks are
	# released during travel and kicks, so foot pinning cannot stretch the leg.
	for side in ["Left", "Right"]:
		var foot = bone(side + "Foot")
		var grounded = position.y < 0.025 and foot.y < 0.23 and not down
		if grounded:
			var target = foot
			target.y = 0.115 if id == 0 else 0.15
			if velocity.length() < 0.005 and move == "":
				if foot_locks.has(side) and foot_locks[side].distance_to(target) > 0.12:
					foot_locks.erase(side)
				if not foot_locks.has(side):
					foot_locks[side] = target
				target = foot_locks[side]
			else:
				foot_locks.erase(side)
			solve_leg(side, target)
		else:
			foot_locks.erase(side)
	cloth_t += 1.0 / 60
	# Only tiny nonstructural spine settling, never weapon/skeleton scale changes.
	if move == "" and not stun:
		var idx = bones.Spine
		skeleton.set_bone_pose_rotation(
			idx,
			(
				skeleton.get_bone_pose_rotation(idx)
				* Quaternion(Vector3.FORWARD, sin(cloth_t * 2.7 + id) * 0.008)
			)
		)
	skeleton.force_update_all_bone_transforms()
	if arrow:
		arrow.visible = move != "" and data().kind == "arrow" and frame < data().startup
		for part in strings:
			part.visible = move != "" and data().kind == "arrow"
	if sword:
		sword_source.hide()
		sword.visible = move != "" and data().kind == "sword"
		if sword.visible:
			align_sword()
	previous_pose.clear()
	for i in skeleton.get_bone_count():
		previous_pose.append(skeleton.get_bone_pose(i))


func solve_leg(side, target, arm = false):
	var upper = bones[side + ("Arm" if arm else "UpLeg")]
	var knee = bones[side + ("ForeArm" if arm else "Leg")]
	var ankle = bones[side + ("Hand" if arm else "Foot")]
	var inverse = skeleton.global_transform.affine_inverse()
	var goal = inverse * target
	var a = skeleton.get_bone_global_pose(upper)
	var b = skeleton.get_bone_global_pose(knee)
	var c = skeleton.get_bone_global_pose(ankle)
	var l1 = a.origin.distance_to(b.origin)
	var l2 = b.origin.distance_to(c.origin)
	var delta = goal - a.origin
	var length = clampf(delta.length(), absf(l1 - l2) + 0.005, l1 + l2 - 0.005)
	var axis = delta.normalized()
	goal = a.origin + axis * length
	var bend = b.origin - a.origin - axis * (b.origin - a.origin).dot(axis)
	if bend.length() < 0.001:
		bend = Vector3.FORWARD
	bend = bend.normalized()
	var along = (l1 * l1 - l2 * l2 + length * length) / (2 * length)
	var new_knee = a.origin + axis * along + bend * sqrt(maxf(0, l1 * l1 - along * along))
	var qa = Quaternion((b.origin - a.origin).normalized(), (new_knee - a.origin).normalized())
	a.basis = Basis(qa) * a.basis
	skeleton.set_bone_global_pose_override(upper, a, 1, true)
	skeleton.force_update_all_bone_transforms()
	b = skeleton.get_bone_global_pose(knee)
	c = skeleton.get_bone_global_pose(ankle)
	var qb = Quaternion((c.origin - b.origin).normalized(), (goal - b.origin).normalized())
	b.basis = Basis(qb) * b.basis
	skeleton.set_bone_global_pose_override(knee, b, 1, true)
	skeleton.force_update_all_bone_transforms()


func align_sword():
	# Both the visible original mesh and collision segment use this transform.
	# A native bone attachment also follows the final rendered skeleton update.
	var hand = bone("RightHand")
	var left_lead = data().get("left_lead", false)
	var direction = (hand - bone("LeftHand")).normalized() * (-1 if left_lead else 1)
	if direction.length() < 0.1:
		direction = (hand - bone("RightForeArm")).normalized()
	var hand_basis = (
		(skeleton.global_basis * skeleton.get_bone_global_pose(bones.RightHand).basis)
		. orthonormalized()
	)
	var up = hand_basis.y
	if absf(direction.dot(up)) > 0.96:
		up = hand_basis.z
	var basis = Basis.looking_at(direction, up)
	var transform = Transform3D(basis.scaled(Vector3.ONE * 0.21), hand)
	transform.origin -= transform.basis * Vector3(0.15, 0, 3.24 if left_lead else 2.22)
	sword_anchor.on_skeleton_update()
	sword.global_transform = transform
	solve_leg("Left", transform * Vector3(0.15, 0, 2.22 if left_lead else 3.24), true)
	sword_anchor.on_skeleton_update()
	sword_segment = [transform * Vector3(0, 0, 1.1), transform * Vector3(0, 0, -2.9)]


func strike_segment():
	if move != "" and data().kind == "sword" and sword_segment.size() == 2:
		return sword_segment.duplicate()
	var limb = data().limb
	if limb in ["arrow", "sword"]:
		limb = "RightHand"
	var endpoint = bone(limb)
	var proximal = bone(limb.replace("Hand", "ForeArm").replace("Foot", "Leg"))
	# Only the distal third is active, matching fist, shin and foot contact.
	return [proximal.lerp(endpoint, 0.72), endpoint + (endpoint - proximal).normalized() * 0.07]


func hurtboxes():
	var boxes = []
	for row in [
		["Hips", "Spine2", 0.18, "torso"],
		["Neck", "Head", 0.14, "head"],
		["LeftUpLeg", "LeftLeg", 0.105, "leg"],
		["RightUpLeg", "RightLeg", 0.105, "leg"],
		["LeftLeg", "LeftFoot", 0.085, "leg"],
		["RightLeg", "RightFoot", 0.085, "leg"]
	]:
		boxes.append([bone(row[0]), bone(row[1]), row[2] * (1.14 if id else 1.0), row[3]])
	return boxes


func command(key, x, crouch):
	if key == "parry":
		if parry_cooldown == 0 and move == "" and stun == 0:
			parry = 7
			parry_cooldown = 30
		return
	if key == "":
		return
	if key == "throw":
		escape = 13
	if moves.has(key) and key not in ["jab", "cross", "kick", "round", "special"]:
		buffer = key
	elif key == "jump":
		buffer = key
	elif key == "special":
		buffer = "ultimate" if meter >= 100 else ("d+special" if crouch else "special")
	else:
		var prefix = ""
		if position.y > 0.1:
			prefix = "air+"
		elif down or stood > 0:
			prefix = "ws+"
		elif crouch:
			prefix = "d+"
		elif step_ticks > 0:
			prefix = "ss+"
		elif x * face > 0:
			prefix = "f+"
		elif x * face < 0:
			prefix = "b+"
		buffer = prefix + key
	ttl = 10


func tick(other, x, z, crouch, key):
	previous_strike = strike_segment()
	command(key, x, crouch)
	escape = maxi(0, escape - 1)
	parry = maxi(0, parry - 1)
	parry_cooldown = maxi(0, parry_cooldown - 1)
	ttl = maxi(0, ttl - 1)
	step_ticks = maxi(0, step_ticks - 1)
	stood = maxi(0, stood - 1)
	position.y = maxf(0, position.y + vertical)
	vertical = vertical - 0.007 if position.y > 0 else 0.0
	dash_tap = maxi(0, dash_tap - 1)
	if low and not crouch:
		stood = 10
	if z:
		step_ticks = 18
	if stun > 0 or block > 0:
		stun = maxi(0, stun - 1)
		block = maxi(0, block - 1)
		velocity *= 0.65
		if stun == 0 and down:
			down = false
			stood = 16
		return
	if move != "":
		frame += 1
		var m = data()
		if frame <= m.startup:
			position.x += face * m.travel / m.startup
		var cancel = (
			spent and frame >= m.startup + m.active and ttl > 0 and m.cancel and buffer != move
		)
		if frame < m.startup + m.active + m.recovery and not cancel:
			return
		move = ""
	face = 1 if other.position.x > position.x else -1
	target_yaw = atan2(other.position.x - position.x, other.position.z - position.z)
	low = crouch and position.y == 0
	guard = x * face < -0.5 and position.y == 0
	if ttl > 0:
		ttl = 0
		if buffer == "jump":
			if position.y == 0:
				vertical = 0.11
		elif moves.has(buffer):
			move = buffer
			frame = 0
			spent = false
			guard = false
			if move == "ultimate":
				meter = 0
			velocity = Vector2.ZERO
			return
	var tap = int(signf(x))
	if tap and not last_x:
		if dash_tap > 0 and tap == dash:
			step_ticks = 10
			dash_tap = 0
		else:
			dash = tap
			dash_tap = 13
	last_x = tap
	var speed = (0.038 if not id else 0.032) * (0.45 if low else 1.0)
	if step_ticks > 0 and z == 0 and tap == dash:
		speed *= 1.7
	velocity = velocity.move_toward(Vector2(x * speed, z * 0.047), 0.012)
	walk = x
	position.x += velocity.x
	position.z = clampf(position.z + velocity.y, -1.5, 1.5)


func active():
	return (
		move != ""
		and not spent
		and not stun
		and frame >= data().startup
		and frame < data().startup + data().active
	)


func defense_snapshot():
	return {
		"low": low,
		"air": position.y > 0.15,
		"escape": escape > 0,
		"guard": guard or block > 0,
		"parry": parry > 0,
		"counter": move != "" and frame < data().startup,
		"combo": stun > 0 or position.y > 0,
		"x": position.x
	}


func receive(attacker, attack, state = {}):
	if state.is_empty():
		state = defense_snapshot()
	var m = attacker.moves[attack]
	if m.height == "high" and state.low:
		return "MISS"
	if m.height in ["low", "grab"] and state.air:
		return "MISS"
	if m.height == "grab" and (state.low or state.escape):
		return "ESCAPE"
	if state.get("parry", false) and m.height in ["high", "mid"]:
		attacker.stun = maxi(attacker.stun, 14)
		attacker.reaction_t = attacker.stun
		attacker.move = ""
		meter = mini(100, meter + 12)
		return "PARRY"
	var direction = signf(state.x - attacker.position.x)
	if (
		state.guard
		and m.height != "grab"
		and (
			(m.height == "low" and state.low)
			or (m.height == "mid" and not state.low)
			or m.height == "high"
		)
	):
		block = m.blockstun
		position.x += direction * 0.06
		meter = mini(100, meter + 5)
		return "GUARD"
	attacker.chain = attacker.chain + 1 if state.combo else 1
	var damage = maxi(
		1,
		roundi(
			m.damage * (1.2 if state.counter else 1.0) * maxf(0.45, 1 - 0.12 * (attacker.chain - 1))
		)
	)
	hp = maxi(0, hp - damage)
	meter = mini(100, meter + damage * 2)
	if attack != "ultimate":
		attacker.meter = mini(100, attacker.meter + damage)
	stun = int(m.stun) + (6 if state.counter else 0)
	reaction_t = stun
	reaction_clip = (
		"Uploaded/Receiving An Uppercut"
		if m.knock == 1
		else ("Uploaded/Hit On Back Of Head" if id else "Uploaded/Hit To Body")
	)
	move = ""
	guard = false
	block = 0
	low = false
	down = m.knock == 2
	if m.knock == 1:
		vertical = 0.12
		stun = maxi(stun, 34)
	elif state.air:
		vertical = 0.052
	position.x += direction * (0.2 if m.knock else 0.06)
	if absf(position.x) >= 5.9 and m.damage >= 14:
		stun += 12
		return "WALL"
	return "COUNTER" if state.counter else "HIT"


func present(clip, progress):
	skeleton.clear_bones_global_pose_override()
	skeleton.force_update_all_bone_transforms()
	rig.position = Vector3.ZERO
	play(clip, progress)
	var hip = bone("Hips") - global_position
	rig.position -= global_basis.inverse() * Vector3(hip.x, 0, hip.z)
	if sword:
		sword_source.hide()
		sword.visible = "Sword" in clip
		if sword.visible:
			align_sword()
