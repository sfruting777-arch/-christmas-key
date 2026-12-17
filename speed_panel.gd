extends PanelContainer

var slider: HSlider
var readout: Label
var active_touch = -1
var world
var place_button: Button
var active_place = false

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
 place_button = Button.new()
 place_button.text = 'ПОСТАВИТЬ БЕРЛОГУ ЗДЕСЬ'
 place_button.add_theme_font_size_override('font_size',18)
 place_button.custom_minimum_size = Vector2(300,48)
 place_button.focus_mode = Control.FOCUS_NONE
 place_button.mouse_filter = Control.MOUSE_FILTER_STOP
 place_button.pressed.connect(place_den)
 box.add_child(place_button)

func change_speed(value: float):
 world.speed_multiplier = value/100.0
 readout.text = 'СКОРОСТЬ   %d%%' % int(value)

func captures(event: InputEvent) -> bool:
 if event is InputEventScreenTouch:
  if event.pressed and visible and get_global_rect().has_point(event.position):
   active_touch = event.index
   active_place = place_button.get_global_rect().has_point(event.position)
   if active_place: place_den()
   else: set_from_touch(event.position)
   return true
  if event.index == active_touch:
   if not event.pressed:
    active_touch = -1
    active_place = false
   return true
 elif event is InputEventScreenDrag and event.index == active_touch:
  if not active_place: set_from_touch(event.position)
  return true
 return false

func set_from_touch(p: Vector2):
 var rect = slider.get_global_rect()
 var t = clampf((p.x-rect.position.x)/maxf(rect.size.x,1.0),0.0,1.0)
 slider.value = roundf((100.0+200.0*t)/10.0)*10.0

func place_den():
 if not world.falls.entered or world.falls.locked or world.falls.bear_den == null:
  place_button.text = 'ДОЙДИТЕ ДО ВОДОПАДА'
  return
 var den = world.falls.bear_den
 var p: Vector3 = world.princess.global_position
 den.global_position = Vector3(p.x,world.falls.height_at(p.x,p.z),p.z)
 den.global_rotation.y = world.princess.global_rotation.y
 var config = ConfigFile.new()
 config.set_value('den','x',den.global_position.x)
 config.set_value('den','z',den.global_position.z)
 config.set_value('den','yaw',den.global_rotation.y)
 var error = config.save('user://bear_den_placement.cfg')
 if error == OK:
  place_button.text = 'ГОТОВО: %.2f, %.2f / %.2f' % [p.x,p.z,den.global_rotation.y]
 else:
  place_button.text = 'НЕ СОХРАНЕНО: %s' % error
