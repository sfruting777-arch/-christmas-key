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

func width_at(z):
	return 1.72+0.13*sin(z*0.57)+0.08*sin(z*1.13)

func ground(x,z):
	var d = abs(x-path_x(z))/sqrt(1.0+pow(0.56*cos(z*0.14),2))
	var clearing = smoothstep(4.8,10.0,Vector2(x-2.58,z-5.0).length())
	var rim = smoothstep(44.0,74.0,max(abs(x),abs(z)))
	var edge = d-width_at(z)+0.09*sin(1.6*x+z)
	var shoulder = smoothstep(-0.48,1.05,edge)
	var drifts = 0.38+0.10*sin(1.31*x+0.6*z)+0.085*cos(1.7*z-0.4*x)
	var woods = smoothstep(3.1,8.5,d)*(1.6+0.94*sin(x*0.48+z*0.19)+0.65*cos(z*0.65-x*0.21)+0.15*sin(x*1.6+z))
	var ripples = (0.015+0.042*shoulder)*sin(x*2.2+z)*sin(z*1.3)
	return rim*(15+3*sin(x*0.18)+4*cos(z*0.23+x*0.09))+clearing*(shoulder*drifts+woods)+ripples+0.46*sin(z*0.21)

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

var needles = StandardMaterial3D.new()

func stroke(img,a,b,r,col):
	var count_steps = maxi(1,ceili(a.distance_to(b)))
	for i in range(count_steps+1):
		var p = Vector2i(a.lerp(b,float(i)/count_steps))
		if p.x>=r and p.x<384-r and p.y>=r and p.y<512-r:
			if r==0:
				img.set_pixelv(p,col)
			else:
				img.fill_rect(Rect2i(p.x-r,p.y-r,2*r+1,2*r+1),col)

func make_needles():
	var img = Image.create(384,512,false,Image.FORMAT_RGBA8)
	stroke(img,Vector2(192,0),Vector2(192,490),4,Color("483727"))
	for i in 58:
		var t = i/58.0
		var start = Vector2(192,8+t*434)
		var side = 1 if i%2==0 else -1
		var end = start+Vector2(side*(20+125*sin(PI*(0.2+0.8*t)))*rng.randf_range(0.6,1.0),rng.randf_range(48,104)*(1.0-t*0.68))
		var axis = (end-start).normalized()
		stroke(img,start,end,2,Color("173933"))
		for j in 95:
			var p = start.lerp(end,rng.randf())
			var direction = axis.rotated(rng.randf_range(-1.23,1.23))
			var col = Color("10292a").lerp(Color("527566"),rng.randf())
			stroke(img,p,p+direction*rng.randf_range(9,28),j%2,col)
		if rng.randf()<0.83:
			var mid = start.lerp(end,rng.randf_range(0.45,0.93))
			for j in 22:
				var p = start.lerp(mid,rng.randf())
				var radius = rng.randi_range(6,15)
				for dy in range(-radius,radius+1):
					var width = sqrt(radius*radius-dy*dy)
					var c = Color("edf3ff").lerp(Color("8da6c2"),smoothstep(-1.0,1.0,float(dy)/radius))
					var row = Rect2i(int(p.x-width),int(p.y+dy),int(width*2)+1,1)
					img.fill_rect(row.intersection(Rect2i(0,0,384,512)),c)
	img.generate_mipmaps()
	needles.albedo_texture = ImageTexture.create_from_image(img)
	needles.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	needles.alpha_scissor_threshold = 0.38
	needles.cull_mode = BaseMaterial3D.CULL_DISABLED
	needles.roughness = 0.94
	needles.vertex_color_use_as_albedo = true

var tips = []
func fir(festive=false):
	var s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(needles)
	for j in 124:
		var f = j/124.0
		var a = j*2.39996+rng.randf_range(-0.24,0.24)
		var v = Vector3(cos(a),0,sin(a))
		var w = v.cross(Vector3.UP)
		var length_b = (0.24+2.25*pow(1.0-f,0.8))*rng.randf_range(0.67,1.18)
		var root = Vector3.UP*(1.22+8.1*f)
		var drop = rng.randf_range(0.32,0.59)-0.39*f
		var slope = rng.randf_range(-0.32,0.32)
		if festive:
			tips.append(root+length_b*(v*0.98-Vector3.UP*(drop+0.035)))
		for strip in 4:
			for k in 4:
				for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
					var t = (k+uv.y)*0.25
					var u = (strip+uv.x)*0.25
					var offset = (u-0.5)*0.71
					var height = -drop*t-0.10*sin(t*PI)-offset*offset*1.85+slope*offset
					s.set_uv(Vector2(u,t))
					s.set_normal((Vector3.UP-w*(slope-3.7*offset)+v*drop).normalized())
					s.set_color(Color.WHITE.darkened(0.39*(1.0-t)))
					s.add_vertex(root+length_b*(t*v+w*offset+Vector3.UP*height))
	s.index()
	return s.commit()

var snow_transforms: Array[Transform3D] = []
var flakes = MultiMeshInstance3D.new()
func snowfall():
	var shape = SphereMesh.new()
	shape.radius = 0.013
	shape.height = 0.026
	shape.radial_segments = 5
	shape.rings = 2
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("eef6ff")
	shape.material = mat
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = shape
	m.instance_count = 900
	for i in m.instance_count:
		var p = Vector3(rng.randf_range(-10,10),rng.randf_range(-6,6),rng.randf_range(-10,10))
		snow_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*rng.randf_range(0.32,1.0)),p))
	flakes.multimesh = m
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)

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
	env.ambient_light_energy = 0.52
	env.fog_enabled = true
	env.fog_density = 0.010
	env.fog_sky_affect = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_light_color = Color("667993")
	env.fog_sun_scatter = 0.0
	cam.environment = env
	add_child(cam)
	cam.position = point(path_x(33),33)+Vector3.UP*1.7
	cam.rotation = Vector3(0.035,-0.43,0)
	var sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-16,161,0)
	sun.light_color = Color("ffd4a1")
	sun.light_energy = 1.48
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 48
	var s = SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(-152,152):
		for j in range(-152,152):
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
	var powder = FastNoiseLite.new()
	powder.seed = 2412
	powder.frequency = 0.082
	powder.fractal_octaves = 4
	var grains = powder.get_seamless_image(512,512)
	grains.generate_mipmaps()
	shader.set_shader_parameter("powder",ImageTexture.create_from_image(grains))
	land.material_override = shader
	add_child(land)
	var trees = {}
	make_needles()
	snowfall()
	var meshes = [fir(),fir(),fir()]
	var trunks = []
	for i in range(-14,15):
		for j in range(-14,15):
			var x = i*4+rng.randf_range(-1.4,1.4)
			var z = j*4+rng.randf_range(-1.4,1.4)
			if Vector2(x-2.58,z-5.0).length()<9.0:
				continue
			if abs(x-path_x(z)) < 4.6 and abs(z)<48:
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
	holiday_tree(trunks)
	batch(trunk,trunks)
	for group in trees:
		batch(meshes[group.y],trees[group])
	lanterns()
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
	var clock = Time.get_ticks_msec()*0.001
	var m = flakes.multimesh
	for i in m.instance_count:
		var tr = snow_transforms[i]
		var p0 = tr.origin
		p0.y -= dt*(0.38+0.11*(i%6))
		p0.x += dt*(0.21+0.36*sin(clock+i))
		tr.origin = cam.position+(p0-cam.position+Vector3(10,6,10)).posmodv(Vector3(20,12,20))-Vector3(10,6,10)
		snow_transforms[i] = tr
		m.set_instance_transform(i,tr)
	fps.text = "WINTER   /   07      %d FPS" % Engine.get_frames_per_second()

func lanterns():
	var brass = StandardMaterial3D.new()
	brass.albedo_color = Color("885126")
	brass.metallic = 0.55
	var iron = StandardMaterial3D.new()
	iron.albedo_color = Color("302631")
	var glass = StandardMaterial3D.new()
	glass.emission_enabled = true
	glass.emission = Color("ffab43")
	glass.emission_energy_multiplier = 3.4
	var cap = StandardMaterial3D.new()
	cap.albedo_color = Color("e2edff")
	var sites = []
	for i in 8:
		var z = 28.0-11*i
		if z < -44:
			z += 88
		if i == 0:
			var keeper = preload("res://keeper.gd").new()
			keeper.name = "Keeper"
			keeper.position = point(path_x(z)+3.32,z)
			keeper.rotation.y = -1.03
			add_child(keeper)
			continue
		if z == 6.0:
			continue
		sites.append(point(path_x(z)+(3.32 if i%2==0 else -3.32),z))
	for part in [[0.43,1.34,0.076,0.052,iron],[0.13,0.44,0.17,0.11,iron],[0.38,0.055,0.13,0.13,brass],[1.02,0.13,0.07,0.20,brass],[1.12,0.075,0.205,0.18,iron],[1.34,0.38,0.134,0.186,glass],[1.56,0.06,0.245,0.24,brass],[1.67,0.18,0.25,0.055,iron],[1.71,0.145,0.234,0.066,cap],[1.81,0.09,0.066,0.022,brass]]:
		var mesh = CylinderMesh.new()
		mesh.height = part[1]
		mesh.bottom_radius = part[2]
		mesh.top_radius = part[3]
		mesh.material = part[4]
		mesh.radial_segments = 8
		var poses = []
		for p in sites:
			poses.append(Transform3D(Basis.IDENTITY,p+Vector3.UP*part[0]))
		batch(mesh,poses)
	var bars = CylinderMesh.new()
	bars.height = 0.41
	bars.top_radius = 0.012
	bars.bottom_radius = 0.012
	bars.material = iron
	var frames = []
	for p in sites:
		for j in 6:
			var b = Basis(Vector3.UP,j*TAU/6)
			frames.append(Transform3D(b*Basis(Vector3.FORWARD,0.13),p+b*Vector3(0.167,1.34,0)))
		var light = OmniLight3D.new()
		light.position = p+Vector3.UP*1.34
		light.light_color = Color("ff983e")
		light.light_energy = 2.85
		light.omni_range = 5.4
		light.omni_attenuation = 1.25
		add_child(light)
	batch(bars,frames)

func holiday_tree(trunks):
	var base_pos = point(2.58,5.0)
	var stretch = Vector3(2.4,1.85,2.4)
	var crowns = []
	for angle in [0.0,2.18,4.16]:
		var b = Basis(Vector3.UP,angle).scaled(stretch)
		crowns.append(Transform3D(b,base_pos))
	trunks.append(Transform3D(crowns[0].basis,base_pos+Vector3.UP*3.85*stretch.y))
	batch(fir(true),crowns)
	var bulbs = []
	var red = []
	var gold = []
	for pose in crowns:
		for j in tips.size():
			var p = pose*tips[j]
			if j%5==1:
				var group = red if j%2 else gold
				group.append(Transform3D(Basis.IDENTITY,p-Vector3.UP*0.12))
			else:
				bulbs.append(Transform3D(Basis.IDENTITY,p))
	for k in 3:
		var orb = SphereMesh.new()
		orb.radius = 0.058 if k==0 else 0.145
		orb.height = orb.radius*2
		orb.radial_segments = 10
		orb.rings = 5
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(["ffdf91","b7192b","f9ae39"][k])
		mat.metallic = 0.42 if k else 0.0
		mat.roughness = 0.22
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 4.0 if k==0 else 0.16
		orb.material = mat
		batch(orb,[bulbs,red,gold][k])
	var glow = QuadMesh.new()
	glow.size = Vector2.ONE*0.82
	var tex = GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1.0,0.5)
	tex.gradient = Gradient.new()
	tex.gradient.offsets = PackedFloat32Array([0,0.28,1])
	tex.gradient.colors = PackedColorArray([Color(1,0.72,0.25,0.88),Color(1,0.5,0.13,0.25),Color(1,0.4,0.1,0)])
	var halo = StandardMaterial3D.new()
	halo.albedo_texture = tex
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.material = halo
	batch(glow,bulbs)
	var star = SurfaceTool.new()
	star.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10:
		var a = Vector3.UP.rotated(Vector3.BACK,TAU*j/10)*(0.95 if j%2==0 else 0.43)
		var b = Vector3.UP.rotated(Vector3.BACK,TAU*(j+1)/10)*(0.43 if j%2==0 else 0.95)
		for side in [-1,1]:
			triangle(star,a,b,Vector3.BACK*0.29*side,Color("ffcc58") if j%2 else Color("fff4ae"))
	var top = finish(star)
	var shine = top.surface_get_material(0)
	shine.emission_enabled = true
	shine.emission = Color("ffb637")
	shine.emission_energy_multiplier = 1.6
	batch(top,[Transform3D(Basis.IDENTITY,base_pos+Vector3.UP*17.57)])
	for j in 4:
		var light = OmniLight3D.new()
		light.position = base_pos+Vector3(0,2.5,3.6).rotated(Vector3.UP,j*PI/2)
		light.light_color = Color("ffaf53")
		light.light_energy = 4.2
		light.omni_range = 6.5
		add_child(light)
