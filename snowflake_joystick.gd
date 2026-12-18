extends RefCounted

# Pure cosmetic touch indicator: the original 62-unit steering range stays intact.
const RADIUS = 44.0
const SHADES = [
	Color("f8d88f"), # up: warm gold
	Color("82e6ff"), # right: glacial blue
	Color("c1a0ff"), # down: amethyst
	Color("97f4d4"), # left: mint
]

static func tint(direction: Vector2) -> Color:
	var phase = fposmod(direction.angle()+PI/2.0,TAU)/(PI/2.0)
	var index = floori(phase)%4
	var blend = smoothstep(0.0,1.0,phase-floorf(phase))
	var color = SHADES[index].lerp(SHADES[(index+1)%4],blend)
	return Color("f5e5bc").lerp(color,smoothstep(0.0,0.28,direction.length()))

static func crystal_line(hud: Control, a: Vector2, b: Vector2, color: Color, width: float):
	# Dark fine edging keeps the bright crystal legible over snow as well as stone.
	hud.draw_line(a,b,Color(0.025,0.06,0.13,0.46),width+3.5,true)
	hud.draw_line(a,b,Color(color.r,color.g,color.b,0.15),width+13.0,true)
	hud.draw_line(a,b,Color(color.r,color.g,color.b,0.26),width+6.5,true)
	hud.draw_line(a,b,color,width,true)
	hud.draw_line(a,b,color.lerp(Color.WHITE,0.57),maxf(1.0,width*0.42),true)

static func paint(hud: Control, origin: Vector2, direction: Vector2):
	var center = origin+direction*62.0
	var color = tint(direction)
	# A small luminous haze, never a permanent joystick circle.
	for i in range(9,0,-1):
		hud.draw_circle(center,RADIUS*(0.48+i*0.115),Color(color.r,color.g,color.b,0.019))
	var rotation = 0.0 if direction.length_squared()<0.001 else direction.angle()+PI/2.0
	for i in 6:
		var axis = Vector2.UP.rotated(i*TAU/6.0+rotation)
		crystal_line(hud,center,center+axis*RADIUS,color,3.8)
		for distance in [0.48,0.76]:
			var fork = center+axis*RADIUS*distance
			for side in [-1,1]:
				var twig = axis.rotated(side*PI/3.0)*RADIUS*0.23
				crystal_line(hud,fork,fork+twig,color,2.8)
		var tip = center+axis*RADIUS
		hud.draw_circle(tip,2.2,color.lerp(Color.WHITE,0.68),true,-1.0,true)
	hud.draw_circle(center,6.0,color,true,-1.0,true)
	hud.draw_circle(center,3.0,Color.WHITE,true,-1.0,true)
