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
	key.position = Vector3(0.424,0.512,0.191)
	var metal = StandardMaterial3D.new()
	metal.albedo_color = Color("ffce50")
	metal.metallic = 0.58
	metal.roughness = 0.21
	metal.emission_enabled = true
	metal.emission = Color("ffad21")
	metal.emission_energy_multiplier = 0.52
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(metal)
	for ring in [Vector3(0,0.127,0.102),Vector3(-0.085,0.21,0.053),Vector3(0.085,0.21,0.053),Vector3(0,0.25,0.057)]:
		var torus = TorusMesh.new()
		torus.inner_radius = ring.z-0.017
		torus.outer_radius = ring.z+0.017
		torus.rings = 28
		torus.ring_segments = 8
		tool.append_from(torus,0,Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(ring.x,ring.y,0)))
	var shaft = CylinderMesh.new()
	shaft.top_radius = 0.024
	shaft.bottom_radius = 0.024
	shaft.height = 0.47
	shaft.radial_segments = 16
	tool.append_from(shaft,0,Transform3D(Basis.IDENTITY,Vector3(0,-0.20,0)))
	for y in [0.025,-0.078,-0.30]:
		var collar = SphereMesh.new()
		collar.radial_segments = 14
		collar.rings = 6
		tool.append_from(collar,0,Transform3D(Basis.IDENTITY.scaled(Vector3(0.087,0.016,0.087)),Vector3(0,y,0)))
	for y in [-0.35,-0.41]:
		var tooth = BoxMesh.new()
		tooth.size = Vector3(0.12 if y< -0.4 else 0.085,0.036,0.045)
		tool.append_from(tooth,0,Transform3D(Basis.IDENTITY,Vector3(tooth.size.x/2,y,0)))
	var model = MeshInstance3D.new()
	model.mesh = tool.commit()
	key.add_child(model)
	return key

func _process(_dt):
	var clock = Time.get_ticks_msec()*0.001
	rotation.z = sin(clock*1.7)*0.023
