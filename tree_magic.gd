extends Node3D

var camera: Camera3D
var world
var bulbs: StandardMaterial3D
var halo: StandardMaterial3D
var candle_tops = []
var flames = []
var candle_lights = []
var lights = []
var anchors = []
var builders = {}
var sparks = MultiMesh.new()
var elapsed = 0.0
var proximity = 0.0

func material(hex,metal=0.0):
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.metallic=metal
	m.roughness=0.32
	return m

func append(mesh,mat,transform):
	if not builders.has(mat):
		var tool=SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(mat)
		builders[mat]=tool
	builders[mat].append_from(mesh,0,transform)

func bar(a,b,r,mat):
	var cylinder=CylinderMesh.new()
	cylinder.top_radius=r
	cylinder.bottom_radius=r
	cylinder.height=a.distance_to(b)
	cylinder.radial_segments=10
	var basis=Basis.IDENTITY
	var axis=(b-a).normalized()
	if absf(axis.dot(Vector3.UP))<0.999:
		basis=Basis(Vector3.UP.cross(axis).normalized(),acos(Vector3.UP.dot(axis)))
	elif axis.y<0:
		basis=Basis(Vector3.RIGHT,PI)
	append(cylinder,mat,Transform3D(basis,(a+b)*0.5))

func star_mesh():
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 10:
		var a=Vector3(sin(i*PI/5),cos(i*PI/5),0)*(0.105 if i%2==0 else 0.047)
		var b=Vector3(sin((i+1)*PI/5),cos((i+1)*PI/5),0)*(0.047 if i%2==0 else 0.105)
		for side in [-1,1]:
			for p in [a,b,Vector3(0,0,side*0.028)]:
				tool.add_vertex(p)
	tool.generate_normals()
	return tool.commit()

func _ready():
	var gold=material("cfa85a",0.65)
	var star_colors=[]
	for hex in ["b52c55","348eaa","8262b5","dba53f"]:
		var tint=material(hex,0.38)
		tint.emission_enabled=true
		tint.emission=Color(hex)
		tint.emission_energy_multiplier=0.18
		star_colors.append(tint)
	var ruby=material("8e1630",0.3)
	var thread=material("947442",0.45)
	var selected=[]
	# Even spacing, with extra pendants facing the approach through the lower crown.
	for p in anchors:
		if p.z< -0.5 and selected.size()%2==0:
			continue
		var clear=true
		for q in selected:
			if p.distance_to(q)<0.34:
				clear=false
				break
		if clear:
			selected.append(p)
		if selected.size()>=32:
			break
	var star=star_mesh()
	for i in selected.size():
		var p=selected[i]
		var center=p-Vector3.UP*(0.18+0.025*sin(i*2.4))
		bar(p,center+Vector3.UP*0.09,0.002,thread)
		var basis=Basis(Vector3.UP,atan2(p.x,p.z))
		match i%3:
			0:
				append(star,gold,Transform3D(basis,center))
			1:
				# Flared bell with a rolled lip and a visible clapper.
				var bell=CylinderMesh.new()
				bell.top_radius=0.026
				bell.bottom_radius=0.075
				bell.height=0.10
				bell.radial_segments=20
				append(bell,gold,Transform3D(basis,center))
				var rim=TorusMesh.new()
				rim.inner_radius=0.064
				rim.outer_radius=0.078
				rim.rings=24
				rim.ring_segments=8
				append(rim,gold,Transform3D(basis,center-Vector3.UP*0.05))
				var bead=SphereMesh.new()
				bead.radius=0.018
				bead.height=0.036
				append(bead,ruby,Transform3D(basis,center-Vector3.UP*0.063))
			2:
				append(star,star_colors[(i/3)%4],Transform3D(basis.scaled(Vector3.ONE*1.18),center))
	make_candles(gold,thread)
	for mat in builders:
		var item=MeshInstance3D.new()
		item.mesh=builders[mat].commit()
		add_child(item)
	var glow=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("ffe3a0")
	glow.emission_enabled=true
	glow.emission=Color("ffd07b")
	glow.emission_energy_multiplier=2.0
	var dot=SphereMesh.new()
	dot.radius=0.012
	dot.height=0.024
	dot.radial_segments=6
	dot.rings=3
	dot.material=glow
	sparks.transform_format=MultiMesh.TRANSFORM_3D
	sparks.mesh=dot
	sparks.instance_count=64
	var motes=MultiMeshInstance3D.new()
	motes.multimesh=sparks
	motes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)

func _process(dt):
	elapsed+=dt
	var distance_to_camera=global_position.distance_to(camera.global_position)
	proximity=move_toward(proximity,1.0-smoothstep(3.0,9.0,distance_to_camera),dt*0.6)
	# Full garland breathes over six seconds, including the visible lamp cores.
	var breath=0.5+0.5*sin(elapsed*TAU/6.0)
	bulbs.emission_energy_multiplier=lerpf(0.55,2.6,breath)
	bulbs.albedo_color=Color("d49a4f").lerp(Color("ffe5a1"),breath)
	halo.albedo_color=Color(1,1,1,lerpf(0.27,0.85,breath))
	for i in lights.size():
		lights[i].light_energy=lerpf(0.38,1.02,breath)
	for i in candle_tops.size():
		var flicker=1.0+0.10*sin(elapsed*7.1+i*1.9)+0.055*sin(elapsed*12.7+i)
		var tilt=0.006*sin(elapsed*3.1+i*2.1)
		for layer in flames.size():
			var scale=Vector3(0.029,0.075*flicker,0.029) if layer==0 else Vector3(0.014,0.047*flicker,0.014)
			var p=candle_tops[i]+Vector3(tilt,0.068 if layer==0 else 0.042,0)
			flames[layer].set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(scale),p))
	for i in candle_lights.size():
		candle_lights[i].light_energy=0.50+0.035*sin(elapsed*7.1+i*1.9)
	for i in 64:
		var phase=fposmod(elapsed*(0.10+0.02*sin(i*7.0))+i*0.618034,1.0)
		var height=phase*3.7
		var angle=i*2.39996+elapsed*0.16
		var radius=lerpf(1.65,0.48,phase)+0.10*sin(elapsed+i)
		var p=Vector3(cos(angle)*radius,0.25+height,sin(angle)*radius)
		var fade=sin(PI*phase)*proximity*(0.5+0.5*pow(0.5+0.5*sin(elapsed*2+i*3.1),3))
		sparks.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*maxf(0.001,fade)),p))


func make_candles(gold,thread):
	var wax=material("ffedc8")
	var wick=material("30232a")
	for group in 6:
		var angle=lerpf(-1.48,1.48,group/5.0)
		for pair in 2:
			var radius=1.88+pair*0.15
			var p=Vector3(sin(angle)*radius,0,cos(angle)*radius)
			p.x+=pair*0.12
			p.y=world.ground(global_position.x+p.x,global_position.z+p.z)-global_position.y
			var height=0.28+0.16*pair+0.035*sin(group*4.3)
			var holder=CylinderMesh.new()
			holder.top_radius=0.089
			holder.bottom_radius=0.10
			holder.height=0.034
			holder.radial_segments=20
			append(holder,gold,Transform3D(Basis.IDENTITY,p+Vector3.UP*0.017))
			var candle=CylinderMesh.new()
			candle.top_radius=0.055
			candle.bottom_radius=0.061
			candle.height=height
			candle.radial_segments=20
			append(candle,wax,Transform3D(Basis.IDENTITY,p+Vector3.UP*(0.034+height/2)))
			var top=p+Vector3.UP*(height+0.034)
			bar(top,top+Vector3.UP*0.024,0.003,wick)
			for drip in 3:
				var a=drip*2.1+group
				var start=top+Vector3(sin(a)*0.054,-0.012,cos(a)*0.054)
				bar(start,start-Vector3.UP*(0.025+0.02*drip),0.008,wax)
			candle_tops.append(top)
		if group%2==0:
			var light=OmniLight3D.new()
			light.position=candle_tops.back()+Vector3.UP*0.10
			light.light_color=Color("ffbc66")
			light.light_energy=0.5
			light.omni_range=1.35
			light.shadow_enabled=false
			add_child(light)
			candle_lights.append(light)
	for layer in 2:
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color=Color("ffad36") if layer==0 else Color("fff3bf")
		mat.emission_enabled=true
		mat.emission=mat.albedo_color
		mat.emission_energy_multiplier=2.2
		var shape=SphereMesh.new()
		shape.radius=1.0
		shape.height=2.0
		shape.radial_segments=12
		shape.rings=8
		shape.material=mat
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=shape
		mm.instance_count=candle_tops.size()
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		flames.append(mm)
