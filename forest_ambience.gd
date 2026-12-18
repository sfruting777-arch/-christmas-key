extends Node3D

const Samples = preload("res://forest_ambience_samples.gd")
var world
var calls: AudioStreamPlayer3D
var birds: Array[AudioStreamOggVorbis] = []
var peckers: Array[AudioStreamOggVorbis] = []
var rng := RandomNumberGenerator.new()
var bird_in := 14.0
var pecker_in := 10.0
var since_voice := 2.0
var last_bird := -1
var last_pecker := -1

func setup(owner_world):
	world = owner_world
	rng.randomize()
	calls = AudioStreamPlayer3D.new()
	calls.name = "DistantWildlife"
	calls.unit_size = 7.0
	calls.max_distance = 26.0
	calls.attenuation_filter_cutoff_hz = 6500.0
	add_child(calls)
	for clip in [Samples.BIRD_A, Samples.BIRD_B]:
		var stream := decode(clip)
		if stream != null:
			birds.append(stream)
	for clip in [Samples.PECKER_A, Samples.PECKER_B, Samples.PECKER_C]:
		var stream := decode(clip)
		if stream != null:
			peckers.append(stream)

func decode(encoded: String) -> AudioStreamOggVorbis:
	return AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(encoded))

func _process(dt: float):
	if not world.loading_complete or get_tree().root.has_node("WinterTransition"):
		return
	var speaking: bool = is_instance_valid(world.forest_intro_voice) and world.forest_intro_voice.playing
	if speaking:
		since_voice = 0.0
	else:
		since_voice += dt
	if not world.princess_ready:
		return
	bird_in -= dt
	pecker_in -= dt
	# Space out the calls and keep the opening line clear.
	if speaking or since_voice < 1.0 or calls.playing:
		return
	if pecker_in <= 0.0 and not peckers.is_empty():
		last_pecker = play_call(peckers, last_pecker, -7.0)
		pecker_in = rng.randf_range(9.0, 11.0)
	elif bird_in <= 0.0 and not birds.is_empty():
		last_bird = play_call(birds, last_bird, -9.0)
		bird_in = rng.randf_range(10.0, 17.0)

func play_call(streams: Array[AudioStreamOggVorbis], previous: int, level: float) -> int:
	var i := rng.randi_range(0, streams.size() - 1)
	if streams.size() > 1 and i == previous:
		i = (i + 1) % streams.size()
	var direction := rng.randf_range(0.0, TAU)
	var distance := rng.randf_range(6.0, 10.5)
	calls.global_position = world.princess.global_position + Vector3(cos(direction) * distance, rng.randf_range(2.8, 4.8), sin(direction) * distance)
	calls.stream = streams[i]
	calls.pitch_scale = rng.randf_range(0.96, 1.04)
	calls.volume_db = level + rng.randf_range(-1.5, 1.5)
	calls.play()
	return i
