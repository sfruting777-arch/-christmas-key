extends Node3D

var bird = false
var flank = 1
var route = []
var hop_index = 0
var escaped = false
var heading = 0.0
var phase = 0.0
var pivot = Node3D.new()
var face = Node3D.new()
var eyes = []
var ears = []
var feet = []
var nose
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
	if bird:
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
	else:
		bunny()
	for side in [-1,1]:
		var eye = Node3D.new()
		face.add_child(eye)
		eyes.append(eye)
		eye.position = Vector3(side*0.11,0.021,0.25) if bird else Vector3(side*0.113,0.015,0.114)
		if bird:
			oval(eye,Vector3.ZERO,Vector3.ONE*0.065,"e9a02a")
		var radius = 0.043 if bird else 0.032
		oval(eye,Vector3(0,0,0.034 if bird else 0.0),Vector3.ONE*radius,ink)
		oval(eye,Vector3(-0.008,0.01,0.075 if bird else 0.024),Vector3.ONE*0.008,"ffffff")

func _process(dt):
	phase += dt
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	var delta_eye = to_local(camera.global_position)
	var dist = delta_eye.length()
	if dist>32 and progress<0:
		return
	var limit = 1.54 if bird else 0.57
	var look = clampf(atan2(delta_eye.x,delta_eye.z),-limit,limit)
	face.rotation.y = lerp_angle(face.rotation.y,look*(1.0-smoothstep(5.0,12.0,dist)),1.0-exp(-3.5*dt))
	face.rotation.z = 0.09*sin(phase*1.32)
	for eye in eyes:
		eye.scale.y = 0.05+0.95*smoothstep(0.0,0.11,abs(fmod(phase,4.7)-2.0))
	if bird:
		face.rotation.x = 0.16+0.055*sin(phase*1.67)
		return
	nose.position.y = -0.02+0.004*sin(phase*17)
	for i in 2:
		ears[i].rotation.z = (0.27+0.085*sin(phase*3+i))*(1-2*i)
		ears[i].rotation.x = -0.19+0.11*sin(phase*2+i)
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
	var lift = 4.0*air*(1.0-air)
	var p = route[hop_index].lerp(route[hop_index+1],air)
	position = get_parent().point(p.x,p.z)
	position.y = maxf(position.y,p.y)+lift*0.31
	pivot.rotation.x = -0.21*sin(air*TAU)
	pivot.scale = Vector3(1,1-0.09*lift,1+0.13*lift)
	face.rotation.y = 0
	for ear in ears:
		ear.rotation.x = -0.23-0.88*lift
	for i in feet.size():
		feet[i].position.z = (0.205+lift*0.033) if i%2 else (-0.07-lift*0.15)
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

# Cross sections carry height, lateral radius, depth and forward offset.
func coat(parent, key, rings):
	if not shapes.has(key):
		var st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var last = []
		for i in range((rings.size()-1)*5+1):
			var k = mini(floori(i/5.0),rings.size()-2)
			var t = i/5.0-k
			var a = rings[k]
			var b = rings[k+1]
			var c = rings[maxi(0,k-1)]
			var d = rings[mini(k+2,rings.size()-1)]
			var r = a.lerp(b,t)+0.5*t*(1-t)*((a-c-b+a)*(1-t)-(d-b-b+a)*t)
			var row = []
			for j in 36:
				var angle = TAU*j/36.0
				row.append(Vector3(sin(angle)*r.y,r.x,cos(angle)*r.z+r.w))
			if i>0:
				for j in 36:
					var m = (j+1)%36
					for v in [last[j],row[j],last[m],last[m],row[j],row[m]]:
						var shade = smoothstep(rings[0].x,rings[-1].x,v.y)
						st.set_color(Color("acbbd1").lerp(Color("fffaf2"),sqrt(shade)))
						st.add_vertex(v)
			last = row
		st.index()
		st.generate_normals()
		var mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.94
		mat.rim_enabled = true
		mat.rim = 0.42
		mat.rim_tint = 0.65
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(mat)
		shapes[key] = st.commit()
	var skin = MeshInstance3D.new()
	skin.mesh = shapes[key]
	parent.add_child(skin)

func bunny():
	coat(pivot,"body",[Vector4(0.044,0.002,0.002,-0.06),Vector4(0.083,0.162,0.237,-0.067),Vector4(0.19,0.201,0.306,-0.058),Vector4(0.295,0.182,0.274,-0.033),Vector4(0.385,0.135,0.163,0.066),Vector4(0.46,0.097,0.097,0.137),Vector4(0.49,0.002,0.002,0.14)])
	face.position = Vector3(0,0.434,0.153)
	coat(face,"cheeks",[Vector4(-0.143,0.002,0.002,0.033),Vector4(-0.108,0.116,0.139,0.039),Vector4(-0.053,0.168,0.181,0.022),Vector4(0.017,0.159,0.157,0),Vector4(0.101,0.125,0.128,-0.02),Vector4(0.145,0.071,0.076,-0.026),Vector4(0.16,0.002,0.002,-0.026)])
	oval(pivot,Vector3(0,0.204,-0.354),Vector3(0.092,0.098,0.084),"fffaf5")
	for s in [-1,1]:
		var ear = Node3D.new()
		face.add_child(ear)
		ear.position = Vector3(s*0.062,0.105,-0.04)
		ears.append(ear)
		coat(ear,"ear",[Vector4(-0.03,0.023,0.021,0),Vector4(0.095,0.051,0.034,0),Vector4(0.21,0.048,0.03,-0.018),Vector4(0.29,0.028,0.018,-0.05),Vector4(0.31,0.001,0.001,-0.064)])
		oval(ear,Vector3(0,0.147,0.014),Vector3(0.033,0.128,0.016),"e7a9a2").rotation.x=-0.145
		oval(face,Vector3(0.043*s,-0.067,0.17),Vector3(0.062,0.05,0.045),"fffaf2")
		oval(pivot,Vector3(s*0.139,0.146,-0.132),Vector3(0.096,0.146,0.16),"e2e7ee")
		oval(pivot,Vector3(s*0.091,0.122,0.16),Vector3(0.048,0.104,0.05),"f3f0ef").rotation.x=-0.25
		feet.append(oval(pivot,Vector3(s*0.153,0.041,-0.07),Vector3(0.062,0.048,0.128),"edeef1"))
		feet.append(oval(pivot,Vector3(s*0.092,0.033,0.205),Vector3(0.046,0.039,0.073),"fffaf2"))
		for j in 3:
			oval(face,Vector3(s*0.131,-0.064+0.015*j,0.201),Vector3(0.102,0.0014,0.0014),"b5a49e",s*(j-1)*0.17)
	nose = oval(face,Vector3(0,-0.029,0.206),Vector3(0.024,0.015,0.014),"b76570")
