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
	figure.position.y = -0.72
	figure.scale = Vector3.ONE*0.45
	var red = "a62031"
	var gold = "e8b74d"
	var dark = "211e2c"
	for side in [-1,1]:
		piece(Vector3(side*0.074,0.13,0),Vector3(0.10,0.23,0.10),dark)
		piece(Vector3(side*0.074,0.035,0.034),Vector3(0.12,0.07,0.17),dark)
		piece(Vector3(side*0.21,0.49,0),Vector3(0.11,0.28,0.12),red).rotation.z=side*0.17
		piece(Vector3(side*0.23,0.38,0.008),Vector3(0.12,0.055,0.13),gold)
		piece(Vector3(side*0.23,0.33,0.012),Vector3(0.10,0.10,0.11),"e8b995",true)
		piece(Vector3(side*0.20,0.65,0),Vector3(0.15,0.06,0.16),gold)
		piece(Vector3(side*0.158,0.85,-0.025),Vector3(0.09,0.25,0.13),"eee7d9",true)
	piece(Vector3(0,0.48,0),Vector3(0.31,0.37,0.18),red)
	piece(Vector3(0,0.35,0.005),Vector3(0.32,0.055,0.19),dark)
	piece(Vector3(0,0.35,0.11),Vector3(0.075,0.065,0.022),gold)
	piece(Vector3(0,0.72,0),Vector3(0.30,0.33,0.22),"e8b995")
	piece(Vector3(0,0.688,0.133),Vector3(0.205,0.045,0.024),"fff3da")
	for i in 5:
		piece(Vector3((i-2)*0.038,0.688,0.148),Vector3(0.005,0.038,0.004),dark)
	piece(Vector3(0,0.625,0.07),Vector3(0.15,0.08,0.08),"eee7d9")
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

func _process(_dt):
	var clock = Time.get_ticks_msec()*0.001
	rotation.z = sin(clock*1.7)*0.023
