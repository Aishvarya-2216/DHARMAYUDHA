extends Node
## Two-process LAN loopback test (run host+client instances simultaneously):
##   Godot --headless tests/lan_loopback.tscn -- host
##   Godot --headless tests/lan_loopback.tscn -- client
## Host prints HOST_LOBBY_2 when guest appears; client prints
## CLIENT_SYNCED when it receives host lobby data. Both quit by timeout.

var role: String = "host"
var t: float = 0.0
var joined_sent: bool = false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		role = args[0]
	Net.lobby_changed.connect(_on_lobby)
	if role == "host":
		Net.my_char = "rama"
		Net.my_arena = "Lanka Battlefield"
		Net.my_format = "Free Battle"
		var err := Net.host_game(47992)
		print("HOST_ERR ", err)
		Net.set_my("rama", "Lanka Battlefield", true, "Free Battle")
	else:
		await get_tree().create_timer(1.0).timeout
		Net.my_char = "ravana"
		Net.my_arena = "Lanka Battlefield"
		Net.my_format = "Free Battle"
		var err := Net.join_game("127.0.0.1", 47992)
		print("CLIENT_JOIN_ERR ", err)

func _on_lobby() -> void:
	if role == "host" and Net.lobby.size() >= 2:
		var guest := {}
		for k in Net.lobby.keys():
			if int(k) != 1:
				guest = Net.lobby[k]
		if String(guest.get("char_id", "")) == "ravana":
			print("HOST_LOBBY_2 guest=ravana ready=", bool(guest.get("ready", false)))
			get_tree().quit(0)
	if role == "client" and Net.lobby.has(1):
		var h: Dictionary = Net.lobby[1]
		if String(h.get("char_id", "")) == "rama":
			print("CLIENT_SYNCED host=rama arena=", String(h.get("arena", "")))
			get_tree().quit(0)

func _process(delta: float) -> void:
	t += delta
	if t > 10.0:
		print("LAN_TIMEOUT role=", role, " lobby=", Net.lobby.size())
		get_tree().quit(3)
