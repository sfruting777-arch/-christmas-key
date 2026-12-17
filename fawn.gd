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
var watch_time = 0.0
var turn_start = 0.0
var turn_target = 0.0
var ear_bones = []
var ear_rest = []
var life_clock = 0.0
const BASE_SPEED = 0.30
const SPEED = BASE_SPEED * 1.30
var tracks
var hoof_bones = []
var previous_hoof_phases = [-1.0,-1.0,-1.0,-1.0]
# Rest coordinates are in the skeleton's original Godot space.
const HOOF_REST = [Vector3(.261284,.012067,.203273),Vector3(.290986,.010210,-.285880),
 Vector3(-.570371,.011140,.208842),Vector3(-.445994,.015780,-.313727)]
const HOOF_SHIFT = [0.0,.5,.25,.75]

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
 model.scale = Vector3.ONE * (.70 / 1.9)
 # Meshy model has its hooves at the origin and faces +X.
 model.position.y = 0.0
 var animations = model.find_children('*','AnimationPlayer',true,false)
 if not animations.is_empty():
  player = animations[0]
  if player.has_animation('Walk'):
   player.get_animation('Walk').loop_mode = Animation.LOOP_LINEAR
   player.play('Walk')
   player.speed_scale = player.get_animation("Walk").length * (SPEED / BASE_SPEED)
   player.pause()
 var skeletons = model.find_children('*','Skeleton3D',true,false)
 if not skeletons.is_empty():
  skeleton = skeletons[0]
  head_index = skeleton.find_bone('Bone_015')
  if head_index >= 0:
   head_neutral = skeleton.get_bone_rest(head_index).basis.get_rotation_quaternion()
  for i in skeleton.get_bone_count():
   rest_rotations[i] = skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
  for hoof in ['Bone_018','Bone_023','Bone_004','Bone_008']:
   hoof_bones.append(skeleton.find_bone(hoof))
  for ear in ['Bone_029','Bone_031']:
   var index = skeleton.find_bone(ear)
   if index >= 0:
    ear_bones.append(index)
    ear_rest.append(skeleton.get_bone_rest(index).basis.get_rotation_quaternion())
  skeleton.reset_bone_poses()
 for mesh in model.find_children('*','MeshInstance3D',true,false):
  mesh.extra_cull_margin = .55
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 tracks = preload('res://fawn_tracks.gd').new()
 tracks.name = 'Hoofprints'
 add_child(tracks)
 tracks.prepare(w)
 route = PackedVector3Array([
  w.point(-7.7,-14.0),
  w.point(-8.8,-17.0),
  w.point(-9.8,-19.0),
  w.point(-10.8,-21.0),
  w.point(-11.4,-22.5)
 ])
 position = route[0]
 # First face the princess, then turn toward the route when she approaches.
 rotation.y = 0.0

func _process(dt):
 if model == null or world == null or not world.princess_ready:
  return
 life_clock += dt
 if tracks: tracks.advance(dt)
 if state == 0:
  var toward = world.princess.position-position
  if toward.length_squared()>.001:
   var facing = atan2(toward.x,toward.z)-PI/2.0
   rotation.y = lerp_angle(rotation.y,facing,1.0-exp(-4.0*dt))
  watch_time = watch_time+dt if toward.length()<=6.5 else 0.0
  if watch_time>=2.2:
   state = 3
   watch_time = 0.0
   turn_start = rotation.y
   var direction = route[1]-route[0]
   turn_target = atan2(direction.x,direction.z)-PI/2.0
 elif state == 3:
  watch_time += dt
  rotation.y = lerp_angle(turn_start,turn_target,smoothstep(0.0,1.25,watch_time))
  if watch_time>=1.25:
   state = 1
   if player and player.has_animation('Walk'):
    player.play('Walk',.25)
    previous_hoof_phases = [-1.0,-1.0,-1.0,-1.0]
 elif state == 1:
  var a = route[segment]
  var b = route[segment+1]
  var length_m = Vector2(b.x-a.x,b.z-a.z).length()
  distance += dt*SPEED
  var t = clampf(distance/length_m,0.0,1.0)
  var p = a.lerp(b,t)
  position = world.point(p.x,p.z)
  update_hoofprints()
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
  var target = clampf(atan2(-local_dir.z,local_dir.x),-.35,.35)
  if state == 1:
   target *= .12
  target += .018*sin(life_clock*1.1)
  head_turn = lerpf(head_turn,target,1.0-exp(-2.2*dt))
  var parent = skeleton.get_bone_parent(head_index)
  var up = skeleton.global_transform.basis.inverse()*Vector3.UP
  if parent >= 0:
   up = skeleton.get_bone_global_pose(parent).basis.inverse()*up
  skeleton.set_bone_pose_rotation(head_index,(Quaternion(up.normalized(),head_turn)*head_neutral).normalized())

 # Small independent ear movements while standing, preserved by the walk clip.
 if skeleton and state != 1:
  for i in ear_bones.size():
   var index = ear_bones[i]
   var parent = skeleton.get_bone_parent(index)
   var axis = skeleton.global_transform.basis.inverse()*Vector3.UP
   if parent >= 0:
    axis = skeleton.get_bone_global_pose(parent).basis.inverse()*axis
   var wiggle = .035*sin(life_clock*1.35+i*1.7)+.065*pow(maxf(0.0,sin(life_clock*.83+i*2.0)),12.0)
   skeleton.set_bone_pose_rotation(index,(Quaternion(axis.normalized(),wiggle)*ear_rest[i]).normalized())

func update_hoofprints():
 if not tracks or not skeleton or not player or hoof_bones.size()!=4:
  return
 var clip_length = player.get_animation('Walk').length
 if clip_length<=0.0:return
 var clock = player.current_animation_position / clip_length
 skeleton.force_update_all_bone_transforms()
 var forward = global_transform.basis.x.normalized()
 for i in 4:
  var phase = fposmod(clock + HOOF_SHIFT[i],1.0)
  var prev: float = previous_hoof_phases[i]
  if prev>=0.0 and phase<prev and hoof_bones[i]>=0:
   var bone = hoof_bones[i]
   var pose = skeleton.get_bone_global_pose(bone)
   var rest = skeleton.get_bone_global_rest(bone)
   var point = skeleton.to_global(pose * (rest.affine_inverse() * HOOF_REST[i]))
   tracks.stamp(point,forward)
  previous_hoof_phases[i] = phase
