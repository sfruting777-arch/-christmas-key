extends Node3D

const HEIGHT = 1.64
const WALK_SPEED = 0.82 * 1.20 * 1.15
const WALK_CADENCE = 0.94 * 1.20 * 1.15
signal foot_contact(center: Vector3, forward: Vector3)
var skeleton: Skeleton3D
var breath
var head_bone = -1
var mouth_offset = Vector3.ZERO
var breath_axis = Vector3.BACK
var foot_bones: Array[int] = []
var toe_bones: Array[int] = []
var previous_phase = 0.0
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
	var skeletons = model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		skeleton = skeletons[0]
		for side in ["Left", "Right"]:
			foot_bones.append(skeleton.find_bone("mixamorig_%sFoot" % side))
			toe_bones.append(skeleton.find_bone("mixamorig_%sToeBase" % side))
		head_bone = skeleton.find_bone("mixamorig_Head")
		if head_bone >= 0:
			# Mouth position measured on the rest mesh just ahead of the lips.
			var head_rest = skeleton.get_bone_global_rest(head_bone)
			mouth_offset = head_rest.affine_inverse()*Vector3(0.0,1.679,0.205)
			breath_axis = head_rest.basis.inverse()*Vector3.BACK
			breath = preload("res://princess_breath.gd").new()
			breath.name = "ColdBreath"
			add_child(breath)
			breath.prepare()
	reduce_arm_swing()
	reduce_side_sway()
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
		previous_phase = 0.0
	animation_player.speed_scale = clampf(speed / WALK_SPEED * WALK_CADENCE, 0.2, 4.56) if walking else 1.0
	if walking:
		check_foot_contacts()

func update_breath(dt: float):
	if breath == null or not loaded:
		return
	var pose = skeleton.get_bone_global_pose(head_bone)
	var mouth = skeleton.to_global(pose*mouth_offset)
	var axis = skeleton.global_transform.basis*pose.basis*breath_axis
	axis = Vector3(axis.x,0.0,axis.z).normalized()
	breath.advance(dt,not walking,mouth,axis)

func reduce_arm_swing():
	# Reduce angular offsets relative to the standing pose by an additional 20% from the previous amplitude.
	var walk = animation_player.get_animation("Walking")
	var idle = animation_player.get_animation("Idle")
	for track in walk.get_track_count():
		if walk.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path = walk.track_get_path(track)
		var bone = str(path)
		if not (bone.ends_with("Arm") or bone.ends_with("ForeArm") or bone.ends_with("Shoulder")):
			continue
		var idle_track = idle.find_track(path,Animation.TYPE_ROTATION_3D)
		if idle_track < 0:
			continue
		var neutral: Quaternion = idle.track_get_key_value(idle_track,0)
		for key in walk.track_get_key_count(track):
			var q: Quaternion = walk.track_get_key_value(track,key)
			walk.track_set_key_value(track,key,neutral.slerp(q,0.85 * 0.80 * 0.80).normalized())

func reduce_side_sway():
	# Preserve the stride, pelvis height, and forward/back motion.
	# Reduce only lateral hip travel and torso roll about the forward axis.
	if skeleton == null:
		return
	var walk = animation_player.get_animation("Walking")
	var idle = animation_player.get_animation("Idle")
	var torso = ["mixamorig_Hips","mixamorig_Spine","mixamorig_Spine1","mixamorig_Spine2","mixamorig_Neck","mixamorig_Head"]
	for track in walk.get_track_count():
		var path = walk.track_get_path(track)
		if path.get_subname_count()==0:
			continue
		var bone = str(path.get_subname(0))
		var type = walk.track_get_type(track)
		if bone not in torso:
			continue
		var idle_track = idle.find_track(path,type)
		if idle_track<0:
			continue
		if type==Animation.TYPE_POSITION_3D and bone=="mixamorig_Hips":
			var neutral: Vector3 = idle.track_get_key_value(idle_track,0)
			for key in walk.track_get_key_count(track):
				var pos: Vector3 = walk.track_get_key_value(track,key)
				pos.x = lerpf(neutral.x,pos.x,0.8 * 0.8)
				walk.track_set_key_value(track,key,pos)
		elif type==Animation.TYPE_ROTATION_3D:
			var index = skeleton.find_bone(bone)
			if index<0:
				continue
			var parent = skeleton.get_bone_parent(index)
			var axis = Vector3.BACK
			if parent>=0:
				axis = (skeleton.get_bone_global_rest(parent).basis.inverse()*axis).normalized()
			var neutral: Quaternion = idle.track_get_key_value(idle_track,0)
			for key in walk.track_get_key_count(track):
				var q: Quaternion = walk.track_get_key_value(track,key)
				var delta = (q*neutral.inverse()).normalized()
				# Swing/twist decomposition isolates lateral roll from pitch and yaw.
				var projection = axis*Vector3(delta.x,delta.y,delta.z).dot(axis)
				var twist = Quaternion(projection.x,projection.y,projection.z,delta.w)
				if twist.length_squared()<0.000001:
					continue
				twist = twist.normalized()
				var swing = delta*twist.inverse()
				var reduced = Quaternion.IDENTITY.slerp(twist,0.8 * 0.8)
				walk.track_set_key_value(track,key,(swing*reduced*neutral).normalized())

func check_foot_contacts():
	if skeleton == null or foot_bones.size() != 2:
		return
	if animation_player.current_animation != "Walking":
		return
	var length_m = animation_player.current_animation_length
	if length_m <= 0.0:
		return
	var phase = animation_player.current_animation_position / length_m
	# The prepared clip plants the left foot at quarter-cycle and right at three quarters.
	for side in 2:
		var contact = 0.25 + side * 0.5
		var crossed = (previous_phase < contact and phase >= contact) if phase >= previous_phase else (previous_phase < contact or phase >= contact)
		if crossed and foot_bones[side]>=0 and toe_bones[side]>=0:
			var ankle = skeleton.to_global(skeleton.get_bone_global_pose(foot_bones[side]).origin)
			var toe = skeleton.to_global(skeleton.get_bone_global_pose(toe_bones[side]).origin)
			var forward = Vector3(toe.x-ankle.x,0,toe.z-ankle.z).normalized()
			var body_forward = global_transform.basis.z.normalized()
			if forward.dot(body_forward)<0.7:
				forward = body_forward
			foot_contact.emit(ankle+forward*0.022,forward)
	previous_phase = phase

func play_reach():
	if not loaded or skeleton == null:
		return
	if not animation_player.has_animation("Reach"):
		var idle = animation_player.get_animation("Idle")
		var reach: Animation = idle.duplicate(true)
		reach.loop_mode = Animation.LOOP_NONE
		var upper = skeleton.find_bone("mixamorig_RightArm")
		var fore = skeleton.find_bone("mixamorig_RightForeArm")
		if upper<0 or fore<0:
			return
		var parent = skeleton.get_bone_parent(upper)
		for track in reach.get_track_count():
			if reach.track_get_type(track)!=Animation.TYPE_ROTATION_3D or not str(reach.track_get_path(track)).ends_with(":mixamorig_RightArm"):
				continue
			# Aim the upper arm toward the ornament relative to the standing pose.
			var neutral: Quaternion = idle.track_get_key_value(track,0)
			var current = (neutral*skeleton.get_bone_rest(fore).origin).normalized()
			var desired = (skeleton.get_bone_global_pose(parent).basis.inverse()*Vector3(-.12,.64,.76)).normalized()
			var raised = (Quaternion(current,desired)*neutral).normalized()
			for k in reach.track_get_key_count(track):
				var t = reach.track_get_key_time(track,k)
				var weight = smoothstep(.15,1.18,t)*(1.0-smoothstep(1.48,2.65,t))
				var q: Quaternion = reach.track_get_key_value(track,k)
				reach.track_set_key_value(track,k,q.slerp(raised,weight).normalized())
		animation_player.get_animation_library("").add_animation("Reach",reach)
	walking = false
	animation_player.speed_scale = 0.58
	animation_player.play("Reach",.16)

func finish_reach():
	if loaded:
		walking = false
		animation_player.speed_scale = 1.0
		animation_player.play("Idle",.2)
