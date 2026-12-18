extends Node3D

const SnowflakeJoystick = preload("res://snowflake_joystick.gd")

const DOOR_Z = -17.5
const ROOM_BACK = 5.8
const ROOM_LENGTH = ROOM_BACK - DOOR_Z
const ROOM_CENTER = (ROOM_BACK + DOOR_Z) * 0.5
const OPEN_DISTANCE = 1.65
const SNOWFLAKE_CENTER = Vector3(0.715,1.92,0.078)
const SNOWFLAKE_TOUCH_RADIUS = 0.37
const WALK_LIMIT = DOOR_Z + 0.52
const Princess = preload("res://princess.gd")

var princess = Princess.new()
var camera = Camera3D.new()
var door = Node3D.new()
var doorway_light: OmniLight3D
var hud = Control.new()
var fade = ColorRect.new()
var player_ready = false
var opening = false
var stick = Vector2.ZERO
var stick_origin = Vector2.ZERO
var left_touch = -1
var right_touch = -1
var yaw = 0.0
var pitch = -0.12
var camera_target = Vector3(0,1.15,0)
var table_bounds: Array[Rect2] = []
var candle_lights: Array[OmniLight3D] = []
var flames: Array[Node3D] = []
var candle_clock = 0.0
var guide_light: OmniLight3D
var slit_glows: Array[MeshInstance3D] = []
var snowflake_material: StandardMaterial3D
var snowflake_halo: StandardMaterial3D
var tile_players: Array[AudioStreamPlayer] = []
var tile_step_index = 0
const TileStepSamples = preload("res://tile_step_samples.gd")
const PrincessIntroSample = preload("res://princess_intro_sample.gd")
const MouseIntroSample = preload("res://mouse_intro_sample.gd")
var mouse_intro_voice: AudioStreamPlayer
var mouse_intro_started := false
var intro_voice: AudioStreamPlayer
var intro_voice_started := false
const DoorWindSample = preload("res://door_wind_sample.gd")
const WinterTransition = preload("res://winter_transition.gd")
var door_wind: AudioStreamPlayer3D
var door_wind_gain = 0.0

func _ready():
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("11151d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("979eb0")
	env.ambient_light_energy = 0.055
	world.environment = env
	add_child(world)
	build_room()
	princess.name = "Princess"
	princess.rotation.y = PI
	add_child(princess)
	player_ready = princess.build()
	if player_ready:
		setup_tile_steps()
		princess.foot_contact.connect(play_tile_step)
	if is_instance_valid(princess.breath):
		princess.breath.hide()
	camera.fov = 66.0
	camera.near = 0.06
	add_child(camera)
	camera.make_current()
	update_camera(0.0)
	build_hud()
	setup_door_wind()
	if player_ready:
		setup_intro_voice()

func material(color: Color, roughness: float, metal: float = 0.0) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metal
	return mat

func box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node = MeshInstance3D.new()
	var shape = BoxMesh.new()
	shape.size = size
	node.mesh = shape
	node.material_override = mat
	parent.add_child(node)
	node.position = pos
	return node

func stone() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 p;
void vertex() { p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float noise2(vec2 v) {
	vec2 i = floor(v), f = fract(v);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	vec2 q = p.xz;
	float z = q.y / 0.88;
	float x = q.x / 1.15 + mod(floor(z),2.0)*0.5;
	vec2 tile = vec2(x,z);
	vec2 edge = min(fract(tile),1.0-fract(tile));
	float grout = smoothstep(0.009,0.022,min(edge.x,edge.y)+(noise2(q*18.0)-0.5)*0.013);
	float m = noise2(q*5.0)*0.55+noise2(q*23.0)*0.3+noise2(q*78.0)*0.15;
	float grain = hash(floor(tile));
	ALBEDO = mix(vec3(0.078,0.069,0.060),vec3(0.15,0.13,0.115)*(0.70+0.42*grain+0.43*m),grout);
	ROUGHNESS = mix(0.87,0.58,grout);
	float distance_z = max(p.z+17.5,0.0);
	float width = 0.72+distance_z*0.29;
	float warmth = exp(-pow(p.x/width,2.0)*2.1)*exp(-distance_z*0.58);
	EMISSION = vec3(0.38,0.28,0.16)*warmth*(0.63+0.37*m);
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	return mat

func wood() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 local_p;
void vertex(){ local_p = VERTEX; }
void fragment(){
	float x = local_p.x;
	float y = local_p.y;
	float grain = sin(x*125.0+2.8*sin(y*7.0+x*13.0))+0.4*sin(x*430.0+sin(y*24.0));
	float boards = smoothstep(0.013,0.026,abs(fract((x+0.77)*5.5)-0.5));
	ALBEDO = vec3(0.22,0.104,0.047)*(0.84+0.10*grain)*mix(0.64,1.0,boards);
	ROUGHNESS = 0.66;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	return mat

func lamp(pos: Vector3, color: Color, energy: float, reach: float, shadows: bool = false) -> OmniLight3D:
	var light = OmniLight3D.new()
	add_child(light)
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = shadows
	return light

func build_room():
	var wall = old_wall()
	var trim = material(Color("50473e"),0.77)
	var dark = material(Color("28242a"),0.9)
	var brass = material(Color("b28b52"),0.35,0.62)
	var timber = wood()
	var glow = material(Color("fff6df"),0.6)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color("fff0c8")
	glow.emission_energy_multiplier = 4.0
	box(self,Vector3(8.4,0.16,ROOM_LENGTH+0.45),Vector3(0,-0.08,ROOM_CENTER),stone())
	box(self,Vector3(8.5,0.22,ROOM_LENGTH+0.45),Vector3(0,4.7,ROOM_CENTER),dark)
	for side in [-1.0,1.0]:
		box(self,Vector3(0.3,4.7,ROOM_LENGTH+0.3),Vector3(side*4.2,2.35,ROOM_CENTER),wall)
		box(self,Vector3(3.3,4.7,0.34),Vector3(side*2.49,2.35,DOOR_Z-0.14),wall)
		box(self,Vector3(0.12,0.24,ROOM_LENGTH),Vector3(side*3.99,0.12,ROOM_CENTER),trim)
		for z in [-16.2,-12.3,-8.4,-4.5,-0.6,3.3]:
			box(self,Vector3(0.36,4.6,0.48),Vector3(side*3.89,2.3,z),trim)
			box(self,Vector3(0.55,0.20,0.67),Vector3(side*3.83,0.11,z),dark)
			box(self,Vector3(0.55,0.24,0.67),Vector3(side*3.83,4.42,z),dark)
	box(self,Vector3(8.4,4.7,0.34),Vector3(0,2.35,5.8),wall)
	box(self,Vector3(1.74,1.86,0.34),Vector3(0,3.77,DOOR_Z-0.14),wall)
	# A recessed frame, outer moulding and an arched decorative stone surround.
	for side in [-1.0,1.0]:
		box(self,Vector3(0.20,2.89,0.26),Vector3(side*0.85,1.445,DOOR_Z+0.06),trim)
		box(self,Vector3(0.07,2.86,0.30),Vector3(side*0.73,1.43,DOOR_Z+0.07),brass)
	box(self,Vector3(1.90,0.19,0.29),Vector3(0,2.91,DOOR_Z+0.06),trim)
	for i in 13:
		var angle = PI * float(i) / 12.0
		var block = box(self,Vector3(0.24,0.30,0.24),Vector3(cos(angle)*0.96,2.82+sin(angle)*0.78,DOOR_Z+0.025),trim)
		block.rotation.z = angle - PI/2.0
	box(self,Vector3(1.45,2.78,0.035),Vector3(0,1.415,DOOR_Z-0.26),glow)
	# Both apertures are real illuminated gaps, behind the face of the wooden door.
	box(self,Vector3(1.47,0.064,0.15),Vector3(0,0.033,DOOR_Z+0.005),glow)
	box(self,Vector3(1.45,0.074,0.13),Vector3(0,2.778,DOOR_Z+0.005),glow)
	add_slit_glow(0.055,Vector2(2.65,0.46),0.88)
	add_slit_glow(2.778,Vector2(2.48,0.57),0.82)
	# Local beams point out of the room-facing apertures, away from the door leaf.
	add_slit_light(Vector3(0,0.11,DOOR_Z+0.18),Vector3(0,0.015,DOOR_Z+2.8),1.6,5.0,67.0)
	add_slit_light(Vector3(0,2.79,DOOR_Z+0.18),Vector3(0,3.55,DOOR_Z+1.4),1.2,3.8,68.0)

	add_child(door)
	door.position = Vector3(-0.73,0.075,DOOR_Z+0.05)
	box(door,Vector3(1.43,2.66,0.12),Vector3(0.715,1.33,0),timber)
	var moulding = material(Color("654124"),0.59)
	for y in [0.61,1.83]:
		var h = 0.94 if y<1.0 else 1.28
		for side in [-1.0,1.0]:
			box(door,Vector3(0.055,h,0.035),Vector3(0.715+side*0.54,y,0.078),moulding)
			box(door,Vector3(1.13,0.055,0.035),Vector3(0.715,y+side*h/2.0,0.078),moulding)
	box(door,Vector3(0.07,0.28,0.045),Vector3(1.26,1.01,0.10),brass)
	box(door,Vector3(0.18,0.045,0.08),Vector3(1.19,1.05,0.14),brass)
	# Six branching arms keep the symbol recognizably a snowflake from afar.
	snowflake_material = material(Color("deb66b"),0.48,0.22)
	snowflake_material.emission_enabled = true
	snowflake_material.emission = Color("ffdda0")
	snowflake_material.emission_energy_multiplier = 1.4
	var center = SNOWFLAKE_CENTER
	for i in 6:
		var a = i*TAU/6.0
		var v = Vector3(sin(a),cos(a),0)
		var spoke = box(door,Vector3(0.024,0.31,0.012),center+v*0.15,snowflake_material)
		spoke.rotation.z = -a
		spoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for joint in [0.13,0.22]:
			for side in [-1.0,1.0]:
				var theta = a+side*0.86
				var twig_direction = Vector3(sin(theta),cos(theta),0)
				var length_m = 0.098 if joint>0.15 else 0.073
				var branch = box(door,Vector3(0.016,length_m,0.012),center+v*joint+twig_direction*length_m*0.5,snowflake_material)
				branch.rotation.z=-theta
				branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_snowflake_halo(center+Vector3(0,0,0.012))

	doorway_light = lamp(Vector3(0,1.4,DOOR_Z-0.15),Color("fff0ce"),0.0,5.5)
	# Barely visible fill keeps the silhouette readable between the candle pools.
	guide_light = lamp(Vector3(0,2.6,0.5),Color("a3b5da"),0.045,4.8)
	build_table(Vector3(-3.14,0,-4.0),-1.0)
	build_table(Vector3(3.14,0,-11.2),1.0)
	for side in [-1.0,1.0]:
		for z in [-15.0,-6.8,1.8]:
			cobweb(Vector3(side*3.92,3.91,z),side)
		cobweb(Vector3(side*3.88,1.0,-16.95),side)


func build_hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(draw_pad)
	hud.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0,0,0,1)
	create_tween().tween_property(fade,"color:a",0.0,1.25)

func draw_pad():
	if opening or left_touch < 0:
		return
	SnowflakeJoystick.paint(hud,stick_origin,stick)

func near_door() -> bool:
	return princess.position.distance_to(Vector3(0,0,DOOR_Z)) < OPEN_DISTANCE

func _input(e):
	if opening or not player_ready:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if near_door() and touches_snowflake(e.position):
				open_door()
				get_viewport().set_input_as_handled()
				return
			if e.position.x < hud.size.x/2 and left_touch<0:
				left_touch = e.index
				stick_origin = e.position
			elif e.position.x>=hud.size.x/2 and right_touch<0:
				right_touch=e.index
		else:
			if e.index==left_touch:
				left_touch=-1
				stick=Vector2.ZERO
			if e.index==right_touch:
				right_touch=-1
		hud.queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index==left_touch:
			stick=((e.position-stick_origin)/62).limit_length()
			hud.queue_redraw()
		elif e.index==right_touch:
			yaw=clampf(yaw-e.relative.x*0.004,-0.65,0.65)
			pitch=clampf(pitch-e.relative.y*0.003,-0.40,0.12)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed and near_door() and touches_snowflake(e.position):
			open_door()
			get_viewport().set_input_as_handled()

func touches_snowflake(screen: Vector2) -> bool:
	# Intersect the screen ray with the actual door face in door-local space.
	var start = door.to_local(camera.project_ray_origin(screen))
	var end = door.to_local(camera.project_ray_origin(screen)+camera.project_ray_normal(screen))
	var direction = end-start
	if direction.z >= -0.00001:
		return false
	var distance = (SNOWFLAKE_CENTER.z-start.z)/direction.z
	if distance <= 0.0:
		return false
	var point = start+direction*distance
	return Vector2(point.x-SNOWFLAKE_CENTER.x,point.y-SNOWFLAKE_CENTER.y).length() <= SNOWFLAKE_TOUCH_RADIUS

func setup_intro_voice():
	var stream = AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(PrincessIntroSample.CLIP))
	if stream == null:
		return
	intro_voice = AudioStreamPlayer.new()
	intro_voice.name = "PrincessIntroVoice"
	intro_voice.stream = stream
	intro_voice.volume_db = -1.0
	add_child(intro_voice)
	setup_mouse_intro_voice()
	intro_voice.finished.connect(on_princess_intro_finished,CONNECT_ONE_SHOT)
	await get_tree().create_timer(3.0,false).timeout
	if not opening and is_instance_valid(intro_voice) and not intro_voice_started:
		intro_voice_started = true
		intro_voice.play()

func setup_mouse_intro_voice():
	var stream = AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(MouseIntroSample.CLIP))
	if stream == null:
		return
	mouse_intro_voice = AudioStreamPlayer.new()
	mouse_intro_voice.name = "MouseIntroVoice"
	mouse_intro_voice.stream = stream
	mouse_intro_voice.volume_db = -3.0
	add_child(mouse_intro_voice)

func on_princess_intro_finished():
	await get_tree().create_timer(2.0,false).timeout
	if not opening and is_instance_valid(mouse_intro_voice) and not mouse_intro_started:
		mouse_intro_started = true
		mouse_intro_voice.play()

func setup_door_wind():
	var stream = AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(DoorWindSample.CLIP))
	if stream == null:
		return
	stream.loop = true
	door_wind = AudioStreamPlayer3D.new()
	door_wind.name = "DoorWind"
	door_wind.stream = stream
	door_wind.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	door_wind.volume_db = -80.0
	add_child(door_wind)
	door_wind.position = Vector3(0,1.5,DOOR_Z-0.2)
	door_wind.play()

func update_door_wind(dt: float):
	if not is_instance_valid(door_wind) or not door_wind.playing:
		return
	var distance = Vector2(princess.position.x,princess.position.z-DOOR_Z).length()
	var proximity = 1.0-smoothstep(1.2,9.0,distance)
	var opened = clampf(door.rotation.y/1.52,0.0,1.0)
	var target = proximity*lerpf(0.40,0.78,opened)
	door_wind_gain = lerpf(door_wind_gain,target,1.0-exp(-3.4*dt))
	door_wind.volume_db = linear_to_db(maxf(door_wind_gain,0.0001))

func _process(dt):
	update_door_wind(dt)
	candle_clock += dt
	var pulse = 0.5+0.5*sin(candle_clock*TAU/3.2)
	snowflake_material.emission_energy_multiplier=lerpf(0.75,2.25,pulse)
	snowflake_halo.albedo_color.a=lerpf(0.075,0.20,pulse)
	for i in candle_lights.size():
		var flutter = sin(candle_clock*12.1+i*2.3)*0.035 + sin(candle_clock*5.7+i*1.8)*0.045
		candle_lights[i].light_energy = 0.96 + flutter
	for i in flames.size():
		var flicker = sin(candle_clock*15.0+i*2.7)*0.065 + sin(candle_clock*9.7+i*0.9)*0.055
		flames[i].scale = Vector3(1.0-flicker*0.4,1.0+flicker,1.0-flicker*0.4)
	if opening:
		if player_ready and princess.walking:
			princess.check_foot_contacts()
		return
	if not player_ready:
		return
	var move = (stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var direction = Vector3(move.x,0,move.y).rotated(Vector3.UP,yaw)
	var previous = princess.position
	princess.position += direction*Princess.WALK_SPEED*dt
	princess.position.x = clampf(princess.position.x,-3.45,3.45)
	princess.position.z = clampf(princess.position.z,WALK_LIMIT,1.8)
	var target_xz = Vector2(princess.position.x,princess.position.z)
	for bounds in table_bounds:
		if bounds.has_point(target_xz):
			if not bounds.has_point(Vector2(previous.x,target_xz.y)):
				target_xz.x = previous.x
			elif not bounds.has_point(Vector2(target_xz.x,previous.z)):
				target_xz.y = previous.z
			else:
				target_xz = Vector2(previous.x,previous.z)
	princess.position.x = target_xz.x
	princess.position.z = target_xz.y
	guide_light.position = princess.position + Vector3(0,2.6,0.45)
	if direction.length_squared()>0.0025:
		princess.rotation.y=lerp_angle(princess.rotation.y,atan2(direction.x,direction.z),1.0-exp(-12.0*dt))
	princess.move_animation(princess.position.distance_to(previous)/maxf(dt,0.001))
	update_camera(dt)

func update_camera(dt: float):
	var target = princess.position+Vector3.UP*1.06
	camera_target = camera_target.lerp(target,1.0-exp(-10.0*dt)) if dt>0 else target
	var basis = Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
	camera.position = camera_target+basis.z*3.65
	camera.position.x = clampf(camera.position.x,-3.75,3.75)
	camera.position.z = minf(camera.position.z,5.35)
	camera.position.y = maxf(camera.position.y,1.25)
	camera.look_at(camera_target+Vector3.UP*0.26,Vector3.UP)

func open_door():
	if opening or not near_door():
		return
	opening=true
	stick=Vector2.ZERO
	left_touch=-1
	right_touch=-1
	hud.queue_redraw()
	princess.move_animation(0.0)
	princess.rotation.y=PI
	var t = create_tween().set_parallel(true)
	t.tween_property(door,"rotation:y",1.52,1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(doorway_light,"light_energy",5.0,1.2)
	for mesh in slit_glows:
		t.tween_property(mesh.material_override,"shader_parameter/strength",0.0,0.75)
	await t.finished
	princess.move_animation(Princess.WALK_SPEED)
	var step = create_tween().set_parallel(true)
	step.tween_property(princess,"position",Vector3(0,0,DOOR_Z-0.12),1.05)
	step.tween_property(fade,"color",Color(0.97,0.88,0.72,1),0.84).set_delay(0.21)
	await step.finished
	var transition = WinterTransition.new()
	transition.name = "WinterTransition"
	get_tree().root.add_child(transition)
	transition.run(self)

func recover_door(result: int):
	push_error("Winter scene could not be loaded: %s" % result)
	opening = false
	fade.color.a=0.0
	door.rotation.y=0.0
	doorway_light.light_energy=0.0
	for i in slit_glows.size():
		slit_glows[i].material_override.set_shader_parameter("strength",[0.88,0.82][i])
	princess.position=Vector3(0,0,WALK_LIMIT)

func old_wall() -> ShaderMaterial:
	var shader = Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 p;
varying vec3 n;
void vertex(){
	p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	n = MODEL_NORMAL_MATRIX * NORMAL;
}
float h(vec2 a){ return fract(sin(dot(a,vec2(127.1,311.7)))*43758.5453); }
float ns(vec2 a){
	vec2 i=floor(a),f=fract(a); f=f*f*(3.0-2.0*f);
	return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 q=vec2(abs(n.x)>0.5 ? p.z : p.x,p.y);
	vec2 v=vec2(q.x/0.96+mod(floor(q.y/0.46),2.0)*0.5,q.y/0.46);
	vec2 edge=min(fract(v),1.0-fract(v));
	float mortar=smoothstep(0.011,0.04,min(edge.x,edge.y)+(ns(q*15.0)-0.5)*0.022);
	float grain=ns(q*7.0)*0.6+ns(q*44.0)*0.4;
	ALBEDO=mix(vec3(0.058,0.048,0.043),vec3(0.15,0.13,0.112)*(0.63+0.28*h(floor(v))+0.42*grain),mortar);
	ROUGHNESS=0.92;
}
"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	return mat

func cylinder(parent: Node3D, pos: Vector3, top: float, bottom: float, height: float, mat: Material) -> MeshInstance3D:
	var shape = CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = 12
	var mesh = MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = pos
	return mesh

func oval(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var shape = SphereMesh.new()
	shape.radial_segments = 12
	shape.rings = 8
	var mesh = MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = pos
	mesh.scale = size
	return mesh

func build_table(pos: Vector3, side: float):
	var table = Node3D.new()
	add_child(table)
	table.position = pos
	var oak = material(Color("382519"),0.69)
	var carved = material(Color("543723"),0.72)
	var metal = material(Color("9e7440"),0.46,0.50)
	box(table,Vector3(1.12,0.11,2.20),Vector3(0,0.86,0),oak)
	box(table,Vector3(1.02,0.16,2.08),Vector3(0,0.74,0),carved)
	box(table,Vector3(1.13,0.035,2.22),Vector3(0,0.82,0),carved)
	for x in [-0.43,0.43]:
		for z in [-0.90,0.90]:
			cylinder(table,Vector3(x,0.36,z),0.065,0.09,0.70,oak)
			oval(table,Vector3(x,0.63,z),Vector3(0.17,0.20,0.17),carved)
			oval(table,Vector3(x,0.12,z),Vector3(0.19,0.13,0.19),carved)
	box(table,Vector3(0.09,0.08,1.85),Vector3(-0.40,0.21,0),oak)
	box(table,Vector3(0.09,0.08,1.85),Vector3(0.40,0.21,0),oak)
	table_bounds.append(Rect2(pos.x-0.80,pos.z-1.34,1.60,2.68))
	# Leather-bound volumes, visibly separate covers and aged pages.
	var colors = [Color("693c30"),Color("465044"),Color("49384c"),Color("6a4c30")]
	for i in 3:
		book(table,Vector3(-0.03,0.93+i*0.092,0.52),0.15*i-0.16,colors[i],0.34-i*0.025,0.47-i*0.02)
	book(table,Vector3(-side*0.29,0.93,-0.50),-0.32*side,colors[3],0.28,0.40)
	# A small folded parchment beside the books.
	var parchment = material(Color("ad986d"),0.91)
	var sheet = box(table,Vector3(0.28,0.012,0.38),Vector3(-side*0.29,0.93,0.04),parchment)
	sheet.rotation.y = side*0.33
	for i in 3:
		var ink = box(sheet,Vector3(0.18-i*0.018,0.002,0.006),Vector3(0,0.008,-0.10+i*0.045),oak)
		ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in [Vector3(side*0.31,0.92,-0.72),Vector3(side*0.28,0.92,-0.27),Vector3(side*0.36,0.92,0.22)]:
		var index = flames.size()%3
		candle(table,c,[0.23,0.36,0.18][index],metal)
	var light = lamp(pos+Vector3(0,1.42,0),Color("ffc17b"),0.96,5.0,true)
	candle_lights.append(light)

func book(parent: Node3D, pos: Vector3, angle: float, color: Color, w: float, d: float):
	var volume = Node3D.new()
	parent.add_child(volume)
	volume.position = pos
	volume.rotation.y = angle
	var leather = material(color,0.83)
	var paper = material(Color("a39475"),0.91)
	var edge = material(Color("806b4e"),0.85)
	var foil = material(Color("9a7746"),0.62,0.22)
	box(volume,Vector3(w-0.02,0.064,d-0.025),Vector3(0,0.035,0),paper)
	for y in [0.0,0.075]:
		box(volume,Vector3(w,0.014,d),Vector3(0,y,0),leather)
	box(volume,Vector3(0.032,0.085,d),Vector3(-w/2+0.012,0.039,0),leather)
	for i in 4:
		box(volume,Vector3(0.034,0.08,0.014),Vector3(-w/2+0.013,0.039,-d*0.36+i*d*0.24),foil)
	for i in 3:
		box(volume,Vector3(0.003,0.002,d-0.038),Vector3(w/2-0.006,0.02+0.013*i,0),edge)

func candle(parent: Node3D,pos: Vector3,height: float, metal: Material):
	var wax = material(Color("e0ca9d"),0.78)
	var dark_wick = material(Color("33271e"),0.92)
	cylinder(parent,pos+Vector3(0,0.014,0),0.083,0.094,0.028,metal)
	cylinder(parent,pos+Vector3(0,0.044,0),0.054,0.038,0.045,metal)
	cylinder(parent,pos+Vector3(0,height/2.0+0.064,0),0.036,0.045,height,wax)
	for i in 3:
		var a=i*2.4
		oval(parent,pos+Vector3(cos(a)*0.034,height+0.015-i*0.029,sin(a)*0.034),Vector3(0.023,0.10-i*0.02,0.023),wax)
	var tip=pos+Vector3(0,height+0.074,0)
	cylinder(parent,tip,0.004,0.004,0.027,dark_wick)
	var flame = Node3D.new()
	parent.add_child(flame)
	flame.position=tip+Vector3(0,0.044,0)
	var amber=material(Color("ffb33e"),0.5)
	amber.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	amber.emission_enabled=true
	amber.emission=Color("ff922a")
	amber.emission_energy_multiplier=2.0
	var core=material(Color("fff1b3"),0.5)
	core.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	core.emission_enabled=true
	core.emission=Color("ffcf72")
	core.emission_energy_multiplier=2.6
	oval(flame,Vector3(0,0.009,0),Vector3(0.042,0.12,0.040),amber)
	oval(flame,Vector3(0,-0.013,0),Vector3(0.028,0.071,0.027),core)
	var quad = QuadMesh.new()
	quad.size=Vector2(0.46,0.46)
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(0.5,0.5)
	tex.fill_to=Vector2(1,0.5)
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0,0.22,1])
	tex.gradient.colors=PackedColorArray([Color(1,0.66,0.22,0.42),Color(1,0.45,0.12,0.16),Color(1,0.4,0.1,0)])
	var halo=StandardMaterial3D.new()
	halo.albedo_texture=tex
	halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	halo.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var sprite=MeshInstance3D.new()
	sprite.mesh=quad
	sprite.material_override=halo
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.add_child(sprite)
	flames.append(flame)

func cobweb(origin: Vector3, side: float):
	# Fine geometric threads in the corners, with a little sag between anchors.
	var silk=material(Color("9d9a91"),0.94)
	var web=ImmediateMesh.new()
	web.surface_begin(Mesh.PRIMITIVE_LINES,silk)
	var spokes: Array[Vector3]=[]
	for i in 9:
		var angle=PI*0.5*float(i)/8.0
		var end=Vector3(-side*cos(angle)*0.55,-sin(angle)*0.66,(float(i)-4.0)*0.055)
		spokes.append(end)
		web.surface_add_vertex(Vector3.ZERO)
		web.surface_add_vertex(end)
	for ring in [0.23,0.43,0.65,0.86]:
		for i in 8:
			var a=spokes[i]*ring
			var b=spokes[i+1]*ring
			var m=(a+b)*0.5*0.94+Vector3(0,-0.012,0)
			web.surface_add_vertex(a)
			web.surface_add_vertex(m)
			web.surface_add_vertex(m)
			web.surface_add_vertex(b)
	web.surface_end()
	var node=MeshInstance3D.new()
	node.mesh=web
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position=origin

func add_slit_light(pos: Vector3, aim: Vector3, energy: float, reach: float, angle: float):
	var light=SpotLight3D.new()
	light.light_color=Color("fff0cc")
	light.light_energy=energy
	light.spot_range=reach
	light.spot_angle=angle
	light.spot_attenuation=1.5
	add_child(light)
	light.position=pos
	light.look_at(aim,Vector3.UP)

func add_slit_glow(y: float, size: Vector2, strength: float):
	# A soft rectangular bloom; works in the mobile renderer without post-processing.
	var shader=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 0.8;
void fragment() {
	vec2 d=abs(UV-vec2(0.5));
	float side=exp(-pow(max(0.0,d.x-0.27)*11.5,2.0));
	float thin=exp(-pow(d.y*18.0,2.0));
	float soft=exp(-pow(d.y*5.5,2.0));
	float edge=(1.0-smoothstep(0.40,0.5,d.x))*(1.0-smoothstep(0.39,0.5,d.y));
	ALBEDO=vec3(1.0,0.82,0.52);
	ALPHA=strength*side*edge*(thin*0.56+soft*0.30);
}
"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("strength",strength)
	var shape=QuadMesh.new()
	shape.size=size
	var mesh=MeshInstance3D.new()
	mesh.mesh=shape
	mesh.material_override=mat
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.position=Vector3(0,y,DOOR_Z+0.145)
	slit_glows.append(mesh)


func add_snowflake_halo(pos: Vector3):
	var tex=GradientTexture2D.new()
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(0.5,0.5)
	tex.fill_to=Vector2(1.0,0.5)
	tex.gradient=Gradient.new()
	tex.gradient.offsets=PackedFloat32Array([0.0,0.35,0.75,1.0])
	tex.gradient.colors=PackedColorArray([Color(1.0,0.75,0.32,0.65),Color(1.0,0.65,0.22,0.35),Color(1.0,0.5,0.15,0.04),Color(1.0,0.5,0.15,0.0)])
	snowflake_halo=StandardMaterial3D.new()
	snowflake_halo.albedo_texture=tex
	snowflake_halo.albedo_color=Color(1,1,1,0.12)
	snowflake_halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	snowflake_halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	snowflake_halo.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var quad=QuadMesh.new()
	quad.size=Vector2(0.91,0.91)
	var node=MeshInstance3D.new()
	node.mesh=quad
	node.material_override=snowflake_halo
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.add_child(node)
	node.position=pos

# Isolated real recordings, synchronized with the existing foot contact signal.
func setup_tile_steps():
	for variant in TileStepSamples.CLIPS.size():
		var player = AudioStreamPlayer.new()
		player.name = "TileStep%d" % variant
		player.stream = AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(TileStepSamples.CLIPS[variant]))
		player.volume_db = -11.5
		add_child(player)
		tile_players.append(player)

func play_tile_step(_center: Vector3,_forward: Vector3):
	if tile_players.is_empty():
		return
	var player = tile_players[tile_step_index % tile_players.size()]
	player.pitch_scale = [1.0,0.99,1.015,0.995,1.01][tile_step_index % 5]
	player.play()
	tile_step_index += 1
