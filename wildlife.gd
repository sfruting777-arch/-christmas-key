extends Node3D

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
var face = Node3D.new()
var eyes = []
var fur = ShaderMaterial.new()
var start = Vector3.ZERO
var progress = -1.0
var shapes = {}

func oval(parent,p,r,color,tilt=0.0):
	var n = MeshInstance3D.new()
	if not shapes.has(color):
		var mesh = SphereMesh.new()
		mesh.radius = 1.0
		mesh.height = 2.0
		mesh.radial_segments = 14
		mesh.rings = 8
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.86
		mesh.material = mat
		shapes[color] = mesh
	n.mesh = shapes[color]
	n.position = p
	n.rotation.z = tilt
	n.scale = r
	n.visibility_range_end = 35
	parent.add_child(n)
	return n

func build():
	add_child(pivot)
	pivot.add_child(face)
	var white = "fffaf1"
	var pearl = "e3eaf5"
	var ink = "251c2c"
	if not bird:
		var model = preload("res://rabbit.glb").instantiate()
		pivot.add_child(model)
		var body = model if model is MeshInstance3D else model.find_children("*","MeshInstance3D")[0]
		fur.shader = preload("res://rabbit.gdshader")
		fur.set_shader_parameter("fur",body.get_active_material(0).albedo_texture)
		fur.set_shader_parameter("offset",phase)
		body.material_override = fur
		body.visibility_range_end = 35
		model.scale = Vector3.ONE*0.85
		model.position.y = 0.37
		return
	oval(pivot,Vector3(0,0.34,0),Vector3(0.255,0.34,0.22),pearl)
	oval(pivot,Vector3(0,0.32,0.07),Vector3(0.21,0.27,0.166),white)
	face.position.y = 0.61
	oval(face,Vector3.ZERO,Vector3(0.295,0.251,0.248),pearl)
	for side in [-1,1]:
		oval(pivot,Vector3(side*0.22,0.32,-0.043),Vector3(0.09,0.267,0.17),"c6d2e2",side*0.14)
		for i in 3:
			oval(pivot,Vector3(side*0.237,0.22+0.066*i,0.11),Vector3(0.035,0.012,0.016),"758399",side*0.32)
		oval(pivot,Vector3(side*0.094,0.048,0.048),Vector3(0.071,0.061,0.101),"826346")
		oval(face,Vector3(side*0.112,0.0,0.172),Vector3(0.151,0.17,0.091),white)
	oval(face,Vector3(0,-0.065,0.254),Vector3(0.039,0.063,0.037),ink).rotation.x = -0.3
	for side in [-1,1]:
		var eye = Node3D.new()
		face.add_child(eye)
		eyes.append(eye)
		eye.position = Vector3(side*0.11,0.021,0.25)
		oval(eye,Vector3.ZERO,Vector3.ONE*0.065,"e9a02a")
		var radius = 0.043
		oval(eye,Vector3(0,0,0.034),Vector3.ONE*radius,ink)
		oval(eye,Vector3(-0.008,0.01,0.07524),Vector3.ONE*0.008,"ffffff")

func _process(dt):
	phase += dt
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	var delta_eye = to_local(camera.global_position)
	var dist = delta_eye.length()
	if dist>32 and progress<0:
		return
	if bird:
		var limit = 1.54
		var look = clampf(atan2(delta_eye.x,delta_eye.z),-limit,limit)
		face.rotation.y = lerp_angle(face.rotation.y,look*(1.0-smoothstep(5.0,12.0,dist)),1.0-exp(-3.5*dt))
		face.rotation.z = 0.09*sin(phase*1.32)
		for eye in eyes:
			eye.scale.y = 0.05+0.95*smoothstep(0.0,0.11,abs(fmod(phase,4.7)-2.0))
		face.rotation.x = 0.16+0.055*sin(phase*1.67)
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
		hop_index+=1
		progress = 0.19
		if hop_index==route.size()-1:
			escaped = true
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
