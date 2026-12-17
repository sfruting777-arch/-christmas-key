extends Node3D

var bear: Node3D
var clock := 0.0

func setup(world):
 name = 'SleepyBearDen'
 position = Vector3(10.5,world.height_at(10.5,9.2),9.2)
 rotation.y = -.48
 var snow = StandardMaterial3D.new()
 snow.albedo_color = Color('e6f0fa')
 snow.roughness = 1.0
 snow.cull_mode = BaseMaterial3D.CULL_DISABLED
 var inside = StandardMaterial3D.new()
 inside.albedo_color = Color('343631')
 inside.roughness = 1.0
 # A deep snow mound around a real open entrance.
 for part in [
  [Vector3(-1.53,.35,-.9),Vector3(1.15,1.02,1.90)],
  [Vector3(1.53,.35,-.9),Vector3(1.15,1.02,1.90)],
  [Vector3(0,1.45,-1.12),Vector3(2.15,.62,1.65)],
  [Vector3(0,.65,-2.7),Vector3(2.0,1.22,.85)]
 ]:
  var drift = MeshInstance3D.new()
  var lump = SphereMesh.new()
  lump.radius = 1.0
  lump.height = 2.0
  lump.radial_segments = 24
  lump.rings = 12
  drift.mesh = lump
  drift.material_override = snow
  drift.position = part[0]
  drift.scale = part[1]
  add_child(drift)
 # Curved hollow arch: the entrance stays open towards the viewer.
 var surface = SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(snow)
 var n = 32
 for i in n:
  var a = PI*float(i)/n
  var b = PI*float(i+1)/n
  var p0 = Vector3(1.35*cos(a),1.44*sin(a),.35)
  var p1 = Vector3(1.35*cos(b),1.44*sin(b),.35)
  var p2 = Vector3(1.65*cos(a),1.72*sin(a),-2.3)
  var p3 = Vector3(1.65*cos(b),1.72*sin(b),-2.3)
  for p in [p0,p2,p1,p1,p2,p3]: surface.add_vertex(p)
 surface.generate_normals()
 var shell = MeshInstance3D.new()
 shell.mesh = surface.commit()
 shell.material_override = snow
 add_child(shell)
 var back = MeshInstance3D.new()
 var backmesh = SphereMesh.new()
 backmesh.radius = .82
 backmesh.height = 1.64
 back.mesh = backmesh
 back.material_override = inside
 back.scale = Vector3(1.30,1.28,.16)
 back.position = Vector3(0,.42,-2.33)
 add_child(back)
 var haymat = StandardMaterial3D.new()
 haymat.albedo_color = Color('ac9361')
 haymat.roughness = 1.0
 var straw = CylinderMesh.new()
 straw.top_radius = .012
 straw.bottom_radius = .012
 straw.height = .26
 straw.radial_segments = 4
 straw.material = haymat
 var mm = MultiMesh.new()
 mm.transform_format = MultiMesh.TRANSFORM_3D
 mm.mesh = straw
 mm.instance_count = 65
 var rng = RandomNumberGenerator.new()
 rng.seed = 13171
 for i in mm.instance_count:
  var x = rng.randf_range(-1.0,1.0)
  var z = rng.randf_range(-2.0,.25)
  var rot = Basis(Vector3.UP,rng.randf_range(0,TAU))*Basis(Vector3.FORWARD,PI*.5)
  mm.set_instance_transform(i,Transform3D(rot,Vector3(x,.035,z)))
 var bed = MultiMeshInstance3D.new()
 bed.multimesh = mm
 bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bed)
 var doc = GLTFDocument.new()
 var state = GLTFState.new()
 if doc.append_from_buffer(FileAccess.get_file_as_bytes('res://sleepy_bear.glb'),'',state) != OK:
  push_warning('Bear model could not be loaded')
  return false
 bear = doc.generate_scene(state,30,false,false)
 if not bear: return false
 add_child(bear)
 bear.scale = Vector3.ONE*.46
 # Original model's front points along +Z; its bottom is at y=-1.
 bear.position = Vector3(0,.46,-1.45)
 return true

func advance(dt: float):
 if not bear: return
 clock = fposmod(clock+dt,12.0)
 var out = 0.0
 if clock < 1.0: out = smoothstep(0.0,1.0,clock)
 elif clock < 6.0: out = 1.0
 elif clock < 7.0: out = 1.0-smoothstep(6.0,7.0,clock)
 bear.position.z = lerpf(-2.35,-.56,out)
 bear.position.y = .46 + .015*sin(clock*2.1)*out
 bear.rotation.z = .016*sin(clock*1.3)*out
