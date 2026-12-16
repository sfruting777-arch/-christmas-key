extends Node

const RATE = 22050
const STRIDE = 1.8
var player = AudioStreamPlayer.new()
var clips: Array[AudioStreamWAV] = []
var travelled = 0.0
var walking = false
var steps_played = 0
var random = RandomNumberGenerator.new()

func _ready():
	random.seed = 191219
	player.volume_db = -19.0
	player.max_polyphony = 3
	add_child(player)
	for variant in 5:
		clips.append(crunch(variant))
	random.randomize()

func crunch(variant):
	# A short dry granular layer over a soft low-frequency snow compression.
	var source = RandomNumberGenerator.new()
	source.seed = 1600+variant
	var count = int(RATE*0.29)
	var data = PackedByteArray()
	data.resize(count*2)
	var low = 0.0
	var grain = 0.0
	var slow = 0.0
	var pulse = 0.0
	for i in count:
		var t = float(i)/RATE
		var noise = source.randf_range(-1,1)
		low = lerpf(low,noise,0.14)
		slow = lerpf(slow,noise,0.027)
		grain = lerpf(grain,noise,0.63)
		if source.randf()<0.012*(1.0-t/0.29):
			pulse = source.randf_range(0.3,0.95)
		pulse *= 0.965
		var attack = smoothstep(0.0,0.012,t)
		var release = pow(maxf(0,1.0-t/0.29),2.2)
		var press = exp(-pow((t-0.055)/0.052,2))
		var sample = attack*release*((grain-low)*(0.25+0.60*pulse)+low*0.64+slow*1.8*press)
		data.encode_s16(i*2,int(clampf(sample*1.8,-0.98,0.98)*32767))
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
		player.pitch_scale = random.randf_range(0.94,1.06)
		player.volume_db = random.randf_range(-20.5,-18.0)
		player.play()
		steps_played += 1

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(player):
		player.stop()
		walking = false
		travelled = 0
