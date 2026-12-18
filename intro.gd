extends Node3D

const DOOR_Z = -7.0
const OPEN_DISTANCE = 1.65
const WALK_LIMIT = DOOR_Z + 0.52
const Princess = preload("res://princess.gd")

var princess = Princess.new()
var camera = Camera3D.new()
var door = Node3D.new()
var doorway_light: OmniLight3D
var hud = Control.new()
var fade = ColorRect.new()
var open_button = Button.new()
var player_ready = false
var opening = false
var stick = Vector2.ZERO
var stick_origin = Vector2.ZERO
var left_touch = -1
var right_touch = -1
var yaw = 0.0
var pitch = -0.12
var camera_target = Vector3(0,1.15,0)

func _ready():
	var world = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("11151d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8d9ab8")
	env.ambient_light_energy = 0.26
	world.environment = env
	add_child(world)
	build_room()
	princess.name = "Princess"
	princess.rotation.y = PI
	add_child(princess)
	player_ready = princess.build()
	if is_instance_valid(princess.breath):
		princess.breath.hide()
	camera.fov = 66.0
	camera.near = 0.06
	add_child(camera)
	camera.make_current()
	update_camera(0.0)
	build_hud()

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
	float grout = smoothstep(0.008,0.025,min(edge.x,edge.y));
	float m = noise2(q*5.0)*0.55+noise2(q*23.0)*0.3+noise2(q*78.0)*0.15;
	float grain = hash(floor(tile));
	ALBEDO = mix(vec3(0.055,0.050,0.047),vec3(0.21,0.19,0.18)*(0.75+0.3*grain+0.26*m),grout);
	ROUGHNESS = mix(0.87,0.58,grout);
	float distance_z = max(p.z+7.0,0.0);
	float width = 0.7+distance_z*0.35;
	float warmth = exp(-pow(p.x/width,2.0)*2.1)*exp(-distance_z*0.83);
	EMISSION = vec3(0.32,0.13,0.025)*warmth*(0.7+0.3*m);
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
	var wall = material(Color("3e3a39"),0.91)
	var trim = material(Color("50473e"),0.77)
	var dark = material(Color("28242a"),0.9)
	var brass = material(Color("b28b52"),0.35,0.62)
	var timber = wood()
	var glow = material(Color("ffe5a4"),0.6)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.emission_enabled = true
	glow.emission = Color("ffc16a")
	glow.emission_energy_multiplier = 2.5
	box(self,Vector3(8.4,0.16,13.4),Vector3(0,-0.08,-0.8),stone())
	box(self,Vector3(8.5,0.22,13.4),Vector3(0,4.7,-0.8),dark)
	for side in [-1.0,1.0]:
		box(self,Vector3(0.3,4.7,13.2),Vector3(side*4.2,2.35,-0.8),wall)
		box(self,Vector3(3.3,4.7,0.34),Vector3(side*2.49,2.35,DOOR_Z-0.14),wall)
		box(self,Vector3(0.12,0.24,13.0),Vector3(side*3.99,0.12,-0.8),trim)
		for z in [-5.7,-1.8,2.1,5.3]:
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
	box(self,Vector3(1.44,0.035,0.22),Vector3(0,0.025,DOOR_Z),glow)

	add_child(door)
	door.position = Vector3(-0.73,0.055,DOOR_Z+0.05)
	box(door,Vector3(1.43,2.72,0.12),Vector3(0.715,1.36,0),timber)
	var moulding = material(Color("654124"),0.59)
	for y in [0.61,1.83]:
		var h = 0.94 if y<1.0 else 1.28
		for side in [-1.0,1.0]:
			box(door,Vector3(0.055,h,0.035),Vector3(0.715+side*0.54,y,0.078),moulding)
			box(door,Vector3(1.13,0.055,0.035),Vector3(0.715,y+side*h/2.0,0.078),moulding)
	box(door,Vector3(0.07,0.28,0.045),Vector3(1.26,1.01,0.10),brass)
	box(door,Vector3(0.18,0.045,0.08),Vector3(1.19,1.05,0.14),brass)
	# Engraved snowflake, restrained gold detail in the upper panel.
	for i in 6:
		var a = i*TAU/6.0
		var spoke = box(door,Vector3(0.018,0.31,0.008),Vector3(0.715,1.92,0.067)+Vector3(sin(a),cos(a),0)*0.145,brass)
		spoke.rotation.z = -a
		for side in [-1.0,1.0]:
			var theta = a+side*0.82
			var tip = Vector3(0.715,1.92,0.067)+Vector3(sin(a),cos(a),0)*0.25
			var branch = box(door,Vector3(0.012,0.11,0.008),tip-Vector3(sin(theta),cos(theta),0)*0.05,brass)
			branch.rotation.z=-theta

	doorway_light = lamp(Vector3(0,0.35,DOOR_Z+0.25),Color("ffbf75"),1.6,4.5)
	lamp(Vector3(0,2.85,DOOR_Z+1.8),Color("d9b58f"),0.54,5.1,true)
	lamp(Vector3(-1.5,3.4,1.0),Color("a3b5da"),0.72,8.5,true)
	lamp(Vector3(2.8,2.7,-3.0),Color("8997b9"),0.32,5.0)

func build_hud():
	var layer = CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(draw_pad)
	hud.add_child(open_button)
	open_button.text = "Открыть дверь"
	open_button.add_theme_font_size_override("font_size",25)
	open_button.add_theme_color_override("font_color",Color("f6dba2"))
	var panel = StyleBoxFlat.new()
	panel.bg_color = Color(0.07,0.06,0.08,0.83)
	panel.border_color = Color("b89958")
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(12)
	open_button.add_theme_stylebox_override("normal",panel)
	open_button.add_theme_stylebox_override("hover",panel)
	open_button.add_theme_stylebox_override("pressed",panel)
	open_button.focus_mode = Control.FOCUS_NONE
	open_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	open_button.offset_left = -116
	open_button.offset_right = 116
	open_button.offset_top = -108
	open_button.offset_bottom = -48
	open_button.hide()
	open_button.pressed.connect(open_door)
	hud.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0,0,0,1)
	create_tween().tween_property(fade,"color:a",0.0,1.25)

func draw_pad():
	if opening:
		return
	var p = stick_origin if left_touch>=0 else Vector2(165,hud.size.y-145)
	hud.draw_circle(p,82,Color(0.04,0.06,0.09,0.35))
	hud.draw_arc(p,80,0,TAU,64,Color("dcc59b"),2,true)
	hud.draw_circle(p+stick*62,30,Color(1,0.94,0.83,0.82))

func near_door() -> bool:
	return princess.position.distance_to(Vector3(0,0,DOOR_Z)) < OPEN_DISTANCE

func _input(e):
	if opening or not is_instance_valid(open_button):
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E and near_door():
		open_door()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if near_door() and (open_button.get_global_rect().has_point(e.position) or touches_door(e.position)):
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
		if e.pressed and near_door() and touches_door(e.position):
			open_door()
			get_viewport().set_input_as_handled()

func touches_door(screen: Vector2) -> bool:
	var center = Vector3(0,1.38,DOOR_Z)
	if camera.is_position_behind(center):
		return false
	var p = camera.unproject_position(center)
	var q = camera.unproject_position(center+Vector3(0.8,1.35,0))
	var extent = (q-p).abs()+Vector2(24,24)
	return Rect2(p-extent,extent*2).has_point(screen)

func _process(dt):
	if opening or not player_ready:
		return
	var move = (stick+Input.get_vector("ui_left","ui_right","ui_up","ui_down")).limit_length()
	var direction = Vector3(move.x,0,move.y).rotated(Vector3.UP,yaw)
	var previous = princess.position
	princess.position += direction*Princess.WALK_SPEED*dt
	princess.position.x = clampf(princess.position.x,-3.45,3.45)
	princess.position.z = clampf(princess.position.z,WALK_LIMIT,1.8)
	if direction.length_squared()>0.0025:
		princess.rotation.y=lerp_angle(princess.rotation.y,atan2(direction.x,direction.z),1.0-exp(-12.0*dt))
	princess.move_animation(princess.position.distance_to(previous)/maxf(dt,0.001))
	update_camera(dt)
	open_button.visible = near_door()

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
	open_button.hide()
	hud.queue_redraw()
	princess.move_animation(0.0)
	princess.rotation.y=PI
	var t = create_tween().set_parallel(true)
	t.tween_property(door,"rotation:y",1.52,1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(doorway_light,"light_energy",5.0,1.2)
	await t.finished
	princess.move_animation(Princess.WALK_SPEED)
	var step = create_tween().set_parallel(true)
	step.tween_property(princess,"position",Vector3(0,0,DOOR_Z-0.12),1.05)
	step.tween_property(fade,"color",Color(0.97,0.88,0.72,1),0.84).set_delay(0.21)
	await step.finished
	var result = get_tree().change_scene_to_file("res://Winter.tscn")
	if result != OK:
		push_error("Winter scene could not be loaded: %s" % result)
		opening = false
		fade.color.a=0.0
		door.rotation.y=0.0
		doorway_light.light_energy=1.6
		princess.position=Vector3(0,0,WALK_LIMIT)
