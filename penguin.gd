extends Node3D

# These points are sampled from the tops of the existing snow and ice meshes.
# They trace the left-hand ledges selected in the player's screenshot.
const LEDGES = [
 Vector3(-4.0,.6402,-2.0),Vector3(-3.5,.5997,-2.5),Vector3(-3.0,.8190,-2.5),
 Vector3(-2.5,.9384,-2.5),Vector3(-2.0,2.1264,-3.0),Vector3(-2.5,1.9654,-3.5),
 Vector3(-3.0,2.6482,-3.0),Vector3(-3.5,3.7395,-3.5),Vector3(-4.0,4.5669,-4.0),
 Vector3(-3.5,5.8079,-4.5),Vector3(-3.5,6.5857,-5.0),Vector3(-3.0,7.7160,-5.5),
 Vector3(-2.5,8.4473,-6.0),Vector3(-2.0,8.9380,-6.5),Vector3(-1.5,9.5806,-7.0),
 Vector3(-.3,10.4240,-7.0)
]
const DIVE_TIME = 2.32
const SWIM_TIME = 9.0
const HOP_TIME = .90
const HOP_AIR = .72
const LANDING = Vector3(1.0,-.20,-1.0)
const SWIM_PATH = [Vector3(1.0,-.20,-1.0), Vector3(3.0,-.20,-1.0),
 Vector3(4.2,-.20,.1), Vector3(4.1,-.20,2.3), Vector3(2.7,-.20,3.3),
 Vector3(.8,-.20,3.2), Vector3(-1.4,-.20,2.0), Vector3(-3.5,-.20,.4)]
var stage = 0 # 0 waiting at summit, 1 diving, 2 swimming, 3 exit, 4 climbing
var started = false
var age = 0.0
var clock = 0.0
var hop = 0
var position_before = Vector3.ZERO
var model: Node3D
var animator: AnimationPlayer
var skeleton: Skeleton3D
var left_wing = -1
var right_wing = -1
var head = -1
var left_rest = Quaternion.IDENTITY
var right_rest = Quaternion.IDENTITY
var head_rest = Quaternion.IDENTITY
var splash: CPUParticles3D
var ring: MeshInstance3D
var ring_material: StandardMaterial3D
var splash_age = 10.0
var wake: MeshInstance3D
var events = []

func setup():
 name = 'WaterfallPenguin'
 var doc = GLTFDocument.new()
 var data = GLTFState.new()
 var error = doc.append_from_buffer(FileAccess.get_file_as_bytes('res://penguin.glb'),'',data)
 if error!=OK:
  push_warning('Penguin could not load: %s' % error)
  return false
 model = doc.generate_scene(data,30,false,false)
 if model==null:return false
 add_child(model)
 # Meshy asset measures 0.4 m tall. Keep the chick small but visible.
 model.scale = Vector3.ONE*1.38
 var players = model.find_children('*','AnimationPlayer',true,false)
 if not players.is_empty():
  animator = players[0]
  if animator.has_animation('Walking'):
   animator.get_animation('Walking').loop_mode = Animation.LOOP_LINEAR
 var skeletons = model.find_children('*','Skeleton3D',true,false)
 if not skeletons.is_empty():
  skeleton = skeletons[0]
  left_wing = skeleton.find_bone('mixamorig_LeftArm')
  right_wing = skeleton.find_bone('mixamorig_RightArm')
  head = skeleton.find_bone('mixamorig_Head')
  if left_wing>=0:left_rest=skeleton.get_bone_rest(left_wing).basis.get_rotation_quaternion()
  if right_wing>=0:right_rest=skeleton.get_bone_rest(right_wing).basis.get_rotation_quaternion()
  if head>=0:head_rest=skeleton.get_bone_rest(head).basis.get_rotation_quaternion()
  skeleton.reset_bone_poses()
 for mesh in model.find_children('*','MeshInstance3D',true,false):
  mesh.extra_cull_margin = .8
 position = LEDGES.back()
 rotation.y = 0.0
 build_splash()
 return true

func begin():
 if started:return
 started = true
 stage = 1
 clock = 0.0
 position_before = LEDGES.back()
 note_event('dive')

func advance(dt: float):
 if model == null:return
 age += dt
 splash_age += dt
 update_ripple()
 if not started:
  animate_face(.15)
  return
 clock += dt
 if wake:
  wake.visible = stage==2 and clock>=1.5
  if wake.visible:
   wake.global_position = Vector3(position.x,.035,position.z)
   var size = 1.2+.14*sin(age*4.0)
   wake.scale = Vector3(size,1.0,size*.73)
 match stage:
  0:
   animate_face(.16)
   if clock>=1.8:
    stage=1
    clock=0.0
    position_before=LEDGES.back()
    note_event('dive')
  1:
   var t=clampf(clock/DIVE_TIME,0,1)
   var horizontal=sin(t*PI*.5)
   position=position_before.lerp(LANDING,horizontal)
   # Gravity-like fall, with a gentle push upwards on take-off.
   position.y=lerpf(position_before.y,LANDING.y,t*t)+.20*sin(PI*t)
   rotation.y=atan2(LANDING.x-position_before.x,LANDING.z-position_before.z)
   model.rotation.x=.40*sin(PI*t)
   animate_wings(.42*sin(t*PI*4.0))
   if t>=1.0:
    stage=2
    clock=0.0
    model.rotation.x=0
    trigger_splash(LANDING)
    model.hide()
    note_event('submerge')
  2:
   # The lake shader is translucent, so explicitly hide the submerged model.
   if clock<1.5:
    position=LANDING+Vector3.DOWN*.75
    animate_wings(.18*sin(age*7.0))
   else:
    var swim_clock=clock-1.5
    var u=clampf(swim_clock/SWIM_TIME,0,1)
    var path_pos=u*float(SWIM_PATH.size()-1)
    var i=mini(int(path_pos),SWIM_PATH.size()-2)
    var fraction=clampf(path_pos-float(i),0,1)
    var p0=SWIM_PATH[maxi(i-1,0)]
    var p1=SWIM_PATH[i]
    var p2=SWIM_PATH[i+1]
    var p3=SWIM_PATH[mini(i+2,SWIM_PATH.size()-1)]
    position=p1.cubic_interpolate(p2,p0,p3,fraction)
    # Two brief dives on the way across, with smooth entry and resurfacing.
    var dive_amount=0.0
    for window in [Vector2(.22,.34),Vector2(.62,.75)]:
     if u>=window.x and u<=window.y:
      dive_amount=sin(PI*(u-window.x)/(window.y-window.x))
    position.y=lerpf(-.65,-.20,smoothstep(0.0,.35,swim_clock))+.025*sin(age*6.0)-.7*dive_amount
    model.visible=dive_amount<.84
    if wake: wake.visible=model.visible
    model.rotation.x=.65+.16*dive_amount
    var tangent=(p2-p1).normalized()
    rotation.y=lerp_angle(rotation.y,atan2(tangent.x,tangent.z),1.0-exp(-5.0*dt))
    model.rotation.z=.08*sin(age*5.0)
    animate_wings(.23*sin(age*8.0))
    if u>=1:
     stage=3
     clock=0.0
     position_before=position
     model.rotation=Vector3.ZERO
     note_event('shore')
  3:
   var t=clampf(clock/1.15,0,1)
   var end=LEDGES[0]
   position=position_before.lerp(end,smoothstep(0.0,1.0,t))
   position.y+=.70*sin(PI*t)
   rotation.y=atan2(end.x-position_before.x,end.z-position_before.z)
   animate_wings(.30*sin(PI*t))
   if t>=1:
    stage=4
    hop=0
    clock=0.0
    note_event('climb')
    if animator and animator.has_animation('Walking'):
     animator.speed_scale=.85
     animator.play('Walking',.15)
  4:
   var a=LEDGES[hop]
   var b=LEDGES[hop+1]
   var t=clampf(clock/HOP_AIR,0,1)
   var ease=smoothstep(0.0,1.0,t)
   position=a.lerp(b,ease)
   position.y+=.82*sin(PI*t)
   rotation.y=lerp_angle(rotation.y,atan2(b.x-a.x,b.z-a.z),1.0-exp(-9.0*dt))
   model.rotation.x=.10*sin(TAU*t)
   animate_wings(.27*sin(PI*t))
   if clock>=HOP_TIME:
    hop+=1
    clock=0.0
    if hop>=LEDGES.size()-1:
     stage=0
     model.rotation=Vector3.ZERO
     reset_pose()
     rotation.y=0.0
     note_event('summit')

func reset_pose():
 if animator:animator.stop()
 if skeleton:skeleton.reset_bone_poses()

func animate_wings(amount: float):
 if not skeleton:return
 for bone_data in [[left_wing,left_rest,1.0],[right_wing,right_rest,-1.0]]:
  var index: int=bone_data[0]
  if index<0:continue
  var rest: Quaternion=bone_data[1]
  var parent=skeleton.get_bone_parent(index)
  var axis=Vector3.FORWARD
  if parent>=0:axis=(skeleton.get_bone_global_pose(parent).basis.inverse()*axis).normalized()
  skeleton.set_bone_pose_rotation(index,(Quaternion(axis,amount*float(bone_data[2]))*rest).normalized())
 animate_face(.1)

func animate_face(strength: float):
 if not skeleton or head<0:return
 var parent=skeleton.get_bone_parent(head)
 var axis=Vector3.UP
 if parent>=0:axis=(skeleton.get_bone_global_pose(parent).basis.inverse()*axis).normalized()
 skeleton.set_bone_pose_rotation(head,(Quaternion(axis,strength*sin(age*1.3))*head_rest).normalized())

func build_splash():
 splash=CPUParticles3D.new()
 splash.name='WaterSplash'
 splash.one_shot=true
 splash.emitting=false
 splash.amount=88
 splash.explosiveness=.85
 splash.lifetime=1.0
 splash.direction=Vector3.UP
 splash.spread=65.0
 splash.gravity=Vector3(0,-7.0,0)
 splash.initial_velocity_min=1.1
 splash.initial_velocity_max=3.1
 splash.scale_amount_min=.3
 splash.scale_amount_max=.8
 var drop=SphereMesh.new()
 drop.radius=.042
 drop.height=.084
 drop.radial_segments=6
 drop.rings=3
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color('e7fcff')
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 drop.material=mat
 splash.mesh=drop
 splash.top_level=true
 splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(splash)
 ring=MeshInstance3D.new()
 ring.name='SplashRipple'
 ring.top_level=true
 var mesh=TorusMesh.new()
 mesh.inner_radius=.16
 mesh.outer_radius=.19
 mesh.rings=20
 mesh.ring_segments=6
 ring_material=StandardMaterial3D.new()
 ring_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ring_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 ring_material.albedo_color=Color(.72,.96,1.0,.7)
 mesh.material=ring_material
 ring.mesh=mesh
 ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ring)
 ring.hide()
 wake = MeshInstance3D.new()
 wake.name = 'SwimRipple'
 wake.top_level = true
 wake.mesh = mesh.duplicate()
 var wake_material = ring_material.duplicate()
 wake_material.albedo_color = Color(.65,.91,1.0,.28)
 wake.mesh.material = wake_material
 wake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(wake)
 wake.hide()

func trigger_splash(p: Vector3):
 splash.global_position=Vector3(p.x,.08,p.z)
 splash.restart()
 splash.emitting=true
 ring.global_position=Vector3(p.x,.025,p.z)
 splash_age=0.0
 ring.show()

func update_ripple():
 if not ring or not ring.visible:return
 var t=clampf(splash_age/1.3,0,1)
 ring.scale=Vector3.ONE*lerpf(.7,3.5,t)
 ring_material.albedo_color=Color(.72,.96,1.0,.65*(1.0-t))
 if t>=1.0:ring.hide()

func note_event(event: String):
 events.append(event)
 if events.size()>8:events.pop_front()
