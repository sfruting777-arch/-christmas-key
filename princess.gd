extends Node3D

const HEIGHT = 1.64
const WALK_SPEED = 0.82
var animation_player: AnimationPlayer
var walking = false
var loaded = false

func build() -> bool:
	var document = GLTFDocument.new()
	var state = GLTFState.new()
	var error = document.append_from_buffer(FileAccess.get_file_as_bytes("res://princess.glb"), "", state)
	if error != OK:
		push_error("Princess GLB decode failed: %s" % error)
		return false
	var model = document.generate_scene(state, 30, false, false)
	if model == null:
		push_error("Princess model generation failed")
		return false
	model.scale = Vector3.ONE * HEIGHT / 1.9
	add_child(model)
	var players = model.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("Princess animation player missing")
		model.queue_free()
		return false
	animation_player = players[0]
	for clip in ["Idle", "Walking"]:
		if not animation_player.has_animation(clip):
			push_error("Princess clip missing: " + clip)
			model.queue_free()
			return false
		animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.extra_cull_margin = 0.65
	animation_player.play("Idle")
	animation_player.advance(0.0)
	loaded = true
	return true

func move_animation(speed: float):
	if not loaded:
		return
	var is_walking = speed > 0.05
	if is_walking != walking:
		walking = is_walking
		animation_player.play("Walking" if walking else "Idle", 0.18)
	animation_player.speed_scale = clampf(speed / WALK_SPEED * 0.94, 0.2, 1.1) if walking else 1.0
