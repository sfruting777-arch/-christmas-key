extends Node3D

var bear: Node3D
var clock := 0.0

func setup(world):
 name = 'SleepyBearDen'
 position = Vector3(7.5,world.height_at(7.5,16.2),16.2)
 rotation.y = PI - .15
 # Restore the temporary placement selected on this device, if any.
 var placement = ConfigFile.new()
 if placement.load('user://bear_den_placement.cfg') == OK:
  var x = float(placement.get_value('den','x',position.x))
  var z = float(placement.get_value('den','z',position.z))
  position = Vector3(x,world.height_at(x,z),z)
  rotation.y = float(placement.get_value('den','yaw',rotation.y))
 var snow = StandardMaterial3D.new()
 snow.albedo_color = Color('e6f0fa')
 snow.roughness = 1.0
 snow.cull_mode = BaseMaterial3D.CULL_DISABLED
 var inside = StandardMaterial3D.new()
 inside.albedo_color = Color('343631')
 inside.roughness = 1.0
 # Solid snow mound around an open arched tunnel. The arch is built as
 # a ring, so the snow never covers the bear at the entrance.
 var surface = SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(snow)
 var segments = 36
 for i in segments:
  var a = PI*float(i)/segments
  var b = PI*float(i+1)/segments
  var oa = Vector3(2.25*cos(a),2.05*sin(a),.30)
  var ob = Vector3(2.25*cos(b),2.05*sin(b),.30)
  var ia = Vector3(1.12*cos(a),1.32*sin(a),.30)
  var ib = Vector3(1.12*cos(b),1.32*sin(b),.30)
  for p in [oa,ia,ob,ob,ia,ib]: surface.add_vertex(p)
  # Rounded, tapered rear blends the den into the surrounding snow.
  for row in 10:
   var t0=float(row)/10.0
   var t1=float(row+1)/10.0
   var z0=lerpf(.30,-3.6,t0)
   var z1=lerpf(.30,-3.6,t1)
   var r0=pow(maxf(.025,1.0-t0*t0),.5)
   var r1=pow(maxf(.025,1.0-t1*t1),.5)
   var w0=1.0+.035*sin(a*5.0+t0*6.0)
   var w1=1.0+.035*sin(b*5.0+t1*6.0)
   var p0=Vector3(2.25*cos(a)*r0*w0,2.05*sin(a)*r0*w0,z0)
   var p1=Vector3(2.25*cos(b)*r0*w1,2.05*sin(b)*r0*w1,z0)
   var p2=Vector3(2.25*cos(a)*r1*w0,2.05*sin(a)*r1*w0,z1)
   var p3=Vector3(2.25*cos(b)*r1*w1,2.05*sin(b)*r1*w1,z1)
   for p in [p0,p2,p1,p1,p2,p3]: surface.add_vertex(p)
 surface.generate_normals()
 var shell = MeshInstance3D.new()
 shell.mesh = surface.commit()
 shell.material_override = snow
 add_child(shell)
 # Muted inner tunnel gives depth while keeping the entrance open.
 inside.cull_mode = BaseMaterial3D.CULL_DISABLED
 var tunnel_tool = SurfaceTool.new()
 tunnel_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 tunnel_tool.set_material(inside)
 for i in segments:
  var a=PI*float(i)/segments
  var b=PI*float(i+1)/segments
  var p0=Vector3(1.12*cos(a),1.32*sin(a),.27)
  var p1=Vector3(1.12*cos(b),1.32*sin(b),.27)
  var p2=Vector3(1.12*cos(a),1.32*sin(a),-2.4)
  var p3=Vector3(1.12*cos(b),1.32*sin(b),-2.4)
  for p in [p0,p1,p2,p1,p3,p2]: tunnel_tool.add_vertex(p)
 tunnel_tool.generate_normals()
 var tunnel=MeshInstance3D.new()
 tunnel.mesh=tunnel_tool.commit()
 add_child(tunnel)
 # Back wall closes the tunnel without leaving a floating black disc.
 var back = MeshInstance3D.new()
 var backmesh = SphereMesh.new()
 backmesh.radius = 1.0
 backmesh.height = 2.0
 back.mesh = backmesh
 back.material_override = inside
 back.scale = Vector3(1.12,1.15,.12)
 back.position = Vector3(0,.32,-2.60)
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
