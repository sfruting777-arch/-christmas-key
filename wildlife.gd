extends Node3D

var bird = false
var companion = false
var joined = false
var last_player = Vector3.ZERO
var destination = Vector3.ZERO
var flight = 0.3
var delay = 0.0
var phase = 0.0
var pivot = Node3D.new()
var face = Node3D.new()
var eyes = []
var ears = []
var feet = []
var nose
var start = Vector3.ZERO
var target = Vector3.ZERO
var progress = -1.0
var rest = 0.0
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
		oval(pivot,Vector3(0,0.228,-0.048),Vector3(0.206,0.213,0.285),pearl)
		oval(pivot,Vector3(0,0.244,0.103),Vector3(0.156,0.178,0.155),white)
		oval(pivot,Vector3(0,0.184,-0.328),Vector3.ONE*0.095,white)
		face.position = Vector3(0,0.415,0.165)
		oval(face,Vector3.ZERO,Vector3(0.186,0.174,0.169),white)
		for side in [-1,1]:
			var ear = Node3D.new()
			face.add_child(ear)
			ear.position = Vector3(side*0.067,0.111,-0.038)
			ears.append(ear)
			oval(ear,Vector3(0,0.142,0),Vector3(0.056,0.187,0.042),pearl)
			oval(ear,Vector3(0,0.152,0.024),Vector3(0.033,0.143,0.022),"f4b4b5")
			oval(face,Vector3(side*0.042,-0.049,0.143),Vector3(0.062,0.054,0.06),white)
			oval(pivot,Vector3(side*0.132,0.158,-0.117),Vector3(0.119,0.149,0.168),white)
			for leg in [-1,1]:
				var foot = oval(pivot,Vector3(side*(0.128-0.04*leg),0.045,0.056+leg*0.156),Vector3(0.061,0.054,0.11),pearl)
				feet.append(foot)
		if companion:
			var bow = Node3D.new()
			face.add_child(bow)
			bow.position = Vector3(-0.082,0.142,0.097)
			bow.rotation.z = 0.18
			for sign_x in [-1,1]:
				oval(bow,Vector3(sign_x*0.055,0,0),Vector3(0.061,0.046,0.032),"d61337",sign_x*0.22)
				oval(bow,Vector3(sign_x*0.032,-0.047,0),Vector3(0.022,0.061,0.013),"a9072b",sign_x*0.51)
			oval(bow,Vector3(0,0,0.026),Vector3.ONE*0.033,"fa2946")
		nose = oval(face,Vector3(0,-0.02,0.201),Vector3(0.028,0.02,0.017),"ba6b72")
	for side in [-1,1]:
		var eye = Node3D.new()
		face.add_child(eye)
		eyes.append(eye)
		eye.position = Vector3(side*0.11,0.021,0.25) if bird else Vector3(side*0.106,0.021,0.132)
		if bird:
			oval(eye,Vector3.ZERO,Vector3.ONE*0.065,"e9a02a")
		var radius = 0.043 if bird else 0.027
		oval(eye,Vector3(0,0,0.034 if bird else 0.0),Vector3.ONE*radius,ink)
		oval(eye,Vector3(-0.008,0.01,0.075 if bird else 0.024),Vector3.ONE*0.008,"ffffff")

func _process(dt):
	phase += dt
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	var delta_eye = to_local(camera.global_position)
	var dist = delta_eye.length()
	if dist>32 and progress<0 and not joined:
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
	if companion:
		follow_player(camera,dt)
		return
	rest = maxf(0.0,rest-dt)
	if progress<0:
		rotation.y = lerp_angle(rotation.y,atan2(target.x-start.x,target.z-start.z),1.0-exp(-3.0*dt)) if rest>0 else rotation.y
	if progress<0 and dist<3.1 and rest<=0:
		progress = 0
		rotation.y = atan2(target.x-start.x,target.z-start.z)
	if progress>=0:
		progress = minf(1.0,progress+dt/2.35)
		var step_t = fmod(progress*5.0,1.0)
		var air = minf(1.0,step_t/0.79)
		var hop = 4.0*air*(1.0-air)
		var pos = start.lerp(target,(floor(progress*5.0)+air)/5.0)
		position = get_parent().point(pos.x,pos.z)+Vector3.UP*0.245*hop
		pivot.rotation.x = -0.24*sin(air*TAU)
		for i in 4:
			feet[i].position.z = 0.056+(0.156+0.068*hop)*(-1 if i%2==0 else 1)
		if progress>=1:
			target = start
			start = position
			rest = 6.5
			progress = -1

func follow_player(camera,dt):
	var player = camera.position
	player.y = 0.0
	var here = Vector3(position.x,0,position.z)
	if not joined:
		if here.distance_to(player)>3.4:
			return
		joined = true
		last_player = player
		destination = here
		delay = 0.45
	var moving = player.distance_to(last_player)>0.001
	if moving:
		var ahead = Vector3.FORWARD.rotated(Vector3.UP,camera.rotation.y)
		var side = Vector3.RIGHT.rotated(Vector3.UP,camera.rotation.y)
		destination = player+ahead*2.45-side*0.79
		destination.x = clampf(destination.x,-46,46)
		destination.z = clampf(destination.z,-46,46)
		for i in 7:
			var guard = get_parent().get_node("Keeper%d"%i).position
			guard.y = 0
			if destination.distance_to(guard)<0.92:
				destination = guard+guard.direction_to(player)*0.96
		if destination.distance_to(Vector3(2.58,0,5))<1.2:
			destination = player-side*1.1
	last_player = player
	delay = maxf(0,delay-dt)
	var gap = here.distance_to(destination)
	var direction = player-here
	if progress<0 and delay<=0 and gap>0.48:
		start = position
		var length_step = minf(gap,clampf(0.62+gap*0.48,0.68,1.93))
		target = here+here.direction_to(destination)*length_step
		target = get_parent().point(target.x,target.z)
		flight = clampf(0.37-gap*0.041,0.235,0.35)
		progress = 0
	if progress>=0:
		direction = target-start
		progress = minf(1,progress+dt/flight)
		var hop = 4.0*progress*(1.0-progress)
		var pos = start.lerp(target,progress)
		position = get_parent().point(pos.x,pos.z)
		position.y = maxf(position.y,pos.y)+hop*flight*0.85
		pivot.rotation.x = -0.21*sin(TAU*progress)
		for i in 4:
			feet[i].position.z = 0.056+(0.156+0.072*hop)*(-1 if i%2==0 else 1)
		if progress>=1:
			progress = -1
			delay = 0.028
	if direction.length_squared()>0.001:
		rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.z),1.0-exp(-9.0*dt))
	face.rotation.x = lerpf(face.rotation.x,-0.22 if progress<0 else 0.0,1.0-exp(-6.0*dt))
