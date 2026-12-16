extends RefCounted

func build(specs,material):
	var tool=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for j in specs.size():
		var p=specs[j]
		bough(tool,p[0],p[1],p[2],p[3],p[4],p[5],4,4,1.0,j)
		# Four smaller sprays give the lower boughs a visible three-dimensional edge.
		if j<62 and j%2==0:
			for tier in 2:
				var t=0.37+tier*0.28
				for side in [-1,1]:
					var origin=p[0]+p[3]*(p[1]*t-Vector3.UP*(p[4]*t+0.10*sin(t*PI)))
					var angle=side*(0.69+tier*0.10)
					var axis=p[1].rotated(Vector3.UP,angle)
					var lateral=axis.cross(Vector3.UP)
					var length_m=p[3]*(0.27-tier*0.055)
					bough(tool,origin,axis,lateral,length_m,0.22,side*0.10,2,3,0.80,j+tier)
	tool.index()
	return tool.commit()

func shape(t,u,length_m,drop,slope,width,seed):
	var taper=0.62+0.37*sin(PI*t)-0.20*t
	var irregular=1.0+0.075*sin(t*15.0+seed*1.7)
	var offset=(u-0.5)*0.71*width*taper*irregular
	var arch=0.060*sin(PI*u)*sin(PI*t)
	var settle=0.016*sin(t*11.0+seed)*sin(PI*u)
	return Vector3(t*length_m,length_m*(-drop*t-0.10*sin(t*PI)-offset*offset*1.85+slope*offset+arch+settle),offset*length_m)

func bough(tool,root,axis,lateral,length_m,drop,slope,across,along,width,seed):
	for x in across:
		for y in along:
			for uv in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
				var t=(y+uv.y)/float(along)
				var u=(x+uv.x)/float(across)
				var p=shape(t,u,length_m,drop,slope,width,seed)
				var du=shape(t,u+0.001,length_m,drop,slope,width,seed)-shape(t,u-0.001,length_m,drop,slope,width,seed)
				var dt=shape(t+0.001,u,length_m,drop,slope,width,seed)-shape(t-0.001,u,length_m,drop,slope,width,seed)
				var tangent=axis*dt.x+Vector3.UP*dt.y+lateral*dt.z
				var bitangent=axis*du.x+Vector3.UP*du.y+lateral*du.z
				var normal=tangent.cross(bitangent).normalized()
				if normal.y<0:normal=-normal
				tool.set_uv(Vector2(u,t))
				tool.set_normal(normal)
				tool.set_color(Color.WHITE.darkened(0.32*(1.0-t)))
				tool.add_vertex(root+axis*p.x+Vector3.UP*p.y+lateral*p.z)
