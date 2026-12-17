extends Node3D

var world
var model: Node3D
var player: AnimationPlayer
var route: PackedVector3Array
var segment = 0
var distance = 0.0
var state = 0
var pause = 0.0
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
 for mesh in model.find_children('*','MeshInstance3D',true,false):
  mesh.extra_cull_margin = .55
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
 route = PackedVector3Array([
  w.point(-7.7,-14.0),
  w.point(-8.35,-14.05),
  w.point(-9.0,-14.15),
  w.point(-9.65,-14.28)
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
 elif state == 2:
  pause += dt
  if pause < 2.0:
   var toward = world.princess.position-position
   var target_yaw = atan2(toward.x,toward.z)-PI/2.0
   rotation.y = lerp_angle(rotation.y,target_yaw,1.0-exp(-1.4*dt))
