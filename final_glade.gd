extends Node3D

# X decreases along the left bank. The opening and the clearing share the
# waterfall's half-metre snow mesh, including its footprint projection.
const CENTER = Vector2(-23.55,8.0)
const RADIUS = 9.65
const GATE_X = -6.25
# Start the music and evening as the princess enters the gateway.
const TRANSITION_START = 6.25
const TRANSITION_END = 9.25
# The waterfall keeps its existing fade point farther down the path.
const WATERFALL_FADE_START = 10.3
const WATERFALL_FADE_END = 12.3
const TREE_CLEARANCE = 5.88
const OPEN_TIME = 2.6
var foliage: ShaderMaterial
var opened := false
var elapsed := 0.0
var daylight_blend := -1.0
var evening_blend := -1.0
var rustle := AudioStreamPlayer3D.new()
var gates: Array[Node3D] = []
var chest
var dancing_mice
var arctic_fox
var fox_in_glade := false
var glade_music := preload("res://glade_music.gd").new()
var grand_fir := preload("res://grand_fir.gd").new()
var rng := RandomNumberGenerator.new()

func approach_yaw(player: Vector3) -> float:
	# Face west with a small bias towards the opening on the lake side.
	# A straight push on the stick should reveal the star in portrait too.
	return atan2(player.x+10.4,maxf(.18,player.z-7.82))

func trail_z(x: float) -> float:
	return 6.0 + .92*(1.0-smoothstep(5.0,8.9,-x)) + 1.32*smoothstep(9.0,15.5,-x)

func trail_width(x: float) -> float:
	return 1.14 + .48*(1.0-smoothstep(6.2,8.8,-x)) + 2.0*smoothstep(11.4,14.9,-x)

func terrain(x: float,z: float,original: float) -> float:
	if x > -5.35:
		return original
	var radius = Vector2(x,z).distance_to(CENTER)
	var lane = absf(z-trail_z(x))-trail_width(x)
	var path_weight = smoothstep(5.35,7.6,-x)*(1.-smoothstep(.28,2.6,lane))
	var hollow = (1.-smoothstep(RADIUS+3.,RADIUS+10.8,radius))*smoothstep(5.35,10.2,-x)
	var edge = minf(lane if x > CENTER.x else 10.,radius-RADIUS)
	var drift = smoothstep(-.20,1.65,edge)*(.39+.09*sin(x*1.9+z)+.10*cos(z*2.7))
	var snow = .28+.78*smoothstep(6.,14.8,-x)+drift
	snow += .038*sin(.68*x+.52*z)*cos(z*.86)+.018*sin(1.4*z-x)
	var rise = smoothstep(RADIUS+.15,RADIUS+5.,radius)*(.74+.33*sin(.84*z+.43*x)+.28*cos(.86*x))
	return lerpf(original,snow+rise*hollow*(1.-path_weight),maxf(path_weight*smoothstep(-17.,-13.,x),hollow))

func snow_uv(x: float,z: float) -> Vector2:
	# Blend the packed lane into untouched powder as the woods fall away.
	var lane = absf(z-trail_z(x))-trail_width(x)
	var weight = smoothstep(4.7,6.8,-x)*(1.-smoothstep(11.7,15.0,-x))
	return Vector2(lane,weight)

func shore_edge(z: float) -> float:
	# Keep the old south cove accessible beside the cluster of firs.
	return lerpf(GATE_X,-10.4,smoothstep(8.3,11.4,z))

func constrain(p: Vector3,shore: Vector3) -> Vector3:
	if not opened or p.x > GATE_X:
		return shore
	# Project onto the union, so either direction works at both joins and
	# moving along the edge never snaps the player across a stand of trees.
	var q = Vector2(p.x,p.z)
	var best = Vector2(shore.x,shore.z)
	var x = maxf(p.x,-14.9)
	var mid = trail_z(x)
	var half = trail_width(x)
	var path = Vector2(x,clampf(p.z,mid-half,mid+half))
	var meadow = CENTER+(q-CENTER).limit_length(RADIUS)
	for next in [path,meadow]:
		if q.distance_squared_to(next)<q.distance_squared_to(best):
			best = next
	return Vector3(best.x,p.y,best.y)

func replaces_tree(x: float,z: float) -> bool:
	return Vector2(x,z).distance_to(CENTER)<RADIUS+3.25 or (x < -6.2 and x > -15.5 and z > 2.5 and z < 10.)

func setup(falls, world, firs: Array, trunk: Mesh):
	rng.seed = 122407
	foliage = firs[0].surface_get_material(0).duplicate()
	foliage.set_shader_parameter("camera_fade",true)
	var crowns = [[],[],[]]
	var stems = []
	# Stagger the trunks. The low skirts stop outside the walking corridor.
	for spec in [Vector3(-6.85,.43,8.91),Vector3(-6.81,.45,4.03),
			Vector3(-7.75,1.07,9.76),Vector3(-8.95,1.16,2.34),
			Vector3(-10.25,1.25,10.08),Vector3(-10.94,.75,3.04),
			Vector3(-11.88,.53,9.48),Vector3(-12.24,1.21,11.52),
			Vector3(-13.38,1.14,2.44),Vector3(-14.23,.76,13.94)]:
		var b = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(spec.y,spec.y,spec.y*.8))
		var p = world.point(spec.x,spec.z)-Vector3.UP*.12
		crowns[rng.randi_range(0,2)].append(Transform3D(b,p))
		stems.append(Transform3D(b,p+b.y*3.85))
		falls.trunks.append(p)
	for i in 3:
		if not crowns[i].is_empty():
			falls.batch(firs[i],crowns[i]).material_override = foliage
	# Distant trees use fewer subdivisions and the same snowy needle texture.
	var rim = []
	var backdrop = []
	for ring in 2:
		var count = 26 if ring==0 else 21
		for i in count:
			var angle = TAU*(i+.5*ring+rng.randf_range(-.16,.16))/count
			if absf(wrapf(angle,-PI,PI))<.47:
				continue
			var q = CENTER+Vector2.from_angle(angle)*(12.55+ring*3.35+rng.randf_range(-.26,.65))
			var size = rng.randf_range(.64,1.11) if ring==0 else rng.randf_range(.82,1.42)
			var b = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
			var p = world.point(q.x,q.y)-Vector3.UP*.16
			var group = rim if ring==0 else backdrop
			group.append(Transform3D(b,p))
			stems.append(Transform3D(b,p+b.y*3.85))
			if ring==0:
				falls.trunks.append(p)
	falls.batch(trunk,stems)
	var silhouette = simplified_fir(world)
	falls.batch(silhouette,rim).material_override = foliage
	falls.batch(silhouette,backdrop,false)
	build_gate(world,firs,falls)
	grand_fir.name = "GrandFir"
	grand_fir.scale = Vector3.ONE*1.2
	add_child(grand_fir)
	grand_fir.position = world.point(CENTER.x,CENTER.y)
	grand_fir.build(world,trunk,foliage)
	chest = preload('res://gift_chest.gd').new()
	add_child(chest)
	chest.position = world.point(CENTER.x+4.45,CENTER.y)
	chest.rotation.y = PI*.5
	chest.scale = Vector3.ONE*1.35
	if not chest.setup(world):
		chest.queue_free()
		chest = null
	dancing_mice = preload("res://dancing_mice.gd").new()
	dancing_mice.name = "DancingMice"
	add_child(dancing_mice)
	dancing_mice.setup(world,CENTER)
	arctic_fox = preload("res://arctic_fox.gd").new()
	arctic_fox.name = "ArcticFox"
	add_child(arctic_fox)
	if not arctic_fox.setup(world):
		arctic_fox.queue_free()
		arctic_fox = null
	else:
		arctic_fox.hide_away()
	world.feature_obstacles.append(Vector3(CENTER.x,TREE_CLEARANCE,CENTER.y))
	rustle.position = world.point(-8.2,6.2)+Vector3.UP*1.7
	rustle.stream = rustle_sound()
	rustle.unit_size = 8.
	rustle.max_distance = 21.
	rustle.volume_db = -11.
	add_child(rustle)
	add_child(glade_music)
	glade_music.setup()

func simplified_fir(world) -> ArrayMesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(world.needles)
	var builder = preload("res://near_fir.gd").new()
	for j in world.fir_specs[0].size():
		var p = world.fir_specs[0][j]
		builder.bough(tool,p[0],p[1],p[2],p[3],p[4],p[5],2,2,1.,j)
	tool.index()
	return tool.commit()

func build_gate(world,firs,falls):
	# Flexible fans rooted on opposite banks fold back along the trail.
	# They overlap at rest, with the second pair following the first gust.
	var builder = preload("res://near_fir.gd").new()
	for i in 4:
		var side = 1. if i%2==0 else -1.
		var x = [-7.28,-7.84,-10.36,-10.94][i]
		var anchor = world.point(x,trail_z(x)+side*2.49)
		var pivot = Node3D.new()
		pivot.position = anchor
		add_child(pivot)
		gates.append(pivot)
		var tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(foliage)
		for j in 32:
			var axis = Vector3(0,0,-side).rotated(Vector3.UP,rng.randf_range(-.53,.53))
			var root = Vector3.UP*(1.02+j*.194+rng.randf_range(-.19,.19))
			builder.bough(tool,root,axis,axis.cross(Vector3.UP),rng.randf_range(2.68,3.48),
					rng.randf_range(.18,.48),rng.randf_range(-.24,.24),3,4,1.1,j)
		tool.index()
		var spray = MeshInstance3D.new()
		spray.mesh = tool.commit()
		pivot.add_child(spray)
		# A small fir at the pivot hides the roots of the longer boughs.
		var b = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(.57,.91,.40))
		var crown = MeshInstance3D.new()
		crown.mesh = firs[i%3]
		crown.material_override = foliage
		crown.basis = b
		pivot.add_child(crown)
		falls.trunks.append(anchor)

func camera_distance(target: Vector3,back: Vector3,distance: float,nearby: Array) -> float:
	# Soften the approach to each trunk before the camera would hit it.
	# Testing just a few points on the arm caused jumps when turning sideways.
	var origin = Vector2(target.x,target.z)
	var end = origin+Vector2(back.x,back.z)*distance
	var arm = distance
	for tree in nearby:
		var base = Vector2(tree.x,tree.z)
		var closest = Geometry2D.get_closest_point_to_segment(base,origin,end)
		var clear = smoothstep(.42,1.48,closest.distance_to(base))
		var safe = maxf(1.24,origin.distance_to(base)-.6)
		arm = minf(arm,lerpf(safe,distance,clear))
	# Keep the arm in front of the decorated skirt when looking back.
	var nearest = Geometry2D.get_closest_point_to_segment(CENTER,origin,end)
	var clearance = smoothstep(4.26,5.64,nearest.distance_to(CENTER))
	var limit = maxf(1.5,origin.distance_to(CENTER)-4.164)
	arm = minf(arm,lerpf(limit,distance,clearance))
	# The rock shelf borders the right side of the last stretch.
	if back.z<-.01:
		var shelf = smoothstep(8.8,11.4,-end.x)*(1.-smoothstep(13.,18.6,-end.x))
		var safe_arm = maxf(1.22,(origin.y-3.6)/-back.z)
		arm = lerpf(arm,minf(arm,safe_arm),shelf)
	return arm

func update_view(world):
	var q = world.cam.position
	var focus = world.princess.position+Vector3.UP*.84
	var depth = (q-focus).dot(world.cam.basis.z)
	foliage.set_shader_parameter("clear_depth",maxf(0.,depth+.39)*smoothstep(4.,6.1,-focus.x))
	var meadow = smoothstep(4.8,10.2,-focus.x)
	var evening = passage_transition(focus.x) if opened else 0.0
	if is_equal_approx(meadow,daylight_blend) and is_equal_approx(evening,evening_blend):
		return
	daylight_blend = meadow
	evening_blend = evening
	world.sun.light_energy = lerpf(1.12,.49,meadow)
	var env: Environment = world.cam.environment
	env.fog_depth_begin = lerpf(12.,19.,meadow)
	# A separate smooth transition begins beyond the trail. Restoring the
	# same values in reverse preserves the waterfall when the player returns.
	env.sky.sky_material.set_shader_parameter("evening",evening)
	env.ambient_light_color = Color("9ebae6").lerp(Color("7e8fbf"),evening)
	env.ambient_light_energy = lerpf(.56,.43,evening)
	env.fog_light_color = Color("a9bfdc").lerp(Color("8294ba"),evening)
	world.sun.light_energy *= lerpf(1.,.72,evening)

func passage_transition(x: float) -> float:
	return smoothstep(TRANSITION_START, TRANSITION_END, -x)

func waterfall_transition(x: float) -> float:
	return smoothstep(WATERFALL_FADE_START, WATERFALL_FADE_END, -x)

func advance(dt: float,player: Vector3):
	if elapsed < OPEN_TIME:
		if elapsed==0.:
			rustle.play()
		elapsed = minf(elapsed+dt,OPEN_TIME)
		for i in gates.size():
			var t = maxf(0.,elapsed-.17*i)
			var side = 1. if i%2==0 else -1.
			var sway = sin(t*8.6)*sin(PI*minf(1.,t/2.06))
			var fold = smoothstep(.29,1.73,t)
			gates[i].rotation = Vector3(side*(.087*sway+.045*fold),side*(1.69*fold+.075*sway),.039*sway)
		opened = elapsed>=1.97
	grand_fir.advance(dt,player)
	if chest:
		chest.advance(dt)
	if dancing_mice:
		dancing_mice.advance(dt,player)
	if arctic_fox:
		# Spawn at the indicated side when the princess actually enters the
		# clearing, not while she is still at the waterfall.
		if opened and not fox_in_glade and player.x < CENTER.x + RADIUS + 0.25:
			fox_in_glade = true
			arctic_fox.start_at_glade_entry()
		elif fox_in_glade and player.x > CENTER.x + RADIUS + 2.0:
			fox_in_glade = false
			arctic_fox.hide_away()
		if fox_in_glade:
			arctic_fox.advance(dt,player)
	var finale_active: bool = chest != null and chest.finale != null and chest.finale.active
	glade_music.advance(dt, passage_transition(player.x), opened, finale_active)

func rustle_sound() -> AudioStreamWAV:
	# Two soft, overlapping gusts with a little high-frequency needle noise.
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 16000
	var frames = int(clip.mix_rate*OPEN_TIME)
	var data = PackedByteArray()
	data.resize(frames*2)
	var low = 0.
	var mid = 0.
	for i in frames:
		var t = float(i)/clip.mix_rate
		var noise = rng.randf_range(-1.,1.)
		low = lerpf(low,noise,.055)
		mid = lerpf(mid,noise,.39)
		var swell = sin(PI*i/frames)*(.65+.24*sin(t*6.1)+.10*cos(t*17.))
		data.encode_s16(i*2,int((.52*low+.26*mid+.05*noise)*swell*32767.))
	clip.data = data
	return clip
