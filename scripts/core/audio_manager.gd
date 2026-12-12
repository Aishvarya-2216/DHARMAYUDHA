extends Node
## PROCEDURAL AUDIO (autoload "AudioMan") — generated WAV tones, zero assets.
## Short synth hits/slashes/block/ultimate/drone. Volume via Game settings.
var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
const SR := 22050

func _ready() -> void:
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_streams["hit"] = _tone(160.0, 0.12, 0.7, true)
	_streams["slash"] = _tone(900.0, 0.09, 0.45, false, 1400.0)
	_streams["block"] = _tone(420.0, 0.1, 0.5, false)
	_streams["shoot"] = _tone(650.0, 0.08, 0.4, false, 300.0)
	_streams["ult"] = _tone(110.0, 0.8, 0.8, true, 440.0)
	_streams["click"] = _tone(880.0, 0.05, 0.3, false)
	_streams["jump"] = _tone(300.0, 0.12, 0.35, false, 560.0)
	_streams["ko"] = _tone(90.0, 0.7, 0.9, true, 45.0)

func _tone(f0: float, dur: float, vol: float, decay: bool, f1: float = -1.0) -> AudioStreamWAV:
	var n := int(SR * dur)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / SR
		var f := f0 if f1 < 0.0 else lerpf(f0, f1, float(i) / maxf(float(n), 1.0))
		var env := exp(-3.0 * t / dur) if decay else (1.0 - float(i) / n)
		var s := sin(TAU * f * t) * vol * env
		# light harmonic for metallic weapon feel
		s += sin(TAU * f * 2.76 * t) * vol * 0.25 * env
		var v := int(clampf(s, -1.0, 1.0) * 32767.0)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	return w

func play(name: String, pitch: float = 1.0) -> void:
	if not _streams.has(name):
		return
	for p in _players:
		if not p.playing:
			p.stream = _streams[name]
			p.pitch_scale = pitch * randf_range(0.94, 1.06)
			p.play()
			return

func hit() -> void: play("hit")
func slash() -> void: play("slash")
func block() -> void: play("block")
func shoot() -> void: play("shoot")
func ult() -> void: play("ult")
func click() -> void: play("click")
func ko() -> void: play("ko")
