extends Node

var world
var button: Button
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
var flight_start = Vector3.ZERO
var landing = Vector3.ZERO
var waiting = Vector3.ZERO
var return_cam: Transform3D
var return_from: Transform3D
var return_fov = 55.0

func setup(w,hud: Control):
	world = w
	stage = world.point(3.05,6.99)
	var ornament = world.get_node_or_null("NutcrackerOrnament")
	if ornament == null:
		return
	key = ornament.figure.get_node_or_null("ChristmasKey")
	if key == null:
		return
	button = Button.new()
	button.text = "Взять ключ"
	button.add_theme_font_size_override("font_size",26)
	button.add_theme_color_override("font_color",Color("fff3d5"))
	for mode in ["normal","hover","pressed","focus"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.12,0.19,0.27,.89) if mode != "pressed" else Color(0.30,0.24,0.18,.96)
		style.border_color = Color("eac88a")
		style.set_border_width_all(2)
		style.set_corner_radius_all(18)
		button.add_theme_stylebox_override(mode,style)
	hud.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -325
	button.offset_top = -190
	button.offset_right = -45
	button.offset_bottom = -110
	button.focus_mode = Control.FOCUS_NONE
	button.hide()
	button.pressed.connect(begin)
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

func captures(p: Vector2) -> bool:
	return button != null and button.visible and button.get_global_rect().has_point(p)

func nearby():
	if button != null:
		button.visible = not completed and not active and world.princess.position.distance_to(stage)<1.05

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
	shot = aim(Vector3(4.48,height+1.68,9.28),Vector3(3.04,height+1.17,6.58))
	landing = world.point(3.78,7.63)
	waiting = world.point(3.67,9.25)
	mouse_shot = aim(Vector3(5.05,height+1.37,10.2),Vector3(3.53,height+.78,7.92))
	mouse = preload("res://thief_mouse.gd").new()
	mouse.name = "KeyThief"
	world.add_child(mouse)
	mouse.hide()
	phase = 0
	time = 0.0

func advance(dt: float):
	time += dt
	var princess = world.princess
	if phase == 0:
		var next = start_pos.lerp(stage,smooth_fraction(time/1.25))
		var original = princess.position
		var safe = world.slide_around_features(Vector2(original.x,original.z),Vector2(next.x,next.z))
		princess.position = world.point(safe.x,safe.y)
		var travelled = Vector2(original.x-safe.x,original.z-safe.y).length()
		princess.move_animation(travelled/maxf(dt,.001))
		princess.rotation.y = lerp_angle(start_yaw,atan2(key.global_position.x-stage.x,key.global_position.z-stage.z),smooth_fraction(time/1.25))
		world.cam.transform = start_cam.interpolate_with(shot,smooth_fraction(time/1.25))
		world.cam.fov = lerpf(start_fov,55.0,smooth_fraction(time/1.25))
		if time>=1.25:
			princess.move_animation(0)
			princess.play_reach()
			phase = 1
			time = 0.0
	elif phase == 1:
		# The mouse scurries out from the bough as the princess reaches up.
		if time >= .78:
			mouse.show()
			var key_pos = key.global_position
			var grip_offset: Vector3 = mouse.grip.position
			var grab = key_pos-grip_offset
			var hidden = grab + Vector3(.40,.05,-.10)
			mouse.position = hidden.lerp(grab,smooth_fraction((time-.78)/.65))
			mouse.position.y += .08*sin(PI*clampf((time-.78)/.65,0,1))
		if time>=1.43:
			mouse.position = key.global_position-mouse.grip.position
			key.reparent(mouse.grip,true)
			key.position = Vector3.ZERO
			key.rotation = Vector3.ZERO
			flight_start = mouse.position
			phase = 2
			time = 0.0
	elif phase == 2:
		var t = clampf(time/.94,0,1)
		mouse.position = flight_start.lerp(landing,t)
		mouse.position.y += .24*sin(PI*t)
		mouse.rotation.y = lerp_angle(0.0,atan2(landing.x-flight_start.x,landing.z-flight_start.z),smooth_fraction(t))
		world.cam.transform = shot.interpolate_with(mouse_shot,smooth_fraction(t))
		if t>=1:
			phase = 3
			time = 0.0
			notice.text = "Мышка украла ключ!"
			notice.show()
	elif phase == 3:
		var t = clampf(time/1.20,0,1)
		var p = landing.lerp(waiting,t)
		mouse.position = world.point(p.x,p.z)+Vector3.UP*.10*absf(sin(t*TAU*3.0))
		mouse.rotation.y = atan2(waiting.x-landing.x,waiting.z-landing.z)
		if t>=1:
			mouse.rotation.y = atan2(stage.x-waiting.x,stage.z-waiting.z)
			princess.finish_reach()
			return_from = world.cam.transform
			return_fov = world.cam.fov
			world.update_princess_camera(0.0)
			return_cam = world.cam.transform
			world.cam.transform = return_from
			phase = 4
			time = 0.0
	elif phase == 4:
		var t = smooth_fraction(time/1.15)
		world.cam.transform = return_from.interpolate_with(return_cam,t)
		world.cam.fov = lerpf(return_fov,start_fov,t)
		if time>=1.15:
			completed = true
			active = false
			notice.hide()
			world.hud.queue_redraw()
