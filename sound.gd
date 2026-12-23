extends Node
var samples = {}


func _ready():
	var rng = RandomNumberGenerator.new()
	for kind in ["strike", "guard", "sword", "fire", "gong", "wind", "grunt_rama", "grunt_ravana"]:
		var wav = AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		var length = 8.0 if kind == "wind" else (1.8 if kind == "gong" else 0.5)
		var data = PackedByteArray()
		data.resize(int(wav.mix_rate * length) * 2)
		var wind = 0.0
		for i in data.size() / 2:
			var t = float(i) / wav.mix_rate
			var hiss = rng.randf_range(-1, 1)
			wind = 0.96 * wind + hiss * 0.04
			var v = 0.0
			match kind:
				"wind":
					v = (
						wind * 0.28
						+ 0.065 * sin(TAU * 73.5 * t)
						+ 0.035 * sin(TAU * 110 * t)
						+ 0.02 * sin(TAU * 147 * t)
					)
				"gong":
					v = (
						(
							sin(575 * t)
							+ sin(861 * t) * 0.6
							+ sin(1190 * t) * 0.43
							+ sin(2421 * t) * 0.28
						)
						* exp(-2.6 * t)
					)
				"fire":
					v = (wind * 6 + sin(2600 * t - 2350 * t * t) * 0.45) * exp(-6 * t)
				"guard":
					v = (hiss + sin(6850 * t) + sin(8720 * t)) * exp(-19 * t)
				"sword":
					v = (sin(9350 * t) + 0.8 * sin(6850 * t) + hiss * 0.8) * exp(-16 * t)
				"grunt_rama", "grunt_ravana":
					var freq = 110 if kind == "grunt_ravana" else 145
					var envelope = sin(minf(t / 0.24, 1.0) * PI) * exp(-8 * t)
					v = (
						(sin(TAU * freq * t) + 0.4 * sin(TAU * freq * 2 * t) + wind)
						* envelope
						* 0.5
					)
				"strike":
					v = (
						1.6 * sin(345 * t + 13 * (1 - exp(-80 * t))) * exp(-15 * t)
						+ hiss * exp(-37 * t)
					)
			data.encode_s16(i * 2, clampi(int(v * 13500), -32767, 32767))
		wav.data = data
		if kind == "wind":
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = data.size() / 2
		samples[kind] = wav
	play("wind")
	if ResourceLoader.exists("res://audio/lanka_theme.wav"):
		var music = AudioStreamPlayer.new()
		music.stream = load("res://audio/lanka_theme.wav")
		if music.stream is AudioStreamWAV:
			music.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			music.stream.loop_end = music.stream.data.size() / 4
		music.volume_db = -16
		add_child(music)
		if DisplayServer.get_name() != "headless":
			music.play()


func play(kind):
	if DisplayServer.get_name() == "headless":
		return
	var player = AudioStreamPlayer.new()
	player.stream = samples.get(kind, samples.strike)
	player.volume_db = -7 if kind.begins_with("grunt") else -3
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func stop_all():
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	samples.clear()


func _exit_tree():
	stop_all()
