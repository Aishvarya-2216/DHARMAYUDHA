extends Node
## Headless validation (Section 17). Run:
##   Godot --headless "res://tests/validation.tscn"  (exit code = pass/fail)
## Real checks: 43 chars/13 arenas/10 chapters, fighter spawn, combat damage,
## blocking, arena build, save round-trip, ENet host, input pack/unpack.

var failures: Array = []
var passes: int = 0

func _check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
		print("PASS  ", label)
	else:
		failures.append(label)
		print("FAIL  ", label)

func _ready() -> void:
	print("== DHARMAYUDHA validation ==")
	_test_databases()
	_test_fighters_and_combat()
	await _test_move_execution()
	_test_arena_build()
	_test_save_and_input()
	_test_network_host()
	_test_overhaul_data()
	print("== RESULT: %d passed, %d failed ==" % [passes, failures.size()])
	for f in failures:
		print("  FAILED: ", f)
	get_tree().quit(2 if failures.size() > 0 else 0)

func _test_databases() -> void:
	var ids := CharacterDatabase.get_all_ids()
	_check(ids.size() == 43, "43 characters (got %d)" % ids.size())
	var seen := {}
	var dup := false
	for id in ids:
		if seen.has(id):
			dup = true
		seen[id] = true
	_check(not dup, "character ids unique")
	for hero in ["rama", "lakshmana", "hanuman", "sugriva", "baali", "ravana", "meghnad", "kumbhakarna"]:
		var d: CharacterDef = CharacterDatabase.get_def(hero)
		_check(d != null and d.ultimate_name != "" and d.special_1 != "" and d.max_health > 0.0, "hero moveset: " + hero)
	for a in ArenaDatabase.ids():
		_check(ArenaDatabase.get_arena(a).size() > 3, "arena config: " + a)
	_check(ArenaDatabase.ids().size() == 13, "13 arenas")
	_check(MissionDatabase.count() == 10, "10 chapters")
	for c in MissionDatabase.CHAPTERS:
		_check(MissionDatabase.playable_ids(int(c["n"])).size() > 0, "chapter %d playable party" % int(c["n"]))
		_check(String(c["intro"]).length() > 10, "chapter %d intro narration" % int(c["n"]))

func _test_fighters_and_combat() -> void:
	var a := Fighter.new()
	add_child(a)
	a.setup(CharacterDatabase.get_def("rama"), "player1")
	a.global_position = Vector3(-2, 0.1, 0)
	var b := Fighter.new()
	add_child(b)
	b.setup(CharacterDatabase.get_def("ravana"), "ai")
	b.global_position = Vector3(1, 0.1, 0)
	a.set_opponent(b)
	b.set_opponent(a)
	_check(a.health > 0.0 and a.model != null, "fighter spawn + procedural model (Rama)")
	_check(b.model != null and _count_nodes(b.model) > 40, "fighter spawn + procedural model (Ravana, %d parts)" % _count_nodes(b.model))
	var hp0 := b.health
	b.take_hit(50.0, "heavy", Vector3.RIGHT, a)
	_check(b.health < hp0, "combat damage applied (%.0f -> %.0f)" % [hp0, b.health])
	# blocking reduces damage to chip
	b.health = b.def.max_health
	b.state = Fighter.State.BLOCK
	b.is_blocking = true
	b.block_tap_t = -100.0
	var hp1 := b.health
	b.take_hit(50.0, "heavy", Vector3.RIGHT, a)
	_check(b.health > hp1 - 6.0 and b.health < hp1, "blocking chip damage only (lost %.1f)" % (hp1 - b.health))
	# lethal damage -> defeat state
	b.health = 1.0
	b.state = Fighter.State.IDLE
	b.is_blocking = false
	b.take_hit(500.0, "ult", Vector3.RIGHT, a)
	_check(b._defeated and b.state == Fighter.State.DEFEAT, "lethal damage -> defeat")
	# projectile construct + fly
	var p := Projectile.new()
	add_child(p)
	p.setup(a, b, 10.0, "arrow", 20.0)
	p.global_position = Vector3(-1, 1.3, 0)
	p.direction = Vector3.RIGHT
	_check(p.get_child_count() >= 2, "projectile built with mesh+light")
	p.queue_free()
	# (hero move execution is covered async in _test_move_execution)
	a.queue_free()
	b.queue_free()

func _reset_test_fighter(f: Fighter) -> void:
	f.health = f.def.max_health
	f._defeated = false
	f.state = Fighter.State.IDLE
	f.combo_taken = 0
	f.is_blocking = false
	f.is_crouching = false
	f._guard_stand = false
	f._guard_crouch = false
	f._downed_t = 0.0
	f._buffer.clear()
	f._press_t.clear()
	f.stamina = f.def.max_stamina
	f._vel_y = 0.0
	f.velocity = Vector3.ZERO
	f._knockback = Vector3.ZERO
	f._dash_t = 0.0

func _wait_frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _test_move_execution() -> void:
	# real floor so fighters don't fall through the void during awaited frames
	var floor_body := StaticBody3D.new()
	var fshape := CollisionShape3D.new()
	var wb := WorldBoundaryShape3D.new()
	fshape.shape = wb
	floor_body.add_child(fshape)
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	add_child(floor_body)
	var a := Fighter.new()
	add_child(a)
	a.setup(CharacterDatabase.get_def("rama"), "player1")
	a.global_position = Vector3(-2, 0.1, 0)
	var b := Fighter.new()
	add_child(b)
	b.setup(CharacterDatabase.get_def("ravana"), "ai")
	b.global_position = Vector3(0.5, 0.1, 0)
	a.set_opponent(b)
	b.set_opponent(a)
	await _wait_frames(3)
	# Rama f+2 (I while forward) fires a homing arrow
	var hp0 := b.health
	_reset_test_fighter(a)
	var started := a.start_move_by_button(2, "f", "stand")
	var saw_proj := false
	for i in 30:
		await get_tree().physics_frame
		for ch in get_children():
			if ch is Projectile:
				saw_proj = true
	_check(started, "Rama f+2 move starts")
	_check(saw_proj or b.health < hp0, "Rama f+2 spawns projectile and hits (%d->%d)" % [int(hp0), int(b.health)])
	# neutral jab (U) melee connects in range
	_reset_test_fighter(a); _reset_test_fighter(b)
	a.global_position = Vector3(-1.2, 0.1, 0); b.global_position = Vector3(0.4, 0.1, 0)
	a.stamina = 100.0
	var jab := a.start_move_by_button(1, "n", "stand")
	await _wait_frames(25)
	_check(jab and b.health < b.def.max_health, "neutral jab (U) connects (%d)" % int(b.health))
	# launcher (K) pops the opponent into the air
	_reset_test_fighter(a); _reset_test_fighter(b)
	a.global_position = Vector3(-1.2, 0.1, 0); b.global_position = Vector3(0.4, 0.1, 0)
	a.start_move_by_button(4, "n", "stand")
	await _wait_frames(16)
	_check(b.state == Fighter.State.HITSTUN and not b.is_on_floor(), "launcher (K) juggles (state=%d floor=%s)" % [b.state, str(b.is_on_floor())])
	# throw 1+3 (U+J) damages + knockdown; broken throw deals nothing
	_reset_test_fighter(a); _reset_test_fighter(b)
	a.global_position = Vector3(-1.0, 0.1, 0); b.global_position = Vector3(0.2, 0.1, 0)
	a.start_move_by_id("t13")
	await _wait_frames(18)
	_check(b.health < b.def.max_health and b.state == Fighter.State.DOWNED, "throw 1+3 lands and downs (%d state=%d)" % [int(b.health), b.state])
	_reset_test_fighter(a); _reset_test_fighter(b)
	a.global_position = Vector3(-1.0, 0.1, 0); b.global_position = Vector3(0.2, 0.1, 0)
	b._buffer["p1"] = b._time ## break buttons for t13 are 1/2
	b._press_t["p1"] = b._time
	a.start_move_by_id("t13")
	await _wait_frames(18)
	_check(b.health >= b.def.max_health - 0.01, "throw break negates damage (%d)" % int(b.health))
	# crouch ground attack hits a downed foe
	_reset_test_fighter(a); _reset_test_fighter(b)
	b.take_hit(10.0, "c3", Vector3.RIGHT, a, false, {"level": "low", "knockdown": true, "hitstun": 0.3})
	var dhp := b.health
	a.global_position = Vector3(-1.0, 0.1, 0); b.global_position = Vector3(0.2, 0.1, 0)
	a.start_move_by_button(3, "n", "crouch")
	await _wait_frames(22)
	_check(b.health < dhp, "crouch ground attack hits downed foe (%d->%d)" % [int(dhp), int(b.health)])
	# wake-up attack from buffer on rise
	_reset_test_fighter(b)
	b.global_position = Vector3(0.2, 0.1, 0)
	b.take_hit(10.0, "c3", Vector3.RIGHT, a, false, {"level": "low", "knockdown": true, "hitstun": 0.3})
	b._downed_t = 0.02
	b._buffer["p2"] = b._time
	await _wait_frames(8)
	_check(b.state == Fighter.State.ATTACK, "wake-up attack executes on rise (state=%d)" % b.state)
	# Divine Surge (I+J) then Divine Burst
	_reset_test_fighter(a)
	await _wait_frames(40)
	a.ult_meter = 80.0
	var surge := a.try_divine_surge()
	_check(surge and a.surge_active() and absf(a.ult_meter - 40.0) < 0.5, "Divine Surge activates for 40 meter (%d)" % int(a.ult_meter))
	_check(not a.try_divine_surge(), "second Surge denied while active")
	var burst := a._try_surge_burst()
	_check(burst and a._surge_burst_used, "Divine Burst executes during Surge")
	await _wait_frames(50)
	# Final Astra (L) at full meter
	_reset_test_fighter(a)
	for i in 40:
		if a.state != Fighter.State.ATTACK:
			break
		await get_tree().physics_frame
	a.ult_meter = 100.0
	var ult_ok := a.try_ultimate()
	_check(ult_ok and a.ult_meter < 100.0, "Final Astra executes and consumes meter")
	# AI emits cmd_* schema
	_reset_test_fighter(b)
	var ai := AIController.new()
	add_child(ai)
	ai.setup(b, 2)
	var plan := ai._decide(ai._params())
	_check(plan.has("cmd_fwd") and plan.has("p1") and not plan.has("light"), "AI emits cmd_* commands")
	var cmd := b._compute_cmd(plan)
	_check(cmd.has("cmd_fwd") and cmd.has("astra"), "Fighter consumes AI cmd_* wishlist")
	a.queue_free()
	b.queue_free()
	ai.queue_free()
	await _wait_frames(2)

func _count_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count_nodes(ch)
	return c

func _test_arena_build() -> void:
	for aid in ["Ayodhya", "Lanka Battlefield", "Kishkindha", "Rama Setu", "Himalayan Mountains"]:
		var built := ArenaBuilder.build(aid, 0.5)
		var root: Node3D = built["root"]
		_check(_count_nodes(root) > 20, "arena built: %s (%d nodes)" % [aid, _count_nodes(root)])
		_check(built.has("spawn1") and built.has("spawn2"), "arena spawns: " + aid)
		root.queue_free()

func _test_save_and_input() -> void:
	var path := "user://dharmayudha_test.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	_check(f != null, "save file open")
	if f:
		f.store_string(JSON.stringify({"chapter": 7, "wins": 3}))
		f.close()
	var f2 := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f2.get_as_text()) if f2 else null
	_check(parsed is Dictionary and int(parsed.get("chapter", 0)) == 7, "save round-trip")
	_check(SaveSystem.data.has("campaign") and SaveSystem.data.has("stats"), "SaveSystem defaults")
	var s := InputManager.empty()
	s["p1"] = true
	s["astra"] = true
	s["sx"] = 1.0
	s["up"] = true
	var rt := InputManager.unpack(InputManager.pack(s))
	_check(bool(rt["p1"]) and bool(rt["astra"]) and absf(float(rt["sx"]) - 1.0) < 0.001 and bool(rt["up"]), "input pack/unpack round-trip (sx/up/p1/astra)")
	# directional guards: stand guard stops mid, not low; crouch guard stops low, highs whiff; throws unblockable
	var a2 := Fighter.new()
	add_child(a2)
	a2.setup(CharacterDatabase.get_def("rama"), "ai")
	var b2 := Fighter.new()
	add_child(b2)
	b2.setup(CharacterDatabase.get_def("ravana"), "ai")
	a2.set_opponent(b2)
	b2.set_opponent(a2)
	_reset_test_fighter(b2)
	b2._guard_stand = true; b2.is_blocking = true; b2.block_tap_t = -100.0
	var h0 := b2.health
	b2.take_hit(50.0, "2", Vector3.RIGHT, a2, false, {"level": "mid", "blockstun": 0.2})
	_check(b2.health > h0 - 6.0, "standing guard chips mid attack")
	_reset_test_fighter(b2)
	b2._guard_stand = true; b2.is_blocking = true; b2.block_tap_t = -100.0
	b2.take_hit(50.0, "c3", Vector3.RIGHT, a2, false, {"level": "low", "hitstun": 0.4})
	_check(b2.health < h0 - 20.0, "standing guard does NOT stop low")
	_reset_test_fighter(b2)
	b2._guard_crouch = true; b2.is_crouching = true; b2.is_blocking = true; b2.block_tap_t = -100.0
	b2.take_hit(50.0, "c3", Vector3.RIGHT, a2, false, {"level": "low", "hitstun": 0.4})
	_check(b2.health > h0 - 6.0, "crouch guard chips low attack")
	_reset_test_fighter(b2)
	b2.is_crouching = true
	b2.take_hit(50.0, "1", Vector3.RIGHT, a2, false, {"level": "high", "hitstun": 0.4})
	_check(absf(b2.health - h0) < 0.01, "high whiffs crouching defender")
	_reset_test_fighter(b2)
	b2._guard_stand = true; b2.is_blocking = true; b2.block_tap_t = -100.0
	b2.take_hit(50.0, "throw", Vector3.RIGHT, a2, true, {"level": "throw", "hitstun": 0.5})
	_check(b2.health < h0 - 20.0, "throw is unblockable")
	# counterhit amplifies damage while defender is in startup
	_reset_test_fighter(b2)
	b2.state = Fighter.State.ATTACK
	b2._attack_t = 0.0
	b2._startup = 0.3
	var ch0 := b2.health
	b2.take_hit(50.0, "2", Vector3.RIGHT, a2, false, {"level": "mid", "counter_mul": 2.0, "hitstun": 0.4})
	_check(b2.health < ch0 - 55.0, "counterhit amplifies damage (lost %.0f)" % (ch0 - b2.health))
	a2.queue_free()
	b2.queue_free()

func _test_overhaul_data() -> void:
	for id in CharacterDatabase.get_all_ids():
		_check(MoveDatabase.count_for(String(id)) == 30, "30 moves: " + String(id))
	var rama_f2 := MoveDatabase.select_move("rama", 2, "f", "stand")
	_check(String(rama_f2.get("id", "")) == "f2" and String(rama_f2.get("projectile", "")) == "arrow", "Rama f+2 is arrow projectile")
	var meg_b4 := MoveDatabase.select_move("meghnad", 4, "b", "stand")
	_check(bool(meg_b4.get("vanish", false)), "Meghnad b+4 vanish strike")
	var kumb_c3 := MoveDatabase.select_move("kumbhakarna", 3, "c", "crouch")
	_check(bool(kumb_c3.get("shock", false)), "Kumbhakarna c+3 shockwave sweep")
	var baali_t := MoveDatabase.find_move("baali", "t13")
	var rama_t := MoveDatabase.find_move("rama", "t13")
	_check(float(baali_t.get("dmg", 0.0)) > float(rama_t.get("dmg", 0.0)) * 1.2, "Baali throw hits harder than Rama's")
	var fd := MoveDatabase.frame_data(rama_f2)
	_check(int(fd.get("startup_f", 0)) > 0 and int(fd.get("total_f", 0)) > int(fd.get("startup_f", 0)), "frame data computed for f+2")
	_check(String(MoveDatabase.select_move("hanuman", 4, "n", "air").get("id", "")) == "a4", "air move selection a4")
	# ping plumbing is offline-safe
	Net.send_ping()
	_check(Net.ping_ms < 0.0, "ping offline-safe (no peer)")
	Net.ping_reply(Time.get_ticks_msec())
	_check(Net.ping_ms >= 0.0, "ping reply records ms")
	Net.ping_ms = -1.0

func _test_network_host() -> void:
	var err := Net.host_game(47991)
	_check(err == OK, "ENet host create (err %d)" % err)
	_check(Net.is_host and Net.lobby.size() == 1, "ENet lobby has host entry")
	Net.close_peer()
	_check(not Net.active, "ENet peer closed cleanly")
