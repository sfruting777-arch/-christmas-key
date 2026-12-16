extends Node3D

var model_cache = {}
var arm = Node3D.new()
var guide = Node3D.new()
var sword = Node3D.new()
var pointing = 0.0
var guides_path = false
var salute = 2.0
var waiting = true
var head = Node3D.new()
var lamp = Node3D.new()
var eyes = []
var mats = {}
var time = 0.0
var glow = OmniLight3D.new()

func part(parent, pos, size, tint, taper = -1.0):
	var n = MeshInstance3D.new()
	if taper < 0:
		var m = SphereMesh.new()
		m.radius = 1
		m.height = 2
		m.radial_segments = 18
		m.rings = 10
		n.mesh = m
	else:
		var m = CylinderMesh.new()
		m.bottom_radius = 1
		m.top_radius = taper
		m.height = 2
		m.radial_segments = 16
		n.mesh = m
	if not mats.has(tint):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.8
		if tint == "e9ad48":
			mat.metallic = 0.43
			mat.roughness = 0.31
		if tint == "c5d7e4":
			mat.metallic = 0.72
			mat.roughness = 0.27
		if tint == "fff1ae":
			mat.emission_enabled = true
			mat.emission = Color("ffb547")
			mat.emission_energy_multiplier = 3
		mats[tint] = mat
	n.material_override = mats[tint]
	n.position = pos
	n.scale = size
	parent.add_child(n)
	return n

func rod(parent,a,b,r,tint):
	var n = part(parent,(a+b)*0.5,Vector3(r,a.distance_to(b)*0.5,r),tint,1.0)
	n.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _ready():
	guides_path = position.x>get_parent().path_x(position.z)
	var coat = "981936"
	var gold = "e9ad48"
	var boot = "2b1d29"
	var fur = "a26849"
	var pink = "e29a87"
	var cream = "ffe2bd"
	part(self,Vector3(0,-0.12,0),Vector3(0.58,0.22,0.48),"e1edff")
	part(self,Vector3(0,0.55,0),Vector3(0.253,0.235,0.21),coat,0.68)
	part(self,Vector3(0,0.34,0),Vector3(0.258,0.018,0.215),gold,0.98)
	part(self,Vector3(0,0.47,0),Vector3(0.24,0.036,0.201),boot,0.976)
	part(self,Vector3(0,0.47,0.2),Vector3(0.055,0.039,0.012),gold)
	part(self,Vector3(0,0.78,0),Vector3(0.203,0.055,0.18),gold)
	add_child(head)
	head.position = Vector3(0,1.002,0.02)
	part(head,Vector3.ZERO,Vector3(0.292,0.265,0.258),fur)
	arm.position = Vector3(0.19,0.70,0)
	add_child(arm)
	guide.position = Vector3(-0.19,0.70,0)
	add_child(guide)
	guide.add_child(sword)
	sword.position = -guide.position
	for side in [-1,1]:
		part(self,Vector3(side*0.114,0.26,0),Vector3(0.084,0.115,0.09),boot,1.0)
		part(self,Vector3(side*0.114,0.139,0.046),Vector3(0.102,0.081,0.162),boot)
		for j in 3:
			part(self,Vector3(side*0.068,0.55+0.082*j,0.185-0.012*j),Vector3.ONE*0.019,gold)
		var shoulder = Vector3(side*0.19,0.70,0)
		var hand = Vector3(0.405,0.80,0.22) if side==1 else Vector3(-0.285,0.445,0.07)
		var parent = arm if side==1 else guide
		var origin = arm.position if side==1 else guide.position
		rod(parent,shoulder-origin,hand-origin,0.076,coat)
		rod(parent,shoulder.lerp(hand,0.72)-origin,shoulder.lerp(hand,0.88)-origin,0.082,gold)
		part(self,shoulder,Vector3(0.107,0.048,0.10),gold)
		part(parent,hand-origin,Vector3.ONE*0.074,pink)
		var ear = Vector3(side*0.241,0.172,-0.038)
		part(head,ear,Vector3(0.173,0.176,0.085),fur)
		part(head,ear+Vector3(0,0,0.044),Vector3(0.133,0.14,0.056),pink)
		var eye = Node3D.new()
		eye.position = Vector3(side*0.126,0.046,0.221)
		head.add_child(eye)
		eyes.append(eye)
		part(eye,Vector3.ZERO,Vector3(0.047,0.061,0.037),"170e19")
		part(eye,Vector3(-0.012,0.023,0.031),Vector3.ONE*0.012,"ffffff")
		part(head,Vector3(side*0.065,-0.069,0.244),Vector3(0.113,0.091,0.117),cream)
		for j in 3:
			rod(head,Vector3(0.09*side,-0.065,0.321),Vector3(0.29*side,-0.13+0.056*j,0.354),0.003,cream)
	part(head,Vector3(0,-0.026,0.351),Vector3(0.055,0.039,0.04),"43212d")
	part(head,Vector3(0,0.294,0),Vector3(0.152,0.081,0.14),coat,1.08)
	part(head,Vector3(0,0.237,0),Vector3(0.173,0.017,0.175),gold,1.0)
	part(head,Vector3(0,0.317,0.148),Vector3.ONE*0.032,gold)
	var prev = Vector3(0,0.39,-0.15)
	for i in range(1,19):
		var t = i/18.0
		var next = Vector3(-0.59*t,0.39-0.25*sin(t*2.6),-0.15-0.27*sin(t*PI))
		rod(self,prev,next,0.021-0.012*t,pink)
		prev = next
	add_child(lamp)
	lamp.position = Vector3(0.405,0.80,0.22)
	for side in [-1,1]:
		rod(lamp,Vector3.ZERO,Vector3(side*0.092,-0.151,0),0.009,gold)
	for i in 6:
		var axis = Vector3(cos(i*TAU/6),0,sin(i*TAU/6))
		rod(lamp,axis*0.102-Vector3.UP*0.39,axis*0.102-Vector3.UP*0.19,0.009,boot)
	part(lamp,Vector3(0,-0.29,0),Vector3(0.093,0.10,0.093),"fff1ae",1.0)
	part(lamp,Vector3(0,-0.161,0),Vector3(0.133,0.039,0.133),gold,0.36)
	part(lamp,Vector3(0,-0.406,0),Vector3(0.107,0.022,0.107),gold,1.12)
	glow.position = Vector3(0,-0.285,0.1)
	glow.omni_range = 4.2
	glow.light_color = Color("ffb155")
	lamp.add_child(glow)
	sabre()
	var groups = [self,head,arm,lamp,eyes[0],eyes[1],guide,sword]
	for i in groups.size():
		combine(groups[i],i)

# Rounded decorative blade moves with the guiding paw.
func sabre():
	var gold = "e9ad48"
	var grip = Vector3(-0.285,0.445,0.07)
	var axis = Vector3(0.31,0.95,0).normalized()
	var guard = grip-axis*0.112
	rod(sword,grip-axis*0.105,grip+axis*0.098,0.024,"2b1d29")
	for i in 7:
		var ring = grip+axis*(i*0.03-0.09)
		rod(sword,ring,ring+axis*0.007,0.025,gold)
	part(sword,grip+axis*0.11,Vector3(0.034,0.026,0.031),gold)
	rod(sword,guard+Vector3(-0.095,0,0),guard+Vector3(0.080,0,0),0.017,gold)
	var last = guard+Vector3(-0.095,0,0)
	for i in range(1,9):
		var t = i/8.0
		var q = guard.lerp(grip+axis*0.10,t)+Vector3(-0.095*cos(PI*t*0.5),0,0.006)
		rod(sword,last,q,0.011,gold)
		last = q
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev = []
	for i in 17:
		var t = i/16.0
		var center = guard-axis*(0.02+0.46*t)+Vector3(-0.125*t*t,0,0)
		var radius = 0.034*pow(1.0-t,0.35)+0.0025
		var across = Vector3(axis.y,-axis.x,0)*radius
		var ring = [center+across,center+Vector3(0,0,0.006),center-across,center-Vector3(0,0,0.006)]
		if i>0:
			for j in 4:
				var k = (j+1)%4
				for v in [prev[j],ring[j],prev[k],prev[k],ring[j],ring[k]]:
					st.add_vertex(v)
		prev = ring
	st.generate_normals()
	var mesh = MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = mats["c5d7e4"] if mats.has("c5d7e4") else silver()
	sword.add_child(mesh)

func silver():
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("c5d7e4")
	mat.metallic = 0.65
	mat.roughness = 0.3
	mats["c5d7e4"] = mat
	return mat

# Keep independently animated parts separate. Share rigid meshes across the patrol.
func combine(parent,index):
	var builders = {}
	var build = not model_cache.has(index)
	for node in parent.get_children():
		if not node is MeshInstance3D:
			continue
		if build:
			var material = node.material_override
			if not builders.has(material):
				var tool = SurfaceTool.new()
				tool.begin(Mesh.PRIMITIVE_TRIANGLES)
				tool.set_material(material)
				builders[material] = tool
			builders[material].append_from(node.mesh,0,node.transform)
		node.free()
	if build:
		model_cache[index] = []
		for mat in builders:
			var mesh = builders[mat].commit()
			mesh.surface_set_material(0,mat)
			model_cache[index].append(mesh)
	for mesh in model_cache[index]:
		var item = MeshInstance3D.new()
		item.mesh = mesh
		item.visibility_range_end = 48.0
		item.visibility_range_end_margin = 3.0
		parent.add_child(item)

func _process(delta):
	time += delta
	var camera = get_viewport().get_camera_3d()
	if camera:
		var p = to_local(camera.global_position)
		var distance = p.length()
		glow.visible = distance < 22.0
		if distance > 6.5:
			waiting = true
		if distance > 24.0:
			return
		if distance < 4.7 and waiting:
			waiting = false
			salute = 0.0
		salute = minf(2.0,salute+delta)
		pointing = lerpf(pointing,(1.0-smoothstep(4.0,7.0,distance)) if guides_path else 0.0,1.0-exp(-2.6*delta))
		var z_next = move_toward(position.z,5.0,5.0)
		var road = get_parent()
		var along = Vector3(road.path_x(z_next)-road.path_x(position.z),0,z_next-position.z).normalized()
		along.y = 0.36
		var aim = (global_basis.inverse()*along.normalized()).normalized()
		var turn = Quaternion(Vector3(-0.31,-0.95,0).normalized(),aim)
		# Present the broad face of the blade vertically, instead of its thin edge.
		var across = turn*Vector3(0.95,-0.31,0).normalized()
		var up = (Vector3.UP-aim*aim.dot(Vector3.UP)).normalized()
		turn = Quaternion(aim,across.signed_angle_to(up,aim))*turn
		guide.quaternion = Quaternion.IDENTITY.slerp(turn,pointing)
		var weight = 1.0-smoothstep(4.5,8.0,p.length())
		head.rotation.y = lerp_angle(head.rotation.y,clampf(atan2(p.x,p.z),-0.98,0.98)*weight,1.0-exp(-5.0*delta))
		head.rotation.x = -0.24*weight+0.04*sin(time*2)
	var lift = smoothstep(0.0,0.55,salute)*(1.0-smoothstep(1.05,1.95,salute))
	head.rotation.x += 0.23*sin(PI*clampf((salute-0.25)/0.83,0.0,1.0))
	arm.rotation.z = lift*0.54
	lamp.position = arm.transform*Vector3(0.215,0.10,0.22)
	for e in eyes:
		e.scale.y = 0.06+0.94*smoothstep(0.0,0.105,abs(fmod(time,3.8)-2.2))
	lamp.rotation.z = 0.115*sin(time*2.3)
	glow.light_energy = 0.94+0.42*lift+0.055*sin(time*4.2)
