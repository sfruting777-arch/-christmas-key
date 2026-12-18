extends "res://frozen_falls.gd"

const KeyThanksSample = preload("res://princess_key_thanks_sample.gd")
var key_thanks_voice: AudioStreamPlayer
var key_thanks_in := -1.0

enum Phase { FOREST, WHITEOUT, REVEAL, SHORE, RETURN, PASSAGE }
var phase = Phase.FOREST
var entered = false
var locked = false
var recovered = false
var forest_nodes = []
var world
var resources: Array
var veil: ColorRect
var clock = 0.0
var wide: Transform3D
var follow: Transform3D
var rest_fov: float
var mouse
var marker
var key
var origin: Vector3
var hero_yaw: float
var key_light: OmniLight3D
var rush: AudioStreamPlayer3D
var pickup_from: Transform3D
var return_shot: Transform3D
var hand_bone: int
var passage
var reveal_low: Transform3D
var reveal_high: Transform3D
var penguin
var bear_den
var bullfinch
var travel_door: Button
var visited_shore := false
var forest_visibility := {}
var forest_processing := {}
var forest_audio_paused := {}
var shore_nodes: Array[Node] = []
var forest_obstacles: Array[Vector3] = []
var forest_features: Array[Vector3] = []
var shore_obstacles: Array[Vector3] = []
var shore_features: Array[Vector3] = []
var forest_environment: Environment
var shore_environment: Environment
var forest_sun_rotation: Vector3
var shore_sun_rotation: Vector3
var forest_sun_energy := 1.0
var shore_sun_energy := 1.0

func setup(w,firs: Array,trunk: Mesh,snow: ShaderMaterial):
	world = w
	setup_key_thanks_voice()
	resources = [firs,trunk,snow]
	veil = ColorRect.new()
	veil.color = Color("c7deef")
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.hide()
	world.hud.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	travel_door = preload("res://travel_door.gd").new()
	travel_door.name = "ReturnDoor"
	world.hud.add_child(travel_door)
	travel_door.hide()
	travel_door.pressed.connect(switch_location)

func lock_controls():
	clock = 0.0
	locked = true
	world.left = -1
	world.right = -1
	world.stick = Vector2.ZERO
	world.princess.move_animation(0)
	world.hud.queue_redraw()

func begin():
	if phase != Phase.FOREST:
		return
	lock_controls()
	phase = Phase.PASSAGE
	passage = preload("res://forest_passage.gd").new()
	passage.name = "ForestPassage"
	world.add_child(passage)
	passage.setup(world,resources[0],resources[1],resources[2])
	veil.color = Color("132b38")
	veil.modulate.a = 0
	veil.show()

func arrive():
	# The key is already attached to the mouse. Retire only the old scenery,
	# keeping both actors, their skeletons, the sky and the touch controller.
	if passage:
		passage.cleanup()
		passage.queue_free()
		passage = null
	# Keep the first location so the player can travel back without restarting.
	forest_obstacles.assign(world.player_obstacles)
	forest_features.assign(world.feature_obstacles)
	forest_environment = world.cam.environment.duplicate(true)
	forest_sun_rotation = world.sun.rotation_degrees
	forest_sun_energy = world.sun.light_energy
	for prop in forest_nodes:
		forest_processing[prop] = prop.process_mode
		var sounds: Array[Node] = [prop]
		sounds.append_array(prop.find_children("*", "AudioStreamPlayer", true, false))
		sounds.append_array(prop.find_children("*", "AudioStreamPlayer3D", true, false))
		for audio in sounds:
			if audio is AudioStreamPlayer or audio is AudioStreamPlayer3D:
				forest_audio_paused[audio] = audio.stream_paused
				audio.stream_paused = true
		if prop is Node3D:
			forest_visibility[prop] = prop.visible
			prop.hide()
		prop.process_mode = Node.PROCESS_MODE_DISABLED
	var old_world_children: Array = world.get_children()
	world.encounter.tracks.hide()
	world.princess_tracks.advance(5.0)
	entered = true
	build(resources[0],resources[1],resources[2])
	penguin = preload("res://penguin.gd").new()
	add_child(penguin)
	if not penguin.setup():
		penguin.queue_free()
		penguin = null
	bear_den = preload("res://bear_den.gd").new()
	add_child(bear_den)
	bear_den.setup(self)
	bullfinch = preload("res://bullfinch.gd").new()
	add_child(bullfinch)
	if not bullfinch.setup(bear_den,world.princess):
		bullfinch.queue_free()
		bullfinch = null
	world.feature_obstacles.clear()
	# Keep the princess outside the den and its entrance, including the bear
	# when it emerges. The swept movement also handles fast frames.
	var den_center = bear_den.collision_center()
	world.feature_obstacles.append(Vector3(den_center.x,bear_den.PLAYER_CLEARANCE,den_center.z))
	glade.name = "ChristmasGlade"
	add_child(glade)
	glade.setup(self,world,resources[0],resources[1])
	resources.clear()
	world.player_obstacles = trunks
	var berries = preload("res://woodland.gd").new()
	for p in [Vector2(-4.92,9.31),Vector2(3.64,8.49),Vector2(4.22,8.66),
			Vector2(8.8,5.05),Vector2(-8.54,4.34),Vector2(-5.48,13.16),Vector2(3.24,13.83)]:
		berries.rowan(world.point(p.x,p.y))
	berries.commit_to(world)
	for child in world.get_children():
		if child not in old_world_children:
			shore_nodes.append(child)
	visited_shore = true
	world.sun.rotation_degrees = Vector3(-32,-85,0)
	world.cam.environment.fog_depth_begin = 12.0
	world.cam.environment.fog_depth_end = 53.0
	world.cam.environment.fog_light_color = Color("a9bfdc")
	world.princess.position = world.point(-1.45,14.6)
	world.princess.show()
	world.orbit_yaw = -.065
	world.orbit_pitch = -.245
	world.princess.rotation.y = PI+world.orbit_yaw
	mouse = world.encounter.mouse
	mouse.show()
	mouse.position = world.point(-3.38,8.87)
	mouse.set_running(false)
	mouse.rotation.y = PI-.48
	mouse.look_back(.9)
	world.feature_obstacles.append(Vector3(mouse.position.x,.48,mouse.position.z))
	key = world.encounter.key
	marker = world.encounter.button
	marker.pressed.disconnect(world.encounter.begin)
	marker.pressed.connect(return_key)
	rest_fov = world.cam.fov
	world.update_princess_camera(0.)
	follow = world.cam.transform
	var eye = Vector3(-2.9,2.57,10.7)
	var ground_eye = Vector3(-2.9,1.08,10.7)
	reveal_low = Transform3D(Basis.IDENTITY,ground_eye).looking_at(ground_eye+Vector3(.05,-.82,-.62))
	reveal_high = Transform3D(Basis.IDENTITY,eye).looking_at(Vector3(1.14,8.35,-5.7))
	wide = Transform3D(Basis.IDENTITY,eye).looking_at(Vector3(1.14,5.34,-5.7))
	world.cam.transform = reveal_low
	world.cam.fov = 58.0
	rush = AudioStreamPlayer3D.new()
	rush.position = IMPACT+Vector3.UP*1.5
	rush.unit_size = 13.
	rush.max_distance = 46.
	rush.volume_db = -48.
	rush.stream = water_sound()
	add_child(rush)
	rush.play()
	phase = Phase.REVEAL
	clock = 0.0

func advance(dt: float):
	clock += dt
	world.princess.update_breath(dt)
	match phase:
		Phase.PASSAGE:
			passage.advance(dt)
			veil.modulate.a = smoothstep(6.95,7.8,clock)
			if clock>=7.8:
				arrive()
		Phase.WHITEOUT:
			veil.modulate.a = smoothstep(0.,.55,clock)
			if clock>.63:
				arrive()
		Phase.REVEAL:
			veil.modulate.a = 1.-smoothstep(0.,.86,clock)
			rush.volume_db = lerpf(-48.,-13.,smoothstep(0.,1.56,clock))
			lake.set_shader_parameter("freeze",smoothstep(.36,4.1,clock))
			# Discover the waterfall from the frozen shore up to the summit.
			var rise = smoothstep(1.0,6.7,clock)
			if penguin != null and clock>=6.9:
				penguin.begin()
			var shot = reveal_low.interpolate_with(reveal_high,rise)
			if penguin != null and clock>=6.9:
				var target = penguin.position + Vector3.UP*.20
				var action = Transform3D(Basis.IDENTITY,reveal_high.origin).looking_at(target,Vector3.UP)
				shot = shot.interpolate_with(action,smoothstep(6.9,7.5,clock))
			var return_t = smoothstep(10.0,11.8,clock)
			world.cam.transform = shot.interpolate_with(follow,return_t)
			world.cam.fov = lerpf(58.,rest_fov,return_t)
			if return_t>=1.0:
				veil.hide()
				unlock()
		Phase.RETURN:
			retrieve()

func unlock():
	phase = Phase.SHORE
	locked = false
	clock = 0.
	world.hud.queue_redraw()

func near_mouse(dt: float):
	if recovered:
		return
	clock += dt
	mouse.look_back(.79+.15*sin(1.8*clock))
	var anchor = mouse.position+Vector3.UP*.62
	if mouse.position.distance_to(world.princess.position)>1.85 or world.cam.is_position_behind(anchor):
		marker.hide()
		return
	var pixel = world.cam.unproject_position(anchor)
	var bounds = Rect2(Vector2.ZERO,world.hud.size).grow(-marker.size.x*.46)
	marker.visible = bounds.has_point(pixel)
	if marker.visible:
		marker.position = pixel-marker.size*.5
		marker.pulse(dt)

func return_key():
	if locked or recovered or not marker.visible:
		return
	lock_controls()
	phase = Phase.RETURN
	marker.hide()
	hero_yaw = world.princess.rotation.y
	# A tap can interrupt a step. End at the settled follow position instead
	# of restoring the trailing camera and letting it slide after the shot.
	pickup_from = world.cam.transform
	# Finish the existing pickup shot looking through the parted boughs.
	# The free orbit remains entirely player-controlled after this shot.
	world.orbit_yaw = glade.approach_yaw(world.princess.position)
	world.orbit_pitch = -.31
	world.update_princess_camera(0.)
	follow = world.cam.transform
	world.cam.transform = pickup_from
	# Look across the gap so that the princess does not mask the key. Pick
	# the unobstructed side closest to the current orbit, even in portrait.
	var hero = world.princess
	hand_bone = hero.skeleton.find_bone("mixamorig_RightHand")
	var center = hero.position.lerp(mouse.position,.47)+Vector3.UP*.87
	var across = (mouse.position-hero.position).cross(Vector3.UP).normalized()
	if across.dot(follow.origin-center)<0.:
		across = -across
	for side in [1.,-1.]:
		var eye = center+across*side*2.78+Vector3.UP*.57
		var clear = true
		for tree in trunks:
			var trunk = Vector2(tree.x,tree.z)
			var closest = Geometry2D.get_closest_point_to_segment(trunk,Vector2(eye.x,eye.z),Vector2(center.x,center.z))
			if closest.distance_to(trunk)<.85:
				clear = false
				break
		return_shot = Transform3D(Basis.IDENTITY,eye).looking_at(center)
		if clear:
			break
	hero.play_reach()
	key.reparent(self,true)
	origin = key.position
	mouse.strapped = false
	mouse.carried_key = null
	mouse.harness.hide()
	key_light = OmniLight3D.new()
	key_light.light_color = Color("ffb340")
	key_light.omni_range = 1.24
	key_light.light_energy = 0.
	add_child(key_light)

func retrieve():
	var hero = world.princess
	var delta = mouse.position-hero.position
	hero.rotation.y = lerp_angle(hero_yaw,atan2(delta.x,delta.z),smoothstep(0.,.65,clock))
	var approach = pickup_from.interpolate_with(return_shot,smoothstep(0.,.79,clock))
	world.cam.transform = approach.interpolate_with(follow,smoothstep(2.47,3.42,clock))
	var t = smoothstep(.45,2.25,clock)
	var sk: Skeleton3D = hero.skeleton
	if recovered:
		if clock>=3.42:
			unlock()
		return
	var hand = sk.get_bone_global_pose(hand_bone)
	var end = sk.to_global(hand.origin)+hero.basis.z*.06-Vector3.UP*.075
	key.position = origin.lerp(end,t)+Vector3.UP*.56*sin(t*PI)
	key.rotation.y = -.48+t*TAU+1.17*sin(t*PI)
	key_light.position = key.position
	key_light.light_energy = 1.6*smoothstep(0.,.54,clock)*(1.-smoothstep(2.25,2.92,clock))
	# The same emblem is collected once. Keep it with the princess for the
	# next clearing, without leaving a second copy on the harness.
	key.scale = mouse.sling_scale*maxf(.001,1.-smoothstep(2.28,2.83,clock))
	if clock>=2.83:
		key.hide()
		key.scale = mouse.sling_scale
		key.reparent(hero,false)
		key.position = Vector3.ZERO
		key_light.queue_free()
		recovered = true
		hero.finish_reach()
		# The key is now owned by the princess; start the real-time delay here.
		key_thanks_in = 1.5

func water_sound() -> AudioStreamWAV:
	# Blend overlapping tails of the filtered noise to avoid a click at the loop point.
	var source = RandomNumberGenerator.new()
	source.seed = 6207
	var rate = 22050
	var count = 4*rate
	var data = PackedByteArray()
	data.resize(count*2)
	var overlap = 1102
	var low = 0.
	var mid = 0.
	for i in count+overlap:
		var t = TAU*i/count
		var sample = source.randf_range(-1.,1.)
		low = lerpf(low,sample,.043)
		mid = lerpf(mid,sample,.25)
		var roll = .76+.065*sin(t)+.028*sin(3.*t)
		var value = (1.39*low+.31*mid+.082*sample)*roll
		var frame = (i%count)*2
		if i>=count:
			value = lerpf(value,data.decode_s16(frame)/32767.,smoothstep(0.,float(overlap),float(i-count)))
		data.encode_s16(frame,int(clampf(value,-1.,1.)*32767.))
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = data
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = count
	return clip

func update_travel_door():
	if not visited_shore or locked or (entered and world.gift_controls_locked()):
		travel_door.hide()
		return
	var anchor: Vector3
	if entered:
		anchor = world.point(-1.45, 16.6) + Vector3.UP * 2.25
	else:
		anchor = world.point(world.path_x(-42.0), -42.0) + Vector3.UP * 1.05
	var hero: Vector3 = world.princess.global_position
	if Vector2(hero.x - anchor.x, hero.z - anchor.z).length() > 6.0 or world.cam.is_position_behind(anchor):
		travel_door.hide()
		return
	# Only show the exit when the camera looks towards it from the player.
	# The projected point must not appear over the waterfall in the reverse view.
	var to_exit := Vector2(anchor.x - hero.x, anchor.z - hero.z)
	var forward := Vector2(-world.cam.global_basis.z.x, -world.cam.global_basis.z.z)
	if to_exit.length_squared() < 0.01 or forward.length_squared() < 0.01 or forward.normalized().dot(to_exit.normalized()) < 0.55:
		travel_door.hide()
		return
	var screen: Vector2 = world.cam.unproject_position(anchor)
	travel_door.visible = Rect2(Vector2.ZERO, world.hud.size).grow(-travel_door.size.x * 0.45).has_point(screen)
	if travel_door.visible:
		travel_door.position = screen - travel_door.size * 0.5

func door_captures(p: Vector2) -> bool:
	return travel_door != null and travel_door.visible and travel_door.get_global_rect().has_point(p)

func reset_shore_story():
	reset_key_thanks()
	# Recreate the key handoff and treasure sequence for the next visit.
	recovered = false
	clock = 0.0
	marker.hide()
	mouse.set_running(false)
	mouse.position = world.point(-3.38, 8.87)
	mouse.rotation.y = PI - 0.48
	mouse.strapped = true
	mouse.carried_key = key
	mouse.harness.show()
	key.reparent(mouse.back_mount, false)
	key.position = mouse.KEY_HANG
	key.rotation = Vector3(0, PI, 0)
	key.scale = mouse.sling_scale
	key.show()
	mouse.update_harness(0.0)
	mouse.look_back(0.9)
	mouse.show()
	glade.elapsed = 0.0
	glade.opened = false
	glade.fox_in_glade = false
	if glade.arctic_fox != null:
		glade.arctic_fox.hide_away()
	glade.daylight_blend = -1.0
	glade.evening_blend = -1.0
	var env: Environment = world.cam.environment
	env.sky.sky_material.set_shader_parameter("evening", 0.0)
	env.ambient_light_color = Color("9ebae6")
	env.ambient_light_energy = 0.56
	env.fog_depth_begin = 12.0
	env.fog_light_color = Color("a9bfdc")
	world.sun.light_energy = 1.12
	for gate in glade.gates:
		gate.rotation = Vector3.ZERO
	glade.glade_music.stop()
	glade.glade_music.stream_paused = false
	glade.glade_music.gain = 0.0
	if glade.chest != null:
		var chest = glade.chest
		chest.opened = false
		chest.opening = false
		chest.age = 0.0
		chest.photo_seen = false
		chest.lid.rotation.x = 0.0
		chest.photo.hide()
		chest.photo_view.hide()
		chest.marker.hide()
		chest.marker.tooltip_text = "Открыть сундук"
		chest.replay_button.hide()
		if chest.finale != null:
			chest.finale.active = false
			chest.finale.complete = false
			chest.finale.age = 0.0
			chest.finale.sound.stop()
			chest.finale.jar.hide()
			chest.finale.hands.hide()
			chest.finale.fireworks.hide()
			chest.finale.flash_light.light_energy = 0.0
			chest.finale.canvas.queue_redraw()
	world.princess.show()

func switch_location():
	if not visited_shore or locked:
		return
	lock_controls()
	travel_door.hide()
	world.princess_tracks.advance(5.0)
	if entered:
		reset_key_thanks()
		shore_obstacles.assign(world.player_obstacles)
		shore_features.assign(world.feature_obstacles)
		shore_environment = world.cam.environment.duplicate(true)
		shore_sun_rotation = world.sun.rotation_degrees
		shore_sun_energy = world.sun.light_energy
		hide()
		for node in shore_nodes:
			if node is Node3D:
				node.hide()
			node.process_mode = Node.PROCESS_MODE_DISABLED
		if rush != null:
			rush.stream_paused = true
		glade.glade_music.stream_paused = true
		if glade.chest != null:
			glade.chest.marker.hide()
			glade.chest.replay_button.hide()
		world.encounter.mouse.hide()
		entered = false
		phase = Phase.FOREST
		for node in forest_nodes:
			node.process_mode = forest_processing.get(node, Node.PROCESS_MODE_INHERIT)
			if node is Node3D:
				node.visible = forest_visibility.get(node, true)
		for audio in forest_audio_paused:
			if is_instance_valid(audio):
				audio.stream_paused = forest_audio_paused[audio]
		world.player_obstacles.assign(forest_obstacles)
		world.feature_obstacles.assign(forest_features)
		world.cam.environment = forest_environment
		world.sun.rotation_degrees = forest_sun_rotation
		world.sun.light_energy = forest_sun_energy
		world.princess.position = world.point(world.path_x(-39.0), -39.0)
		world.orbit_yaw = PI
	else:
		for node in forest_nodes:
			if node is Node3D:
				node.hide()
			node.process_mode = Node.PROCESS_MODE_DISABLED
		for audio in forest_audio_paused:
			if is_instance_valid(audio):
				audio.stream_paused = true
		entered = true
		phase = Phase.SHORE
		show()
		for node in shore_nodes:
			if node is Node3D:
				node.show()
			node.process_mode = Node.PROCESS_MODE_INHERIT
		world.player_obstacles.assign(shore_obstacles)
		world.feature_obstacles.assign(shore_features)
		world.cam.environment = shore_environment
		world.sun.rotation_degrees = shore_sun_rotation
		world.sun.light_energy = shore_sun_energy
		if rush != null:
			rush.stream_paused = false
		reset_shore_story()
		world.princess.position = world.point(-1.45, 14.6)
		world.orbit_yaw = -0.065
	world.orbit_pitch = -0.245
	world.princess.rotation.y = PI + world.orbit_yaw
	world.update_princess_camera(0.0)
	locked = false
	world.hud.queue_redraw()

func advance_life(dt: float):
	advance_key_thanks(dt)
	# The waterfall stays audible on its side of the trail and fades out
	# across its existing midpoint farther along the path.
	if phase == Phase.SHORE and rush != null and not locked:
		var mix: float = glade.waterfall_transition(world.princess.global_position.x) if recovered and glade.opened else 0.0
		var target_db: float = -13.0 + linear_to_db(maxf(1.0 - mix, 0.0001))
		rush.volume_db = move_toward(rush.volume_db, target_db, 32.0 * dt)
	if recovered and not locked:
		glade.advance(dt,world.princess.position)
	if bullfinch != null:
		bullfinch.advance(dt)
	if bear_den != null:
		bear_den.advance(dt)
	if penguin != null:
		penguin.advance(dt)

func setup_key_thanks_voice():
	var clip := AudioStreamOggVorbis.load_from_buffer(Marshalls.base64_to_raw(KeyThanksSample.CLIP))
	if clip != null:
		key_thanks_voice = AudioStreamPlayer.new()
		key_thanks_voice.name = "PrincessKeyThanks"
		key_thanks_voice.stream = clip
		key_thanks_voice.volume_db = -1.0
		add_child(key_thanks_voice)

func advance_key_thanks(dt: float):
	if key_thanks_in < 0.0:
		return
	key_thanks_in -= dt
	if key_thanks_in <= 0.0:
		key_thanks_in = -1.0
		if entered and recovered and is_instance_valid(key_thanks_voice):
			key_thanks_voice.play()

func reset_key_thanks():
	key_thanks_in = -1.0
	if is_instance_valid(key_thanks_voice):
		key_thanks_voice.stop()
