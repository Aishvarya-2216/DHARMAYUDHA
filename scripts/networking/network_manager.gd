extends Node
## LAN MULTIPLAYER (autoload "Net", Section 7) — Godot ENetMultiplayerPeer.
## Host-authoritative: host validates/applies client input, simulates combat,
## broadcasts fighter state (positions/health/ult) at ~15Hz + round events.
## Formats: Dharma vs Adharma / Free Battle / Mirror (enforced in char select).
## No paid services: direct IP LAN (and internet if ports forwarded). Public
## matchmaking/relay = future infrastructure-dependent feature (not fake here).
## Tag-team 2v2/3v3: data model below (parties) is ready to extend; 1v1 ships.

signal lobby_changed
signal match_started(cfg: Dictionary)
signal peer_gone(peer_id: int)

const PORT := 47811
var is_host: bool = false
var is_client: bool = false
var active: bool = false
var lobby: Dictionary = {} ## peer_id -> {name,char_id,arena,ready,party}
var my_char: String = "rama"
var my_arena: String = "Lanka Battlefield"
var my_ready_flag: bool = false
var my_format: String = "Dharma vs Adharma"
var _sync_t: float = 0.0
var fight_ref: Node = null ## FightManager (host broadcaster / client applier)
var ping_ms: float = -1.0 ## last measured round-trip ms (-1 = unknown)

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)

func _on_connected_to_server() -> void:
	is_client = true
	active = true
	push_lobby_state.rpc_id(1, my_char, my_arena, my_ready_flag, my_format)
	lobby_changed.emit()

func _on_connection_failed() -> void:
	active = false
	lobby_changed.emit()

func _on_peer_connected(id: int) -> void:
	if is_host:
		lobby[id] = {"char_id": "", "arena": "", "ready": false, "party": [1]}
		push_snapshot.rpc_id(id, lobby.duplicate(true))
		lobby_changed.emit()

func _on_peer_disconnected(id: int) -> void:
	lobby.erase(id)
	peer_gone.emit(id)
	lobby_changed.emit()

func host_game(port: int = PORT) -> Error:
	close_peer()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 2)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_host = true
	is_client = false
	active = true
	lobby = {1: {"char_id": my_char, "arena": my_arena, "ready": my_ready_flag, "party": [1]}}
	lobby_changed.emit()
	return OK

func join_game(ip: String, port: int = PORT) -> Error:
	close_peer()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	is_host = false
	is_client = false
	active = true
	lobby_changed.emit()
	return err

func close_peer() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	is_host = false
	is_client = false
	active = false
	ping_ms = -1.0
	lobby.clear()

func set_my(char_id: String, arena: String, ready: bool, fmt: String) -> void:
	my_char = char_id; my_arena = arena; my_ready_flag = ready; my_format = fmt
	if is_host:
		lobby[1] = {"char_id": char_id, "arena": arena, "ready": ready, "party": [1]}
		lobby_changed.emit()
	elif active:
		push_lobby_state.rpc_id(1, char_id, arena, ready, fmt)

@rpc("any_peer", "call_remote", "reliable", 0)
func push_lobby_state(char_id: String, arena: String, ready: bool, fmt: String) -> void:
	var sender := multiplayer.get_remote_sender_id()
	lobby[sender] = {"char_id": char_id, "arena": arena, "ready": ready, "party": [1]}
	my_format = fmt
	lobby_changed.emit()

@rpc("authority", "call_remote", "reliable", 0)
func push_snapshot(state: Dictionary) -> void:
	lobby = state
	lobby_changed.emit()

func try_start_from_lobby() -> String:
	"""Host: validate both ready + mirror/format rules, then broadcast start."""
	if not is_host:
		return "Only the host can start."
	if lobby.size() < 2:
		return "Waiting for opponent to join…"
	var ids := lobby.keys()
	var a: Dictionary = lobby[ids[0]]
	var b: Dictionary = lobby[1] if lobby.has(1) else lobby[ids[1]]
	# identify host entry (peer 1) vs guest
	var host_e: Dictionary = lobby.get(1, {})
	var guest_e: Dictionary = {}
	for k in lobby.keys():
		if int(k) != 1:
			guest_e = lobby[k]
	if host_e.is_empty() or guest_e.is_empty():
		return "Lobby incomplete."
	if not bool(host_e.get("ready", false)) or not bool(guest_e.get("ready", false)):
		return "Both players must be READY."
	var p2char := String(guest_e.get("char_id", "ravana"))
	var p1char := String(host_e.get("char_id", "rama"))
	if my_format == "Mirror Match":
		p2char = p1char
	var cfg := {"mode": "lan", "p1": p1char, "p2": p2char,
		"arena": String(host_e.get("arena", my_arena)), "difficulty": 2, "format": my_format}
	begin_match.rpc(cfg)
	return ""

@rpc("authority", "call_remote", "reliable", 0)
func begin_match(cfg: Dictionary) -> void:
	match_started.emit(cfg)
	Game.current_match = cfg
	get_tree().change_scene_to_file("res://scenes/combat/fight.tscn")

# ---- in-fight replication (host authoritative) ----
@rpc("any_peer", "call_remote", "unreliable_ordered", 0)
func send_input(packed: Array) -> void:
	if not is_host or fight_ref == null:
		return
	fight_ref.apply_remote_input(packed)

@rpc("authority", "call_remote", "unreliable_ordered", 0)
func sync_state(rows: Array) -> void:
	if fight_ref != null and fight_ref.has_method("apply_net_state"):
		fight_ref.apply_net_state(rows)

@rpc("authority", "call_remote", "reliable", 0)
func round_event(kind: String, data: Dictionary) -> void:
	if fight_ref != null and fight_ref.has_method("on_net_round_event"):
		fight_ref.on_net_round_event(kind, data)

func client_send_input(packed: Array) -> void:
	if is_client and active:
		send_input.rpc_id(1, packed)

func host_broadcast(rows: Array) -> void:
	if is_host:
		sync_state.rpc(rows)

func status_text() -> String:
	var ping := " · ping --ms" if ping_ms < 0.0 else " · ping %dms" % int(ping_ms)
	if is_host:
		return "HOSTING · lobby %d/2 · port %d%s" % [lobby.size(), PORT, ping]
	if active:
		return "CONNECTED to host" + ping
	return "Offline (Local / vs CPU)"

# ---- ping (client -> host -> client round trip) ----
func send_ping() -> void:
	if is_client and active:
		ping_request.rpc_id(1, Time.get_ticks_msec())

@rpc("any_peer", "call_remote", "unreliable_ordered", 0)
func ping_request(t_ms: int) -> void:
	if is_host:
		ping_reply.rpc_id(multiplayer.get_remote_sender_id(), t_ms)

@rpc("authority", "call_remote", "unreliable_ordered", 0)
func ping_reply(t_ms: int) -> void:
	ping_ms = float(Time.get_ticks_msec() - t_ms)
