extends MultiMeshInstance3D

const CAPACITY = 64
const LIFETIME = 8.0
const FADE = 2.0
var world
var ages = PackedFloat32Array()
var next_slot = 0
var placed_count = 0

func prepare(w):
 world = w
 top_level = true
 var mat = ShaderMaterial.new()
 mat.shader = preload('res://hoof_print.gdshader')
 var surface = SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(mat)
 for x in 2:
  for z in 4:
   for corner in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
    var uv = Vector2((x+corner.x)/2.0,(z+corner.y)/4.0)
    surface.set_uv(uv)
    surface.set_normal(Vector3.UP)
    surface.add_vertex(Vector3((uv.x-.5)*.053,0,(uv.y-.5)*.076))
 surface.index()
 var batch = MultiMesh.new()
 batch.transform_format = MultiMesh.TRANSFORM_3D
 batch.use_custom_data = true
 batch.mesh = surface.commit()
 batch.instance_count = CAPACITY
 batch.custom_aabb = AABB(Vector3(-76,-12,-76),Vector3(152,45,152))
 multimesh = batch
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ages.resize(CAPACITY)
 for i in CAPACITY:
  batch.set_instance_transform(i,Transform3D.IDENTITY)
  batch.set_instance_custom_data(i,Color(0,0,0,0))
 hide()

func stamp(center: Vector3, forward: Vector3):
 center.y = mesh_height(center.x,center.z)+.012
 var dx = (mesh_height(center.x+.035,center.z)-mesh_height(center.x-.035,center.z))/.07
 var dz = (mesh_height(center.x,center.z+.035)-mesh_height(center.x,center.z-.035))/.07
 var normal = Vector3(-dx,1.0,-dz).normalized()
 var dir = (forward-normal*forward.dot(normal)).normalized()
 if dir.length_squared()<.01:
  return
 var basis = Basis(normal.cross(dir).normalized(),normal,dir)
 multimesh.set_instance_transform(next_slot,Transform3D(basis,center))
 multimesh.set_instance_custom_data(next_slot,Color(1,0,0,0))
 ages[next_slot] = LIFETIME
 next_slot = (next_slot+1)%CAPACITY
 placed_count += 1
 show()

func advance(dt: float):
 if not visible:
  return
 var live = false
 for i in CAPACITY:
  if ages[i]<=0.0:continue
  ages[i] = maxf(0.0,ages[i]-dt)
  if ages[i]<FADE:
   multimesh.set_instance_custom_data(i,Color(smoothstep(0.0,FADE,ages[i]),0,0,0))
  if ages[i]>0.0:live = true
 if not live:hide()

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
