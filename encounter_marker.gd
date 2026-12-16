extends Button

# A screen-space gold interaction glyph anchored to the ornament.
var clock = 0.0

func _ready():
	custom_minimum_size = Vector2(136,136)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Взять ключ"
	for state in ["normal","hover","pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())

func pulse(dt: float):
	clock += dt
	queue_redraw()

func _draw():
	var center = size*.5
	var amount = .5+.5*sin(clock*3.8)
	var gold = Color("ffc94f").lerp(Color("fff3b0"),amount*.55)
	# Soft halo with no extra lights or postprocessing.
	for i in range(12,0,-1):
		draw_circle(center,32.0+i*2.7+amount*4.0,Color(1,.64,.15,.012+amount*.006),true,-1,true)
	draw_circle(center,41.0+amount*3.0,Color(.16,.095,.025,.57),true,-1,true)
	draw_arc(center,43.0+amount*3.0,0,TAU,64,Color(1,.76,.28,.70+amount*.30),1.7,true)
	var scale_factor = .92+amount*.12
	draw_set_transform(center,0,Vector2.ONE*scale_factor)
	# Original stylized open palm below a luminous star.
	var star = PackedVector2Array()
	for i in 10:
		var angle = -PI*.5+TAU*i/10.0
		star.append(Vector2(0,-17)+Vector2(cos(angle),sin(angle))*(18.0 if i%2==0 else 8.0))
	draw_colored_polygon(star,Color("f8bb33").lerp(Color("fff5c7"),amount*.65))
	star.append(star[0])
	draw_polyline(star,Color("fff4ca"),1.8,true)
	var palm = PackedVector2Array([Vector2(-28,7),Vector2(-18,7),Vector2(-18,31),Vector2(-28,31)])
	var hand = PackedVector2Array([Vector2(-18,12),Vector2(-8,7),Vector2(-3,7),Vector2(8,12),Vector2(12,16),Vector2(11,20),Vector2(7,22),Vector2(-3,18)])
	var edge = PackedVector2Array([Vector2(12,16),Vector2(22,10),Vector2(27,10),Vector2(30,14),Vector2(18,26),Vector2(3,31),Vector2(-5,31),Vector2(-18,26)])
	for path in [palm,hand,edge]:
		draw_polyline(path,Color("8c5018"),6.0,true)
		draw_polyline(path,gold,3.5,true)
	for side in [-1,1]:
		draw_line(Vector2(side*22,-26),Vector2(side*26,-31),gold,2.5,true)
		draw_line(Vector2(side*23,-10),Vector2(side*28,-8),gold,2.5,true)
