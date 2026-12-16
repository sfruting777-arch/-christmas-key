extends MultiMeshInstance3D

const CAPACITY = 64
const LIFETIME = 8.0
const FADE = 2.25
const STEP = .17
var ages = PackedFloat32Array()
var next_slot = 0
var placed_count = 0
var remainder = 0.0
var side = 1.0
var world

func prepare(w):
	world = w
	var mat = ShaderMaterial.new()
	mat.shader = preload("res://mouse_print.gdshader")
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(mat)
	for x in 2:
		for z in 4:
			for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var uv = Vector2((x+corner.x)/2.0,(z+corner.y)/4.0)
				tool.set_uv(uv)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3((uv.x-.5)*.079,0,(uv.y-.5)*.125))
	tool.index()
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = tool.commit()
	batch.instance_count = CAPACITY
	batch.custom_aabb = AABB(Vector3(-12,-5,-46),Vector3(24,15,56))
	multimesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ages.resize(CAPACITY)
	for i in CAPACITY:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(0,0,0,0))
	hide()

func travel(a: Vector3,b: Vector3):
	var flat = Vector3(b.x-a.x,0,b.z-a.z)
	var length_m = flat.length()
	if length_m<.0001:
		return
	var forward = flat/length_m
	var offset = STEP-remainder
	while offset<=length_m:
		var center = a+forward*offset+Vector3(forward.z,0,-forward.x)*.048*side
		center.y = mesh_height(center.x,center.z)+.010
		var dx = (mesh_height(center.x+.04,center.z)-mesh_height(center.x-.04,center.z))/.08
		var dz = (mesh_height(center.x,center.z+.06)-mesh_height(center.x,center.z-.06))/.12
		var normal = Vector3(-dx,1.0,-dz).normalized()
		var direction = forward.rotated(Vector3.UP,side*.12)
		direction = (direction-normal*direction.dot(normal)).normalized()
		var basis = Basis(normal.cross(direction).normalized(),normal,direction)
		multimesh.set_instance_transform(next_slot,Transform3D(basis,center))
		multimesh.set_instance_custom_data(next_slot,Color(1,0,0,0))
		ages[next_slot] = LIFETIME
		next_slot = (next_slot+1)%CAPACITY
		placed_count += 1
		side = -side
		offset += STEP
		show()
	remainder = fposmod(remainder+length_m,STEP)

func advance(dt: float):
	if not visible:
		return
	var any_live = false
	for i in CAPACITY:
		if ages[i]<=0:
			continue
		ages[i] = maxf(0,ages[i]-dt)
		if ages[i]<FADE:
			multimesh.set_instance_custom_data(i,Color(smoothstep(0.0,FADE,ages[i]),0,0,0))
		if ages[i]>0:
			any_live = true
	if not any_live:
		hide()


func mesh_height(x: float,z: float) -> float:
	var x0 = floorf(x*2.0)*.5
	var z0 = floorf(z*2.0)*.5
	var u = (x-x0)*2.0
	var v = (z-z0)*2.0
	var a: float = world.ground(x0,z0)
	var b: float = world.ground(x0+.5,z0)
	var c: float = world.ground(x0,z0+.5)
	var d: float = world.ground(x0+.5,z0+.5)
	return a+(b-a)*u+(c-a)*v if u+v<=1.0 else d+(c-d)*(1.0-u)+(b-d)*(1.0-v)
