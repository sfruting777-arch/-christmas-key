extends Node3D

const SnowflakeJoystick = preload("res://snowflake_joystick.gd")
const ForestIntroVoiceSample = preload("res://forest_intro_voice_sample.gd")
var forest_intro_voice: AudioStreamPlayer
var forest_intro_voice_started := false

var cam = Camera3D.new()
var sun = DirectionalLight3D.new()
var hud = Control.new()
var fps = Label.new()
# Temporary testing control. 100% remains the original 1.1316 m/s.
var speed_multiplier = 1.0
var speed_panel
var stick = Vector2.ZERO
var base = Vector2.ZERO
var left = -1
var right = -1
var rng = RandomNumberGenerator.new()
var princess = preload("res://princess.gd").new()
var princess_ready = false
var princess_tracks
var encounter
var falls = preload("res://waterfall.gd").new()
var orbit_yaw = 0.58
var orbit_pitch = -0.20
var camera_target = Vector3.ZERO
var player_obstacles: Array[Vector3] = []
# Special player-only boundaries (x, combined radius, z).
# The ordinary forest and the camera keep their existing collision behavior.
var feature_obstacles: Array[Vector3] = []
const HOLIDAY_CLEARANCE = 1.80
const KEEPER_CLEARANCE = 0.86
const CAMERA_DISTANCE = 3.8
# Start on the path, before the lantern keeper at z=39.
const FOREST_START_Z = 43.0

func path_x(z):
	return 4.0*sin(z*0.14)

func width_at(z):
	return 1.72+0.13*sin(z*0.57)+0.08*sin(z*1.13)

func ground(x,z):
	if falls.entered:
		return falls.height_at(x,z)
	var d = abs(x-path_x(z))/sqrt(1.0+pow(0.56*cos(z*0.14),2))
	var clearing = smoothstep(4.8,10.0,Vector2(x-2.58,z-5.0).length())
	var rim = smoothstep(44.0,74.0,max(abs(x),abs(z)))
	var edge = d-width_at(z)+0.09*sin(1.6*x+z)
	var shoulder = smoothstep(-0.48,1.05,edge)
	var drifts = 0.38+0.10*sin(1.31*x+0.6*z)+0.085*cos(1.7*z-0.4*x)
	var woods = smoothstep(3.1,8.5,d)*(1.6+0.94*sin(x*0.48+z*0.19)+0.65*cos(z*0.65-x*0.21)+0.15*sin(x*1.6+z))
	var ripples = (0.015+0.042*shoulder)*sin(x*2.2+z)*sin(z*1.3)
	return rim*(15+3*sin(x*0.18)+4*cos(z*0.23+x*0.09))+clearing*(shoulder*drifts+woods)+ripples+0.46*sin(z*0.21)

func rabbit_glade():
	var z = 15.5
	return point(path_x(z)-3.85,z)

func near_glade(x,z):
	var p = rabbit_glade()
	return Vector2(x-p.x,z-p.z).length()<2.8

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

func detail_tree(close_mesh,far_mesh,pose):
	for close in [true,false]:
		var node=MultiMeshInstance3D.new()
		node.name=("DetailedFirClose" if close else "DetailedFirFar")+str(get_child_count())
		var instances=MultiMesh.new()
		instances.transform_format=MultiMesh.TRANSFORM_3D
		instances.mesh=close_mesh if close else far_mesh
		instances.instance_count=1
		instances.set_instance_transform(0,pose)
		node.multimesh=instances
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if close:
			node.visibility_range_end=22.0
		else:
			node.visibility_range_begin=22.0
		add_child(node)
	# One constant shadow mesh avoids changing the projected silhouette when
	# the visible tree switches detail levels as the camera moves.
	var shadow = MultiMeshInstance3D.new()
	var stable = MultiMesh.new()
	stable.transform_format = MultiMesh.TRANSFORM_3D
	stable.mesh = far_mesh
	stable.instance_count = 1
	stable.set_instance_transform(0,pose)
	shadow.multimesh = stable
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shadow)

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
var low_branches = []
var fir_specs=[]
var detailed_tree_count=0
func fir(festive=false):
	var specs=[]
	if not festive:
		low_branches.append([])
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
		if not festive:
			specs.append([root,v,w,length_b,drop,slope])
		if not festive and j<48:
			# Sample the same centerline as the branch mesh.
			for t in [0.55,0.79,0.93]:
				low_branches.back().append(root+length_b*(v*t-Vector3.UP*(drop*t+0.10*sin(t*PI))))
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
	if not festive:
		fir_specs.append(specs)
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
	m.instance_count = 1035
	var extra_snow=RandomNumberGenerator.new()
	extra_snow.seed=5112
	for i in m.instance_count:
		# Keep the forest's original random sequence unchanged.
		var source=rng if i<900 else extra_snow
		var p = Vector3(source.randf_range(-10,10),source.randf_range(-6,6),source.randf_range(-10,10))
		snow_transforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*source.randf_range(0.32,1.0)),p))
	flakes.multimesh = m
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)

var footsteps = preload("res://snow_steps.gd").new()

var loading_complete := false
var staged_loading := false
var loading_slice_start := 0

func loading_checkpoint(force := false):
	if staged_loading and (force or Time.get_ticks_msec()-loading_slice_start >= 22):
		await get_tree().process_frame
		loading_slice_start = Time.get_ticks_msec()

func _ready():
	staged_loading = get_tree().root.has_node("WinterTransition")
	if staged_loading:
		set_process(false)
		set_process_input(false)
		loading_slice_start = Time.get_ticks_msec()
		await loading_checkpoint(true)
	add_child(footsteps)
	rng.seed = 1912
	var sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://dusk.gdshader")
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ebae6")
	env.ambient_light_energy = 0.56
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 9.0
	env.fog_depth_end = 68.0
	env.fog_depth_curve = 1.0
	env.fog_density = 0.72
	env.fog_sky_affect = 0.06
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_light_color = Color("a6b9d1")
	env.fog_sun_scatter = 0.0
	cam.environment = env
	add_child(cam)
	cam.position = point(path_x(FOREST_START_Z),FOREST_START_Z)+Vector3.UP*1.7
	cam.rotation = Vector3(0.035,orbit_yaw,0)
	add_child(sun)
	sun.rotation_degrees = Vector3(-30,145,0)
	sun.light_color = Color("ffdfbb")
	sun.light_energy = 1.12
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
		await loading_checkpoint()
	await loading_checkpoint(true)
	s.index()
	await loading_checkpoint(true)
	var land = MeshInstance3D.new()
	land.mesh = finish(s)
	await loading_checkpoint(true)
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
	var forest_start = get_child_count()
	add_child(land)
	var trees = {}
	make_needles()
	await loading_checkpoint(true)
	snowfall()
	var meshes = []
	for i in 3:
		meshes.append(fir())
		await loading_checkpoint(true)
	var wind = ShaderMaterial.new()
	wind.shader = preload("res://bough.gdshader")
	wind.set_shader_parameter("needles_map",needles.albedo_texture)
	var nearby = []
	for mesh in meshes:
		var variant = mesh.duplicate()
		variant.surface_set_material(0,wind)
		nearby.append(variant)
	var detail_models=[]
	var detail_builder=preload("res://near_fir.gd").new()
	for i in 3:
		detail_models.append(detail_builder.build(fir_specs[i],wind))
		await loading_checkpoint(true)
	var detailed=[]
	var trunks = []
	for i in range(-14,15):
		for j in range(-14,15):
			var x = i*4+rng.randf_range(-1.4,1.4)
			var z = j*4+rng.randf_range(-1.4,1.4)
			if Vector2(x-2.58,z-5.0).length()<9.0:
				continue
			if abs(x-path_x(z)) < 4.6 and abs(z)<48:
				continue
			if near_glade(x,z):
				continue
			var scale_factor = rng.randf_range(0.53,1.55)
			var basis_tree = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_factor)
			var cell = Vector3i(floori(x/16),rng.randi_range(0,2),floori(z/16))
			if not trees.has(cell):
				trees[cell] = []
			var pose=Transform3D(basis_tree,point(x,z))
			if absf(x-path_x(z))<7.0 and z>8.0 and z<36.0:
				detailed.append([cell.y,pose])
			else:
				trees[cell].append(pose)
			trunks.append(Transform3D(basis_tree,point(x,z)+Vector3.UP*3.85*scale_factor))
	var details = preload("res://woodland.gd").new()
	var trunk = CylinderMesh.new()
	trunk.height = 10.7
	trunk.bottom_radius = 0.23
	trunk.top_radius = 0.04
	trunk.radial_segments = 12
	trunk.material = details.bark()
	if SHOW_GRAND_TREE:
		holiday_tree(trunks)
	else:
		holiday_tree(trunks,0.23)
	await loading_checkpoint(true)
	batch(trunk,trunks)
	for group in trees:
		var near_path = group.x in [-1,0]
		batch(nearby[group.y] if near_path else meshes[group.y],trees[group])
		await loading_checkpoint()
	for tree in detailed:
		detail_tree(detail_models[tree[0]],nearby[tree[0]],tree[1])
		detailed_tree_count+=1
		await loading_checkpoint()
	lanterns()
	await loading_checkpoint(true)
	forest_edges(nearby,trunk)
	await loading_checkpoint(true)
	for tree in detailed:
		var pose=tree[1]
		var cell=Vector3i(floori(pose.origin.x/16),tree[0],floori(pose.origin.z/16))
		trees[cell].append(pose)
	wildlife(trunks,trees,details)
	await loading_checkpoint(true)
	details.install(self)
	await loading_checkpoint(true)
	# Collect the forest collision obstacles.
	for tr in trunks:
		var foot = tr.origin-tr.basis.y*3.85
		# Skip the festive tree transform, whose center is already represented below.
		player_obstacles.append(Vector3(foot.x,0,foot.z))
	for sapling in young_trees:
		player_obstacles.append(Vector3(sapling.x,0,sapling.z))
	player_obstacles.append(Vector3(2.58,0,5.0))
	feature_obstacles.append(Vector3(2.58,HOLIDAY_CLEARANCE if not SHOW_GRAND_TREE else HOLIDAY_CLEARANCE/0.23,5.0))
	for i in 7:
		var keeper = get_node("Keeper%d" % i)
		feature_obstacles.append(Vector3(keeper.position.x,KEEPER_CLEARANCE,keeper.position.z))
	var fawn = preload("res://fawn.gd").new()
	fawn.name = "Fawn"
	add_child(fawn)
	fawn.setup(self)
	await loading_checkpoint(true)
	var forest_ambience = preload("res://forest_ambience.gd").new()
	forest_ambience.name = "ForestAmbience"
	add_child(forest_ambience)
	forest_ambience.setup(self)
	for i in range(forest_start,get_child_count()):
		if get_child(i) != flakes:
			falls.forest_nodes.append(get_child(i))
	add_child(falls)
	princess.name = "Princess"
	princess.position = point(path_x(FOREST_START_Z),FOREST_START_Z)
	princess.rotation.y = orbit_yaw + PI
	add_child(princess)
	princess_ready = princess.build()
	await loading_checkpoint(true)
	if princess_ready:
		camera_target = princess.position + Vector3.UP*0.92
		update_princess_camera(0.0)
		footsteps.stride = 0.45
		princess_tracks = preload("res://princess_tracks.gd").new()
		princess_tracks.name = "PrincessTracks"
		princess_tracks.world = self
		add_child(princess_tracks)
		princess_tracks.prepare()
		princess.foot_contact.connect(princess_tracks.stamp)
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(fps)
	fps.position = Vector2(28,32)
	fps.add_theme_color_override("font_shadow_color",Color.BLACK)
	fps.add_theme_font_size_override("font_size",22)
	hud.draw.connect(draw_pad)
	speed_panel = preload("res://speed_panel.gd").new()
	hud.add_child(speed_panel)
	speed_panel.setup(self)
	if princess_ready:
		encounter = preload("res://encounter.gd").new()
		add_child(encounter)
		encounter.setup(self,hud)
		falls.setup(self,nearby,trunk,shader)
	loading_complete = true
	if staged_loading:
		set_process(true)
	if princess_ready:
		setup_forest_intro_voice()

func setup_forest_intro_voice():
	var stream = AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(ForestIntroVoiceSample.CLIP))
	if stream == null:
		return
	forest_intro_voice = AudioStreamPlayer.new()
	forest_intro_voice.name = "ForestIntroVoice"
	forest_intro_voice.stream = stream
	forest_intro_voice.volume_db = -1.0
	add_child(forest_intro_voice)
	# Start the countdown after the loading veil has completely faded away.
	var transition = get_tree().root.get_node_or_null("WinterTransition")
	if is_instance_valid(transition):
		await transition.tree_exited
	await get_tree().create_timer(3.0,false).timeout
	if is_instance_valid(forest_intro_voice) and not forest_intro_voice_started and not falls.entered:
		forest_intro_voice_started = true
		forest_intro_voice.play()

func gift_controls_locked() -> bool:
	return falls.entered and falls.glade.chest != null and falls.glade.chest.blocks_player()

func draw_pad():
	if left < 0 or falls.locked or gift_controls_locked() or (encounter != null and encounter.active):
		return
	SnowflakeJoystick.paint(hud,base,stick)

func _input(e):
	if e is InputEventScreenTouch and e.pressed and falls.entered and falls.glade.chest != null:
		if falls.glade.chest.handle_photo_touch(e.position):
			get_viewport().set_input_as_handled()
			return
	if gift_controls_locked():
		return
	if e is InputEventScreenTouch and e.pressed and falls.door_captures(e.position):
		return
	if speed_panel != null and speed_panel.captures(e):
		get_viewport().set_input_as_handled()
		return
	if falls.entered and falls.glade.chest != null and e is InputEventScreenTouch and e.pressed:
		if falls.glade.chest.captures(e.position):
			return
	if encounter != null:
		if falls.locked or encounter.active:
			return
		if e is InputEventScreenTouch and e.pressed and encounter.captures(e.position):
			return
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
			if princess_ready:
				orbit_yaw -= e.relative.x*0.004
				orbit_pitch = clampf(orbit_pitch-e.relative.y*0.004,-0.82,0.28)
			else:
				cam.rotation.y -= e.relative.x*0.004
				cam.rotation.x = clamp(cam.rotation.x-e.relative.y*0.004,-1.2,1.2)

func _process(dt):
	if falls.travel_door != null:
		falls.update_travel_door()
	if falls.entered:
		falls.advance_life(dt)
	if speed_panel != null:
		speed_panel.visible = not falls.locked and not gift_controls_locked() and not (encounter != null and encounter.active)
	if not falls.entered:
		powder_fall(dt)
	var move = (stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	if princess_ready:
		princess_tracks.advance(dt)
		if encounter != null and encounter.tracks != null:
			encounter.tracks.advance(dt)
		if falls.locked:
			falls.advance(dt)
		elif encounter != null and encounter.active:
			encounter.advance(dt)
		elif not gift_controls_locked():
			update_princess(move,dt)
			if falls.entered:
				falls.near_mouse(dt)
			elif encounter != null:
				encounter.after_player(dt)
				if encounter.chase != null and encounter.chase.arrived and not falls.visited_shore:
					falls.begin()
	else:
		var p = cam.position+Vector3(move.x,0,move.y).rotated(Vector3.UP,cam.rotation.y)*dt*5
		p.x = clamp(p.x,-46,46)
		p.z = clamp(p.z,-46,46)
		p.y = ground(p.x,p.z)+1.7
		footsteps.advance(Vector2(p.x-cam.position.x,p.z-cam.position.z).length())
		cam.position = p
	if is_instance_valid(falls.glade) and is_instance_valid(falls.glade.chest):
		falls.glade.chest.update_replay_visibility()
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
	fps.text = "%d FPS" % Engine.get_frames_per_second()


func update_princess(move: Vector2,dt: float):
	var direction = Vector3(move.x,0,move.y).rotated(Vector3.UP,orbit_yaw)
	var original = princess.position
	var p = original+direction*princess.WALK_SPEED*speed_multiplier*dt
	p.x = clampf(p.x,-46.0,46.0)
	p.z = clampf(p.z,-46.0,46.0)
	# Slide around nearby trunks instead of stepping through their centers.
	for obstacle in player_obstacles:
		var offset = Vector2(p.x-obstacle.x,p.z-obstacle.z)
		if offset.length_squared()<0.46*0.46 and offset.length_squared()>0.000001:
			offset = offset.normalized()*0.46
			p.x = obstacle.x+offset.x
			p.z = obstacle.z+offset.y
	var safe_position = slide_around_features(Vector2(original.x,original.z),Vector2(p.x,p.z))
	p.x = safe_position.x
	p.z = safe_position.y
	if falls.entered:
		p = falls.limit_walk(p)
	p.y = ground(p.x,p.z)
	princess.position = p
	var travelled = Vector2(p.x-original.x,p.z-original.z).length()
	if direction.length_squared()>0.0025:
		princess.rotation.y = lerp_angle(princess.rotation.y,atan2(direction.x,direction.z),1.0-exp(-12.0*dt))
	princess.move_animation(travelled/maxf(dt,0.001))
	princess.update_breath(dt)
	footsteps.advance(travelled)
	update_princess_camera(dt)

func slide_around_features(start: Vector2, target: Vector2) -> Vector2:
	# Sweep the path against the eight circles, then keep the tangential part
	# of the requested move. This also prevents tunneling on slow frames.
	var pos = start
	var motion = target-start
	for feature in feature_obstacles:
		var center = Vector2(feature.x,feature.z)
		var offset = pos-center
		if offset.length_squared()<feature.y*feature.y:
			var normal = offset.normalized() if offset.length_squared()>0.000001 else Vector2(0,1)
			pos = center+normal*(feature.y+0.0001)
	for iteration in 3:
		var speed_squared = motion.length_squared()
		if speed_squared<0.000000001:
			break
		var first = 1.0
		var hit_normal = Vector2.ZERO
		for feature in feature_obstacles:
			var center = Vector2(feature.x,feature.z)
			var offset = pos-center
			var b = offset.dot(motion)
			if b>=0.0:
				continue
			var c = offset.length_squared()-feature.y*feature.y
			var discriminant = b*b-speed_squared*c
			if discriminant<0.0:
				continue
			var t = maxf(0.0,(-b-sqrt(discriminant))/speed_squared)
			if t<first:
				first = t
				hit_normal = (offset+motion*t).normalized()
		pos += motion*first
		if hit_normal==Vector2.ZERO:
			break
		pos += hit_normal*0.0001
		var remaining = motion*(1.0-first)
		motion = remaining-hit_normal*minf(remaining.dot(hit_normal),0.0)
	return pos

func update_princess_camera(dt: float):
	var target = princess.position+Vector3.UP*0.92
	camera_target = camera_target.lerp(target,1.0-exp(-11.0*dt)) if dt>0 else target
	var basis = Basis(Vector3.UP,orbit_yaw)*Basis(Vector3.RIGHT,orbit_pitch)
	var offset = basis.z*CAMERA_DISTANCE
	# Shorten the camera arm when terrain or tree trunks obstruct it.
	var distance = CAMERA_DISTANCE
	var nearby_obstacles: Array[Vector3] = []
	for obstacle in player_obstacles:
		if Vector2(camera_target.x-obstacle.x,camera_target.z-obstacle.z).length_squared()<25.0:
			nearby_obstacles.append(obstacle)
	var in_glade = falls.entered and falls.glade.opened and camera_target.x < -5.
	if in_glade:
		distance = falls.glade.camera_distance(camera_target,basis.z,distance,nearby_obstacles)
	for i in range(1,17):
		var t = i/16.0
		var q = camera_target+offset*t
		var blocked = q.y<ground(q.x,q.z)+0.24
		var blocked_by_den = false
		if falls.entered and is_instance_valid(falls.bear_den):
			var den = falls.bear_den
			var center = den.collision_center()
			if q.y < den.position.y+2.4 and Vector2(q.x-center.x,q.z-center.z).length_squared() < den.CAMERA_CLEARANCE*den.CAMERA_CLEARANCE:
				blocked = true
				blocked_by_den = true
		if not blocked and not in_glade:
			for obstacle in nearby_obstacles:
				if Vector2(q.x-obstacle.x,q.z-obstacle.z).length_squared()<0.33*0.33:
					blocked = true
					break
		if blocked:
			var minimum = 0.15 if blocked_by_den else 0.95
			distance = minf(distance,maxf(minimum,(t-0.08)*CAMERA_DISTANCE))
			break
	cam.position = camera_target+basis.z*distance
	cam.position.y = maxf(cam.position.y,ground(cam.position.x,cam.position.z)+0.25)
	var aim = camera_target
	if falls.entered:
		# Leave room for the cascade above the princess without lifting her feet out of frame.
		var lift = smoothstep(-.83,-.28,orbit_pitch)*1.34
		aim.y += lift*distance/CAMERA_DISTANCE
	cam.look_at(aim,Vector3.UP)
	if falls.entered and falls.den_foliage != null:
		var near_den = 1.0-smoothstep(7.0,11.0,Vector2(target.x-11.5,target.z-12.48).length())
		var depth = maxf(0.0,(cam.position-target).dot(cam.basis.z)+.39)
		falls.den_foliage.set_shader_parameter("clear_depth",depth*near_den)
	if falls.entered and falls.glade.opened:
		falls.glade.update_view(self)

func lanterns():
	var model_cache = {}
	var stations = [28.0,17.0,-5.0,-16.0,-27.0,-38.0,39.0]
	for i in stations.size():
		var z = stations[i]
		var side = 1.0 if i%2==0 else -1.0
		var keeper = preload("res://keeper.gd").new()
		keeper.name = "Keeper%d" % i
		keeper.position = point(path_x(z)+3.32*side,z)
		keeper.rotation.y = -1.03*side
		keeper.time = i*1.37
		keeper.model_cache = model_cache
		add_child(keeper)

# Stored for the final clearing. Enable when that scene is staged.
const SHOW_GRAND_TREE = false

var festive_bulbs: StandardMaterial3D
var festive_halo: StandardMaterial3D
# Keep the mesh resources for the final fir when the first forest retires.
var festive_branches: ArrayMesh
var festive_star: ArrayMesh

func holiday_tree(trunks,size=1.0):
	var first_part = get_child_count()
	var base_pos = point(2.58,5.0)
	var stretch = Vector3(2.4,1.85,2.4)*size
	var crowns = []
	for angle in [0.0,2.18,4.16]:
		var b = Basis(Vector3.UP,angle).scaled(stretch)
		crowns.append(Transform3D(b,base_pos))
	trunks.append(Transform3D(crowns[0].basis,base_pos+Vector3.UP*3.85*stretch.y))
	tips.clear()
	var branches = fir(true)
	festive_branches = branches
	var hook = base_pos + Vector3(0.23,2.60,1.12)
	if size<0.5:
		# Stagger the inner boughs without duplicating the lights or consuming forest RNG.
		var layers = crowns.duplicate()
		for angle in [0.94,3.24,5.31]:
			var inner = Basis(Vector3.UP,angle).scaled(stretch*Vector3(0.94,0.97,0.94))
			layers.append(Transform3D(inner,base_pos+Vector3.UP*0.085))
		batch(branches,layers)
		# One long, snow-covered bough supports the ornament above the front skirt.
		var sprig = SurfaceTool.new()
		sprig.begin(Mesh.PRIMITIVE_TRIANGLES)
		sprig.set_material(needles)
		var start = base_pos+Vector3.UP*2.88
		var lateral = Vector3(hook.z-start.z,0,start.x-hook.x).normalized()
		for i in 8:
			for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var t = (i+uv.y)/8.0
				var edge = uv.x-0.5
				sprig.set_uv(Vector2(uv.x,t*0.94))
				sprig.set_normal(Vector3.UP)
				sprig.set_color(Color.WHITE)
				sprig.add_vertex(start.lerp(hook,t)+lateral*edge*(0.82-0.48*t)-Vector3.UP*0.09*sin(PI*t))
		batch(sprig.commit(),[Transform3D.IDENTITY])
	else:
		batch(branches,crowns)
	var bulbs = []
	var red = []
	var gold = []
	for pose in crowns:
		for j in tips.size():
			var p = pose*tips[j]
			var offset = p-base_pos
			if size<0.5 and (offset.y<0.11 or (offset.z>0.35 and absf(offset.x-0.27)<0.34 and offset.y>1.58 and offset.y<2.61)):
				continue
			if j%5==1:
				var group = red if j%2 else gold
				var radius_factor = 1.0
				if size<0.5:
					radius_factor = (0.93+0.16*sin(j*7.1)) * lerpf(1.12,0.72,clampf(offset.y/4.0,0,1))
				group.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*radius_factor),p-Vector3.UP*0.12*maxf(size,0.4)))
			else:
				bulbs.append(Transform3D(Basis.IDENTITY,p))
	for k in 3:
		var orb = SphereMesh.new()
		orb.radius = (0.058 if k==0 else 0.145)*maxf(size,0.4)
		orb.height = orb.radius*2
		orb.radial_segments = 16 if k else 10
		orb.rings = 9 if k else 5
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(["ffdf91","b7192b","f9ae39"][k])
		mat.metallic = 0.42 if k else 0.0
		mat.roughness = 0.22
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = (2.4 if size<0.5 else 4.0) if k==0 else 0.06
		if k==0 and size<0.5:
			festive_bulbs = mat
		orb.material = mat
		batch(orb,[bulbs,red,gold][k])
	var glow = QuadMesh.new()
	glow.size = Vector2.ONE*0.82*maxf(size,0.4)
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
	if size<0.5:
		glow.size *= 0.77
	if size<0.5:
		festive_halo = halo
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
	festive_star = top
	var shine = top.surface_get_material(0)
	shine.emission_enabled = true
	shine.emission = Color("ffb637")
	shine.emission_energy_multiplier = 1.6
	batch(top,[Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),base_pos+Vector3.UP*17.57*size)])
	for j in 4:
		var light = OmniLight3D.new()
		light.position = base_pos+(Vector3(0,2.5,3.6)*size).rotated(Vector3.UP,j*PI/2)
		light.light_color = Color("ffaf53")
		light.light_energy = 4.2*maxf(size,0.4)
		light.omni_range = 6.5*maxf(size,0.4)
		if size<0.5:
			light.position.y = base_pos.y + [2.18,1.1,1.65,0.84][j]
			light.light_energy = 0.86
			if j==0:
				light.position.z = base_pos.z+1.90
				light.light_color = Color("ffe2af")
		add_child(light)

	if size<0.5:
		var toy = preload("res://nutcracker.gd").new()
		toy.name = "NutcrackerOrnament"
		toy.position = hook
		add_child(toy)

	if size<0.5:
		var magic = preload("res://tree_magic.gd").new()
		magic.name = "TreeMagic"
		magic.position = base_pos
		magic.camera = cam
		magic.bulbs = festive_bulbs
		magic.halo = festive_halo
		magic.lights = []
		for i in range(first_part,get_child_count()):
			if get_child(i) is OmniLight3D:
				magic.lights.append(get_child(i))
		var anchors = []
		for pose in crowns:
			for tip in tips:
				var local = pose*tip-base_pos
				if local.y>0.48 and local.y<1.85:
					anchors.append(local)
		magic.anchors = anchors
		add_child(magic)

	for i in range(first_part,get_child_count()):
		var child = get_child(i)
		if child.name not in ["NutcrackerOrnament","TreeMagic"]:
			child.name = "FestiveTreePart%d" % (i-first_part)

var young_trees = []
var release_points = []
var next_fall = 2.2
var shower = CPUParticles3D.new()

func forest_edges(models,trunk):
	var small = [[],[],[]]
	var stems = []
	var decor = RandomNumberGenerator.new()
	decor.seed = 912
	for side in [-1,1]:
		for j in 35:
			var z = -43.0+2.5*j+decor.randf_range(-0.65,0.65)
			var x = path_x(z)+side*decor.randf_range(3.45,4.9)
			var p = point(x,z)
			if near_glade(x,z):
				continue
			if Vector2(x-2.58,z-5.0).length()<7.6:
				continue
			var safe = true
			for i in 7:
				if p.distance_to(get_node("Keeper%d"%i).position)<3.05:
					safe = false
			if not safe:
				continue
			if j%3!=0:
				var h = decor.randf_range(0.115,0.245)
				var basis_tree = Basis(Vector3.UP,decor.randf()*TAU).scaled(Vector3(h*1.25,h,h*1.25))
				small[j%3].append(Transform3D(basis_tree,p))
				stems.append(Transform3D(basis_tree,p+Vector3.UP*3.85*h))
				young_trees.append(p)
				release_points.append(p+Vector3(-side*h,6.8*h,0))
	for i in 3:
		batch(models[i],small[i])
	batch(trunk,stems)
	shower.emitting = false
	shower.one_shot = true
	shower.amount = 68
	shower.explosiveness = 0.82
	shower.lifetime = 0.85
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	shower.emission_sphere_radius = 0.16
	shower.direction = Vector3(0.34,-1,0)
	shower.spread = 52.0
	shower.gravity = Vector3(0.72,-4.2,0)
	shower.initial_velocity_min = 0.18
	shower.initial_velocity_max = 0.93
	shower.scale_amount_min = 0.23
	shower.scale_amount_max = 1.0
	shower.scale_amount_curve = Curve.new()
	shower.scale_amount_curve.add_point(Vector2(0,1))
	shower.scale_amount_curve.add_point(Vector2(1,0))
	shower.mesh = flakes.multimesh.mesh
	shower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shower)

func powder_fall(dt):
	next_fall -= dt
	if next_fall>0:
		return
	var visible_tips = []
	for p in release_points:
		if cam.is_position_in_frustum(p) and p.distance_to(cam.position)<13.0:
			visible_tips.append(p)
	if visible_tips.is_empty():
		next_fall = 0.8
		return
	shower.position = visible_tips[rng.randi_range(0,visible_tips.size()-1)]
	shower.restart()
	shower.emitting = true
	next_fall = rng.randf_range(3.7,7.1)

var rabbit_tracks
func wildlife(trunks,trees,details):
	rabbit_tracks=preload("res://rabbit_tracks.gd").new()
	rabbit_tracks.world=self
	add_child(rabbit_tracks)
	for i in range(1,4):
		var z = [19.5,-10.0,-32.0][i-1]
		var side = -1 if i%2 else 1
		var rabbit = preload("res://wildlife.gd").new()
		rabbit.name = "Rabbit%d"%i
		rabbit.phase = 1.43*i
		rabbit.start = point(path_x(z)+side*1.18,z)
		rabbit.flank = side
		rabbit.position = rabbit.start
		rabbit.rotation.y = -side*0.46
		add_child(rabbit)
		rabbit.build()
		rabbit.plan_escape(trunks,young_trees)
		if i==1:
			rabbit.route = []
			for j in 7:
				var q = rabbit.start.lerp(rabbit_glade(),j/6.0)
				rabbit.route.append(point(q.x,q.z))
		prepare_snow(rabbit,trees)
		rabbit_tracks.prepare(rabbit)
	for i in 3:
		var z = [23.0,-9.0,-33.0][i]
		var side = -1 if i%2 else 1
		var perch = point(path_x(z)+side*2.95,z)+Vector3.UP*2.35
		var anchor = Vector3.ZERO
		var best = INF
		for tr in trunks:
			var foot = tr.origin-tr.basis.y*3.85
			var dist = Vector2(foot.x-perch.x,foot.z-z).length()
			if dist<best and (foot.x-perch.x)*side>1 and foot.y<perch.y-0.45:
				best = dist
				anchor = Vector3(foot.x,perch.y-0.34,foot.z)
		perch = anchor.lerp(perch,0.77)
		var owl = preload("res://wildlife.gd").new()
		owl.name = "Owl%d"%i
		owl.bird = true
		owl.phase = 1.73*i
		owl.position = perch+Vector3.UP*0.156
		owl.rotation.y = -side*1.02
		add_child(owl)
		owl.build()
		details.perch(anchor,perch)

func prepare_snow(rabbit,trees):
	var best = INF
	var source = Vector3.ZERO
	var crossing = 0.0
	for group in trees:
		for tree in trees[group]:
			if tree.origin.distance_to(rabbit.start)>17.0:
				continue
			for sample in low_branches[group.y]:
				var branch = tree*sample
				for i in rabbit.route.size()-1:
					var begin = rabbit.route[i]
					var end = rabbit.route[i+1]
					var edge = Vector2(end.x-begin.x,end.z-begin.z)
					var t = clampf(Vector2(branch.x-begin.x,branch.z-begin.z).dot(edge)/maxf(edge.length_squared(),0.001),0,1)
					var at = begin.lerp(end,t)
					var height = branch.y-at.y
					var gap = Vector2(branch.x-at.x,branch.z-at.z).length()
					if i+t<0.7 or height<0.72 or height>2.25 or gap>0.7:
						continue
					var score = gap+0.32*absf(height-1.15)+(i+t)*0.11
					if score<best:
						best = score
						source = branch
						crossing = i+t
	if best==INF:
		return
	var burst = shower.duplicate()
	burst.name = rabbit.name+"Snow"
	burst.emitting = false
	burst.position = source
	burst.amount = 96
	burst.scale_amount_max = 2.35
	burst.scale_amount_min = 0.48
	burst.explosiveness = 0.69
	burst.lifetime = clampf(sqrt(maxf(0.1,source.y-ground(source.x,source.z))/2.1),0.55,1.05)
	burst.direction = Vector3(0.24*rabbit.flank,-1,0)
	add_child(burst)
	rabbit.snow = burst
	rabbit.crossing = crossing
