extends Node
## Suara: mesin, decit, tabrakan (Kenney, CC0); musik, langkah, klakson, dan efek dibuat lewat kode.

const RATE := 22050

var engine := AudioStreamPlayer.new()
var skid := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var effects: Array = []
var clips := {}
var next_effect := 0


func _ready() -> void:
	for p in [engine, skid, ambience, music]:
		add_child(p)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		effects.append(p)
	for n in ["engine", "engine-motorcycle", "skid", "impact", "ambience"]:
		clips[n] = load("res://audio/%s.ogg" % n)
	clips["engine"].loop = true
	clips["engine-motorcycle"].loop = true
	clips["skid"].loop = true
	clips["ambience"].loop = true
	clips["step"] = _wav(0.09, func(t: float) -> float: return (randf() - 0.5) * exp(-t * 55.0) * 0.9)
	clips["horn"] = _wav(0.45, func(t: float) -> float:
		return (signf(sin(TAU * 392.0 * t)) + signf(sin(TAU * 494.0 * t))) * 0.18 * minf(1.0, (0.45 - t) * 12.0))
	clips["punch"] = _wav(0.18, func(t: float) -> float:
		return (sin(TAU * (130.0 - 300.0 * t) * t) * 0.8 + (randf() - 0.5) * 0.5) * exp(-t * 22.0))
	clips["coin"] = _wav(0.4, func(t: float) -> float:
		return sin(TAU * (988.0 if t < 0.1 else 1319.0) * t) * exp(-t * 7.0) * 0.45)
	clips["jump"] = _wav(0.14, func(t: float) -> float: return sin(TAU * (260.0 + 900.0 * t) * t) * exp(-t * 16.0) * 0.3)
	clips["music"] = _gamelan()
	ambience.stream = clips["ambience"]
	ambience.volume_db = -10
	ambience.play()
	music.stream = clips["music"]
	music.volume_db = -13
	music.play()


func _wav(length: float, wave: Callable) -> AudioStreamWAV:
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE), -1.0, 1.0) * 30000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


## Musik latar bernada slendro, mirip saron dan gong. Karangan sendiri.
func _gamelan() -> AudioStreamWAV:
	var notes := [293.66, 336.0, 386.0, 440.0, 506.0, 587.33, 672.0]
	var melody := [0, 2, 3, 2, 4, 3, 2, 1, 0, 2, 3, 5, 4, 3, 2, 3, 5, 4, 3, 4, 2, 1, 2, 0, 3, 2, 1, 2, 0, 1, 0, 0]
	var beat := 0.34
	var total := int(melody.size() * beat * RATE)
	var mix := PackedFloat32Array()
	mix.resize(total)
	var strike := func(start: float, freq: float, gain: float, decay: float) -> void:
		var first := int(start * RATE)
		for i in int(RATE * minf(6.0 / decay, 3.0)):
			var t := float(i) / RATE
			var v := (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.76 * t) * exp(-t * 9.0)) * exp(-t * decay) * gain
			mix[(first + i) % total] += v * minf(1.0, t * 300.0)
	for i in melody.size():
		strike.call(i * beat, notes[melody[i]], 0.22, 4.0)
		if i % 2 == 1:
			strike.call(i * beat + beat * 0.5, notes[melody[i]] * 2.0, 0.07, 7.0)
		if i % 8 == 0:
			strike.call(i * beat, 73.4, 0.4, 1.4)
		elif i % 4 == 0:
			strike.call(i * beat, 146.8, 0.2, 2.5)
	var wav := _wav(float(total) / RATE, func(t: float) -> float: return mix[mini(int(t * RATE), total - 1)])
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = total
	return wav


func play(name: String, volume := 0.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = effects[next_effect]
	next_effect = (next_effect + 1) % effects.size()
	p.stream = clips[name]
	p.volume_db = volume
	p.pitch_scale = pitch
	p.play()


## kind kosong berarti mesin mati. ratio 0..1 dari kecepatan maksimum.
func drive(kind: String, ratio: float, skidding: bool) -> void:
	if kind == "":
		engine.stop()
		skid.stop()
		return
	var clip: AudioStream = clips["engine-motorcycle" if kind == "motor" else "engine"]
	if engine.stream != clip or not engine.playing:
		engine.stream = clip
		engine.play()
	engine.pitch_scale = 0.7 + ratio * 1.3
	engine.volume_db = -12.0 + ratio * 8.0
	if skidding and not skid.playing:
		skid.stream = clips["skid"]
		skid.volume_db = -12
		skid.play()
	elif not skidding:
		skid.stop()


func toggle_music() -> bool:
	music.stream_paused = not music.stream_paused
	return not music.stream_paused
