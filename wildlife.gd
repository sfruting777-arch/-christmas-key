extends Node3D

static var animal_scenes={}

var bird = false
var flank = 1
var route = []
var hop_index = 0
var snow
var crossing = INF
var escaped = false
var heading = 0.0
var phase = 0.0
var pivot = Node3D.new()
var gaze = 0.0
var fur = ShaderMaterial.new()
var start = Vector3.ZERO
var progress = -1.0
var sounds = preload("res://wildlife_audio.gd").new()

func build():
	add_child(sounds)
	sounds.setup(self)
	add_child(pivot)
	var path="res://owl.glb" if bird else "res://rabbit.glb"
	if not animal_scenes.has(path):
		# Read embedded model data directly, without an editor import-cache dependency.
		var document=GLTFDocument.new()
		var state=GLTFState.new()
		var error=document.append_from_buffer(FileAccess.get_file_as_bytes(path),"",state)
		if error!=OK:
			push_error("Could not read %s: %s" % [path,error])
			return
		var decoded=document.generate_scene(state)
		if decoded==null:
			push_error("Could not create model scene: %s" % path)
			return
		var packed=PackedScene.new()
		error=packed.pack(decoded)
		decoded.free()
		if error!=OK:
			push_error("Could not cache model scene: %s" % path)
			return
		animal_scenes[path]=packed
	var model=animal_scenes[path].instantiate()
	pivot.add_child(model)
	var body = model if model is MeshInstance3D else model.find_children("*","MeshInstance3D")[0]
	fur.shader = preload("res://owl.gdshader") if bird else preload("res://rabbit.gdshader")
	fur.set_shader_parameter("feathers" if bird else "fur",body.get_active_material(0).albedo_texture)
	body.material_override = fur
	body.visibility_range_end = 0 if bird else 35
	body.extra_cull_margin = 1.0
	if bird:
		model.scale = Vector3.ONE*0.88
		model.rotation.y = -PI/2
		model.position = Vector3(0.01,0.43,-0.09)
	else:
		fur.set_shader_parameter("offset",phase)
		model.scale = Vector3.ONE*0.85
		model.position.y = 0.37

func _process(dt):
	phase += dt
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	var eye = camera.global_position
	if get_parent().princess_ready:
		eye = get_parent().princess.global_position + Vector3.UP*1.55
	var delta_eye = to_local(eye)
	var dist = delta_eye.length()
	if bird:
		sounds.update_owl(dt,dist)
	if dist>32 and progress<0:
		return
	if bird:
		var attention = 1.0-smoothstep(5.0,13.0,dist)
		var target = clampf(atan2(delta_eye.x,delta_eye.z-0.13),-1.39,0.53)
		gaze = lerpf(gaze,target*attention,1.0-exp(-3.4*dt))
		var down = atan2(0.72-delta_eye.y,Vector2(delta_eye.x,delta_eye.z).length())
		fur.set_shader_parameter("turn",0.86+gaze+0.035*sin(phase*1.2))
		fur.set_shader_parameter("nod",clampf(down,0.0,0.37)*attention+0.025*sin(phase*1.7))
		fur.set_shader_parameter("blink",1.0-smoothstep(0.01,0.125,absf(fmod(phase,4.7)-2.0)))
		return
	if escaped:
		return
	if progress < 0.0:
		pivot.scale.y = 1.0+0.013*sin(phase*3.6)
		if Vector2(delta_eye.x,delta_eye.z).length()>3.15:
			return
		progress = 0.0
		heading = rotation.y
	progress += dt
	var aim = route[hop_index+1]-route[hop_index]
	var yaw = atan2(aim.x,aim.z)
	if progress<0.19:
		rotation.y = lerp_angle(heading,yaw,smoothstep(0.0,0.19,progress))
		pivot.scale.y = 1.0-0.16*sin(PI*progress/0.19)
		return
	rotation.y = yaw
	var t = clampf((progress-0.19)/0.32,0.0,1.0)
	var air = minf(t/0.88,1.0)
	if hop_index+air>=crossing:
		crossing = INF
		snow.restart()
		snow.emitting = true
	var lift = 4.0*air*(1.0-air)
	var p = route[hop_index].lerp(route[hop_index+1],air)
	position = get_parent().point(p.x,p.z)
	position.y = maxf(position.y,p.y)+lift*0.31
	pivot.rotation.x = -0.21*sin(air*TAU)
	pivot.scale = Vector3(1,1-0.09*lift,1+0.13*lift)
	fur.set_shader_parameter("lift",lift)
	if t>=1:
		sounds.landing()
		get_parent().rabbit_tracks.reveal(self,hop_index+1)
		hop_index+=1
		progress = 0.19
		if hop_index==route.size()-1:
			escaped = true
			pivot.rotation = Vector3.ZERO
			pivot.scale = Vector3.ONE
			fur.set_shader_parameter("lift",0.0)
			rotation.y = atan2(camera.global_position.x-position.x,camera.global_position.z-position.z)
			progress = -1.0

func plan_escape(trunks,saplings):
	var obstacles = []
	for tr in trunks:
		obstacles.append(Vector2(tr.origin.x,tr.origin.z))
	for plant in saplings:
		obstacles.append(Vector2(plant.x,plant.z))
	var best = INF
	for k in range(-12,13):
		var cost = absf(k)*0.055
		var path = [start]
		for j in range(1,10):
			var z = start.z+j*k*0.065
			var p = get_parent().point(start.x+flank*j*1.12,z)
			var before = path.back()
			cost += pow(absf(p.y-before.y),2)
			for spot in obstacles:
				if absf(spot.x-p.x)>2 or absf(spot.y-p.z)>2:
					continue
				var closest = Geometry2D.get_closest_point_to_segment(spot,Vector2(before.x,before.z),Vector2(p.x,p.z))
				cost += maxf(0,0.92-closest.distance_to(spot))*35
			path.append(p)
		if cost<best:
			best = cost
			route = path
