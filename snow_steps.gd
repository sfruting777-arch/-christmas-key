extends Node

const RATE = 22050
const STRIDE = 1.65
var player = AudioStreamPlayer.new()
var clips: Array[AudioStreamWAV] = []
var travelled = 0.0
var walking = false
var steps_played = 0
var random = RandomNumberGenerator.new()

func _ready():
	random.seed = 191219
	player.volume_db = -24.0
	player.max_polyphony = 3
	add_child(player)
	for variant in 5:
		clips.append(crunch(variant))
	random.randomize()

func crunch(variant):
	# Soft, rounded swishes of powder, with no low thump or sharp crackles.
	var source = RandomNumberGenerator.new()
	source.seed = 1600+variant
	var duration = 0.235+variant*0.004
	var count = int(RATE*duration)
	var data = PackedByteArray()
	data.resize(count*2)
	var low = 0.0
	var lower = 0.0
	var veil = 0.0
	for i in count:
		var t = float(i)/RATE
		var noise = source.randf_range(-1,1)
		low = lerpf(low,noise,0.18)
		lower = lerpf(lower,noise,0.035)
		veil = lerpf(veil,noise,0.33)
		var envelope = pow(sin(PI*t/duration),1.65)
		var rustle = 0.78+0.12*sin(t*83.0+variant)+0.10*sin(t*137.0)
		var sample = envelope*rustle*((low-lower)*0.85+(veil-low)*0.10)
		data.encode_s16(i*2,int(clampf(sample*0.95,-0.9,0.9)*32767))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream

func advance(distance):
	if distance<0.0001:
		walking = false
		travelled = 0
		return
	# Ignore repositioning and teleports.
	if distance>1.25:
		walking = false
		travelled = 0
		return
	if not walking:
		walking = true
		travelled = STRIDE*0.68
	travelled += distance
	if travelled>=STRIDE:
		travelled = fmod(travelled,STRIDE)
		player.stream = clips[random.randi_range(0,clips.size()-1)]
		player.pitch_scale = random.randf_range(1.02,1.10)
		player.volume_db = random.randf_range(-25.0,-23.0)
		player.play()
		steps_played += 1

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		player.stop()
		walking = false
		travelled = 0
