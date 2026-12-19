extends Node3D

const CENTER := Vector2(-23.55, 8.0)
const RADIUS := 7.5
const WALK_SPEED := 0.42
# Continue around the back of the tree toward both edges of the clearing.
const MIN_ANGLE := 1.03
const MAX_ANGLE := 5.25
var world
var model: Node3D
var animation: AnimationPlayer
const ENTRY_ANGLE := 1.15
var angle := ENTRY_ANGLE
var direction := 1.0
var state := 0
var state_time := 0.0
var state_duration := 8.5
var rng := RandomNumberGenerator.new()
var active := false

func setup(w) -> bool:
	world = w
	rng.seed = 38261
	var doc := GLTFDocument.new()
	var data := GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes("res://arctic_fox.glb"), "", data) != OK:
		push_warning("Could not load the arctic fox")
		return false
	model = doc.generate_scene(data, 30, false, false)
	if model == null:
		return false
	add_child(model)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_warning("Arctic fox has no animations")
		return false
	animation = players[0]
	for key in ["dog_walk", "fox_mon_xiaohuli_01_idle1", "fox_mon_xiaohuli_01_sit"]:
		if not animation.has_animation(key):
			push_warning("Arctic fox animation missing: " + key)
			return false
	var walk := animation.get_animation("dog_walk")
	correct_right_hind_stride(walk)
	walk.loop_mode = Animation.LOOP_LINEAR
	animation.get_animation("fox_mon_xiaohuli_01_idle1").loop_mode = Animation.LOOP_NONE
	animation.get_animation("fox_mon_xiaohuli_01_sit").loop_mode = Animation.LOOP_NONE
	model.scale = Vector3.ONE * 0.73
	# A very soft cool fill keeps white fur visible in evening shadow without
	# adding a lamp or lighting the surrounding snow.
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original := mesh.get_active_material(surface) as BaseMaterial3D
			if original == null:
				continue
			var fur := original.duplicate() as BaseMaterial3D
			fur.emission_enabled = true
			fur.emission = Color(0.65, 0.68, 0.72)
			fur.emission_energy_multiplier = 0.18
			fur.emission_texture = fur.albedo_texture
			mesh.set_surface_override_material(surface, fur)
	place()
	animation.play("dog_walk", 0.25)
	animation.speed_scale = 0.72
	return true

func hide_away():
	hide()
	active = false
	if animation != null:
		animation.pause()

func start_at_glade_entry():
	angle = ENTRY_ANGLE
	direction = 1.0
	state = 0
	state_time = 0.0
	state_duration = 8.5
	place()
	var velocity := Vector2(-sin(angle), cos(angle))
	rotation.y = atan2(velocity.x, velocity.y)
	animation.speed_scale = 0.72
	animation.play("dog_walk", 0.25)
	show()

func place():
	var spot := CENTER + Vector2(cos(angle), sin(angle)) * RADIUS
	position = world.point(spot.x, spot.y)

func advance(dt: float, player: Vector3):
	# Keep distant animation paused, then resume without jumping ahead.
	var close := position.distance_squared_to(player) < 30.0 * 30.0
	if close != active:
		active = close
		if active:
			animation.play()
		else:
			animation.pause()
	if not active:
		return
	state_time += dt
	if state == 0 or state == 2:
		angle += direction * WALK_SPEED / RADIUS * dt
		if angle > MAX_ANGLE:
			angle = MAX_ANGLE
			direction = -1.0
		elif angle < MIN_ANGLE:
			angle = MIN_ANGLE
			direction = 1.0
		place()
		var velocity := Vector2(-sin(angle), cos(angle)) * direction
		# Meshy fox faces +Z in its local coordinates.
		rotation.y = lerp_angle(rotation.y, atan2(velocity.x, velocity.y), 1.0 - exp(-4.0 * dt))
	if state_time >= state_duration:
		state_time = 0.0
		state = (state + 1) % 4
		state_duration = 8.5 if state == 0 or state == 2 else rng.randf_range(4.0, 5.0)
		var names := ["dog_walk", "fox_mon_xiaohuli_01_sit", "dog_walk", "fox_mon_xiaohuli_01_idle1"]
		animation.speed_scale = 0.72 if state == 0 or state == 2 else 1.0
		animation.play(names[state], 0.35)

# The imported dog walk lifts the fox's right hind paw much higher than
# the left. Correct only the swing-phase hip pitch; keep contact frames,
# timing, other legs and all non-walking clips intact.
func correct_right_hind_stride(walk: Animation):
	var pitch_degrees := PackedFloat32Array([14.599, 8.889, 4.745, 2.216, 0.881, 0.266, 0.013, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 2.964, 13.083, 14.599])
	for track in range(walk.get_track_count()):
		if walk.track_get_type(track) != Animation.TYPE_ROTATION_3D or not str(walk.track_get_path(track)).ends_with(":rearLeg.R_01"):
			continue
		for k in range(walk.track_get_key_count(track)):
			var phase := clampf(walk.track_get_key_time(track, k) / walk.length, 0.0, 1.0) * float(pitch_degrees.size() - 1)
			var a := mini(floori(phase), pitch_degrees.size() - 1)
			var b := mini(a + 1, pitch_degrees.size() - 1)
			var pitch := lerpf(pitch_degrees[a], pitch_degrees[b], phase - float(a))
			if pitch > 0.001:
				var original: Quaternion = walk.track_get_key_value(track, k)
				walk.track_set_key_value(track, k, (original * Quaternion(Vector3.RIGHT, deg_to_rad(pitch))).normalized())
		return
