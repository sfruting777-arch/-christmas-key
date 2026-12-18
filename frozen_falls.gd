extends Node3D

# Distances in metres. The camera arrives from +Z, looking up the valley.
const POOL = Vector2(0.85,-0.5)
const RADII = Vector2(8.6,7.7)
const IMPACT = Vector3(1.35,0,-4.7)
var rng = RandomNumberGenerator.new()
var powder: Texture2D
var lake: ShaderMaterial
var trunks: Array[Vector3] = []
var den_foliage: ShaderMaterial
var glade

# Each set of parametric surfaces shares one indexed mesh and one material.
class Grid:
	var tool = SurfaceTool.new()
	var count = 0
	var stride = 0
	func _init():
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	func begin(segments: int):
		stride = segments+1
	func put(p: Vector3, data: Vector2, row: int, column: int):
		tool.set_uv(data)
		tool.add_vertex(p)
		if row>0 and column>0:
			for index in [count-stride-1,count-stride,count-1,count-1,count-stride,count]:
				tool.add_index(index)
		count += 1
	func finish(parent: Node, title: String, mat: Material, shadow: bool):
		tool.set_material(mat)
		tool.generate_normals()
		var node = MeshInstance3D.new()
		node.name = title
		node.mesh = tool.commit()
		if not shadow:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
		tool.clear()

var stone = Grid.new()
var ice = Grid.new()
var streams = Grid.new()

func material(source: Shader) -> ShaderMaterial:
	var mat = ShaderMaterial.new()
	mat.shader = source
	mat.set_shader_parameter("powder",powder)
	return mat

func build(firs: Array, trunk: Mesh, snow: ShaderMaterial):
	rng.seed = 76122
	glade = preload("res://final_glade.gd").new()
	powder = snow.get_shader_parameter("powder")
	basin(snow)
	escarpment()
	cascade()
	shore()
	stone.finish(self,"SnowCappedGranite",material(preload("res://granite.gdshader")),true)
	ice.finish(self,"BlueIce",material(preload("res://glacier.gdshader")),false)
	streams.finish(self,"RunningWater",material(preload("res://meltwater.gdshader")),false)
	forest(firs,trunk)
	spray()

func water_radius(x: float,z: float) -> float:
	return ((Vector2(x,z)-POOL)/RADII).length()

func height_at(x: float,z: float) -> float:
	var r = water_radius(x,z)
	var shore_noise = 0.025*sin(x*1.47+z*.8)+0.019*cos(z*2.0-x*.39)+.015*sin(z*.6-x*.69)
	var shore_level = smoothstep(.94,1.09,r+shore_noise)
	var snow = .28+.105*sin(.83*x+.43*z)*cos(.77*z)+.055*sin(1.65*z-.82*x)
	var trail = smoothstep(7.0,19.0,z)
	var bank = smoothstep(10.4,17.0,absf(x)) + smoothstep(17.0,23.5,z)
	var ridge = smoothstep(20.0,31.0,maxf(absf(x),absf(z)))
	var elevation = lerpf(-.44,snow,shore_level)+.82*trail+bank*(1.8+.8*sin(x+z*.47)) + ridge*(6.0+1.8*cos(.32*x+.21*z))
	# Level the snow under the den so the terrain does not cut through its floor.
	var den_distance = Vector2(x-11.50,z-12.48).length()
	return glade.terrain(x,z,lerpf(.5831,elevation,smoothstep(2.9,4.2,den_distance)))

func limit_walk(p: Vector3) -> Vector3:
	var requested = p
	p.x = clampf(p.x,glade.shore_edge(p.z),11.9)
	# The side coves end at different shelves of rock.
	p.z = clampf(p.z,3.85 if p.x<POOL.x else 5.18,17.0)
	p = glade.constrain(requested,p)
	var delta = (Vector2(p.x,p.z)-POOL)/RADII
	if delta.length_squared()<1.155*1.155:
		var edge = POOL+delta.normalized()*RADII*1.155
		p.x = edge.x
		p.z = edge.y
	if not glade.opened and p.x < glade.GATE_X and p.z < 8.3:
		# At the closed gate, follow the bank instead of being pushed
		# through the boughs by the elliptical lake boundary.
		p.x = glade.GATE_X
		p.z = POOL.y+RADII.y*sqrt(1.155*1.155-pow((p.x-POOL.x)/RADII.x,2))
	return p

func basin(snow: Material):
	# Match the old half-metre triangulation for the projected shoe prints.
	var terrain = Grid.new()
	terrain.begin(156)
	for j in 145:
		for i in 157:
			var x = float(i-84)*.5
			var z = float(j-72)*.5
			terrain.put(Vector3(x,height_at(x,z),z),glade.snow_uv(x,z),j,i)
	snow.set_shader_parameter("glade_trail",true)
	terrain.finish(self,"SnowBank",snow,true)
	var water = MeshInstance3D.new()
	water.name = "GlacialPool"
	var sheet = PlaneMesh.new()
	sheet.size = RADII*2.21
	lake = material(preload("res://pool.gdshader"))
	lake.set_shader_parameter("radii",RADII)
	lake.set_shader_parameter("center",POOL)
	var fracture = FastNoiseLite.new()
	fracture.seed = 567
	fracture.noise_type = FastNoiseLite.TYPE_CELLULAR
	fracture.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	fracture.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	fracture.fractal_type = FastNoiseLite.FRACTAL_NONE
	fracture.frequency = .025
	var cracks = fracture.get_image(512,512)
	cracks.generate_mipmaps()
	lake.set_shader_parameter("fissures",ImageTexture.create_from_image(cracks))
	sheet.material = lake
	water.mesh = sheet
	water.position = Vector3(POOL.x,0,POOL.y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

# Broken, rounded slabs with a continuous draped cap. UV.x blends to snow,
# UV.y carries crevice occlusion from the bottom up to the lip.
func rock(center: Vector3, size: Vector3, snow_depth: float, hanging := false):
	var phase = rng.randf()*TAU
	var tilt = rng.randf_range(-.16,.16)
	var n = 24 if size.x>1.4 else 12
	var profile = [Vector3(0,1.01,1),Vector3(.54,.965,1),Vector3(.83,.84,1),
		Vector3(.984,.66,1),Vector3(1.012,.58,1),Vector3(1.0,.54,0),
		Vector3(1.01,.13,0),Vector3(.96,-.41,0),Vector3(.78,-.81,0),Vector3(.0,-1,0)]
	stone.begin(n)
	var tips = {}
	for j in profile.size():
		var f = profile[j]
		for i in n+1:
			var a = TAU*(i%n)/n
			var b = .115*sin(3*a+phase)+.06*sin(5*a-phase)+.045*cos(9*a+phase)
			var radius = f.x*(1+b+.058*sin(a*6+f.y*3+phase))
			var y = f.y + tilt*sin(a)*radius+.065*cos(a*5+phase)*radius
			if size.y > 1.2:
				y += .16*minf(1.0,(size.y-1.2)*.65)*smoothstep(.0,.58,f.y)
			y -= (.045+.04*sin(7*a+phase))*smoothstep(.65,1,f.x)
			var xz = Vector3(sin(a)*size.x,0,cos(a)*size.z)*radius
			if size.y>1.0:
				xz += Vector3(.09*size.x*sin(a*4+phase+f.y*4),0,.086*size.z*cos(7*a-phase+f.y*3))*f.x
			var p = center+xz+Vector3(tilt*f.y*size.x,y*size.y+snow_depth*f.z,0)
			stone.put(p,Vector2(f.z,clampf(.48+f.y*.6,0,1)),j,i)
			if j==4 and hanging and cos(a)>.45:
				tips[i] = p
	for i in tips:
		if not tips.has(i-1) or rng.randf()<.28:
			continue
		for k in 4:
			var lip = tips[i-1].lerp(tips[i],k*.18)
			icicle(lip+Vector3(0,.02,-.06),rng.randf_range(.35,1.82),rng.randf_range(.055,.16))

func escarpment():
	# Offset the summit to the right, leaving a saddle of sky on the left.
	for i in 12:
		var x = -22.0+4.0*i
		var h = 8.9+3.3*sin(.23*x+.52)+rng.randf_range(-1.30,1.30)
		rock(Vector3(x,h*.39,-12.8),Vector3(4.4,h*.61,4.3),.48)
	for side in [-1,1]:
		for j in 4:
			var x = 1.0+side*(6.2+j*2.72)
			var z = -8.1+j*1.64
			var h = (11.65 if side>0 else 7.5)-j*1.18+rng.randf_range(-.75,.75)
			rock(Vector3(x,h*.44,z),Vector3(3.6,h*.57,3.55),.42,j==0)
			rock(Vector3(x+side*1.35,h*.24,z+2.75),Vector3(2.62,h*.38,2.04),.3,j==1)
			for i in 4:
				rock(Vector3(x+rng.randf_range(-1.1,1.1),.25,z+3.7+rng.randf()),Vector3(1.8,rng.randf_range(1,2.75),1.65),.25)
		for j in 13:
			var x = 1.0+side*rng.randf_range(4.5,11.8)
			var h = (11.1 if side>0 else 7.5)-absf(x-1.0)*.32
			var y = rng.randf_range(1.4,h)
			var r = rng.randf_range(.95,2.31)
			var z = -3.35-.33*y+.32*(absf(x-1.0)-6.0)
			rock(Vector3(x,y,z),Vector3(r,r*rng.randf_range(.72,1.32),r*.94),.21,j%6==0)
	rock(Vector3(-3.32,3.66,-7.3),Vector3(2.85,4.25,2.13),.38,true)
	rock(Vector3(5.9,5.24,-6.92),Vector3(2.92,5.22,2.35),.37,true)
	rock(Vector3(2,5.05,-10.95),Vector3(6.6,6.8,2.62),.44)

func icicle(start: Vector3, length_m: float, radius: float):
	var skew = rng.randf_range(-.06,.06)
	ice.begin(6)
	for j in 4:
		var t = [0.0,.18,.59,1.0][j]
		var r = radius*[1.0,.73,.31,.014][j]
		for k in 7:
			var a = TAU*(k%6)/6
			var p = start+Vector3(r*sin(a)+skew*t,-length_m*t,r*cos(a)+t*.045-.063*(1.-t))
			ice.put(p,Vector2(.64-t*.48,.62),j,k)

# A shell curved around the underlying rock. The front edge hangs forward of
# the body so that each group of icicles casts a dark blue lip in silhouette.
func curtain(x: float,z: float,top: float,base: float,width: float,depth: float):
	var phase = rng.randf()*TAU
	var height = top-base
	var n = maxi(30,ceili(width*19))
	var profile = [Vector2(0,0),Vector2(.56,.01),Vector2(.85,.048),Vector2(.973,.12),
		Vector2(1.0,.23),Vector2(.96,.44),Vector2(.94,.65),Vector2(.974,.84),Vector2(1.08,1.04)]
	var pendants = []
	ice.begin(n)
	for j in profile.size():
		var f = profile[j]
		for i in n+1:
			var a = -2.21+4.42*i/n
			var curl = f.y*.27
			var ridge = .055*sin(a*7+phase)+.044*cos(a*13+curl)+.028*sin(a*24+phase+curl)+.025*cos(a*36+phase)
			var r = f.x*(1.0+ridge)
			var y = top-height*f.y+minf(.55,height*.1)*f.x*(.41*cos(a*7+phase)+.57*sin(a*3))
			var sway = minf(width*.39,height*.23)*sin(phase+.6)
			var p = Vector3(x+width*r*sin(a)+sway*(f.y-.24),y,z+depth*r*cos(a)+.48*f.y*f.y)
			var frost = (1.0-smoothstep(.0,.23,f.y))*.92
			ice.put(p,Vector2(frost,.4+ridge*2.7),j,i)
			if j==3 and absf(a)<1.53 and rng.randf()<.74:
				var start = p+Vector3(sin(a)*.032,.02,cos(a)*.076)
				var length_m = minf(height*.86,rng.randf_range(.15,.65)*minf(height,5.4))
				pendants.append([start,length_m,rng.randf_range(.05,.158)])
	for drop in pendants:
		icicle(drop[0],drop[1],drop[2])

func cascade():
	curtain(2.66,-10.15,12.96,6.8,3.10,2.36)
	curtain(.53,-8.60,11.16,-.06,3.41,2.38)
	curtain(3.25,-7.77,10.38,-.12,1.68,2.73)
	curtain(-1.56,-6.72,8.89,-.19,1.12,2.13)
	curtain(.12,-6.65,6.71,-.25,1.38,2.05)
	curtain(-2.9,-5.45,4.34,-.35,1.81,1.92)
	curtain(4.63,-5.38,5.55,-.15,1.68,1.57)
	curtain(3.72,-4.43,3.16,-.24,1.96,1.89)
	curtain(-.99,-4.26,2.33,-.38,1.83,1.82)
	curtain(-3.97,-4.4,2.13,-.37,1.19,1.67)
	# Free water emerges through gaps in the shell and fans out as it falls.
	ribbon(2.41,12.74,-7.95,1.76,10.25,-6.39,.74)
	ribbon(1.97,10.66,-6.46,1.37,-.09,-3.52,.82)
	ribbon(-.41,10.48,-6.66,-.63,6.19,-4.78,.31)
	ribbon(-1.94,8.65,-4.99,-2.27,1.6,-3.40,.24)
	ribbon(3.61,9.65,-5.49,3.1,2.41,-3.67,.26)
	ribbon(3.41,3.02,-2.92,3.03,-.14,-2.04,.56)
	ribbon(-.93,2.25,-2.77,-.97,-.13,-2.03,.36)

func ribbon(x: float,y: float,z: float,end_x: float,end_y: float,end_z: float,width: float):
	streams.begin(24)
	for j in 27:
		var t = float(j)/26
		var drop = t*(.22+.78*t)
		for i in 25:
			var u = i/12.0-1
			var edge = cos(u*PI*.5)
			var fan = width*(.82+.13*cos(t*5.0)+.53*drop+.061*sin(u*13.0+t*11.0))
			var ripple = .05*sin(u*21.0+2*t)+.03*sin(u*44.0-t*5)
			var p = Vector3(lerpf(x,end_x,t)+u*fan,lerpf(y,end_y,drop)+.11*sin(7*u+x),lerpf(z,end_z,t)+ripple-.57*(1.0-edge))
			streams.put(p,Vector2(u,t),j,i)

func shore():
	# Tumbled shelves at the foot of the cliff break the hard waterline.
	var state = rng.state
	for ledge in [Vector3(5.43,2.07,-3.44),Vector3(6.94,4.05,-3.62),Vector3(7.6,1.16,-1.98),
			Vector3(-4.9,1.34,-3.53),Vector3(-5.6,3.12,-3.95)]:
		rock(ledge,Vector3(1.57,2.07,1.36),.27,true)
	for j in 22:
		var x = rng.randf_range(-5.65,6.2)
		if absf(x-1.26)<1.56:
			continue
		var r = rng.randf_range(.31,1.04)
		rock(Vector3(x,.0,-2.36+rng.randf_range(-.36,.49)),Vector3(r,r*.83,r*.76),.09)
	rng.state = state
	for side in [-1,1]:
		for j in 12:
			var a = side*(1.01+j*.16+rng.randf_range(-.08,.08))
			var r = rng.randf_range(.84,1.02)
			var center = POOL+Vector2(sin(a),cos(a))*RADII*r
			var size = rng.randf_range(.43,1.12)
			rock(Vector3(center.x,.06,center.y),Vector3(size,size*rng.randf_range(.48,.92),size*.8),.14)
	for p in [Vector3(-3.6,.04,5.7),Vector3(5.7,.03,5.21),Vector3(7.9,.02,3.7),Vector3(-6.3,0,2.24)]:
		for j in 5:
			var r = rng.randf_range(.25,.89)
			rock(p+Vector3(rng.randf_range(-.72,.72),0,rng.randf_range(-.38,.38)),Vector3(r,r*.6,r*.75),.10)

func forest(firs: Array, trunk: Mesh):
	var crowns = [[],[],[]]
	var den_crowns = [[],[],[]]
	den_foliage = firs[0].surface_get_material(0).duplicate()
	den_foliage.set_shader_parameter("camera_fade",true)
	var stems = []
	# Keep the central sight line clear even in landscape on iPad.
	var grove = []
	for side in [-1,1]:
		for j in 10:
			grove.append(Vector3(side*rng.randf_range(12.9,16.6),rng.randf_range(.74,1.32),-4.0+j*2.67))
			grove.append(Vector3(side*rng.randf_range(17.0,22.0),rng.randf_range(.9,1.4),-8.0+j*3.18))
		for j in 6:
			grove.append(Vector3(side*(1.7+3.25*j),rng.randf_range(.86,1.38),rng.randf_range(20.2,23.9)))
		for j in 13:
			var x = side*(.64+j*1.47+rng.randf_range(-.56,.56))
			grove.append(Vector3(x,rng.randf_range(.55,1.10),-13.9-rng.randf()*2.7))
	grove.append_array([Vector3(-7.8,1.19,8.17),Vector3(9.23,1.1,7.2),Vector3(6.7,.69,11.5),
		Vector3(-8.6,.51,11.52),Vector3(-6.85,.37,7.3),Vector3(8.02,.26,7.8),
		Vector3(-6.8,.71,-1.62),Vector3(8.4,.94,-2.03),Vector3(-9,.95,2.75),
		Vector3(-6.4,1.06,10.82),Vector3(4.61,1.13,12.42),Vector3(-5.85,.31,10.1),
		Vector3(-6.77,.44,3.97),Vector3(9.65,.52,1.23)])
	for spec in grove:
		var p = Vector3(spec.x,height_at(spec.x,spec.z)-.14,spec.z)
		if spec.z < -13:
			p.y = 7.22+3.3*sin(.23*spec.x+.52)
		elif spec.z<0 and absf(spec.x)<10:
			p.y = 1.1
		var b = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*spec.y)
		var variant = rng.randi_range(0,2)
		# Consume the original draws so the opposite shore stays identical.
		if glade.replaces_tree(spec.x,spec.z):
			continue
		if Vector2(p.x-11.5,p.z-12.48).length()<9.0:
			den_crowns[variant].append(Transform3D(b,p))
		else:
			crowns[variant].append(Transform3D(b,p))
		stems.append(Transform3D(b,p+b.y*3.85))
		trunks.append(p)
	for k in firs.size():
		batch(firs[k],crowns[k])
		if not den_crowns[k].is_empty():
			# Foreground branches fade for the camera. A separate shadow-only
			# copy keeps their shadows independent of the camera position.
			var visible_fir = batch(firs[k],den_crowns[k],false)
			visible_fir.material_override = den_foliage
			var shadow_fir = batch(firs[k],den_crowns[k])
			shadow_fir.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	batch(trunk,stems)

func batch(mesh: Mesh,poses: Array,shadow := true):
	var m = MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = poses.size()
	for i in poses.size():
		m.set_instance_transform(i,poses[i])
	var node = MultiMeshInstance3D.new()
	node.multimesh = m
	if not shadow:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func spray():
	var wisps = QuadMesh.new()
	wisps.size = Vector2.ONE
	wisps.material = material(preload("res://spindrift.gdshader"))
	var poses = []
	for i in 13:
		var center = IMPACT+Vector3(rng.randf_range(-4.5,4.5),rng.randf_range(.09,.72),rng.randf_range(1.32,3.6))
		var size = Vector3(rng.randf_range(2.4,4.8),rng.randf_range(.84,1.98),1)
		poses.append(Transform3D(Basis.IDENTITY.scaled(size),center))
	for p in [Vector3(1.38,.54,-2.7),Vector3(1.26,3.9,-3.5),Vector3(1.1,7.4,-4.7)]:
		poses.append(Transform3D(Basis.IDENTITY.scaled(Vector3(5.1,6.6,2)),p))
	batch(wisps,poses,false)
	var spray_mesh = SphereMesh.new()
	spray_mesh.radius = .024
	spray_mesh.height = .072
	spray_mesh.radial_segments = 5
	spray_mesh.rings = 2
	var white = StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color("dcffff")
	white.emission_enabled = true
	white.emission = Color("8eeeff")
	spray_mesh.material = white
	var drops = CPUParticles3D.new()
	drops.name = "Spray"
	drops.mesh = spray_mesh
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drops.amount = 164
	drops.position = IMPACT+Vector3(0,.093,.89)
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(1.24,.14,.29)
	drops.direction = Vector3(0,1,.49)
	drops.spread = 56.0
	drops.initial_velocity_min = 1.5
	drops.initial_velocity_max = 4.9
	drops.scale_amount_min = .24
	drops.scale_amount_max = 1.0
	drops.lifetime = 1.0
	drops.preprocess = 1.0
	drops.gravity = Vector3(0,-9.8,0)
	add_child(drops)
	var bounce = OmniLight3D.new()
	bounce.light_color = Color("68efff")
	bounce.position = IMPACT+Vector3(0,1.35,2.1)
	bounce.light_energy = 2.4
	bounce.omni_range = 8.3
	add_child(bounce)
