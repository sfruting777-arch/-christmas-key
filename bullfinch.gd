extends Node3D

const REST_TIME = 5.0
const FLIGHT_TIME = 23.0
var age = 0.0
var bird: Node3D
var skeleton: Skeleton3D
var left_wing = -1
var right_wing = -1
var left_fore = -1
var right_fore = -1
var wing_rest = {}
var flight_points = PackedVector3Array()
var perch: Vector3
var perch_heading: float
var princess: Node3D
var preview_angle_active = false
var preview_angle_deg = 0.0

func setup(den: Node3D, player: Node3D):
 princess = player
 name = 'Bullfinch'
 var doc = GLTFDocument.new()
 var state = GLTFState.new()
 if doc.append_from_buffer(FileAccess.get_file_as_bytes('res://bullfinch.glb'),'',state) != OK:
  push_warning('Unable to load bullfinch')
  return false
 bird = doc.generate_scene(state,30,false,false)
 if not bird: return false
 add_child(bird)
 # Rest model is 1.9 units high. A small bird stays visible beside the den.
 bird.scale = Vector3.ONE*.14
 for anim in bird.find_children('*','AnimationPlayer',true,false):
  anim.stop()
 var skeletons = bird.find_children('*','Skeleton3D',true,false)
 if not skeletons.is_empty():
  skeleton = skeletons[0]
  skeleton.reset_bone_poses()
  left_wing = skeleton.find_bone('mixamorig_LeftArm')
  right_wing = skeleton.find_bone('mixamorig_RightArm')
  left_fore = skeleton.find_bone('mixamorig_LeftForeArm')
  right_fore = skeleton.find_bone('mixamorig_RightForeArm')
  for id in [left_wing,right_wing,left_fore,right_fore]:
   if id >= 0: wing_rest[id] = skeleton.get_bone_rest(id).basis.get_rotation_quaternion()
 for mesh in bird.find_children('*','MeshInstance3D',true,false):
  mesh.extra_cull_margin = 1.0
 # Center of the arch's front lip, above the snow, in the den's local frame.
 perch = den.transform * Vector3(0,2.10,.30)
 flight_points = PackedVector3Array([
  perch,Vector3(8.2,4.5,9.2),Vector3(5.2,6.3,4.1),
  Vector3(2.0,7.4,.2),Vector3(-2.2,7.1,-.5),
  Vector3(-4.4,5.3,1.4),Vector3(-2.2,4.4,4.7),
  Vector3(3.1,4.5,6.7),Vector3(8.0,3.8,9.7),perch
 ])
 position = perch
 var toward = Vector3(1.35,0,-4.7)-perch
 perch_heading = atan2(toward.x,toward.z) + PI
 rotation.y = perch_heading
 animate_wings(1.0,0.0)
 return true

func advance(dt: float):
 if not bird: return
 if preview_angle_active:
  position = perch
  rotation.y = deg_to_rad(preview_angle_deg)
  bird.rotation.z = 0.0
  animate_wings(1.0,0.0)
  return
 age = fposmod(age+dt,REST_TIME+FLIGHT_TIME)
 if age < REST_TIME:
  position = perch
  update_perch_heading()
  rotation.y = lerp_angle(rotation.y,perch_heading,1.0-exp(-4.0*dt))
  animate_wings(1.0,.08*sin(age*1.8))
  return
 var t = (age-REST_TIME)/FLIGHT_TIME
 var u = t*float(flight_points.size()-1)
 var i = mini(int(u),flight_points.size()-2)
 var f = clampf(u-float(i),0.0,1.0)
 var a = flight_points[maxi(0,i-1)]
 var b = flight_points[i]
 var c = flight_points[i+1]
 var d = flight_points[mini(i+2,flight_points.size()-1)]
 var next_position = b.cubic_interpolate(c,a,d,f)
 var direction = next_position-position
 if direction.length_squared()>.0000001:
  rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.z),1.0-exp(-4.0*dt))
 position = next_position
 var flap = sin((age-REST_TIME)*12.0)
 var landing = smoothstep(.88,.985,t)
 if landing > 0.0:
  update_perch_heading()
  rotation.y = lerp_angle(rotation.y,perch_heading,landing*(1.0-exp(-5.0*dt)))
 var takeoff = 1.0-smoothstep(.0,.065,t)
 var folded = maxf(landing,takeoff)
 animate_wings(folded,flap)
 bird.rotation.z = .07*sin(age*2.5)*(1.0-folded)

func preview_perch_angle(degrees: float):
 preview_angle_active = true
 preview_angle_deg = degrees
 position = perch
 rotation.y = deg_to_rad(degrees)
 bird.rotation.z = 0.0
 animate_wings(1.0,0.0)

func update_perch_heading():
 if not is_instance_valid(princess): return
 var target = get_parent().to_local(princess.global_position)-position
 if Vector2(target.x,target.z).length_squared() < .001: return
 # The bird mesh's front faces its local -Z axis.
 perch_heading = atan2(target.x,target.z)+PI

func animate_wings(folded: float, flap: float):
 if not skeleton: return
 # Rotate each wing in the bird's model space around forward Z.
 for part in [[left_wing,-1.0,1.0],[right_wing,1.0,1.0],
              [left_fore,-1.0,.42],[right_fore,1.0,.42]]:
  var index: int = part[0]
  if index<0: continue
  var parent = skeleton.get_bone_parent(index)
  var axis = Vector3.BACK
  if parent>=0: axis=(skeleton.get_bone_global_pose(parent).basis.inverse()*axis).normalized()
  var amount = float(part[1])*float(part[2])*(folded*1.0+(1.0-folded)*flap*.48)
  var rest: Quaternion = wing_rest[index]
  skeleton.set_bone_pose_rotation(index,(Quaternion(axis,amount)*rest).normalized())
