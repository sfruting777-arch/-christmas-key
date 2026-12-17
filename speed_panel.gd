extends PanelContainer

var slider: HSlider
var readout: Label
var active_touch = -1
var world

func setup(w):
 world = w
 name = 'TemporarySpeedControl'
 set_anchors_preset(Control.PRESET_TOP_RIGHT)
 offset_left = -385
 offset_right = -28
 offset_top = 28
 offset_bottom = 148
 mouse_filter = Control.MOUSE_FILTER_STOP
 var style = StyleBoxFlat.new()
 style.bg_color = Color(.07,.12,.19,.72)
 style.border_color = Color(.98,.81,.47,.88)
 style.set_border_width_all(2)
 style.set_corner_radius_all(18)
 style.content_margin_left = 20
 style.content_margin_right = 20
 style.content_margin_top = 12
 style.content_margin_bottom = 12
 add_theme_stylebox_override('panel',style)
 var box = VBoxContainer.new()
 box.mouse_filter = Control.MOUSE_FILTER_IGNORE
 box.add_theme_constant_override('separation',4)
 add_child(box)
 readout = Label.new()
 readout.text = 'СКОРОСТЬ   100%'
 readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 readout.add_theme_font_size_override('font_size',23)
 readout.add_theme_color_override('font_color',Color('fff1d1'))
 readout.mouse_filter = Control.MOUSE_FILTER_IGNORE
 box.add_child(readout)
 slider = HSlider.new()
 slider.min_value = 100
 slider.max_value = 300
 slider.step = 10
 slider.value = 100
 slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 slider.custom_minimum_size = Vector2(300,45)
 slider.focus_mode = Control.FOCUS_NONE
 slider.mouse_filter = Control.MOUSE_FILTER_STOP
 var track = StyleBoxFlat.new()
 track.bg_color = Color(.76,.81,.88,.55)
 track.set_corner_radius_all(5)
 track.content_margin_top = 4
 track.content_margin_bottom = 4
 slider.add_theme_stylebox_override('slider',track)
 var filled = StyleBoxFlat.new()
 filled.bg_color = Color('f5ce79')
 filled.set_corner_radius_all(5)
 filled.content_margin_top = 4
 filled.content_margin_bottom = 4
 slider.add_theme_stylebox_override('grabber_area',filled)
 slider.value_changed.connect(change_speed)
 box.add_child(slider)

func change_speed(value: float):
 world.speed_multiplier = value/100.0
 readout.text = 'СКОРОСТЬ   %d%%' % int(value)

func captures(event: InputEvent) -> bool:
 if event is InputEventScreenTouch:
  if event.pressed and visible and get_global_rect().has_point(event.position):
   active_touch = event.index
   set_from_touch(event.position)
   return true
  if event.index == active_touch:
   if not event.pressed:active_touch = -1
   return true
 elif event is InputEventScreenDrag and event.index == active_touch:
  set_from_touch(event.position)
  return true
 return false

func set_from_touch(p: Vector2):
 var rect = slider.get_global_rect()
 var t = clampf((p.x-rect.position.x)/maxf(rect.size.x,1.0),0.0,1.0)
 slider.value = roundf((100.0+200.0*t)/10.0)*10.0
