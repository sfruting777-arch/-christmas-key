extends Node3D

# Reuse the first fir's boughs, branch tips and faceted star. The decorations
# are batched by material; one shadowless light warms the skirt and the snow.
const STRETCH = Vector3(1.42,1.09,1.42)
var garland := ShaderMaterial.new()
var warmth := OmniLight3D.new()
var light_up := 0.
var lamps: Array[Transform3D] = []
var stars: Array[Transform3D] = []
var baubles = [[],[],[]]
var caps = []

func batch(mesh: Mesh, poses: Array, shadows := false):
	var instances = MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = poses.size()
	for i in poses.size():
		instances.set_instance_transform(i,poses[i])
	var node = MultiMeshInstance3D.new()
	node.multimesh = instances
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func build(world,trunk: Mesh,foliage: Material):
	var layers = []
	for i in 3:
		var shape = Basis(Vector3.UP,[0.,2.18,4.16][i]).scaled(STRETCH)
		var pose = Transform3D(shape,Vector3.UP*(.30+.11*i))
		layers.append(pose)
		for j in world.tips.size():
			var p = pose*world.tips[j]
			if p.y<.55 or p.y>9.86:
				continue
			if j%4==1:
				decorate(p,j+i)
			elif j%2==0:
				lamps.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.7),p))
	batch(world.festive_branches,layers,true).material_override = foliage
	batch(trunk,[Transform3D(layers[0].basis,Vector3.UP*4.55)],true)
	var top = Vector3.UP*10.87
	batch(world.festive_star,[Transform3D(Basis(Vector3.UP,1.46).scaled(Vector3.ONE*.74),top)])
	batch(world.festive_star,stars)
	build_baubles()
	# Scalloped strings, with fewer bulbs around each successive tier.
	for level in 5:
		var count = 62-level*10
		for i in count:
			var a = TAU*i/count+.63*level
			var sag = cos(a*(7-level)+level*1.71)
			var y = 1.56+1.74*level+(.32-.03*level)*sag+.14*sin(a*2.)
			var radius = .39+3.15*pow(1.-y/10.6,.88)+.08*sag
			var p = Vector3(cos(a)*radius,y,sin(a)*radius)
			lamps.append(Transform3D(Basis.IDENTITY,p))
	var glow = QuadMesh.new()
	garland.shader = preload("res://fir_lights.gdshader")
	glow.material = garland
	lamps.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*2.85),top))
	batch(glow,lamps)
	warmth.position = Vector3(.68,2.05,0)
	warmth.light_color = Color("ffaf5b")
	warmth.light_energy = 0.
	warmth.omni_range = 6.8
	warmth.shadow_enabled = false
	add_child(warmth)

func decorate(tip: Vector3, index: int):
	var outward = Vector3(tip.x,0,tip.z).normalized()
	var size = lerpf(1.16,.65,tip.y/10.)*(1.+.12*sin(index*4.7))
	var p = tip+outward*.055-Vector3.UP*.18*size
	if index%5==0:
		var facing = Basis(Vector3.UP,atan2(outward.x,outward.z))
		stars.append(Transform3D(facing.scaled(Vector3.ONE*.21*size),p))
	else:
		var b = Basis.IDENTITY.scaled(Vector3.ONE*size)
		baubles[index%3].append(Transform3D(b,p))
		caps.append(Transform3D(b,p+Vector3.UP*.16*size))

func build_baubles():
	var gold = StandardMaterial3D.new()
	gold.albedo_color = Color("ffcb65")
	gold.metallic = .36
	gold.roughness = .26
	gold.emission_enabled = true
	gold.emission = Color("ffb848")
	gold.emission_energy_multiplier = .22
	for i in 3:
		var toy = SphereMesh.new()
		toy.radial_segments = 12
		toy.rings = 6
		toy.radius = .155
		toy.height = .31
		var paint = gold.duplicate()
		paint.albedo_color = Color(["d31537","ffc447","af102c"][i])
		paint.emission = paint.albedo_color
		toy.material = paint
		batch(toy,baubles[i])
	var cap = CylinderMesh.new()
	cap.top_radius = .039
	cap.bottom_radius = .052
	cap.height = .053
	cap.radial_segments = 7
	cap.material = gold
	batch(cap,caps)

func advance(dt: float,player: Vector3):
	var approach = 1.-smoothstep(9.,20.,position.distance_to(player))
	var target = .23+.77*approach
	if is_equal_approx(light_up,target):
		return
	light_up = move_toward(light_up,target,dt*.57)
	garland.set_shader_parameter("brightness",light_up)
	warmth.light_energy = 3.5*light_up
