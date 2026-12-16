extends MeshInstance3D

var world
var landings=[]
var material=StandardMaterial3D.new()

func _ready():
	name="RabbitTracks"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo=true
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=1.0

func landing(point,direction):
	var forward=Vector3(direction.x,0,direction.z).normalized()
	if forward.length_squared()<0.1:
		forward=Vector3.FORWARD
	landings.append([point,forward])
	rebuild()

func rebuild():
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for stamp in landings:
		var forward=stamp[1]
		var side=forward.cross(Vector3.UP)
		for sign_side in [-1,1]:
			paw(tool,stamp[0]+side*sign_side*0.073+forward*0.055,side,forward,0.038,0.073)
			paw(tool,stamp[0]+side*sign_side*0.033-forward*0.12,side,forward,0.025,0.041)
	tool.index()
	mesh=tool.commit()

func vertex(tool,p,radius):
	var color=Color(0.32,0.43,0.59,0.61)
	if radius>0.75:
		color=Color(0.50,0.61,0.75,0.36)
	if radius>1.0:
		color=Color(0.71,0.79,0.90,0.0)
	tool.set_color(color)
	# Follow the actual ground, including banks along escape routes.
	tool.add_vertex(Vector3(p.x,world.ground(p.x,p.z)+0.007,p.z))

func paw(tool,center,side,forward,width,length_m):
	var radii=[0.0,0.55,0.85,1.18]
	for ring in range(radii.size()-1):
		for j in 20:
			var a=TAU*j/20.0
			var b=TAU*(j+1)/20.0
			var ra=radii[ring]
			var rb=radii[ring+1]
			for item in [[a,ra],[a,rb],[b,rb],[a,ra],[b,rb],[b,ra]]:
				var p=center+(side*cos(item[0])*width+forward*sin(item[0])*length_m)*item[1]
				vertex(tool,p,item[1])
