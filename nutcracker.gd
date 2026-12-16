extends Node3D

var materials = {}
var figure = Node3D.new()

func piece(p,size,tint,round_shape=false):
	var item = MeshInstance3D.new()
	if round_shape:
		var shape = SphereMesh.new()
		shape.radius = 0.5
		shape.height = 1
		shape.radial_segments = 14
		shape.rings = 8
		item.mesh = shape
	else:
		item.mesh = BoxMesh.new()
	if not materials.has(tint):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.roughness = 0.65
		if tint=="e8b74d":
			mat.metallic = 0.48
			mat.roughness = 0.27
		materials[tint] = mat
	item.material_override = materials[tint]
	item.position = p
	item.scale = size
	figure.add_child(item)
	return item

func _ready():
	add_child(figure)
	figure.position.y = -0.84
	figure.scale = Vector3.ONE*0.54
	var red = "a62031"
	var gold = "e8b74d"
	var dark = "211e2c"
	for side in [-1,1]:
		piece(Vector3(side*0.074,0.13,0),Vector3(0.10,0.23,0.10),dark)
		piece(Vector3(side*0.074,0.035,0.034),Vector3(0.12,0.07,0.17),dark)
		if side==1:
			piece(Vector3(0.27,0.575,0.045),Vector3(0.115,0.23,0.125),red).rotation.z=0.77
			piece(Vector3(0.36,0.512,0.10),Vector3(0.06,0.13,0.135),gold)
			piece(Vector3(0.424,0.512,0.13),Vector3(0.125,0.124,0.13),"e8b995",true)
		else:
			piece(Vector3(side*0.21,0.49,0),Vector3(0.11,0.28,0.12),red).rotation.z=side*0.17
			piece(Vector3(side*0.23,0.38,0.008),Vector3(0.12,0.055,0.13),gold)
			piece(Vector3(side*0.23,0.33,0.012),Vector3(0.10,0.10,0.11),"e8b995",true)
		piece(Vector3(side*0.20,0.65,0),Vector3(0.15,0.06,0.16),gold)
		piece(Vector3(side*0.158,0.85,-0.025),Vector3(0.09,0.25,0.13),"eee7d9",true)
	piece(Vector3(0,0.48,0),Vector3(0.31,0.37,0.18),red)
	piece(Vector3(0,0.35,0.005),Vector3(0.32,0.055,0.19),dark)
	piece(Vector3(0,0.35,0.11),Vector3(0.075,0.065,0.022),gold)
	piece(Vector3(0,0.72,0),Vector3(0.30,0.33,0.22),"e8b995")
	# Painted open mouth stands clear of the wooden face.
	piece(Vector3(0,0.657,0.129),Vector3(0.218,0.15,0.026),"401924")
	for y in [0.714,0.601]:
		for i in 6:
			piece(Vector3((i-2.5)*0.034,y,0.15),Vector3(0.029,0.032,0.018),"fff3da")
	piece(Vector3(0,0.574,0.125),Vector3(0.23,0.022,0.03),"e8b995")
	piece(Vector3(0,0.77,0.147),Vector3(0.055,0.065,0.058),"dca481")
	for side in [-1,1]:
		piece(Vector3(side*0.073,0.819,0.12),Vector3(0.047,0.065,0.026),"faf7ec",true)
		piece(Vector3(side*0.073,0.816,0.137),Vector3(0.022,0.038,0.014),dark,true)
		piece(Vector3(side*0.075,0.866,0.135),Vector3(0.066,0.015,0.014),dark).rotation.z=side*0.14
		piece(Vector3(side*0.048,0.736,0.14),Vector3(0.088,0.023,0.027),dark).rotation.z=side*0.18
		for i in 3:
			piece(Vector3(side*0.072,0.43+i*0.07,0.102),Vector3(0.026,0.026,0.018),gold,true)
	piece(Vector3(0,1.035,-0.014),Vector3(0.40,0.29,0.25),dark)
	piece(Vector3(0,1.035,0.12),Vector3(0.27,0.28,0.015),red)
	piece(Vector3(0,0.897,0),Vector3(0.43,0.032,0.27),gold)
	for side in [-1,1]:
		piece(Vector3(side*0.147,1.038,0.133),Vector3(0.019,0.28,0.025),gold).rotation.z=side*0.11
	piece(Vector3(0,1.11,0.142),Vector3(0.065,0.075,0.02),gold,true)
	piece(Vector3(0,1.235,-0.015),Vector3(0.065,0.18,0.035),gold)
	# Thin hanging thread joins the branch to the hat.
	var thread = MeshInstance3D.new()
	var line = CylinderMesh.new()
	line.top_radius = 0.0015
	line.bottom_radius = 0.0015
	line.height = 0.13
	line.material = materials[gold]
	thread.mesh = line
	thread.position.y = -0.065
	add_child(thread)
	var builders = {}
	for item in figure.get_children():
		var mat = item.material_override
		if not builders.has(mat):
			var tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_material(mat)
			builders[mat] = tool
		builders[mat].append_from(item.mesh,0,item.transform)
		item.free()
	for mat in builders:
		var mesh = MeshInstance3D.new()
		mesh.mesh = builders[mat].commit()
		figure.add_child(mesh)

	figure.add_child(make_key())

# Separate pivot at the grip for the future handoff to the mouse.
func make_key():
	var key = Node3D.new()
	key.name = "ChristmasKey"
	key.position = Vector3(0.424,0.512,0.255)
	var metal = StandardMaterial3D.new()
	metal.albedo_color = Color("eebb45")
	metal.metallic = 0.72
	metal.roughness = 0.26
	metal.emission_enabled = true
	metal.emission = Color("ffad21")
	metal.emission_energy_multiplier = 0.12
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(metal)
	# Personal emblem above a short key bit, following the annotated silhouette.
	var curve = Curve3D.new()
	curve.bake_interval=0.002
	curve.add_point(Vector3(-0.145,0.385,0),Vector3.ZERO,Vector3(-0.115,0.145,0))
	curve.add_point(Vector3(0.015,0.705,0),Vector3(-0.18,0,0),Vector3(0.18,0,0))
	curve.add_point(Vector3(0.185,0.405,0),Vector3(0.125,0.145,0),Vector3(-0.06,-0.09,0))
	curve.add_point(Vector3(0,0.105,0),Vector3(0,0.125,0))
	curve.add_point(Vector3(0,-0.25,0))
	var points = []
	for i in 65:
		points.append(curve.sample_baked(curve.get_baked_length()*i/64.0,true))
	key_tube(tool,points,0.038)
	key_tube(tool,[Vector3(-0.16,0.105,0),Vector3(0.16,0.105,0)],0.032)
	key_tube(tool,[Vector3(-0.14,-0.09,0),Vector3(0,-0.25,0),Vector3(0.14,-0.09,0)],0.034)
	key_tube(tool,[Vector3(0,-0.25,0),Vector3(0,-0.44,0)],0.018)
	# A thin warded bit with three levels and open notches.
	key_bit(tool,PackedVector2Array([
		Vector2(0.012,-0.295),Vector2(0.120,-0.295),
		Vector2(0.120,-0.323),Vector2(0.074,-0.323),
		Vector2(0.074,-0.343),Vector2(0.142,-0.343),
		Vector2(0.142,-0.403),Vector2(0.109,-0.403),
		Vector2(0.109,-0.377),Vector2(0.078,-0.377),
		Vector2(0.078,-0.428),Vector2(0.012,-0.428)
	]))
	var model = MeshInstance3D.new()
	model.mesh = tool.commit()
	key.add_child(model)
	# Keep the grip pivot fixed while setting the total world height to 18 cm.
	key.scale = Vector3.ONE*(0.18/(model.mesh.get_aabb().size.y*figure.scale.y))
	return key

func key_tube(destination,points,radius):
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Broad front and back faces, narrow sides and a bevel around each edge.
	var depth=radius*0.60
	var bevel=radius*0.23
	var profile=[Vector2(radius,depth-bevel),Vector2(radius-bevel,depth),Vector2(-radius+bevel,depth),Vector2(-radius,depth-bevel),Vector2(-radius,-depth+bevel),Vector2(-radius+bevel,-depth),Vector2(radius-bevel,-depth),Vector2(radius,-depth+bevel)]
	var rings=[]
	var sideways_axes=[]
	for i in points.size():
		var tangent=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var sideways=tangent.cross(Vector3.BACK).normalized()
		sideways_axes.append(sideways)
		var ring=[]
		for section in profile:
			ring.append(points[i]+sideways*section.x+Vector3.BACK*section.y)
		rings.append(ring)
	for i in range(points.size()-1):
		for j in profile.size():
			var k=(j+1)%profile.size()
			var edge=(profile[k]-profile[j]).normalized()
			var normal=Vector2(edge.y,-edge.x)
			for corner in [Vector2i(i,j),Vector2i(i+1,k),Vector2i(i+1,j),Vector2i(i,j),Vector2i(i,k),Vector2i(i+1,k)]:
				tool.set_normal(sideways_axes[corner.x]*normal.x+Vector3.BACK*normal.y)
				tool.add_vertex(rings[corner.x][corner.y])
	for end in [0,points.size()-1]:
		var outward=(points[0]-points[1]).normalized() if end==0 else (points[-1]-points[-2]).normalized()
		for j in profile.size():
			var a=rings[end][j]
			var b=rings[end][(j+1)%profile.size()]
			if (a-points[end]).cross(b-points[end]).dot(outward)>0:
				var swap=a
				a=b
				b=swap
			for vertex in [points[end],a,b]:
				tool.set_normal(outward)
				tool.add_vertex(vertex)
	tool.index()
	destination.append_from(tool.commit(),0,Transform3D.IDENTITY)

func key_bit(destination,outline):
	# Inset faces and sloping edges make the cutouts legible at close range.
	var area=0.0
	for i in outline.size():
		area+=outline[i].cross(outline[(i+1)%outline.size()])
	if area<0:
		outline.reverse()
	var inset=PackedVector2Array()
	var bevel=0.003
	var depth=0.012
	for i in outline.size():
		var previous=(outline[i]-outline[(i-1+outline.size())%outline.size()]).normalized()
		var next=(outline[(i+1)%outline.size()]-outline[i]).normalized()
		var na=Vector2(-previous.y,previous.x)
		var nb=Vector2(-next.y,next.x)
		var bisector=na+nb
		inset.append(outline[i]+bisector*bevel/maxf(0.1,bisector.dot(nb)))
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices=Geometry2D.triangulate_polygon(inset)
	for side in [-1,1]:
		for i in range(0,indices.size(),3):
			var triangle=[]
			for j in 3:
				var p=inset[indices[i+j]]
				triangle.append(Vector3(p.x,p.y,side*depth))
			bit_face(tool,triangle[0],triangle[1],triangle[2],Vector3.BACK*side)
	for i in outline.size():
		var j=(i+1)%outline.size()
		var edge=(outline[j]-outline[i]).normalized()
		var outward=Vector3(edge.y,-edge.x,0)
		var a=Vector3(outline[i].x,outline[i].y,depth-bevel)
		var b=Vector3(outline[j].x,outline[j].y,depth-bevel)
		var c=Vector3(a.x,a.y,-a.z)
		var d=Vector3(b.x,b.y,-b.z)
		bit_face(tool,a,c,d,outward)
		bit_face(tool,a,d,b,outward)
		for side in [-1,1]:
			var outer_a=Vector3(a.x,a.y,side*(depth-bevel))
			var outer_b=Vector3(b.x,b.y,side*(depth-bevel))
			var inner_a=Vector3(inset[i].x,inset[i].y,side*depth)
			var inner_b=Vector3(inset[j].x,inset[j].y,side*depth)
			var normal=(outward+Vector3.BACK*side).normalized()
			bit_face(tool,outer_a,outer_b,inner_b,normal)
			bit_face(tool,outer_a,inner_b,inner_a,normal)
	tool.index()
	destination.append_from(tool.commit(),0,Transform3D.IDENTITY)

func bit_face(tool,a,b,c,normal):
	# Godot front faces use clockwise winding.
	if (b-a).cross(c-a).dot(normal)>0:
		var swap=b
		b=c
		c=swap
	for p in [a,b,c]:
		tool.set_normal(normal)
		tool.add_vertex(p)

func _process(_dt):
	var clock = Time.get_ticks_msec()*0.001
	rotation.z = sin(clock*1.7)*0.023
