extends Node3D

const HEIGHT = .36
var grip = Node3D.new()
var model: Node3D
var skeleton: Skeleton3D
var animator: AnimationPlayer
var hand = -1
var middle = -1
var carry_rotations = {}
var running = false
var loaded = false

func _ready():
	add_child(grip)
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	if doc.append_from_buffer(FileAccess.get_file_as_bytes("res://thief_mouse.glb"),"",state)!=OK:
		push_error("Unable to decode thief mouse")
		return
	model = doc.generate_scene(state,30,false,false)
	if model == null:
		return
	add_child(model)
	var scale_factor = HEIGHT/.40
	model.scale = Vector3.ONE*scale_factor
	# The imported skeleton is offset from the mesh origin; center on its feet.
	model.position = Vector3(.046875,0,-.0390624)*scale_factor
	skeleton = model.find_children("*","Skeleton3D",true,false)[0]
	animator = model.find_children("*","AnimationPlayer",true,false)[0]
	hand = skeleton.find_bone("mixamorig_RightHand")
	middle = skeleton.find_bone("mixamorig_RightHandMiddle1")
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.extra_cull_margin = .25
	# Bend the right elbow forward and inward, rather than swinging the key.
	aim_bone("RightArm","RightForeArm",Vector3(.30,-.75,.58))
	aim_bone("RightForeArm","RightHand",Vector3(.62,.34,.71))
	var hand_q = skeleton.get_bone_pose_rotation(hand)
	carry_rotations["mixamorig_RightHand"] = hand_q
	# Preserve leg, left arm and torso animation; only lock the carrying arm.
	var run: Animation = animator.get_animation("Running").duplicate(true)
	run.loop_mode = Animation.LOOP_LINEAR
	for track in run.get_track_count():
		if run.track_get_type(track)!=Animation.TYPE_ROTATION_3D:
			continue
		var name = str(run.track_get_path(track).get_subname(0))
		if carry_rotations.has(name):
			for i in run.track_get_key_count(track):
				run.track_set_key_value(track,i,carry_rotations[name])
	animator.get_animation_library("").add_animation("CarryRun",run)
	loaded = true
	update_grip()
	set_process(false)

func aim_bone(name: String, child: String, direction: Vector3):
	var bone = skeleton.find_bone("mixamorig_"+name)
	var child_bone = skeleton.find_bone("mixamorig_"+child)
	var parent = skeleton.get_bone_parent(bone)
	var neutral = skeleton.get_bone_pose_rotation(bone)
	var current = (neutral*skeleton.get_bone_rest(child_bone).origin).normalized()
	var desired = (skeleton.get_bone_global_pose(parent).basis.inverse()*direction.normalized()).normalized()
	var rotation = (Quaternion(current,desired)*neutral).normalized()
	skeleton.set_bone_pose_rotation(bone,rotation)
	skeleton.force_update_all_bone_transforms()
	carry_rotations["mixamorig_"+name] = rotation

func update_grip():
	if not loaded:
		return
	skeleton.force_update_all_bone_transforms()
	var a = skeleton.get_bone_global_pose(hand).origin
	var b = skeleton.get_bone_global_pose(middle).origin
	grip.position = to_local(skeleton.to_global(a.lerp(b,.70)))+Vector3(0,0,.006)

func set_running(value: bool):
	if not loaded or running==value:
		return
	running = value
	if running:
		animator.speed_scale = 2.20
		animator.play("CarryRun")
		animator.advance(0.0)
	else:
		animator.stop()
		skeleton.reset_bone_poses()
		for name in carry_rotations:
			skeleton.set_bone_pose_rotation(skeleton.find_bone(name),carry_rotations[name])
	update_grip()
	set_process(running)

func _process(_dt: float):
	update_grip()
