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
	_test_arena_build()
	_test_save_and_input()
	_test_network_host()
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
	# hero special fires a real projectile; ultimate consumes full meter
	b.health = b.def.max_health
	b._defeated = false
	b.state = Fighter.State.IDLE
	a.health = a.def.max_health
	a._defeated = false
	a.state = Fighter.State.IDLE
	a.stamina = a.def.max_stamina
	var before := 0
	for ch in get_children():
		if ch is Projectile:
			before += 1
	var fired := a._try_special()
	var after := 0
	for ch in get_children():
		if ch is Projectile:
			after += 1
	_check(fired and after > before, "Rama special fires projectile (%d->%d)" % [before, after])
	a.ult_meter = 100.0
	var ult_ok := a.try_ultimate()
	_check(ult_ok and a.ult_meter < 100.0, "ultimate executes and consumes meter")
	a.queue_free()
	b.queue_free()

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
	s["light"] = true
	s["fwd"] = 0.5
	var rt := InputManager.unpack(InputManager.pack(s))
	_check(bool(rt["light"]) and absf(float(rt["fwd"]) - 0.5) < 0.001, "input pack/unpack round-trip")

func _test_network_host() -> void:
	var err := Net.host_game(47991)
	_check(err == OK, "ENet host create (err %d)" % err)
	_check(Net.is_host and Net.lobby.size() == 1, "ENet lobby has host entry")
	Net.close_peer()
	_check(not Net.active, "ENet peer closed cleanly")
