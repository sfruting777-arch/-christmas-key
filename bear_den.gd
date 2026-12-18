extends Node3D

# This footprint includes the entrance and the snow shell. The rear of the
# mound lies outside the existing walkable shoreline.
const PLAYER_CLEARANCE = 2.65
const CAMERA_CLEARANCE = 2.48

func collision_center() -> Vector3:
 return transform * Vector3(0,0,-.85)

var bear: Node3D
var clock := 0.0
const GreetingSample = preload("res://princess_bear_greeting_sample.gd")
var falls
var greeting: AudioStreamPlayer
var greeted := false
var look_time := 0.0
var sight_check := 0.0
var den_faces := PackedVector3Array()

func setup(world):
 falls = world
 name = 'SleepyBearDen'
 position = Vector3(11.50,world.height_at(11.50,12.48),12.48)
 rotation.y = -1.56
 var snow = StandardMaterial3D.new()
 snow.albedo_color = Color('e6f0fa')
 snow.roughness = 1.0
 snow.cull_mode = BaseMaterial3D.CULL_DISABLED
 var inside = StandardMaterial3D.new()
 inside.albedo_color = Color('7891aa')
 inside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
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
  var oa = Vector3(2.25*cos(a)*(1.0+.035*sin(a*5.0)),2.05*sin(a)*(1.0+.035*sin(a*5.0)),.30)
  var ob = Vector3(2.25*cos(b)*(1.0+.035*sin(b*5.0)),2.05*sin(b)*(1.0+.035*sin(b*5.0)),.30)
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
   var w00=1.0+.035*sin(a*5.0+t0*6.0)
   var w10=1.0+.035*sin(b*5.0+t0*6.0)
   var w01=1.0+.035*sin(a*5.0+t1*6.0)
   var w11=1.0+.035*sin(b*5.0+t1*6.0)
   var p0=Vector3(2.25*cos(a)*r0*w00,2.05*sin(a)*r0*w00,z0)
   var p1=Vector3(2.25*cos(b)*r0*w10,2.05*sin(b)*r0*w10,z0)
   var p2=Vector3(2.25*cos(a)*r1*w01,2.05*sin(a)*r1*w01,z1)
   var p3=Vector3(2.25*cos(b)*r1*w11,2.05*sin(b)*r1*w11,z1)
   for p in [p0,p2,p1,p1,p2,p3]: surface.add_vertex(p)
 surface.generate_normals()
 var shell = MeshInstance3D.new()
 shell.mesh = surface.commit()
 shell.material_override = snow
 add_child(shell)
 den_faces.append_array(shell.mesh.get_faces())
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
 den_faces.append_array(tunnel.mesh.get_faces())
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
 haymat.albedo_color = Color('b88737')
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
 mm.instance_count = 220
 var rng = RandomNumberGenerator.new()
 rng.seed = 13171
 for i in mm.instance_count:
  var x = rng.randf_range(-.90,.90)
  var z = rng.randf_range(-2.25,.20)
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
 bear.scale = Vector3.ONE*.529
 # Mesh bounds start at y=0, so the paws rest at the den floor.
 bear.position = Vector3(0,.02,-1.65)
 var clip := AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(GreetingSample.CLIP))
 if clip != null:
  greeting = AudioStreamPlayer.new()
  greeting.name = "PrincessBearGreeting"
  greeting.stream = clip
  greeting.volume_db = -1.0
  add_child(greeting)
 return true

func advance(dt: float):
 if not bear: return
 clock = fposmod(clock+dt,21.0)
 var out = 0.0
 if clock < 7.0: out = smoothstep(0.0,7.0,clock)
 elif clock < 9.0: out = 1.0
 elif clock < 16.0: out = 1.0-smoothstep(9.0,16.0,clock)
 # Hold inside for the last five seconds; the torso is half outside at rest.
 bear.position.z = lerpf(-1.70,.30,out)
 bear.position.y = .02 + .008*sin(clock*1.4)*out
 bear.rotation.z = .01*sin(clock*1.3)*out

func _process(dt: float):
 # A fresh visit can trigger the greeting again, but never in the forest.
 if falls == null or not falls.entered:
  greeted = false
  look_time = 0.0
  sight_check = 0.0
  if is_instance_valid(greeting) and greeting.playing:
   greeting.stop()
  return
 if greeted or not is_instance_valid(greeting) or not is_instance_valid(bear):
  return
 if falls.locked or falls.world.gift_controls_locked() or not is_visible_in_tree():
  look_time = 0.0
  sight_check = 0.0
  return
 # Throttle geometry checks to ten times per second.
 sight_check += dt
 if sight_check < 0.10:
  return
 var elapsed := sight_check
 sight_check = 0.0
 if bear_in_view(falls.world.cam, falls.world.princess.global_position):
  look_time += minf(elapsed, 0.15)
  if look_time >= 0.7:
   greeted = true
   greeting.play()
 else:
  look_time = 0.0

func bear_in_view(camera: Camera3D, princess_position: Vector3) -> bool:
 if not bear.is_visible_in_tree() or princess_position.distance_to(bear.global_position) > 6.0:
  return false
 var eye := camera.global_position
 # The rear and sides of the snow mound obscure the bear in the den.
 if to_local(eye).z < 0.31:
  return false
 var screen := camera.get_viewport().get_visible_rect().grow(-12.0)
 for offset in [Vector3(0, 1.0, 0.75), Vector3(0.25, 0.8, 0.20), Vector3(-0.25, 0.8, 0.20)]:
  var target: Vector3 = bear.to_global(offset)
  if camera.is_position_behind(target) or not camera.is_position_in_frustum(target):
   continue
  if not screen.has_point(camera.unproject_position(target)):
   continue
  if clear_sight(eye, target):
   return true
 return false

func clear_sight(eye: Vector3, target: Vector3) -> bool:
 # Test the actual solid arch and tunnel triangles, not the den's wide
 # movement-collision circle (which also covers the open entrance).
 var local_eye := to_local(eye)
 var local_target := to_local(target)
 for i in range(0, den_faces.size(), 3):
  if Geometry3D.segment_intersects_triangle(local_eye, local_target, den_faces[i], den_faces[i+1], den_faces[i+2]) != null:
   return false
 # The shore uses procedural terrain and instanced trees, without physics bodies.
 var steps := maxi(2, ceili(eye.distance_to(target) / 0.25))
 for i in range(1, steps):
  var p := eye.lerp(target, float(i) / steps)
  if p.y < falls.height_at(p.x, p.z) + 0.05:
   return false
 var a := Vector2(eye.x, eye.z)
 var b := Vector2(target.x, target.z)
 for tree in falls.trunks:
  var trunk := Vector2(tree.x, tree.z)
  var nearest := Geometry2D.get_closest_point_to_segment(trunk, a, b)
  if nearest.distance_squared_to(trunk) < 0.36 * 0.36:
   var t := clampf(a.distance_to(nearest) / maxf(a.distance_to(b), 0.001), 0.0, 1.0)
   var y := lerpf(eye.y, target.y, t)
   if y >= tree.y and y <= tree.y + 8.0:
    return false
 return true
