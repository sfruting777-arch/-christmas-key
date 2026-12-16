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
var harness = Node3D.new()
var back_mount = Node3D.new()
var back_bone = -1
var carried_key: Node3D
var sling_start = Vector3.ZERO
var sling_scale = Vector3.ONE
var strapped = false
var swing_clock = 0.0
const KEY_HANG = Vector3(0,-.113,0)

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
	animator.get_animation("Running").loop_mode = Animation.LOOP_LINEAR
	back_bone = skeleton.find_bone("mixamorig_Spine2")
	build_harness()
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
		animator.play("Running" if strapped else "CarryRun")
		animator.advance(0.0)
	else:
		animator.stop()
		skeleton.reset_bone_poses()
		if not strapped:
			for name in carry_rotations:
				skeleton.set_bone_pose_rotation(skeleton.find_bone(name),carry_rotations[name])
	update_grip()
	update_harness(0.0)
	set_process(running)

func _process(dt: float):
	update_grip()
	update_harness(dt)

func build_harness():
	add_child(harness)
	harness.name = "KeyCord"
	harness.add_child(back_mount)
	back_mount.position = Vector3(0,.237,-.096)
	# A thin warm leather cord, around the shoulders, meeting the key's bow.
	var points = PackedVector3Array([
		Vector3(0,.237,-.096), Vector3(-.023,.237,-.076),
		Vector3(-.044,.235,-.045), Vector3(-.055,.227,-.018),
		Vector3(-.057,.220,.014), Vector3(-.043,.216,.044),
		Vector3(-.022,.214,.055), Vector3(0,.213,.058),
		Vector3(.022,.214,.055), Vector3(.043,.216,.044),
		Vector3(.057,.220,.014), Vector3(.055,.227,-.018),
		Vector3(.044,.235,-.045), Vector3(.023,.237,-.076),
		Vector3(0,.237,-.096)
	])
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color("aa7942")
	mat.roughness = .9
	surface.set_material(mat)
	for i in range(points.size()-1):
		var a = points[i]
		var b = points[i+1]
		var tube = CylinderMesh.new()
		tube.top_radius = .0030
		tube.bottom_radius = .0030
		tube.height = a.distance_to(b)+.0015
		tube.radial_segments = 8
		tube.rings = 1
		var basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
		surface.append_from(tube,0,Transform3D(basis,(a+b)*.5))
	var cord = MeshInstance3D.new()
	cord.mesh = surface.commit()
	harness.add_child(cord)
	harness.hide()

func update_harness(dt: float):
	if not loaded or back_bone<0:
		return
	var delta = skeleton.get_bone_global_pose(back_bone)*skeleton.get_bone_global_rest(back_bone).affine_inverse()
	var t = model.transform*delta*model.transform.affine_inverse()
	harness.transform = Transform3D(t.basis.orthonormalized(),t.origin)
	if strapped:
		swing_clock += dt*16.0
		back_mount.rotation.z = .065*sin(swing_clock) if running else 0.0
		back_mount.rotation.x = .045*sin(swing_clock*2.0) if running else 0.0

func sling_key(key: Node3D, fraction: float):
	if strapped:
		return
	if carried_key == null:
		carried_key = key
		key.reparent(self,true)
		sling_start = key.position
		sling_scale = key.scale
	var t = clampf(fraction,0.0,1.0)
	var eased = smoothstep(0.0,1.0,t)
	# Sweep around the outside of the right shoulder, not through the torso.
	var destination = to_local(back_mount.to_global(KEY_HANG))
	var side = Vector3(-.148,.205,-.015)
	var u = 1.0-eased
	key.position = u*u*sling_start+2.0*u*eased*side+eased*eased*destination
	key.rotation = Vector3(0,PI*eased,-.35*sin(PI*eased))
	if t>=1.0:
		key.reparent(back_mount,true)
		key.position = KEY_HANG
		key.rotation = Vector3(0,PI,0)
		key.scale = sling_scale
		strapped = true
		harness.show()



func look_back(amount: float):
	if running or not loaded:
		return
	var bone = skeleton.find_bone("mixamorig_Head")
	var parent = skeleton.get_bone_parent(bone)
	var neutral = skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
	var axis = (skeleton.get_bone_global_pose(parent).basis.inverse()*Vector3.UP).normalized()
	skeleton.set_bone_pose_rotation(bone,(Quaternion(axis,-amount)*neutral).normalized())
	skeleton.force_update_all_bone_transforms()
