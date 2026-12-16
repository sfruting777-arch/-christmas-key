extends RefCounted

var wood = SurfaceTool.new()
var banks = SurfaceTool.new()
var berries = []
var random = RandomNumberGenerator.new()

func _init():
	random.seed = 1612
	for tool in [wood,banks]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)

func bark():
	var grain = FastNoiseLite.new()
	grain.seed = 836
	grain.frequency = 0.065
	grain.fractal_octaves = 4
	var img = grain.get_seamless_image(256,256)
	img.convert(Image.FORMAT_RGB8)
	for x in 256:
		for y in 256:
			var v = img.get_pixel(x,y).r
			var c = Color("251c24").lerp(Color("82604c"),smoothstep(0.21,0.77,v))
			img.set_pixel(x,y,c)
	img.generate_mipmaps()
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.uv1_scale = Vector3(1.0,2.8,1.0)
	mat.roughness = 0.97
	return mat

func strip(tool,a,b,tint):
	for i in range(1,a.size()):
		for p in [a[i-1],b[i-1],a[i],a[i],b[i-1],b[i]]:
			tool.set_color(tint)
			tool.add_vertex(p)

# Build tapered sections along a bent limb with a separate uneven snow ridge.
func limb(points,radii,cover):
	var last = []
	var cap = []
	var steps = 16 if cover else 8
	var sections = []
	var thickness = []
	for i in points.size()-1:
		for k in 5:
			var t = k/5.0
			sections.append(points[i].cubic_interpolate(points[i+1],points[maxi(0,i-1)],points[mini(i+2,points.size()-1)],t))
			thickness.append(lerpf(radii[i],radii[i+1],t))
	sections.append(points.back())
	thickness.append(radii.back())
	for j in sections.size():
		var axis = (sections[mini(j+1,sections.size()-1)]-sections[maxi(0,j-1)]).normalized()
		var side = axis.cross(Vector3.UP).normalized()
		var up = side.cross(axis)
		var ring = []
		var top = []
		for k in steps+1:
			var angle = TAU*(k%steps)/steps
			var r = thickness[j]*(1.0+0.025*sin(k%steps*3.7+j*0.2))
			ring.append(sections[j]+r*(side*cos(angle)+up*sin(angle)))
			if cover:
				var width = 1.85 if points.size()==8 and j>=15 and j<=25 else 1.07
				var a = PI*(1.17*k/steps-0.085)
				top.append(sections[j]+r*(width*side*cos(a)+up*(0.48+1.02*sin(a))))
		if j:
			strip(wood,last,ring,Color("594039"))
			if cover:
				strip(wood,cap,top,Color("e7f1ff"))
		last = ring
		cap = top

func perch(base,p):
	var axis = (p-base).normalized()
	var out = Vector3(axis.x,0,axis.z).normalized()
	var side = out.cross(Vector3.UP)
	var joint = base.lerp(p,0.48)+side*0.13-Vector3.UP*0.09
	limb([base-axis*0.09,base.lerp(joint,0.55),joint,p-out*0.34,p,p+out*0.30,p+out*0.53+side*0.08,p+out*0.68+side*0.13+Vector3.UP*0.08],
		[0.17,0.143,0.125,0.114,0.114,0.114,0.055,0.002],true)
	for sign_side in [-1,1]:
		var src = joint if sign_side<0 else p+out*0.30
		var fork = src+side*0.32*sign_side+out*0.21
		limb([src,fork,fork+side*0.24*sign_side+Vector3.UP*0.14],[0.063,0.036,0.002],true)
		limb([fork,fork+out*0.22+Vector3.UP*0.09],[0.023,0.001],false)

func drift(world,p,r):
	var last = []
	for j in 5:
		var row = []
		var t = j/4.0
		for k in 13:
			var a = TAU*(k%12)/12.0
			var size = r*t*(1.0+0.13*sin(3*a+p.x))
			var q = world.point(p.x+size*cos(a),p.z+size*sin(a)*0.82)
			q.y += r*(0.37*pow(1.0-t*t,2)-0.075*t)
			row.append(q)
		if j:
			strip(banks,last,row,Color.WHITE)
		last = row

func rowan(p):
	for i in 6:
		var a = i*2.4
		var dir = Vector3(cos(a),0,sin(a))
		var mid = p+dir*0.17+Vector3.UP*0.27
		var tip = mid+dir*random.randf_range(0.14,0.42)+Vector3.UP*random.randf_range(0.12,0.48)
		limb([p-Vector3.UP*0.08,mid,tip],[0.023,0.014,0.004],false)
		var bud = mid.lerp(tip,0.52)
		limb([bud,bud+dir.rotated(Vector3.UP,1.2)*0.16+Vector3.UP*0.16],[0.009,0.001],false)
		if i%2==0:
			for j in 6:
				var q = tip+Vector3(cos(j*2.4),-random.randf(),sin(j*2.4))*0.04
				berries.append(Transform3D(Basis.IDENTITY,q))

func install(world,trees,snow):
	for cell in trees:
		for tr in trees[cell]:
			var p = tr.origin
			if absf(p.z)<48 and absf(p.x-world.path_x(p.z))<10:
				drift(world,p,0.53+0.39*tr.basis.y.length())
	for i in 22:
		var z = -42.0+4.0*i+random.randf_range(-1,1)
		var x = world.path_x(z)+(1 if i%2 else -1)*random.randf_range(2.78,3.44)
		var p = world.point(x,z)
		var clear = Vector2(x-2.58,z-5).length()>7
		for actor in world.get_children():
			if actor.name.begins_with("Keeper") and actor.position.distance_to(p)<1.7:
				clear = false
			if actor.get_script() == preload("res://wildlife.gd") and not actor.bird:
				for q in actor.route:
					if q.distance_to(p)<1.2:
						clear = false
		if clear:
			rowan(p)
	for tool in [wood,banks]:
		tool.index()
		var node = MeshInstance3D.new()
		node.mesh = world.finish(tool)
		if tool==banks:
			node.material_override = snow
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(node)
	if not berries.is_empty():
		var fruit = SphereMesh.new()
		fruit.radius = 0.026
		fruit.height = 0.052
		fruit.radial_segments = 6
		fruit.rings = 3
		fruit.material = StandardMaterial3D.new()
		fruit.material.albedo_color = Color("ad2432")
		world.batch(fruit,berries)
