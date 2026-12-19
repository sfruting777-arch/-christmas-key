extends Node3D

class PhotoHandButton extends Button:
	func _ready():
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Убрать фото"
		for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(state_name, StyleBoxEmpty.new())

	func _draw():
		var gold := Color("e9bd60")
		var edge := Color("fff0b8")
		draw_set_transform(size * 0.5 + Vector2(0, 2), 0.0, Vector2.ONE * 1.65)
		# Rounded palm and thumb, drawn directly so no image import is needed.
		var palm := PackedVector2Array([
			Vector2(-12, -4), Vector2(12, -4), Vector2(12, 11),
			Vector2(9, 19), Vector2(5, 22), Vector2(-4, 22),
			Vector2(-10, 18), Vector2(-19, 3), Vector2(-22, -3),
			Vector2(-20, -7), Vector2(-17, -7), Vector2(-12, -1)])
		draw_colored_polygon(palm, gold)
		for finger in [Vector3(-11, -17, 5), Vector3(-4, -23, 5), Vector3(3, -21, 5), Vector3(10, -15, 4)]:
			var half: float = finger.z * 0.5
			draw_rect(Rect2(finger.x - half, finger.y, finger.z, -finger.y + 1.0), gold)
			draw_circle(Vector2(finger.x, finger.y), half, gold, true, -1.0, true)
		draw_line(Vector2(-8, 9), Vector2(-2, 15), edge, 1.2, true)
		draw_line(Vector2(5, 10), Vector2(3, 15), edge, 1.2, true)

var world
var model: Node3D
var lid: Node3D
var marker: Button
var replay_button: Button
var opened := false
var opening := false
var age := 0.0
var photo: Sprite3D
var photo_view: Control
var photo_seen := false
var finale
const PHOTO_TEXTURE = preload("res://gift_photo.jpg")
const DURATION = 2.2
const INTERACT_RADIUS = 3.0

func setup(w) -> bool:
	world = w
	name = 'ChristmasGiftChest'
	var document = GLTFDocument.new()
	var state = GLTFState.new()
	var error = document.append_from_buffer(FileAccess.get_file_as_bytes('res://christmas_chest.glb'),'',state)
	if error != OK:
		push_warning('Could not load the Christmas chest: %s' % error)
		return false
	model = document.generate_scene(state,30,false,false)
	if not model:
		return false
	add_child(model)
	lid = model.find_child('ChestLid',true,false)
	if not lid:
		push_warning('Christmas chest lid is missing')
		return false
	marker = preload('res://encounter_marker.gd').new()
	marker.tooltip_text = 'Открыть сундук'
	world.hud.add_child(marker)
	marker.hide()
	marker.pressed.connect(interact)
	photo = Sprite3D.new()
	photo.texture = PHOTO_TEXTURE
	photo.pixel_size = 0.00032
	photo.position = Vector3(0.0, 0.475, 0.025)
	photo.rotation.x = -PI * 0.5
	photo.shaded = true
	add_child(photo)
	photo.hide()
	make_photo_view()
	make_replay_button()
	finale = preload("res://gift_finale.gd").new()
	add_child(finale)
	if not finale.setup(world, to_global(Vector3(0.0, 0.36, 0.0))):
		push_warning("Could not load the Christmas finale props")
		finale.queue_free()
		finale = null
	return true

func captures(p: Vector2) -> bool:
	return (marker != null and marker.visible and marker.get_global_rect().has_point(p)) or (can_replay() and replay_button != null and replay_button.visible and replay_button.get_global_rect().has_point(p))

func handle_photo_touch(p: Vector2) -> bool:
	if not photo_view.visible:
		return false
	var close_button := photo_view.get_node_or_null("PhotoHand") as Button
	if close_button != null and close_button.get_global_rect().has_point(p):
		close_photo()
		return true
	return false

func blocks_player() -> bool:
	return photo_view.visible or (finale != null and finale.active)

func interact():
	if not opened:
		open_chest()
	elif not photo_seen:
		marker.hide()
		clear_touch()
		world.princess.move_animation(0.0)
		photo_view.show()
	elif finale != null and not finale.complete and not finale.active:
		marker.hide()
		clear_touch()
		world.princess.move_animation(0.0)
		finale.start()

func make_replay_button():
	replay_button = Button.new()
	replay_button.text = "Повторить сцену"
	replay_button.add_theme_font_size_override("font_size", 27)
	replay_button.focus_mode = Control.FOCUS_NONE
	world.hud.add_child(replay_button)
	replay_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	replay_button.offset_left = -160
	replay_button.offset_right = 160
	replay_button.offset_top = -100
	replay_button.offset_bottom = -30
	replay_button.pressed.connect(replay_finale)
	replay_button.hide()

func can_replay() -> bool:
	if not is_visible_in_tree() or not is_instance_valid(finale) or not finale.complete or finale.active:
		return false
	if not is_instance_valid(photo_view) or photo_view.visible or not world.princess_ready:
		return false
	if not world.falls.entered or not world.falls.recovered or world.falls.locked:
		return false
	var offset = world.princess.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= INTERACT_RADIUS

func update_replay_visibility():
	if is_instance_valid(replay_button):
		replay_button.visible = can_replay()

func replay_finale():
	if not can_replay():
		return
	replay_button.hide()
	clear_touch()
	world.princess.move_animation(0.0)
	finale.start()

func clear_touch():
	world.left = -1
	world.right = -1
	world.stick = Vector2.ZERO
	world.hud.queue_redraw()

func make_photo_view():
	var overlay := ColorRect.new()
	overlay.color = Color(0.025, 0.038, 0.075, 0.89)
	world.hud.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	photo_view = overlay
	var picture := TextureRect.new()
	picture.texture = PHOTO_TEXTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(picture)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.set_anchor(SIDE_LEFT, 0.046, true)
	picture.set_anchor(SIDE_TOP, 0.045, true)
	picture.set_anchor(SIDE_RIGHT, 0.954, true)
	picture.set_anchor(SIDE_BOTTOM, 0.853, true)
	var close := PhotoHandButton.new()
	close.name = "PhotoHand"
	overlay.add_child(close)
	close.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	close.offset_left = -95
	close.offset_right = 95
	close.offset_top = -138
	close.offset_bottom = -10
	close.pressed.connect(close_photo)
	overlay.hide()

func close_photo():
	photo_view.hide()
	photo.hide()
	photo_seen = true
	if finale != null:
		finale.jar.show()
	clear_touch()

func open_chest():
	if opened or opening or not world.falls.recovered or world.falls.locked:
		return
	opening = true
	age = 0.0
	marker.hide()

func advance(dt: float):
	if not model or not marker:
		return
	if finale != null and finale.active:
		finale.advance(dt)
		return
	if photo_view.visible:
		return
	if opening:
		age = minf(DURATION,age+dt)
		lid.rotation.x = -deg_to_rad(68.)*smoothstep(0.,DURATION,age)
		if age>=DURATION:
			opening = false
			opened = true
			photo.show()
			marker.tooltip_text = "Взять фото"
		return
	if not world.falls.recovered or world.falls.locked or (photo_seen and (finale == null or finale.complete)):
		marker.hide()
		return
	var anchor = global_position+Vector3.UP*.85
	var hero = world.princess.global_position
	if Vector2(hero.x-anchor.x,hero.z-anchor.z).length()>INTERACT_RADIUS or world.cam.is_position_behind(anchor):
		marker.hide()
		return
	var pixel = world.cam.unproject_position(anchor)
	var bounds = Rect2(Vector2.ZERO,world.hud.size).grow(-marker.size.x*.46)
	marker.visible = bounds.has_point(pixel)
	if marker.visible:
		if photo_seen:
			marker.tooltip_text = "Взять подарок"
		marker.position = pixel-marker.size*.5
		marker.pulse(dt)
