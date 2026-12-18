extends AudioStreamPlayer

const TRACK := "res://private_audio/when_the_snow_falls_at_christmas"
const START_OFFSET := 11.0
const FULL_VOLUME_DB := -17.0
var gain := 0.0

func setup():
	name = "ChristmasGladeMusic"
	for extension in [".ogg", ".mp3", ".wav"]:
		var path: String = TRACK + extension
		if ResourceLoader.exists(path, "AudioStream"):
			stream = load(path) as AudioStream
			if stream != null:
				break

func advance(dt: float, passage_mix: float, opened: bool, finale_active: bool):
	if stream == null:
		return
	var target := clampf(passage_mix, 0.0, 1.0) if opened else 0.0
	if finale_active:
		target *= 0.45
	gain = move_toward(gain, target, dt * 0.8)
	volume_db = FULL_VOLUME_DB + linear_to_db(maxf(gain, 0.0001))
	if gain > 0.001:
		if not playing:
			play(START_OFFSET)
		stream_paused = false
	elif playing:
		stream_paused = true
