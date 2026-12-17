extends Node3D

const DURATION = 7.8
var world
var clock = 0.0
var start_z = 0.0
var start_x = 0.0
var old_camera: Transform3D
var eye_start: Transform3D
var hands: Node3D
var arms = []
var branches = []
var last_eye = Vector3.ZERO

func setup(w, firs: Array, trunk: Mesh, snow: Material):
 world = w
 start_z = w.princess.position.z
 start_x = w.princess.position.x
 old_camera = w.cam.transform
 var p = w.princess.position + Vector3.UP*1.49
 var target = w.point(w.path_x(start_z-3.0),start_z-3.0)+Vector3.UP*1.38
 eye_start = Transform3D(Basis.IDENTITY,p).looking_at(target,Vector3.UP)
 last_eye = p
 make_path(snow)
 lift_mouse_to_trail()
 make_trees(firs,trunk)
 make_foreground()

func path_point(z: float):
 var t = smoothstep(start_z,start_z-3.0,z)
 var x = lerpf(start_x,world.path_x(z),t)
 return world.point(x,z)

func make_path(snow: Material):
 var s=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 s.set_material(snow)
 var steps = 32
 for j in steps:
  var z0 = lerpf(start_z-.6,-49.5,j/float(steps))
  var z1 = lerpf(start_z-.6,-49.5,(j+1)/float(steps))
  var a = path_point(z0)
  var b = path_point(z1)
  for p in [a+Vector3(-1.12,.055,0),b+Vector3(-1.12,.055,0),b+Vector3(1.12,.055,0),a+Vector3(-1.12,.055,0),b+Vector3(1.12,.055,0),a+Vector3(1.12,.055,0)]:
   s.set_color(Color.WHITE)
   s.set_uv(Vector2(p.x,p.z)*.2)
   s.add_vertex(p)
 s.index()
 s.generate_normals()
 var n=MeshInstance3D.new()
 n.name='NarrowSnowTrail'
 n.mesh=s.commit()
 n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(n)

func lift_mouse_to_trail():
 # The temporary trail sits above the original snow; place the waiting mouse
 # on its actual triangles instead of the old analytical ground height.
 var mouse = world.encounter.mouse
 if not mouse: return
 var trail = get_node_or_null('NarrowSnowTrail')
 if not trail or not trail.mesh: return
 var top = mouse.position.y
 var faces = trail.mesh.get_faces()
 for i in range(0,faces.size(),3):
  var hit = Geometry3D.ray_intersects_triangle(mouse.position+Vector3.UP*5.0,Vector3.DOWN,faces[i],faces[i+1],faces[i+2])
  if hit != null: top=maxf(top,hit.y)
 mouse.position.y=top+.035

func make_trees(firs: Array,trunk: Mesh):
 var crowns=[[],[],[]]
 var stems=[]
 var rng=RandomNumberGenerator.new()
 rng.seed=74017
 for j in 4:
  var z = -43.4-j*2.15
  for side in [-1,1]:
   var x = world.path_x(z)+side*(2.7+rng.randf_range(.15,.65))
   var size = rng.randf_range(.65,.95)
   var basis = Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*size)
   var p = world.point(x,z)
   crowns[j%3].append(Transform3D(basis,p))
   stems.append(Transform3D(basis,p+basis.y*3.85))
 for i in 3:
  batch(firs[i],crowns[i])
 batch(trunk,stems)

func batch(mesh: Mesh,poses: Array):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh
 mm.instance_count=poses.size()
 for i in poses.size():mm.set_instance_transform(i,poses[i])
 var node=MultiMeshInstance3D.new()
 node.multimesh=mm
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(node)

func make_foreground():
 # These are the actual sleeves and hands extracted from the princess model.
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 if doc.append_from_buffer(FileAccess.get_file_as_bytes('res://princess_hands.glb'),'',state)==OK:
  hands=doc.generate_scene(state,30,false,false)
  if hands:
   world.cam.add_child(hands)
   for name in ['LeftHand','RightHand']:
    var arm=hands.find_child(name,true,false)
    if arm:
     arms.append(arm)
     arm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   hands.hide()
 for side in [-1,1]:
  var pivot=Node3D.new()
  world.cam.add_child(pivot)
  pivot.position=Vector3(side*.64,.045,-.72)
  var s=SurfaceTool.new()
  s.begin(Mesh.PRIMITIVE_TRIANGLES)
  s.set_material(world.needles)
  # Snowy fir sprites use the exact texture from the surrounding forest.
  for j in 6:
   for i in 3:
    for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
     var t=(j+uv.y)/6.0
     var u=(i+uv.x)/3.0
     var width=(.17+.47*sin(PI*t))
     var p=Vector3(-side*t*.95,(u-.5)*width-.10*t,-.09*sin(PI*t))
     s.set_uv(Vector2(u,t))
     s.set_color(Color.WHITE)
     s.set_normal(Vector3.BACK)
     s.add_vertex(p)
  s.index()
  var mesh=MeshInstance3D.new()
  mesh.mesh=s.commit()
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  pivot.add_child(mesh)
  pivot.hide()
  branches.append(pivot)

func advance(dt: float):
 clock += dt
 var intro=smoothstep(0.0,1.15,clock)
 var progress=smoothstep(1.1,7.1,clock)
 var z=lerpf(start_z,-48.65,progress)
 var p=path_point(z)+Vector3.UP*(1.49+.016*sin(clock*7.6)*intro)
 var ahead=path_point(z-1.2)+Vector3.UP*1.43
 var looking=Transform3D(Basis.IDENTITY,p).looking_at(ahead,Vector3.UP)
 world.cam.transform=old_camera.interpolate_with(eye_start,intro) if clock<1.15 else looking
 if clock>.65:world.princess.hide()
 if clock>1.1:
  var step=Vector2(p.x-last_eye.x,p.z-last_eye.z).length()
  world.footsteps.advance(step)
 last_eye=p
 var reveal=smoothstep(1.2,1.9,clock)*(1.0-smoothstep(6.1,7.0,clock))
 if hands:
  hands.visible=reveal>.01
  for i in arms.size():
   var side=-1.0 if i==0 else 1.0
   var push=smoothstep(2.0,3.0,clock)*(1.0-smoothstep(4.55,5.8,clock))
   arms[i].position=Vector3(side*(.13+.03*push),-.32+.14*push-.55*(1.0-reveal),-.18)
   arms[i].rotation=Vector3(.40+.18*push,side*(.10+.20*push),-side*.15)
 for i in branches.size():
  var side=-1.0 if i==0 else 1.0
  var push=smoothstep(2.3,4.6,clock)
  var enter=smoothstep(1.4,2.2,clock)
  branches[i].visible=clock>1.45 and clock<6.65
  branches[i].position.x=side*(.64+.65*push+.8*(1.0-enter))
  branches[i].position.z=-.92+progress*.40
  branches[i].rotation.z=side*.35*push

func cleanup():
 if hands:
  hands.queue_free()
 for branch in branches:
  branch.queue_free()
