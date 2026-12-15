extends Node3D

var cam = Camera3D.new()
var hud = Control.new()
var fps = Label.new()
var stick = Vector2.ZERO
var base = Vector2.ZERO
var left = -1
var right = -1
var rng = RandomNumberGenerator.new()

func path_x(z):
	return 4.0*sin(z*0.14)

func ground(x,z):
	var d = abs(x-path_x(z))
	return 0.17*smoothstep(1.15,2.1,d)+0.055*sin(x*2.2+z)*sin(z*1.3)+0.46*sin(z*0.21)+smoothstep(2.0,8.0,d)*(1.7+sin(x*0.48+z*0.19)+0.72*cos(z*0.65-x*0.21)+0.18*sin(x*1.6+z))

func point(x,z):
	return Vector3(x,ground(x,z),z)

func triangle(s,a,b,c,color):
	for p in [a,b,c]:
		s.set_color(color)
		s.add_vertex(p)

func finish(s):
	var mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.set_material(mat)
	s.generate_normals()
	return s.commit()

func batch(mesh,poses):
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = poses.size()
	for i in poses.size():
		m.set_instance_transform(i,poses[i])
	var n = MultiMeshInstance3D.new()
	n.multimesh = m
	add_child(n)

func fir():
	var s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 110:
		var f = j/110.0
		var y = 0.85+8.55*f
		var a = j*2.39996+rng.randf_range(-0.22,0.22)
		var v = Vector3(cos(a),0,sin(a))
		var w = v.cross(Vector3.UP)
		var length_b = (0.18+2.35*pow(1.0-f,0.78))*rng.randf_range(0.64,1.15)
		var previous = []
		var dark = Color("143837").lightened(rng.randf()*0.05)
		var snow = Color("dae5f3").darkened(rng.randf()*0.12)
		for k in 6:
			var t = k/5.0
			var center = Vector3.UP*y+length_b*(v*t+Vector3.UP*(0.24-0.62*t+0.34*t*t*t))
			var width = length_b*(0.04+0.18*sin(PI*pow(t,0.8)))*rng.randf_range(0.8,1.18)
			var ring = []
			for b in 7:
				var ang = TAU*b/7
				var q = center+w*sin(ang)*width+Vector3.UP*cos(ang)*width*0.74
				if b==3 or b==4:
					q.y -= width*rng.randf_range(0.0,0.72)
				ring.append(q)
			if k>0:
				for b in 7:
					var c = (b+1)%7
					var color = snow if b in [0,1,5,6] else dark
					triangle(s,previous[b],ring[b],ring[c],color)
					triangle(s,previous[b],ring[c],previous[c],color)
				for side in [-1,1]:
					var edge = ring[2 if side==1 else 5]
					for m in 3:
						var needle = edge+width*(v*rng.randf()+side*w*rng.randf_range(0.2,0.7)-Vector3.UP*rng.randf_range(0.45,1.3))
						triangle(s,edge,needle,center-v*width*0.55,dark)
			previous = ring
	s.index()
	return finish(s)

func _ready():
	rng.seed = 1912
	var sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://dusk.gdshader")
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ebae6")
	env.ambient_light_energy = 0.66
	env.fog_enabled = true
	env.fog_density = 0.015
	env.fog_sky_affect = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_light_color = Color("8797b4")
	env.fog_sun_scatter = 0.0
	cam.environment = env
	add_child(cam)
	cam.position = point(path_x(33),33)+Vector3.UP*1.7
	cam.rotation = Vector3(-0.09,-0.24,0)
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-11,161,0)
	sun.light_color = Color("ffd4a1")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48
	var s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-100,100):
		for j in range(-100,100):
			var x = i*0.5
			var z = j*0.5
			var a = point(x,z)
			var b = point(x+0.5,z)
			var c = point(x,z+0.5)
			var d = point(x+0.5,z+0.5)
			triangle(s,a,b,c,Color("f4f8ff"))
			triangle(s,c,b,d,Color("f4f8ff"))
	s.index()
	var land = MeshInstance3D.new()
	land.mesh = finish(s)
	var shader = ShaderMaterial.new()
	shader.shader = preload("res://snow.gdshader")
	land.material_override = shader
	add_child(land)
	var trees = {}
	var meshes = [fir(),fir(),fir()]
	var trunks = []
	for i in range(-12,13):
		for j in range(-12,13):
			var x = i*4+rng.randf_range(-1.4,1.4)
			var z = j*4+rng.randf_range(-1.4,1.4)
			if abs(x-path_x(z)) < 4.6:
				continue
			var scale_factor = rng.randf_range(0.53,1.55)
			var basis_tree = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
			var cell = Vector3i(floori(x/16),rng.randi_range(0,2),floori(z/16))
			if not trees.has(cell):
				trees[cell] = []
			trees[cell].append(Transform3D(basis_tree,point(x,z)))
			trunks.append(Transform3D(basis_tree,point(x,z)+Vector3.UP*3.85*scale_factor))
	var trunk = CylinderMesh.new()
	trunk.height = 10.7
	trunk.bottom_radius = 0.23
	trunk.top_radius = 0.04
	trunk.radial_segments = 7
	trunk.material = StandardMaterial3D.new()
	trunk.material.albedo_color = Color("392932")
	batch(trunk,trunks)
	for group in trees:
		batch(meshes[group.y],trees[group])
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fps)
	fps.position = Vector2(85,32)
	fps.add_theme_color_override("font_shadow_color",Color.BLACK)
	fps.add_theme_font_size_override("font_size",22)
	hud.draw.connect(draw_pad)

func draw_pad():
	var p = base if left >= 0 else Vector2(165,hud.size.y-145)
	hud.draw_circle(p,82,Color(0.04,0.1,0.2,0.32))
	hud.draw_arc(p,80,0,TAU,64,Color("ecd5a4"),2,true)
	hud.draw_circle(p+stick*62,30,Color(1,0.94,0.83,0.82))

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			if e.position.x < hud.size.x/2 and left < 0:
				left = e.index
				base = e.position
			elif e.position.x >= hud.size.x/2 and right < 0:
				right = e.index
		else:
			if e.index == left:
				left = -1
				stick = Vector2.ZERO
			if e.index == right:
				right = -1
		hud.queue_redraw()
	if e is InputEventScreenDrag:
		if e.index == left:
			stick = ((e.position-base)/62).limit_length()
			hud.queue_redraw()
		elif e.index == right:
			cam.rotation.y -= e.relative.x*0.004
			cam.rotation.x = clamp(cam.rotation.x-e.relative.y*0.004,-1.2,1.2)

func _process(dt):
	var move = stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var p = cam.position+Vector3(move.x,0,move.y).rotated(Vector3.UP,cam.rotation.y)*dt*5
	p.x = clamp(p.x,-46,46)
	p.z = clamp(p.z,-46,46)
	p.y = ground(p.x,p.z)+1.7
	cam.position = p
	fps.text = "WINTER   /   02      %d FPS" % Engine.get_frames_per_second()
