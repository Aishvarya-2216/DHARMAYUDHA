extends Node
var samples = {}


func _ready():
	var rng = RandomNumberGenerator.new()
	for kind in ["strike", "guard", "fire", "gong", "wind"]:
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


func play(kind):
	if DisplayServer.get_name() == "headless":
		return
	var player = AudioStreamPlayer.new()
	player.stream = samples[kind]
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
