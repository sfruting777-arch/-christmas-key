extends Node3D

# Decode the same mouse once and share its mesh resources between six rigs.
var dancers = []
var clock := 0.0

func setup(world, center: Vector2) -> bool:
	var document = GLTFDocument.new()
	var state = GLTFState.new()
	if document.append_from_buffer(FileAccess.get_file_as_bytes("res://thief_mouse.glb"),"",state) != OK:
		push_warning("Could not load the dancing mice")
		return false
	var template = document.generate_scene(state,30,false,false)
	if not template:
		return false
	for i in 6:
		var angle = [-1.25,-.85,-.43,.43,.85,1.25][i]
		var spot = center+Vector2(cos(angle),sin(angle))*6.5
		var pivot = Node3D.new()
		pivot.name = "DancingMouse%d" % (i+1)
		pivot.position = world.point(spot.x,spot.y)
		# The mouse's front faces +Z. Face toward the tree, retaining a
		# slight offset so all the animals can be seen from the approach.
		pivot.rotation.y = atan2(center.x-spot.x,center.y-spot.y) + .25
		add_child(pivot)
		var model = template.duplicate() as Node3D
		pivot.add_child(model)
		model.scale = Vector3.ONE*.9
		model.position = Vector3(.046875,0,-.0390624)*.9
		for animation in model.find_children('*','AnimationPlayer',true,false):
			animation.stop()
		var skeletons = model.find_children('*','Skeleton3D',true,false)
		if skeletons.is_empty():
			push_warning('Dancing mouse has no skeleton')
			continue
		var sk: Skeleton3D = skeletons[0]
		sk.reset_bone_poses()
		var bones = []
		for name in ['mixamorig_LeftArm','mixamorig_RightArm','mixamorig_Spine','mixamorig_Head']:
			bones.append(sk.find_bone(name))
		var rests = []
		for bone in bones:
			rests.append(sk.get_bone_pose_rotation(bone) if bone>=0 else Quaternion.IDENTITY)
		dancers.append({"pivot":pivot,"skeleton":sk,"bones":bones,"rests":rests,"ground":pivot.position.y,"yaw":pivot.rotation.y,"phase":i*.83})
	template.free()
	return dancers.size()==6

func advance(dt: float,player: Vector3):
	clock = fposmod(clock+dt,1000.)
	# Distant animations stay paused until the player approaches the glade.
	for mouse in dancers:
		var pivot: Node3D = mouse.pivot
		if pivot.position.distance_squared_to(player)>28.*28.:
			continue
		var t = clock*(3.15*1.3)+mouse.phase
		pivot.position.y = mouse.ground + (.025*1.3)*maxf(0.,sin(t*2.))
		pivot.rotation.y = mouse.yaw+(.22*1.3)*sin(t*.5)
		pivot.rotation.z = (.13*1.3)*sin(t)
		var sk: Skeleton3D = mouse.skeleton
		var bones: Array = mouse.bones
		for i in bones.size():
			if bones[i]<0: continue
			var a = [1.0,-1.0,.10,.15][i]
			var b = [.546,-.546,0.,0.][i]*sin(t+(i%2)*.45)
			var axis = Vector3.FORWARD if i<2 else Vector3.UP
			sk.set_bone_pose_rotation(bones[i],mouse.rests[i]*Quaternion(axis,a+b))
