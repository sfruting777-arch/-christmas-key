extends Node3D

# A tiny original woodland mouse, with shared low-poly geometry and materials.
var grip = Node3D.new()
var body = Node3D.new()
var parts = {}
var sphere = SphereMesh.new()

func _ready():
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 12
	sphere.rings = 8
	add_child(body)
	for entry in [["fur","887464"],["cream","dfcbb0"],["pink","d89b9c"],["dark","241b20"]]:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(entry[1])
		mat.roughness = 0.85
		parts[entry[0]] = mat
	oval(Vector3(0,.105,-.015),Vector3(.087,.105,.085),"fur")
	oval(Vector3(0,.115,.053),Vector3(.060,.075,.042),"cream")
	oval(Vector3(0,.232,.015),Vector3(.087,.079,.079),"fur")
	for side in [-1,1]:
		oval(Vector3(side*.073,.293,.005),Vector3(.052,.057,.026),"fur")
		oval(Vector3(side*.073,.298,.026),Vector3(.040,.045,.012),"pink")
		oval(Vector3(side*.046,.245,.080),Vector3(.016,.020,.014),"dark")
		oval(Vector3(side*.017,.207,.082),Vector3(.032,.030,.035),"cream")
		oval(Vector3(side*.056,.033,.040),Vector3(.043,.028,.055),"fur")
		oval(Vector3(side*.029,.136,.092),Vector3(.030,.031,.030),"fur")
	oval(Vector3(0,.218,.112),Vector3(.017,.014,.014),"dark")
	# Curved tail with tapered segments.
	var points = [Vector3(0,.045,-.07),Vector3(.015,.022,-.14),Vector3(.065,.020,-.20),Vector3(.13,.045,-.24),Vector3(.17,.09,-.24)]
	for i in range(points.size()-1):
		var a: Vector3 = points[i]
		var b: Vector3 = points[i+1]
		var m = MeshInstance3D.new()
		var tube = CylinderMesh.new()
		tube.radial_segments = 6
		tube.rings = 1
		tube.height = a.distance_to(b)
		tube.bottom_radius = .012-i*.002
		tube.top_radius = .010-i*.002
		m.mesh = tube
		m.material_override = parts["pink"]
		body.add_child(m)
		m.position = (a+b)*.5
		m.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	body.add_child(grip)
	grip.position = Vector3(0,.136,.119)

func oval(p: Vector3,s: Vector3,material: String):
	var m = MeshInstance3D.new()
	m.mesh = sphere
	m.material_override = parts[material]
	body.add_child(m)
	m.position = p
	m.scale = s
