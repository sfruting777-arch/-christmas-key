extends Control

class SpeedIcon extends Button:
 func _draw():
  var gold = Color("fff0c2")
  var c = size * 0.5 + Vector2(4,3)
  draw_arc(c,18.0,-2.62,2.62,40,gold,3.4,true)
  draw_line(c+Vector2(0,-18),c+Vector2(0,-24),gold,3.4,true)
  draw_line(c+Vector2(-5,-24),c+Vector2(5,-24),gold,4.0,true)
  for y in [-7,0,7]:
   var a = c+Vector2(-26,y)
   var b = c+Vector2(-13,y)
   draw_line(a,b,gold,3.2,true)
   draw_circle(a,1.6,gold,true,-1.0,true)
   draw_circle(b,1.6,gold,true,-1.0,true)
  draw_line(c,c+Vector2(9,-10),gold,3.5,true)
  draw_circle(c,3.5,gold,true,-1.0,true)

var slider: HSlider
var readout: Label
var icon: Button
var panel: PanelContainer
var active_touch = -1
var touch_slider = false
var mouse_slider = false
var world

func setup(w):
 world = w
 name = 'TemporarySpeedControl'
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 icon = SpeedIcon.new()
 icon.focus_mode = Control.FOCUS_NONE
 icon.tooltip_text = 'Скорость'
 add_child(icon)
 icon.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 icon.offset_left = -96
 icon.offset_right = -28
 icon.offset_top = 28
 icon.offset_bottom = 96
 var icon_style = StyleBoxFlat.new()
 icon_style.bg_color = Color(.07,.12,.19,.62)
 icon_style.border_color = Color(.98,.81,.47,.72)
 icon_style.set_border_width_all(2)
 icon_style.set_corner_radius_all(16)
 for state in ['normal','hover','pressed','focus','disabled']:
  icon.add_theme_stylebox_override(state,icon_style)
 # Pointer handling is shared with the world's touch controls.
 icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
 panel = PanelContainer.new()
 add_child(panel)
 panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
 panel.offset_left = -385
 panel.offset_right = -28
 panel.offset_top = 108
 panel.offset_bottom = 228
 panel.mouse_filter = Control.MOUSE_FILTER_STOP
 var style = StyleBoxFlat.new()
 style.bg_color = Color(.07,.12,.19,.72)
 style.border_color = Color(.98,.81,.47,.88)
 style.set_border_width_all(2)
 style.set_corner_radius_all(18)
 style.content_margin_left = 20
 style.content_margin_right = 20
 style.content_margin_top = 12
 style.content_margin_bottom = 12
 panel.add_theme_stylebox_override('panel',style)
 var box = VBoxContainer.new()
 box.mouse_filter = Control.MOUSE_FILTER_IGNORE
 box.add_theme_constant_override('separation',4)
 panel.add_child(box)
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
 slider.value = world.speed_multiplier*100.0
 slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 slider.custom_minimum_size = Vector2(300,45)
 slider.focus_mode = Control.FOCUS_NONE
 slider.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
 change_speed(slider.value)
 panel.hide()
 visibility_changed.connect(reset_when_hidden)

func change_speed(value: float):
 world.speed_multiplier = value/100.0
 readout.text = 'СКОРОСТЬ   %d%%' % int(value)

func reset_when_hidden():
 if not is_visible_in_tree():
  panel.hide()
  active_touch = -1
  touch_slider = false
  mouse_slider = false

func toggle_panel():
 panel.visible = not panel.visible

func captures(event: InputEvent) -> bool:
 if not is_visible_in_tree():
  return false
 if event is InputEventScreenTouch:
  if event.index == active_touch:
   if not event.pressed:
    active_touch = -1
    touch_slider = false
   return true
  if event.pressed and active_touch == -1:
   if icon.get_global_rect().has_point(event.position):
    active_touch = event.index
    toggle_panel()
    return true
   if panel.visible:
    if panel.get_global_rect().has_point(event.position):
     active_touch = event.index
     touch_slider = slider.get_global_rect().has_point(event.position)
     if touch_slider:
      set_from_touch(event.position)
     return true
    panel.hide()
 elif event is InputEventScreenDrag and event.index == active_touch:
  if touch_slider:
   set_from_touch(event.position)
  return true
 elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
  if not event.pressed:
   if mouse_slider:
    mouse_slider = false
    return true
  elif icon.get_global_rect().has_point(event.position):
   toggle_panel()
   return true
  elif panel.visible:
   if panel.get_global_rect().has_point(event.position):
    mouse_slider = slider.get_global_rect().has_point(event.position)
    if mouse_slider:
     set_from_touch(event.position)
    return true
   panel.hide()
 elif event is InputEventMouseMotion and mouse_slider and event.device != InputEvent.DEVICE_ID_EMULATION:
  set_from_touch(event.position)
  return true
 return false

func set_from_touch(p: Vector2):
 var rect = slider.get_global_rect()
 var t = clampf((p.x-rect.position.x)/maxf(rect.size.x,1.0),0.0,1.0)
 slider.value = roundf((100.0+200.0*t)/10.0)*10.0
