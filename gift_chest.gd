extends Node3D

var world
var model: Node3D
var lid: Node3D
var marker: Button
var opened := false
var opening := false
var age := 0.0
const DURATION = 2.2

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
	marker.pressed.connect(open_chest)
	return true

func captures(p: Vector2) -> bool:
	return marker != null and marker.visible and marker.get_global_rect().has_point(p)

func open_chest():
	if opened or opening or not world.falls.recovered or world.falls.locked:
		return
	opening = true
	age = 0.0
	marker.hide()

func advance(dt: float):
	if not model or not marker:
		return
	if opening:
		age = minf(DURATION,age+dt)
		# Gentle hinge with a small ease at either end; the key stays with
		# the princess and the contents are intentionally left for later.
		lid.rotation.x = -deg_to_rad(68.)*smoothstep(0.,DURATION,age)
		if age>=DURATION:
			opening = false
			opened = true
		return
	if opened or not world.falls.recovered or world.falls.locked:
		marker.hide()
		return
	var anchor = global_position+Vector3.UP*.85
	var hero = world.princess.global_position
	if Vector2(hero.x-anchor.x,hero.z-anchor.z).length()>3.0 or world.cam.is_position_behind(anchor):
		marker.hide()
		return
	var pixel = world.cam.unproject_position(anchor)
	var bounds = Rect2(Vector2.ZERO,world.hud.size).grow(-marker.size.x*.46)
	marker.visible = bounds.has_point(pixel)
	if marker.visible:
		marker.position = pixel-marker.size*.5
		marker.pulse(dt)
