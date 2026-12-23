extends SceneTree
## Membuat ulang audio/music.wav: godot --headless -s tools/music.gd
## Musik bernada slendro, mirip saron dan gong. Karangan sendiri.

const RATE := 22050

func _initialize() -> void:
	_gamelan().save_to_wav("res://audio/music.wav")
	quit()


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


