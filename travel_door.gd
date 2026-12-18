extends Button

func _ready():
	custom_minimum_size = Vector2(140, 140)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE
	tooltip_text = "Перейти в другую локацию"
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())

func _draw():
	var c := size * 0.5
	var gold := Color("f8d67f")
	# A little door glyph: arch, door panels and handle, without text.
	var outline := PackedVector2Array([c + Vector2(-18, 24), c + Vector2(-18, -9), c + Vector2(-15, -17), c + Vector2(-9, -22), c + Vector2(0, -24), c + Vector2(9, -22), c + Vector2(15, -17), c + Vector2(18, -9), c + Vector2(18, 24), c + Vector2(-18, 24)])
	draw_polyline(outline, Color(0.40, 0.24, 0.06, 0.75), 6.0, true)
	draw_polyline(outline, gold, 3.2, true)
	draw_line(c + Vector2(0, -21), c + Vector2(0, 22), Color(1.0, 0.88, 0.57, 0.65), 1.5, true)
	draw_circle(c + Vector2(10, 2), 2.5, gold, true, -1.0, true)
