extends Node

static var hoot_clip: AudioStreamWAV
var voice = AudioStreamPlayer3D.new()
var greeted = false
var sounds_played = 0
var random = RandomNumberGenerator.new()

func setup(actor):
	random.randomize()
	voice.name = "WildlifeVoice"
	voice.position.y = 0.65 if actor.bird else 0.1
	voice.unit_size = 5.0 if actor.bird else 2.7
	voice.max_distance = 26.0 if actor.bird else 16.0
	voice.volume_db = -20.0 if actor.bird else -23.5
	actor.add_child(voice)
	if actor.bird:
		if hoot_clip==null:
			hoot_clip = make_hoot()
		voice.stream = hoot_clip
	else:
		voice.stream = actor.get_parent().footsteps.clips[int(actor.phase)%5]

func make_hoot():
	# A gentle two-part stylised call with rounded envelopes and a breath layer.
	var rate = 22050
	var data = PackedByteArray()
	var count = int(rate*1.7)
	data.resize(count*2)
	var phase_sound = 0.0
	var breath = 0.0
	var noise = RandomNumberGenerator.new()
	noise.seed = 947
	for i in count:
		var t = float(i)/rate
		var envelope = 0.0
		var pitch = 0.0
		for section in 2:
			var begin = 0.04 if section==0 else 0.58
			var length_note = 0.29 if section==0 else 0.79
			var u = (t-begin)/length_note
			if u>0 and u<1:
				envelope = pow(sin(PI*u),1.6)
				pitch = (310.0 if section==0 else 276.0)+16.0*sin(PI*u)-9.0*u
		phase_sound += TAU*pitch/rate
		breath = lerpf(breath,noise.randf_range(-1,1),0.18)
		var tone = sin(phase_sound)+0.13*sin(phase_sound*2)+0.035*sin(phase_sound*3)
		var sample = envelope*(tone*0.34+breath*0.033)
		data.encode_s16(i*2,int(sample*32767))
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = data
	return clip

func update_owl(_dt,distance):
	# Separate enter and leave radii prevent retriggers at the boundary.
	if distance>=7.5:
		greeted = false
		return
	if distance>5.5 or greeted:
		return
	greeted = true
	voice.pitch_scale = random.randf_range(0.96,1.04)
	voice.play()
	sounds_played += 1

func landing():
	voice.pitch_scale = random.randf_range(1.24,1.4)
	voice.volume_db = random.randf_range(-25.0,-23.0)
	voice.play()
	sounds_played += 1

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(voice):
		voice.stop()
