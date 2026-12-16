extends RefCounted

var wood = SurfaceTool.new()
var berries = []
var sepals = []
var random = RandomNumberGenerator.new()

func _init():
	random.seed = 1612
	for tool in [wood]:
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)

func bark():
	var grain=FastNoiseLite.new()
	grain.seed=836
	grain.frequency=0.04
	grain.fractal_octaves=3
	var warp=grain.get_seamless_image(256,256)
	var height=Image.create(256,256,false,Image.FORMAT_RF)
	var img=Image.create(256,256,false,Image.FORMAT_RGB8)
	for x in 256:
		for y in 256:
			var bend=(warp.get_pixel(x,y).r-0.5)*2.4
			var seam=pow(0.5+0.5*sin(TAU*x/32.0+bend+0.18*sin(y*0.035)),10.0)
			var fine=pow(0.5+0.5*sin(TAU*x/7.0+bend*1.7),12.0)
			var flakes=warp.get_pixel(x,y).r
			var value=clampf(0.66-0.43*seam-0.12*fine+0.15*(flakes-0.5),0.0,1.0)
			height.set_pixel(x,y,Color(value,0,0))
			var color=Color("211b1a").lerp(Color("96715a"),smoothstep(0.18,0.80,value))
			img.set_pixel(x,y,color)
	var relief=Image.create(256,256,false,Image.FORMAT_RGB8)
	for x in 256:
		for y in 256:
			var dx=height.get_pixel((x+1)%256,y).r-height.get_pixel((x+255)%256,y).r
			var dy=height.get_pixel(x,(y+1)%256).r-height.get_pixel(x,(y+255)%256).r
			var n=Vector3(-dx*3.0,-dy*1.2,1.0).normalized()
			relief.set_pixel(x,y,Color(n.x*0.5+0.5,n.y*0.5+0.5,n.z*0.5+0.5))
	img.generate_mipmaps()
	relief.generate_mipmaps()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=ImageTexture.create_from_image(img)
	mat.uv1_scale=Vector3(1.0,1.35,1.0)
	mat.roughness=0.95
	mat.normal_enabled=true
	mat.normal_texture=ImageTexture.create_from_image(relief)
	mat.normal_scale=0.85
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

func rowan(p):
	for i in 7:
		var a = i*2.4+random.randf_range(-0.2,0.2)
		var dir = Vector3(cos(a),0,sin(a))
		var mid = p+dir*0.18+Vector3.UP*0.28
		var tip = mid+dir*random.randf_range(0.2,0.43)+Vector3.UP*random.randf_range(0.19,0.47)
		limb([p-Vector3.UP*0.1,mid,tip],[0.014,0.009,0.002],false)
		var bud = mid.lerp(tip,0.5)
		limb([bud,bud+dir.rotated(Vector3.UP,1.2)*0.15+Vector3.UP*0.13],[0.005,0.001],false)
		if i%2==0:
			var cluster = tip-Vector3.UP*0.07
			for j in 9:
				var angle = j*2.399
				var size = random.randf_range(0.77,1.2)
				var q = cluster+Vector3(cos(angle)*0.049,random.randf_range(-0.042,0.031),sin(angle)*0.049)
				var basis_fruit = Basis(Vector3.UP,random.randf()*TAU).scaled(Vector3(size,size*1.12,size))
				berries.append(Transform3D(basis_fruit,q))
				sepals.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),q-Vector3.UP*0.026*size))
				limb([tip,tip.lerp(q,0.65)+Vector3.UP*0.007,q],[0.0018,0.0013,0.0008],false)

func install(world):
	for i in 22:
		var z = -42.0+4.0*i+random.randf_range(-1,1)
		var x = world.path_x(z)+(1 if i%2 else -1)*random.randf_range(2.78,3.44)
		var p = world.point(x,z)
		var clear = Vector2(x-2.58,z-5).length()>7 and not world.near_glade(x,z)
		for actor in world.get_children():
			if actor.name.begins_with("Keeper") and actor.position.distance_to(p)<1.7:
				clear = false
			if actor.get_script() == preload("res://wildlife.gd") and not actor.bird:
				for q in actor.route:
					if q.distance_to(p)<1.2:
						clear = false
		if clear:
			rowan(p)
	for tool in [wood]:
		tool.set_smooth_group(0)
		tool.index()
		var node = MeshInstance3D.new()
		node.mesh = world.finish(tool)
		world.add_child(node)
	if not berries.is_empty():
		var fruit = SphereMesh.new()
		fruit.radius = 0.026
		fruit.height = 0.052
		fruit.radial_segments = 16
		fruit.rings = 9
		fruit.material = ShaderMaterial.new()
		fruit.material.shader = preload("res://berry.gdshader")
		world.batch(fruit,berries)
		var crown = SphereMesh.new()
		crown.radius = 0.0055
		crown.height = 0.0028
		crown.radial_segments = 5
		crown.rings = 2
		crown.material = StandardMaterial3D.new()
		crown.material.albedo_color = Color("3c2524")
		world.batch(crown,sepals)
