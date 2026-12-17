extends Node3D

var world
var model: Node3D
var player: AnimationPlayer
var route: PackedVector3Array
var segment = 0
var distance = 0.0
var state = 0
var pause = 0.0
var skeleton: Skeleton3D
var head_index = -1
var head_neutral = Quaternion.IDENTITY
var head_turn = 0.0
var rest_rotations = {}
var last_rotations = {}
const SPEED = 0.30

func setup(w):
 world = w
 var doc = GLTFDocument.new()
 var state_data = GLTFState.new()
 var error = doc.append_from_buffer(FileAccess.get_file_as_bytes('res://fawn.glb'),'',state_data)
 if error != OK:
  push_warning('Fawn could not be loaded: %s' % error)
  return
 model = doc.generate_scene(state_data,30,false,false)
 if model == null:
  return
 add_child(model)
 model.scale = Vector3.ONE * .70
 # The source model is centred on its torso and faces +X.
 model.position.y = .3498
 var animations = model.find_children('*','AnimationPlayer',true,false)
 if not animations.is_empty():
  player = animations[0]
  if player.has_animation('Walk'):
   player.get_animation('Walk').loop_mode = Animation.LOOP_LINEAR
   player.play('Walk')
   player.speed_scale = .70
   player.pause()
 var skeletons = model.find_children('*','Skeleton3D',true,false)
 if not skeletons.is_empty():
  skeleton = skeletons[0]
  head_index = skeleton.find_bone('Head')
  if head_index >= 0:
   head_neutral = skeleton.get_bone_rest(head_index).basis.get_rotation_quaternion()
  for i in skeleton.get_bone_count():
   rest_rotations[i] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
 for mesh in model.find_children('*','MeshInstance3D',true,false):
  mesh.extra_cull_margin = .55
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 route = PackedVector3Array([
  w.point(-7.7,-14.0),
  w.point(-8.35,-14.05),
  w.point(-9.0,-14.15),
  w.point(-9.65,-14.28),
  w.point(-10.5,-14.12),
  w.point(-11.5,-14.04),
  w.point(-12.5,-14.06),
  w.point(-13.5,-14.10)
 ])
 position = route[0]
 var dir = route[1]-route[0]
 rotation.y = atan2(dir.x,dir.z)-PI/2.0

func _process(dt):
 if model == null or world == null or not world.princess_ready:
  return
 if state == 0:
  if world.princess.position.distance_to(position)>9.0:
   return
  state = 1
  if player and player.has_animation('Walk'):
   player.play('Walk')
 elif state == 1:
  var a = route[segment]
  var b = route[segment+1]
  var length_m = Vector2(b.x-a.x,b.z-a.z).length()
  distance += dt*SPEED
  var t = clampf(distance/length_m,0.0,1.0)
  var p = a.lerp(b,t)
  position = world.point(p.x,p.z)
  var direction = b-a
  var target_yaw = atan2(direction.x,direction.z)-PI/2.0
  rotation.y = lerp_angle(rotation.y,target_yaw,1.0-exp(-2.5*dt))
  if t>=1.0:
   segment += 1
   distance = 0.0
   if segment>=route.size()-1:
    state = 2
    if player:
     player.pause()
    if skeleton:
     for i in skeleton.get_bone_count():
      last_rotations[i] = skeleton.get_bone_pose_rotation(i)
 elif state == 2:
  pause += dt
  if skeleton and pause < .8:
   for i in last_rotations:
    skeleton.set_bone_pose_rotation(i,last_rotations[i].slerp(rest_rotations[i],smoothstep(0.0,.8,pause)))
  if pause < 2.0:
   var toward = world.princess.position-position
   var target_yaw = atan2(toward.x,toward.z)-PI/2.0
   rotation.y = lerp_angle(rotation.y,target_yaw,1.0-exp(-1.4*dt))

 # Independent head turn follows the princess, with a small slow glance.
 if skeleton and head_index >= 0:
  var to_hero = world.princess.global_position - global_position
  var local_dir = model.global_transform.basis.inverse() * to_hero
  var target = clampf(atan2(-local_dir.z,local_dir.x),-.70,.70)
  if state == 1:
   target *= .35
  target += .045*sin(Time.get_ticks_msec()*.0015)
  head_turn = lerpf(head_turn,target,1.0-exp(-2.2*dt))
  var parent = skeleton.get_bone_parent(head_index)
  var up = skeleton.global_transform.basis.inverse()*Vector3.UP
  if parent >= 0:
   up = skeleton.get_bone_global_pose(parent).basis.inverse()*up
  skeleton.set_bone_pose_rotation(head_index,(Quaternion(up.normalized(),head_turn)*head_neutral).normalized())
