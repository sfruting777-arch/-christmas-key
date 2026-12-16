extends Node3D

func build(world):
	name="TestFir"
	position=world.point(world.path_x(24.0)+3.9,24.0)
	var random=RandomNumberGenerator.new()
	random.seed=4601
	var image=Image.create(384,512,false,Image.FORMAT_RGBA8)
	world.stroke(image,Vector2(192,4),Vector2(192,495),2,Color("574637"))
	for i in 46:
		var t=i/46.0
		var side=1 if i%2 else -1
		var start=Vector2(192,12+t*465)
		var end=start+Vector2(side*(26+112*sin(PI*t))*random.randf_range(0.8,1.05),45*(1.0-t)+15)
		world.stroke(image,start,end,1,Color("2c4939"))
		var axis=(end-start).normalized()
		for j in 32:
			var p=start.lerp(end,j/32.0)
			for sign_side in [-1,1]:
				var needle=axis.rotated(sign_side*1.04)
				var tint=Color("193e30").lerp(Color("66826a"),random.randf())
				world.stroke(image,p,p+needle*random.randf_range(14,28),1,tint)
	image.generate_mipmaps()
	var foliage=StandardMaterial3D.new()
	foliage.albedo_texture=ImageTexture.create_from_image(image)
	foliage.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	foliage.alpha_scissor_threshold=0.35
	foliage.cull_mode=BaseMaterial3D.CULL_DISABLED
	foliage.vertex_color_use_as_albedo=true
	foliage.roughness=0.94
	var leaf=SurfaceTool.new()
	leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	leaf.set_material(foliage)
	var snow=SurfaceTool.new()
	snow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var helper=preload("res://near_fir.gd").new()
	for tier in 16:
		var f=tier/16.0
		var height=0.86+5.1*f
		for j in 8:
			var angle=j*TAU/8+tier*1.13+random.randf_range(-0.18,0.18)
			var axis=Vector3(cos(angle),0,sin(angle))
			var lateral=axis.cross(Vector3.UP)
			var length_m=(0.22+1.78*pow(1.0-f,0.85))*random.randf_range(0.83,1.10)
			var root=Vector3.UP*(height+random.randf_range(-0.09,0.09))
			helper.bough(leaf,root,axis,lateral,length_m,0.18,0.0,4,4,0.94,tier+j)
			var tilted=(lateral*0.72+Vector3.UP*0.69).normalized()
			helper.bough(leaf,root,axis,tilted,length_m*0.92,0.18,0.0,2,3,0.74,tier+j)
			for fork in 3:
				var t=0.29+fork*0.22
				for side in [-1,1]:
					var origin=root+axis*(length_m*t)-Vector3.UP*length_m*(0.18*t+0.1*sin(PI*t))
					var branch_axis=axis.rotated(Vector3.UP,side*(0.70+fork*0.06))
					branch_axis.y=side*0.13
					branch_axis=branch_axis.normalized()
					helper.bough(leaf,origin,branch_axis,branch_axis.cross(Vector3.UP).normalized(),length_m*(0.43-fork*0.065),0.13,side*0.12,2,2,0.90,tier+j+fork)
			if tier<14:
				snow_ridge(snow,root,axis,lateral,length_m,random)
	for j in 3:
		var lateral=Vector3(cos(j*TAU/3),0,sin(j*TAU/3))
		helper.bough(leaf,Vector3.UP*5.58,Vector3.UP,lateral,0.51,0.0,0.0,2,3,1.0,j)
	leaf.index()
	var leaves=MeshInstance3D.new()
	leaves.name="Needles"
	leaves.mesh=leaf.commit()
	add_child(leaves)
	snow.index()
	snow.generate_normals()
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("e8eff8")
	mat.roughness=0.96
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	snow.set_material(mat)
	var caps=MeshInstance3D.new()
	caps.name="SnowCaps"
	caps.mesh=snow.commit()
	add_child(caps)
	var trunk=CylinderMesh.new()
	trunk.top_radius=0.025
	trunk.bottom_radius=0.16
	trunk.height=6.05
	trunk.radial_segments=12
	trunk.material=preload("res://woodland.gd").new().bark()
	var stem=MeshInstance3D.new()
	stem.name="Trunk"
	stem.mesh=trunk
	stem.position.y=2.95
	add_child(stem)
	var label=Label3D.new()
	label.name="TestLabel"
	label.text="ТЕСТОВАЯ ЕЛЬ"
	label.position=Vector3(0,1.25,1.4)
	label.font_size=64
	label.pixel_size=0.006
	label.outline_size=8
	label.modulate=Color("ffe0a0")
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test=true
	add_child(label)

func center(root,axis,length_m,t):
	return root+axis*(length_m*t)-Vector3.UP*length_m*(0.18*t+0.1*sin(PI*t))

func snow_ridge(tool,root,axis,lateral,length_m,random):
	var begin=random.randf_range(0.17,0.28)
	var end=random.randf_range(0.79,0.94)
	var width=length_m*random.randf_range(0.058,0.095)
	var thickness=length_m*random.randf_range(0.035,0.065)
	for i in 7:
		for j in 8:
			for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var t=(i+uv.y)/7.0
				var angle=(j+uv.x)*PI/8.0
				var taper=pow(maxf(0.0,sin(PI*t)),0.45)
				var p=center(root,axis,length_m,lerpf(begin,end,t))
				p+=lateral*cos(angle)*width*taper
				p+=Vector3.UP*(0.035+sin(angle)*thickness*taper)
				tool.add_vertex(p)
