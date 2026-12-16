extends Node3D

var world
var trails={}

func prepare(rabbit):
	var material=ShaderMaterial.new()
	material.shader=preload("res://rabbit_print.gdshader")
	material.set_shader_parameter("revealed_hop",0.0)
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for hop in rabbit.route.size():
		var next=mini(hop+1,rabbit.route.size()-1)
		var previous=maxi(hop-1,0)
		var forward=(rabbit.route[next]-rabbit.route[previous])
		forward=Vector3(forward.x,0,forward.z).normalized()
		var side=forward.cross(Vector3.UP)
		var center=rabbit.route[hop]
		for sign_side in [-1,1]:
			paw(tool,center+side*sign_side*0.073+forward*0.055,side,forward,0.038,0.073,hop)
			paw(tool,center+side*sign_side*0.033-forward*0.12,side,forward,0.025,0.041,hop)
	tool.index()
	var trail=MeshInstance3D.new()
	trail.name=rabbit.name+"Prints"
	trail.mesh=tool.commit()
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(trail)
	trails[rabbit.name]={"material":material,"mesh":trail.mesh,"revealed":0,"count":rabbit.route.size()}

func reveal(rabbit,hop):
	var trail=trails[rabbit.name]
	var next=mini(hop,trail.count-1)
	trail.revealed=next
	trail.material.set_shader_parameter("revealed_hop",float(next))

func vertex(tool,p,radius,hop):
	var color=Color(0.22,0.30,0.42,0.50)
	if radius>0.75:
		color=Color(0.36,0.46,0.60,0.22)
	if radius>1.0:
		color.a=0.0
	tool.set_color(color)
	tool.set_uv(Vector2(hop,0))
	tool.add_vertex(Vector3(p.x,world.ground(p.x,p.z)+0.007,p.z))

func paw(tool,center,side,forward,width,length_m,hop):
	var radii=[0.0,0.55,0.85,1.18]
	for ring in range(radii.size()-1):
		for j in 20:
			var a=TAU*j/20.0
			var b=TAU*(j+1)/20.0
			var ra=radii[ring]
			var rb=radii[ring+1]
			for item in [[a,ra],[a,rb],[b,rb],[a,ra],[b,rb],[b,ra]]:
				var p=center+(side*cos(item[0])*width+forward*sin(item[0])*length_m)*item[1]
				vertex(tool,p,item[1],hop)
