## Tiny synthesised sound effects, so there are no audio files to load.
## Mirrors src/audio.js.
extends Node

const RATE := 44100

var muted := false
var _players := {}


func _ready() -> void:
	# A tone is [frequency, length, volume, delay, slide, is_square].
	_add("throw", [[500.0, 0.16, 0.05, 0.0, 0.35, false]])
	_add("thud", [[140.0, 0.12, 0.18, 0.0, 0.5, false]])
	_add("treble", _run([660.0, 880.0], 0.07, 0.1))
	_add("ton", _run([523.0, 659.0, 784.0, 1047.0], 0.09, 0.16))
	_add("bust", _run([220.0, 165.0, 110.0], 0.12, 0.2))
	# A purr is a low flutter: short notes, quickly repeated.
	var purr := []
	for i in 30:
		purr.append([58.0 + (i % 2) * 6.0, 0.055, 0.22 if i % 10 < 7 else 0.12, i * 0.068, 0.9, false])
	_add("purr", purr)
	_add("buy", _run([988.0, 1319.0], 0.06, 0.09))
	_add("win", _run([392.0, 523.0, 659.0, 784.0, 1047.0], 0.11, 0.2))


func play(sound: String) -> void:
	if not muted:
		_players[sound].play()


## Returns true when the sound is now off.
func toggle_mute() -> bool:
	muted = not muted
	if muted:
		for player in _players.values():
			player.stop()
	return muted


## Square notes, one `step` seconds after another.
func _run(notes: Array, step: float, length: float) -> Array:
	var tones := []
	for i in notes.size():
		tones.append([notes[i], length, 0.05, i * step, 1.0, true])
	return tones


func _add(sound: String, tones: Array) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _render(tones)
	player.max_polyphony = 4
	add_child(player)
	_players[sound] = player


## Mix the tones into one 16-bit mono sample.
func _render(tones: Array) -> AudioStreamWAV:
	var total := 0.0
	for tone in tones:
		total = maxf(total, tone[3] + tone[1])
	var mix := PackedFloat32Array()
	mix.resize(ceili(total * RATE))
	for tone in tones:
		var freq: float = tone[0]
		var length: float = tone[1]
		var volume: float = tone[2]
		var slide: float = tone[4]
		var start := int(tone[3] * RATE)
		var phase := 0.0
		for i in int(length * RATE):
			var t := i / (length * RATE)
			phase = fposmod(phase + freq * pow(slide, t) / RATE, 1.0)
			var wave := 1.0 if phase < 0.5 else -1.0
			if not tone[5]:
				wave = 1.0 - 4.0 * absf(phase - 0.5)  # triangle
			# Fades exponentially to near silence.
			mix[start + i] += wave * volume * pow(0.001 / volume, t)
	var data := PackedByteArray()
	data.resize(mix.size() * 2)
	for i in mix.size():
		data.encode_s16(i * 2, int(clampf(mix[i], -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
