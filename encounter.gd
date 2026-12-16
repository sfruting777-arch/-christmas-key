extends Node

var world
var chase
var tracks
var turn_from = 0.0
var chase_yaw = 0.0
var button: Button
var ornament: Node3D
var laugh_clip: AudioStream
var laugh: AudioStreamPlayer3D
var close_shot: Transform3D
const APPROACH_TIME = 2.25
const DETAIL_HOLD = 3.0
const REFRAME_TIME = 0.95
const REACH_TIME = 2.15
const CLOSE_FOV = 40.0
const REACH_FOV = 49.0
var notice: Label
var active = false
var completed = false
var stage = Vector3.ZERO
var key: Node3D
var mouse: Node3D
var time = 0.0
var phase = 0
var start_pos = Vector3.ZERO
var start_yaw = 0.0
var start_cam: Transform3D
var start_fov = 75.0
var shot: Transform3D
var mouse_shot: Transform3D
var escape_shot: Transform3D
var flight_start = Vector3.ZERO
var landing = Vector3.ZERO
var waiting = Vector3.ZERO
var return_cam: Transform3D
var return_from: Transform3D
var return_fov = 55.0

func setup(w,hud: Control):
	world = w
	stage = world.point(3.05,6.99)
	ornament = world.get_node_or_null("NutcrackerOrnament")
	if ornament == null:
		return
	key = ornament.figure.get_node_or_null("ChristmasKey")
	if key == null:
		return
	button = preload("res://encounter_marker.gd").new()
	hud.add_child(button)
	button.hide()
	button.pressed.connect(begin)
	laugh_clip = AudioStreamOggVorbis.load_from_file("res://thief_laugh.ogg")
	mouse = preload("res://thief_mouse.gd").new()
	mouse.name = "KeyThief"
	world.add_child(mouse)
	mouse.hide()
	laugh = AudioStreamPlayer3D.new()
	laugh.name = "MischievousLaugh"
	laugh.stream = laugh_clip
	laugh.unit_size = 3.5
	laugh.max_distance = 18.0
	laugh.volume_db = -8.0
	mouse.add_child(laugh)
	notice = Label.new()
	hud.add_child(notice)
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	notice.offset_left = -340
	notice.offset_right = 340
	notice.offset_top = 90
	notice.offset_bottom = 150
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size",27)
	notice.add_theme_color_override("font_color",Color("fff3d5"))
	notice.add_theme_color_override("font_shadow_color",Color.BLACK)
	notice.add_theme_constant_override("shadow_offset_x",2)
	notice.add_theme_constant_override("shadow_offset_y",2)
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice.hide()
	tracks = preload("res://mouse_tracks.gd").new()
	tracks.name = "MouseTracks"
	world.add_child(tracks)
	tracks.prepare(world)
	chase = preload("res://mouse_chase.gd").new()
	chase.name = "MouseChase"
	add_child(chase)
	chase.setup(world,mouse,tracks,notice)

func after_player(dt: float):
	if chase != null:
		chase.advance(dt)
	nearby(dt)

func captures(p: Vector2) -> bool:
	return button != null and button.visible and button.get_global_rect().has_point(p)

func nearby(dt: float = 0.0):
	if button == null:
		return
	var anchor = ornament.global_position+Vector3(0,.18,.08)
	var in_range = not completed and not active and world.princess.position.distance_to(stage)<1.30
	if not in_range or world.cam.is_position_behind(anchor):
		button.hide()
		return
	var pixel = world.cam.unproject_position(anchor)
	var bounds = Rect2(Vector2.ZERO,world.hud.size).grow(-button.size.x*.45)
	button.visible = bounds.has_point(pixel)
	if button.visible:
		button.position = pixel-button.size*.5
		button.pulse(dt)

func smooth_fraction(t: float) -> float:
	return smoothstep(0.0,1.0,clampf(t,0,1))

func aim(eye: Vector3,target: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY,eye).looking_at(target,Vector3.UP)

func begin():
	if active or completed or key == null:
		return
	active = true
	button.hide()
	world.stick = Vector2.ZERO
	world.left = -1
	world.right = -1
	world.hud.queue_redraw()
	start_pos = world.princess.position
	start_yaw = world.princess.rotation.y
	start_cam = world.cam.transform
	start_fov = world.cam.fov
	var height = stage.y
	# Front-facing close-up: both painted face and gold key stay in the portrait frame.
	var detail_center = ornament.figure.to_global(Vector3(.15,.70,.10))
	close_shot = aim(detail_center+Vector3(.23,.045,1.42),detail_center)
	# Pull just far enough back to see the princess raise her arm.
	shot = aim(Vector3(4.12,height+1.61,8.76),Vector3(3.05,height+1.45,6.56))
	landing = world.point(3.78,7.63)
	waiting = world.point(3.67,9.25)
	mouse_shot = aim(Vector3(5.05,height+1.37,10.2),Vector3(3.53,height+.78,7.92))
	escape_shot = aim(Vector3(5.02,waiting.y+1.12,10.70),waiting+Vector3.UP*.30)
	phase = 0
	time = 0.0

func advance(dt: float):
	time += dt
	var princess = world.princess
	if phase == 0:
		var next = start_pos.lerp(stage,smooth_fraction(time/APPROACH_TIME))
		var original = princess.position
		var safe = world.slide_around_features(Vector2(original.x,original.z),Vector2(next.x,next.z))
		princess.position = world.point(safe.x,safe.y)
		var travelled = Vector2(original.x-safe.x,original.z-safe.y).length()
		princess.move_animation(travelled/maxf(dt,.001))
		princess.rotation.y = lerp_angle(start_yaw,atan2(key.global_position.x-stage.x,key.global_position.z-stage.z),smooth_fraction(time/APPROACH_TIME))
		world.cam.transform = start_cam.interpolate_with(close_shot,smooth_fraction(time/APPROACH_TIME))
		world.cam.fov = lerpf(start_fov,CLOSE_FOV,smooth_fraction(time/APPROACH_TIME))
		if time>=APPROACH_TIME:
			princess.move_animation(0)
			phase = 1
			time = 0.0
	elif phase == 1:
		# Deliberate three-second still close-up before the princess acts.
		if time>=DETAIL_HOLD:
			phase = 2
			time = 0.0
	elif phase == 2:
		var t = smooth_fraction(time/REFRAME_TIME)
		world.cam.transform = close_shot.interpolate_with(shot,t)
		world.cam.fov = lerpf(CLOSE_FOV,REACH_FOV,t)
		if time>=REFRAME_TIME:
			princess.play_reach()
			phase = 3
			time = 0.0
	elif phase == 3:
		# The hand has almost reached its peak when the mouse darts out.
		if time >= REACH_TIME-.32:
			mouse.show()
			var key_pos = key.global_position
			var grip_offset: Vector3 = mouse.grip.position
			var grab = key_pos-grip_offset
			var hidden = grab + Vector3(.40,.05,-.10)
			var t = clampf((time-(REACH_TIME-.32))/.32,0,1)
			mouse.position = hidden.lerp(grab,smooth_fraction(t))
			mouse.position.y += .08*sin(PI*t)
		if time>=REACH_TIME:
			mouse.position = key.global_position-mouse.grip.position
			key.reparent(mouse.grip,true)
			key.position = Vector3.ZERO
			key.rotation = Vector3.ZERO
			flight_start = mouse.position
			laugh.play()
			phase = 4
			time = 0.0
	elif phase == 4:
		var t = clampf(time/.78,0,1)
		mouse.position = flight_start.lerp(landing,t)
		mouse.position.y += .24*sin(PI*t)
		mouse.rotation.y = lerp_angle(0.0,atan2(landing.x-flight_start.x,landing.z-flight_start.z),smooth_fraction(t))
		if t>=.28:
			mouse.sling_key(key,(t-.28)/.72)
		world.cam.transform = shot.interpolate_with(mouse_shot,smooth_fraction(t))
		world.cam.fov = lerpf(REACH_FOV,55.0,smooth_fraction(t))
		if t>=1:
			phase = 5
			mouse.set_running(true)
			time = 0.0
			notice.text = "Мышка украла ключ!"
			notice.show()
	elif phase == 5:
		var t = clampf(time/1.20,0,1)
		var p = landing.lerp(waiting,t)
		var original = mouse.position
		mouse.position = world.point(p.x,p.z)
		tracks.travel(original,mouse.position)
		mouse.rotation.y = atan2(waiting.x-landing.x,waiting.z-landing.z)
		world.cam.transform = mouse_shot.interpolate_with(escape_shot,smooth_fraction(t))
		if t>=1:
			mouse.set_running(false)
			mouse.rotation.y = atan2(waiting.x-landing.x,waiting.z-landing.z)
			princess.finish_reach()
			# Restore player control facing the direction of the chase, not the tree.
			turn_from = princess.rotation.y
			chase_yaw = atan2(world.path_x(waiting.z+1.0)-waiting.x,1.0)
			world.orbit_yaw = chase_yaw+PI
			return_from = world.cam.transform
			return_fov = world.cam.fov
			world.update_princess_camera(0.0)
			return_cam = world.cam.transform
			world.cam.transform = return_from
			phase = 6
			time = 0.0
	elif phase == 6:
		var t = smooth_fraction(time/1.15)
		world.cam.transform = return_from.interpolate_with(return_cam,t)
		world.cam.fov = lerpf(return_fov,start_fov,t)
		princess.rotation.y = lerp_angle(turn_from,chase_yaw,t)
		if time>=1.15:
			completed = true
			active = false
			chase.begin()
			notice.hide()
			world.hud.queue_redraw()
