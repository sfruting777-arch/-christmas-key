extends CanvasLayer

const WINTER_PATH = "res://Winter.tscn"
var canvas = Control.new()
var background = ColorRect.new()
var light = ColorRect.new()
var wind = AudioStreamPlayer.new()
var snow: Array[Vector4] = []
var clock := 0.0
var rng = RandomNumberGenerator.new()
var revealing := false

func _ready():
	layer = 100
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(draw_snow)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.show_behind_parent = true
	var shader = Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.46);
	float halo = exp(-dot(p * vec2(1.0, 0.85), p * vec2(1.0, 0.85)) * 7.0);
	COLOR = vec4(mix(vec3(0.028,0.055,0.10),vec3(0.15,0.23,0.34),halo),1.0)*COLOR;
}
"""
	var material = ShaderMaterial.new()
	material.shader = shader
	background.material = material
	canvas.add_child(light)
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	light.color = Color(0.97,0.88,0.72,1.0)
	rng.seed = 241225
	for i in 112:
		snow.append(Vector4(rng.randf(),rng.randf(),rng.randf_range(0.18,1.0),rng.randf()*TAU))
	add_child(wind)

func _process(dt):
	clock += dt
	canvas.queue_redraw()

func draw_snow():
	var size = canvas.size
	var unit = minf(size.x,size.y)
	if unit < 1.0:
		return
	for flake in snow:
		var depth = flake.z
		var x = fposmod(flake.x + clock*(0.013+depth*0.10) + sin(clock*0.6+flake.w)*0.018,1.0)
		var y = fposmod(flake.y + clock*(0.025+depth*0.13),1.0)
		var p = Vector2(x*size.x,y*size.y)
		var r = unit*(0.0009+depth*depth*0.0035)
		canvas.draw_circle(p,r*2.2,Color(0.72,0.85,1.0,0.055*depth),true,-1.0,true)
		canvas.draw_circle(p,r,Color(0.90,0.95,1.0,0.22+depth*0.62),true,-1.0,true)
	var center = size*0.5
	var pulse = 0.5+0.5*sin(clock*TAU/3.2)
	var radius = unit*0.068
	var gold = Color(1.0,0.81,0.43,0.72+0.28*pulse)
	# Soft concentric halo and six branching arms, like the symbol on the door.
	for i in range(8,0,-1):
		canvas.draw_circle(center,radius*(0.3+i*0.21),Color(1.0,0.73,0.30,0.010+0.009*pulse),true,-1.0,true)
	var stroke = maxf(unit*0.0025,1.3)
	for i in 6:
		var direction = Vector2.UP.rotated(i*TAU/6.0)
		canvas.draw_line(center,center+direction*radius,gold,stroke,true)
		for t in [0.52,0.76]:
			var joint = center+direction*radius*t
			for side in [-1,1]:
				var twig = direction.rotated(side*PI/3.0)*radius*0.24
				canvas.draw_line(joint,joint-twig,gold,stroke*0.86,true)
	canvas.draw_circle(center,stroke*1.1,gold,true,-1.0,true)

func run(intro):
	if is_instance_valid(intro.door_wind):
		wind.stream = intro.door_wind.stream
		wind.volume_db = intro.door_wind.volume_db
		wind.play(intro.door_wind.get_playback_position())
		intro.door_wind.stop()
	var open_fade = create_tween()
	open_fade.tween_property(light,"color:a",0.0,0.65)
	var start = ResourceLoader.load_threaded_request(WINTER_PATH)
	if start != OK:
		await fail(intro,start)
		return
	# Give the loading canvas time to draw before switching the live scene.
	await open_fade.finished
	var status = ResourceLoader.load_threaded_get_status(WINTER_PATH)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		status = ResourceLoader.load_threaded_get_status(WINTER_PATH)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		await fail(intro,ERR_CANT_OPEN)
		return
	var packed = ResourceLoader.load_threaded_get(WINTER_PATH)
	var tree = get_tree()
	# The overlay stays at root while the winter scene is assembled in slices.
	var result = tree.change_scene_to_packed(packed)
	if result != OK:
		await fail(intro,result)
		return
	await tree.scene_changed
	var winter = tree.current_scene
	while is_instance_valid(winter) and not winter.loading_complete:
		await tree.process_frame
	# Draw the completed forest behind the opaque canvas before revealing it.
	await tree.process_frame
	await tree.process_frame
	revealing = true
	var fade = create_tween().set_parallel(true)
	fade.tween_property(canvas,"modulate:a",0.0,1.25).set_trans(Tween.TRANS_SINE)
	fade.tween_property(wind,"volume_db",-45.0,1.25)
	await fade.finished
	if is_instance_valid(winter):
		winter.set_process_input(true)
	queue_free()

func fail(intro,code: int):
	if is_instance_valid(intro):
		intro.recover_door(code)
		if is_instance_valid(intro.door_wind):
			intro.door_wind.play(wind.get_playback_position())
	queue_free()
