extends Node3D

const HOLD_TIME := 4.0
const LIFT_TIME := 1.15
const FLIGHT_TIME := 1.55
const SHOW_TIME := 12.1
const RETURN_TIME := 0.85
const HELD_SCALE := 0.23
const COLORS := [Color("#ffce62"), Color("#ff6881"), Color("#84dfff"), Color("#c793ff"), Color("#fff4c7")]

var world
var jar: Node3D
var hands: Node3D
var palms: Array[Node3D] = []
var canvas: Control
var sound: AudioStreamPlayer
var age := 0.0
var camera_start: Transform3D
var camera_close: Transform3D
var camera_sky: Transform3D
var launch_start: Vector3
var launch_end: Vector3
var chest_slot: Vector3
var sideways: Vector3
var high: Vector3
var burst_specs: Array[Vector4] = []
var sparks: Array[Vector3] = []
var next_burst := 0
const RAYS := 112
const TRAIL_POINTS := 14
const BURST_LIFE := 3.5
const SPARK_COUNT := 9 * RAYS * TRAIL_POINTS
var fireworks: MultiMeshInstance3D
var sparks_multimesh: MultiMesh
var firework_data: Array[Vector3] = []
var burst_visible := [false, false, false, false, false, false, false, false, false]
var custom_firework_sound := false
var flash_light: OmniLight3D
var active := false
var complete := false

func model_from_file(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_buffer(FileAccess.get_file_as_bytes(path), "", state) != OK:
		return null
	return document.generate_scene(state, 30, false, false)

func setup(w, slot: Vector3) -> bool:
	world = w
	chest_slot = slot
	jar = model_from_file("res://caviar_gift.glb")
	hands = model_from_file("res://princess_hands.glb")
	if jar == null or hands == null:
		if jar != null:
			jar.free()
		if hands != null:
			hands.free()
		return false
	add_child(jar)
	jar.top_level = true
	jar.global_position = chest_slot
	jar.scale = Vector3.ONE * HELD_SCALE
	jar.hide()
	add_child(hands)
	hands.top_level = true
	hands.hide()
	for hand_name in ["LeftHand", "RightHand"]:
		var palm := hands.find_child(hand_name, true, false) as MeshInstance3D
		if palm != null:
			palm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			palms.append(palm)
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.hud.add_child(canvas)
	canvas.draw.connect(draw_sparks)
	create_fireworks()
	sound = AudioStreamPlayer.new()
	var recording_path := "res://fireworks_clean_v2.mp3"
	if ResourceLoader.exists(recording_path):
		sound.stream = load(recording_path)
	elif FileAccess.file_exists(recording_path):
		sound.stream = AudioStreamMP3.load_from_file(recording_path)
	custom_firework_sound = sound.stream != null
	if not custom_firework_sound:
		sound.stream = firework_sound()
	sound.volume_db = -12.0
	sound.max_polyphony = 3
	add_child(sound)
	return true

func start():
	age = 0.0
	next_burst = 0
	complete = false
	sound.stop()
	sound.pitch_scale = 1.0
	burst_visible.fill(false)
	for i in SPARK_COUNT:
		sparks_multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	camera_start = world.cam.global_transform
	var player: Vector3 = world.princess.global_position
	# Take the same angle as the player's approach, with enough room at the rim.
	var away := Vector3(player.x - chest_slot.x, 0, player.z - chest_slot.z)
	if away.length() < 0.10:
		away = Vector3.RIGHT
	var eye := Vector3(chest_slot.x, player.y + 1.68, chest_slot.z) + away.normalized() * clampf(away.length(), 0.92, 1.55)
	camera_close = Transform3D(Basis.IDENTITY, eye).looking_at(chest_slot, Vector3.UP)
	var forward := -camera_close.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	launch_end = eye + forward * 5.5 + Vector3.UP * 19.0
	camera_sky = Transform3D(Basis.IDENTITY, eye).looking_at(launch_end, Vector3.UP)
	sideways = camera_sky.basis.x
	high = camera_sky.basis.y
	burst_specs.assign([
		Vector4(0.0, 0.0, 2.5, 5.0),
		Vector4(0.85, -3.6, 1.5, 2.65),
		Vector4(1.55, 3.6, 2.0, 2.65),
		Vector4(2.65, 0.1, 2.7, 5.2),
		Vector4(3.75, -3.1, 2.0, 3.1),
		Vector4(4.80, 3.0, 2.0, 3.1),
		Vector4(6.05, 0.0, 2.6, 5.3),
		Vector4(7.1, -1.9, 2.6, 4.3),
		Vector4(8.1, 1.8, 2.6, 4.7),
	])
	var rng := RandomNumberGenerator.new()
	rng.seed = 28731
	firework_data.clear()
	for burst_index in burst_specs.size():
		for ray in RAYS:
			# Spherical launch vectors, so sparks occupy real depth.
			var y := 1.0 - 2.0 * (float(ray) + 0.5) / RAYS
			var ring := sqrt(maxf(0.0, 1.0 - y*y))
			var angle := ray * 2.399963 + rng.randf_range(-0.13, 0.13)
			firework_data.append(Vector3(cos(angle)*ring, y, sin(angle)*ring) * rng.randf_range(0.78, 1.16))
	active = true
	world.princess.hide()
	jar.show()

func advance(dt: float):
	if not active:
		return
	age += dt
	var flight := age - LIFT_TIME - HOLD_TIME
	var show_age := flight - FLIGHT_TIME
	if flight < 0.0:
		var lift := smoothstep(0.0, LIFT_TIME, age)
		world.cam.global_transform = camera_start.interpolate_with(camera_close, smoothstep(0.0, LIFT_TIME * 0.72, age))
		hands.global_transform = world.cam.global_transform
		hands.visible = lift > 0.05
		var held := Vector3(0, -0.085, -0.50)
		for i in palms.size():
			var side := -1.0 if i == 0 else 1.0
			palms[i].rotation = Vector3(0.44, side * 0.07, -side * 0.16)
			palms[i].position = Vector3(side * 0.092, held.y - 0.195 - 0.22 * (1.0 - lift), held.z + 0.285)
		var basis := camera_close.basis * Basis(Vector3.RIGHT, PI * 0.26)
		jar.global_transform = Transform3D(basis.scaled(Vector3.ONE * HELD_SCALE), chest_slot.lerp(camera_close * held, lift))
		launch_start = camera_close * held
	elif show_age < 0.0:
		var rise := clampf(flight / FLIGHT_TIME, 0, 1)
		world.cam.global_transform = camera_close.interpolate_with(camera_sky, smoothstep(0, 0.74, rise))
		hands.hide()
		var spin := Basis.from_euler(Vector3(rise * TAU, rise * TAU * 1.3, rise * TAU * 0.66))
		jar.global_transform = Transform3D(spin.scaled(Vector3.ONE * HELD_SCALE), launch_point(rise))
	else:
		jar.hide()
		update_fireworks(show_age)
		while next_burst < burst_specs.size() and show_age >= burst_specs[next_burst].x:
			if custom_firework_sound:
				if next_burst == 0:
					sound.pitch_scale = 1.0
					sound.play()
			else:
				sound.pitch_scale = 0.91 + float(next_burst % 4) * 0.09
				sound.play()
			next_burst += 1
		if show_age >= SHOW_TIME:
			var back := smoothstep(0, RETURN_TIME, show_age - SHOW_TIME)
			world.cam.global_transform = camera_sky.interpolate_with(camera_start, back)
			if back >= 1.0:
				world.princess.show()
				fireworks.hide()
				flash_light.light_energy = 0.0
				active = false
				complete = true
	canvas.queue_redraw()

func launch_point(t: float) -> Vector3:
	return launch_start.lerp(launch_end, t) + Vector3.UP * (2.6 * t * (1.0 - t))

func draw_sparks():
	if not active:
		return
	var flight := age - LIFT_TIME - HOLD_TIME
	if flight < 0:
		return
	var cam: Camera3D = world.cam
	var scale_px := minf(world.hud.size.x, world.hud.size.y) / 720.0
	if flight < FLIGHT_TIME:
		for i in 19:
			var u := flight / FLIGHT_TIME - float(i) * 0.023
			if u <= 0.04:
				break
			var p := launch_point(u)
			if cam.is_position_behind(p):
				continue
			var a := 1.0 - float(i) / 19.0
			var projected := cam.unproject_position(p)
			canvas.draw_circle(projected, (2.2 + 5.6 * a) * scale_px, Color(1.0, 0.56, 0.13, a * 0.38), true, -1.0, true)
			canvas.draw_circle(projected, (1.3 + 2.3 * a) * scale_px, Color(1.0, 0.94, 0.68, a), true, -1.0, true)
		return
func create_fireworks():
	# One billboard mesh and one draw call for the whole display.
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var d := absf((x + 0.5) / 32.0 - 1.0)
			var edge := minf(1.0, minf(y + 1.0, 64.0 - y) / 6.0)
			var alpha := clampf((exp(-d * d * 6.0) + pow(maxf(0.0, 1.0 - d), 2.0) * 0.46) * edge, 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.no_depth_test = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	sparks_multimesh = MultiMesh.new()
	sparks_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	sparks_multimesh.use_colors = true
	sparks_multimesh.mesh = quad
	sparks_multimesh.instance_count = SPARK_COUNT
	sparks_multimesh.visible_instance_count = SPARK_COUNT
	fireworks = MultiMeshInstance3D.new()
	fireworks.name = "ChristmasFireworks"
	fireworks.multimesh = sparks_multimesh
	fireworks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fireworks.extra_cull_margin = 100.0
	add_child(fireworks)
	fireworks.top_level = true
	fireworks.global_transform = Transform3D.IDENTITY
	fireworks.hide()
	flash_light = OmniLight3D.new()
	flash_light.name = "FireworksGlow"
	flash_light.shadow_enabled = false
	flash_light.omni_range = 17.0
	flash_light.light_color = Color(1.0, 0.62, 0.24)
	flash_light.light_energy = 0.0
	add_child(flash_light)
	flash_light.top_level = true
	flash_light.global_position = chest_slot + Vector3.UP * 5.0

func update_fireworks(time: float):
	fireworks.show()
	sparks_multimesh.custom_aabb = AABB(launch_end - Vector3.ONE * 40.0, Vector3.ONE * 80.0)
	var flash := 0.0
	for burst_index in burst_specs.size():
		var spec := burst_specs[burst_index]
		var t := time - spec.x
		if t < 0.0 or t >= BURST_LIFE:
			if burst_visible[burst_index]:
				for i in RAYS * TRAIL_POINTS:
					sparks_multimesh.set_instance_transform(burst_index * RAYS * TRAIL_POINTS + i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
				burst_visible[burst_index] = false
			continue
		burst_visible[burst_index] = true
		flash += exp(-t * 7.0)
		var burst_center := launch_end + sideways * spec.y + high * spec.z
		var tint: Color = [Color("#ffd16b"), Color("#ff688e"), Color("#7bdfff"), Color("#ffd67d"), Color("#ff81a4"), Color("#96dfff"), Color("#ffd46e"), Color("#ffdc8e"), Color("#ffdc8e")][burst_index]
		for ray in RAYS:
			var d := firework_data[burst_index * RAYS + ray]
			for point in TRAIL_POINTS:
				var index := (burst_index * RAYS + ray) * TRAIL_POINTS + point
				var elapsed := t - float(point) * 0.08
				if elapsed <= 0.0 or t >= BURST_LIFE or elapsed >= BURST_LIFE:
					sparks_multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
					continue
				var travel := (1.0 - exp(-elapsed * 1.20)) * spec.w
				var gravity := elapsed * elapsed * (0.48 if burst_index == 0 or burst_index == 3 or burst_index == 6 or burst_index >= 7 else 0.28)
				var falling_axis := high if burst_index >= 7 else Vector3.UP
				var p := burst_center + d * travel - falling_axis * gravity
				# Each glowing quad spans the gap to its neighbour, forming an unbroken trail.
				var earlier := maxf(0.0, elapsed - 0.08)
				var previous := burst_center + d * ((1.0 - exp(-earlier * 1.20)) * spec.w) - falling_axis * earlier * earlier * (0.48 if burst_index == 0 or burst_index == 3 or burst_index == 6 or burst_index >= 7 else 0.28)
				var view_axis := camera_sky.basis.z
				var trail := p - previous
				trail -= view_axis * trail.dot(view_axis)
				var length := maxf(trail.length(), 0.055)
				var along := trail.normalized() if trail.length_squared() > 0.000001 else camera_sky.basis.y
				var across := along.cross(view_axis).normalized()
				var tail_fade := pow(1.0 - float(point) / TRAIL_POINTS, 1.15)
				var fade := 1.0 - smoothstep(1.8, BURST_LIFE, t)
				var shimmer := 0.76 + 0.24 * sin(t * 21.0 + ray * 2.13 + point * 1.6)
				if burst_index >= 7:
					shimmer = 0.75 + 0.25 * sin(t * 27.0 + ray * 2.13 + point * 1.6)
				var width := (0.045 + 0.045 * tail_fade) if burst_index >= 7 else (0.11 + 0.11 * tail_fade)
				var basis := Basis(across * width, along * (length * 1.5 + 0.08), view_axis)
				sparks_multimesh.set_instance_transform(index, Transform3D(basis, (p + previous) * 0.5))
				sparks_multimesh.set_instance_color(index, Color(tint, fade * shimmer * tail_fade))
	flash_light.light_energy = minf(flash * 1.5, 1.8)

func firework_sound() -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(clip.mix_rate * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91472
	var low := 0.0
	for i in clip.mix_rate:
		var t := float(i) / clip.mix_rate
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.061)
		var attack := minf(1.0, t * 240.0)
		var boom := (sin(TAU * (73.0 * t - 20.0 * t * t)) * 0.46 + low * 1.8) * exp(-8.6 * t)
		var crackle := noise * (0.22 * exp(-16.0 * t) + 0.04 * sin(t * 390.0) * exp(-3.6 * t))
		samples.encode_s16(i * 2, int(clampf((boom + crackle) * attack, -1.0, 1.0) * 28000.0))
	clip.data = samples
	return clip
