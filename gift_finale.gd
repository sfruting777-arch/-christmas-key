extends Node3D

const HOLD_TIME := 4.0
const LIFT_TIME := 1.15
const FLIGHT_TIME := 1.55
const SHOW_TIME := 4.4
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
	sound = AudioStreamPlayer.new()
	sound.stream = firework_sound()
	sound.volume_db = -12.0
	sound.max_polyphony = 3
	add_child(sound)
	return true

func start():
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
		Vector4(0.0, 0.0, 0.0, 2.9),
		Vector4(0.52, -2.9, 1.55, 2.2),
		Vector4(0.92, 3.05, 1.65, 2.35),
		Vector4(1.60, -2.25, -1.35, 2.65),
		Vector4(1.94, 2.30, -1.30, 2.75),
		Vector4(2.42, 0.0, 1.20, 3.25),
	])
	var rng := RandomNumberGenerator.new()
	rng.seed = 28731
	for i in range(burst_specs.size() * 56):
		var angle := TAU * float(i % 56) / 56.0 + rng.randf_range(-0.038, 0.038)
		sparks.append(Vector3(cos(angle), sin(angle), rng.randf_range(0.58, 1.10)))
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
		while next_burst < burst_specs.size() and show_age >= burst_specs[next_burst].x:
			sound.pitch_scale = 0.91 + float(next_burst % 4) * 0.09
			sound.play()
			next_burst += 1
		if show_age >= SHOW_TIME:
			var back := smoothstep(0, RETURN_TIME, show_age - SHOW_TIME)
			world.cam.global_transform = camera_sky.interpolate_with(camera_start, back)
			if back >= 1.0:
				world.princess.show()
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
	for index in burst_specs.size():
		var burst := burst_specs[index]
		var t := flight - FLIGHT_TIME - burst.x
		if t < 0.0 or t > 1.94:
			continue
		var center := launch_end + sideways * burst.y + high * burst.z
		var where := cam.unproject_position(center)
		var flash := 1.0 - smoothstep(0.02, 0.27, t)
		if flash > 0.0:
			canvas.draw_circle(where, (26.0 + t * 40.0) * scale_px, Color(1, 0.73, 0.39, flash * 0.20), true, -1.0, true)
			canvas.draw_circle(where, 10.0 * flash * scale_px, Color(1, 0.98, 0.87, flash), true, -1.0, true)
		for i in 56:
			var seed := sparks[index * 56 + i]
			var direction := (sideways * seed.x + high * seed.y) * burst.w * seed.z
			var lag := maxf(0.0, t - 0.095 - 0.014 * (i % 5))
			var p := center + direction * (1.0 - exp(-2.8 * t)) - Vector3.UP * (0.53 * t * t)
			var tail := center + direction * (1.0 - exp(-2.8 * lag)) - Vector3.UP * (0.53 * lag * lag)
			var a := (1.0 - smoothstep(0.66, 1.94, t)) * (0.72 + 0.28 * sin(float(i) * 1.7 + t * 24.0))
			var tint: Color = COLORS[index % COLORS.size()] if i % 4 else COLORS[(index + 2) % COLORS.size()]
			var tip := cam.unproject_position(p)
			var end := cam.unproject_position(tail)
			canvas.draw_line(end, tip, Color(tint, a * 0.26), 5.2 * scale_px, true)
			canvas.draw_line(end, tip, Color(tint, a), 1.8 * scale_px, true)
			canvas.draw_circle(tip, 1.8 * scale_px, Color(tint.lerp(Color.WHITE, 0.66), a), true, -1.0, true)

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
