extends RefCounted

# Original short, voiced cartoon snicker. Prepared once; no runtime synthesis.
static func create() -> AudioStreamWAV:
	var rate = 24000
	var data = PackedByteArray()
	var count = int(rate*1.38)
	data.resize(count*2)
	var noise = RandomNumberGenerator.new()
	noise.seed = 6041
	var phase = 0.0
	var breath = 0.0
	var starts = [.015,.235,.445,.70]
	var lengths = [.17,.15,.20,.44]
	var pitches = [510.0,465.0,490.0,425.0]
	for i in count:
		var t = float(i)/rate
		var sample = 0.0
		breath = lerpf(breath,noise.randf_range(-1,1),.42)
		for n in 4:
			var u = (t-starts[n])/lengths[n]
			if u<0 or u>=1:
				continue
			var pitch = pitches[n]*(1.04-.20*u)+24.0*sin(u*TAU)+9.0*sin(t*TAU*13.0)
			phase += TAU*pitch/rate
			# Voiced "heh" with changing vowel resonances and a breathy onset.
			var f1 = 670.0-230.0*u
			var f2 = 2080.0+330.0*u
			var tone = 0.0
			for h in range(1,10):
				var freq = pitch*h
				var weight = .12/h+.70*exp(-pow((freq-f1)/260.0,2))+.32*exp(-pow((freq-f2)/380.0,2))+.10*exp(-pow((freq-3250.0)/500.0,2))
				tone += sin(phase*h+.12*h*h)*weight
			var env = smoothstep(0.0,.12,u)*(1.0-smoothstep(.68,1.0,u))
			var onset = exp(-pow((u-.09)/.13,2))
			sample = env*(tone*.36+breath*(.065+.23*onset))*(1.0-.10*n)
			break
		data.encode_s16(i*2,int(clampf(sample,-.95,.95)*32767.0))
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = data
	return clip
