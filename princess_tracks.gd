extends Node3D

const LIFETIME = 4.0
const FADE_TIME = 1.35
const POOL_SIZE = 16
var world
var prints: Array[MeshInstance3D] = []
var remaining: Array[float] = []
var next_slot = 0
var placed_count = 0

func prepare():
	var material = ShaderMaterial.new()
	material.shader = preload("res://princess_print.gdshader")
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	# Reusable subdivided patch with +Z pointing toward the toe.
	for x in 4:
		for z in 8:
			for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var uv = Vector2((x+corner.x)/4.0,(z+corner.y)/8.0)
				tool.set_uv(uv)
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3((uv.x-0.5)*0.12,0,(uv.y-0.5)*0.24))
	tool.index()
	var mesh = tool.commit()
	for i in POOL_SIZE:
		var mark = MeshInstance3D.new()
		mark.name = "ShoePrint%d" % i
		mark.mesh = mesh
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.extra_cull_margin = 0.4
		mark.visible = false
		add_child(mark)
		prints.append(mark)
		remaining.append(0.0)

func stamp(center: Vector3, forward: Vector3):
	var mark = prints[next_slot]
	# A 3x3 grid contains the entire patch even on cell boundaries.
	var origin = Vector2(floorf((center.x-0.16)*2.0)*0.5,floorf((center.z-0.16)*2.0)*0.5)
	mark.position = Vector3(center.x,world.ground(center.x,center.z),center.z)
	mark.rotation.y = atan2(forward.x,forward.z)
	mark.set_instance_shader_parameter("terrain_origin",origin)
	for row in 3:
		var z = origin.y+0.5*row
		var heights = Vector3(world.ground(origin.x,z),world.ground(origin.x+0.5,z),world.ground(origin.x+1.0,z))
		mark.set_instance_shader_parameter("heights%d" % row,heights)
	mark.set_instance_shader_parameter("opacity",1.0)
	mark.visible = true
	remaining[next_slot] = LIFETIME
	next_slot = (next_slot+1)%POOL_SIZE
	placed_count += 1

func advance(dt: float):
	for i in POOL_SIZE:
		if remaining[i]<=0.0:
			continue
		remaining[i] = maxf(0.0,remaining[i]-dt)
		if remaining[i]<=0.0:
			prints[i].visible = false
		elif remaining[i]<FADE_TIME:
			prints[i].set_instance_shader_parameter("opacity",smoothstep(0.0,FADE_TIME,remaining[i]))
