extends Node3D
# clip, startup, active, recovery, reach, damage, height, stun
const MOVES = {
	"jab": ["Lead Jab", 8, 4, 10, 1.19, 6, "high", 20],
	"cross": ["Cross Punch", 11, 4, 14, 1.34, 10, "mid", 19],
	"hook": ["Hook", 14, 5, 13, 1.26, 13, "high", 18],
	"kick": ["Mma Kick", 14, 5, 15, 1.61, 12, "mid", 18],
	"round": ["Roundhouse Kick", 18, 6, 19, 1.82, 16, "high", 21],
	"sweep": ["Leg Sweep", 17, 6, 20, 1.66, 12, "low", 29],
	"launch": ["Surprise Uppercut", 15, 5, 18, 1.3, 12, "mid", 30],
	"throw": ["Livershot Knockdown", 11, 3, 25, 1.15, 19, "grab", 35],
	"Agneyastra": ["Standing Draw Arrow", 28, 1, 16, 0, 14, "mid", 19],
	"Varunastra": ["Standing Draw Arrow", 32, 1, 19, 0, 10, "low", 31],
	"Brahmastra": ["Standing Draw Arrow", 46, 1, 21, 0, 42, "mid", 43],
	"Chandrahasa": ["Great Sword Casting", 23, 6, 24, 2.45, 20, "mid", 26],
	"Quake": ["Great Sword Casting", 29, 7, 27, 3.35, 16, "low", 34],
	"Nightfall": ["Great Sword Casting", 42, 9, 29, 5.0, 44, "mid", 48]
}
var id: int
var rig: Node3D
var anim: AnimationPlayer
var hp = 100
var meter = 0
var wins = 0
var face = 1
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
var walk = 0
var label = ""
var arrow: Node3D
var strings = []


func setup(index):
	id = index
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
	arrow = rig.find_child("Kodanda_Arrow_Visibility", true, false)
	if arrow:
		for part in ["Upper", "Lower"]:
			strings.append(rig.find_child("Kodanda_String_" + part, true, false))
	for clip in [
		"Fighting Idle",
		"Standing Walk Forward",
		"Standing Walk Back",
		"Crouch Idle",
		"Sword Ready Preview"
	]:
		if anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	reset()


func reset():
	hp = 100
	meter = 0
	position = Vector3(-1.65 if id == 0 else 1.65, 0, 0)
	face = 1 - id * 2
	frame = 0
	stun = 0
	block = 0
	chain = 0
	vertical = 0
	move = ""
	guard = false
	low = false
	down = false
	ttl = 0
	escape = 0
	walk = 0
	label = ""
	pose()


func play(clip, progress = -1.0):
	if anim.current_animation != clip or (progress < 0 and not anim.is_playing()):
		anim.play(clip, 0.045 if progress < 0 else 0.0)
	if progress >= 0:
		anim.seek(anim.current_animation_length * clampf(progress, 0, 0.999), true)
	anim.advance(1.0 / 60 if progress < 0 else 0.0)


func pose():
	rotation.y = face * PI / 2
	if arrow:
		arrow.visible = true
	for part in strings:
		part.visible = true
	if stun > 0:
		play(
			"Livershot Knockdown" if down else "Standing Block Start",
			0.32 if not down else 0.68 - stun * 0.01
		)
	elif guard or block > 0:
		play("Crouch Idle" if low else "Standing Block Start", 0.55)
	elif move != "":
		var m = MOVES[move]
		var strike = 0.99 if m[4] == 0 else (0.48 if m[0] == "Great Sword Casting" else 0.42)
		var progress = (
			strike * frame / m[1]
			if frame <= m[1]
			else strike + (1 - strike) * (frame - m[1]) / (m[2] + m[3])
		)
		play(m[0], progress)
		if arrow and m[4] == 0:
			arrow.visible = frame < m[1]
			if not arrow.visible:
				for part in strings:
					# Let the drawn string return toward the bow during recovery.
					var release = clampf(float(frame - m[1]) / 4, 0, 1)
					part.position.z += 0.27 * release
					part.scale.y *= 1.0 - 0.21 * release
	elif position.y > 0:
		play("Jumping", 0.45)
	elif low:
		play("Crouch Idle")
	elif walk:
		play("Standing Walk Forward" if walk == face else "Standing Walk Back")
	else:
		play("Fighting Idle")


func command(key, x, crouch):
	if key == "":
		return
	if key == "throw":
		escape = 12
	buffer = key
	if key == "cross" and x == face:
		buffer = "launch"
	if key == "jab" and x == face:
		buffer = "hook"
	if key in ["kick", "round"] and crouch:
		buffer = "sweep"
	if key == "special":
		buffer = (
			["Brahmastra", "Nightfall"][id]
			if meter >= 100
			else (["Varunastra", "Quake"][id] if crouch else ["Agneyastra", "Chandrahasa"][id])
		)
	ttl = 9


func tick(other, x, z, crouch, key):
	command(key, x, crouch)
	escape = maxi(0, escape - 1)
	ttl = maxi(0, ttl - 1)
	position.y = maxf(0, position.y + vertical)
	vertical = vertical - 0.008 if position.y > 0 else 0.0
	walk = 0
	if stun > 0 or block > 0:
		stun = maxi(0, stun - 1)
		block = maxi(0, block - 1)
		if stun == 0:
			down = false
		return
	if move != "":
		frame += 1
		var m = MOVES[move]
		var cancel = (
			spent
			and frame > m[1] + m[2]
			and ttl
			and move in ["jab", "cross", "launch", "hook"]
			and buffer != move
		)
		if frame < m[1] + m[2] + m[3] and not cancel:
			return
		move = ""
	face = 1 if other.position.x > position.x else -1
	low = crouch and position.y == 0
	guard = x == -face and position.y == 0
	if ttl:
		ttl = 0
		if buffer == "jump":
			if position.y == 0:
				vertical = 0.115
		else:
			move = buffer
			if MOVES[move][5] >= 40:
				meter = 0
			spent = false
			guard = false
			frame = 0
			return
	walk = x
	position.x += x * (0.061 if id == 0 else 0.052) * (0.42 if low else 1.0)
	position.z = clampf(position.z + z * 0.047, -0.87, 0.87)


func active():
	if move == "" or spent or stun:
		return false
	var m = MOVES[move]
	return frame >= m[1] and frame < m[1] + m[2]


func defense_snapshot():
	return {
		"low": low,
		"air": position.y > 0.15,
		"escape": escape > 0,
		"guard": guard or block > 0,
		"counter": move != "" and frame < MOVES[move][1],
		"combo": stun > 0 or position.y > 0,
		"x": position.x
	}


func receive(attacker, attack, state = {}):
	if state.is_empty():
		state = defense_snapshot()
	var m = MOVES[attack]
	var height = m[6]
	if height == "high" and state.low:
		return "MISS"
	if height in ["low", "grab"] and state.air:
		return "MISS"
	if height == "grab" and (state.low or state.escape):
		return "ESCAPE"
	var direction = signf(state.x - attacker.position.x)
	if (
		state.guard
		and height != "grab"
		and (
			(height == "low" and state.low)
			or (height == "mid" and not state.low)
			or height == "high"
		)
	):
		block = 9
		position.x += direction * 0.13
		meter = mini(100, meter + 7)
		return "GUARD"
	var counter = state.counter
	attacker.chain = attacker.chain + 1 if state.combo else 1
	var damage = maxi(
		1, roundi(m[5] * (1.25 if counter else 1.0) * maxf(0.5, 1.0 - 0.09 * (attacker.chain - 1)))
	)
	hp = maxi(0, hp - damage)
	meter = mini(100, meter + damage * 2)
	if m[5] < 40:
		attacker.meter = mini(100, attacker.meter + damage)
	stun = m[7] + (6 if counter else 0)
	move = ""
	guard = false
	low = false
	block = 0
	down = stun >= 29 and attack != "launch"
	if attack == "launch":
		vertical = 0.128
	elif position.y > 0:
		vertical = 0.066
	position.x += direction * (0.52 if damage >= 15 else 0.12)
	if abs(position.x) >= 5.9 and damage >= 12:
		stun += 12
		return "WALL"
	return "COUNTER" if counter else "HIT"
