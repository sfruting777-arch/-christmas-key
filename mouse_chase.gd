extends Node

const END_Z = 42.0
const SAMPLE = .25
const LEAD = 2.40
const MAX_DISTANCE = 4.8
const MAX_SPEED = 1.60
var world
var mouse
var tracks
var route = PackedVector3Array()
var distances = PackedFloat32Array()
var progress = 0.0
var segment = 0
var previous_player = Vector3.ZERO
var active = false
var arrived = false
var wait_time = 0.0
var glance = 0.0
var notice: Label
var notice_time = 0.0

func setup(w,actor,footprints,label):
	world = w
	mouse = actor
	tracks = footprints
	notice = label

func build_route(start: Vector3):
	route.clear()
	distances.clear()
	route.append(start)
	distances.append(0.0)
	var z = start.z+SAMPLE
	while z<END_Z:
		var blend = smoothstep(0.0,2.4,z-start.z)
		var x = lerpf(start.x,world.path_x(z),blend)
		append_point(world.point(x,z))
		z+=SAMPLE
	append_point(world.point(world.path_x(END_Z),END_Z))

func append_point(p: Vector3):
	var last = route[route.size()-1]
	var length_m = Vector2(p.x-last.x,p.z-last.z).length()
	distances.append(distances[distances.size()-1]+length_m)
	route.append(p)

func begin():
	build_route(mouse.position)
	progress = 0.0
	segment = 0
	previous_player = world.princess.position
	active = true
	arrived = false
	wait_time = 0.0
	glance = 0.0
	mouse.rotation.y = heading()
	mouse.set_running(false)

func heading() -> float:
	var a = route[segment]
	var b = route[mini(segment+1,route.size()-1)]
	return atan2(b.x-a.x,b.z-a.z)

func player_progress(p: Vector3) -> float:
	if p.z<route[0].z:
		return p.z-route[0].z
	var index = clampi(floori((p.z-route[0].z)/SAMPLE),0,route.size()-2)
	var a = route[index]
	var b = route[index+1]
	var t = clampf((p.z-a.z)/maxf(b.z-a.z,.0001),0,1)
	return lerpf(distances[index],distances[index+1],t)

func advance(dt: float):
	if notice_time>0.0:
		notice_time-=dt
		if notice_time<=0:
			notice.hide()
	if not active:
		return
	var p: Vector3 = world.princess.position
	var current_progress = player_progress(p)
	var player_step = current_progress-player_progress(previous_player)
	var travelled = Vector2(p.x-previous_player.x,p.z-previous_player.z).length()
	previous_player = p
	var gap = progress-current_progress
	var distance = Vector2(mouse.position.x-p.x,mouse.position.z-p.z).length()
	var on_path = absf(p.x-world.path_x(p.z))<2.55
	var speed = travelled/maxf(dt,.001)
	var forward_speed = player_step/maxf(dt,.001)
	var target = minf(distances[distances.size()-1],current_progress+LEAD)
	var move = 0.0
	if on_path and distance<MAX_DISTANCE and speed>.045 and forward_speed>.035 and progress<target:
		var pace = clampf(forward_speed+maxf(0.0,LEAD-gap)*1.8,.24,MAX_SPEED)
		move = minf(pace*dt,target-progress)
	if move>.0001:
		wait_time = 0.0
		glance = 0.0
		mouse.set_running(true)
		mouse.animator.speed_scale = clampf(move/maxf(dt,.001)*1.85,.65,2.8)
		var original: Vector3 = mouse.position
		progress += move
		while segment<route.size()-2 and progress>distances[segment+1]:
			segment+=1
		var t = clampf((progress-distances[segment])/maxf(distances[segment+1]-distances[segment],.0001),0.0,1.0)
		var next = route[segment].lerp(route[segment+1],t)
		mouse.position = world.point(next.x,next.z)
		mouse.rotation.y = lerp_angle(mouse.rotation.y,heading(),1.0-exp(-14.0*dt))
		tracks.travel(original,mouse.position)
	else:
		mouse.set_running(false)
		wait_time += dt
		# Glance toward the princess without turning the useful key out of sight.
		var desired = .7+.22*sin(wait_time*1.7) if wait_time>.40 else 0.0
		var next_glance = lerpf(glance,desired,1.0-exp(-5.0*dt))
		if absf(next_glance-glance)>.0005:
			glance = next_glance
			mouse.look_back(glance)
	if progress>=distances[distances.size()-1]-.002:
		mouse.set_running(false)
		if distance<2.5:
			active = false
			arrived = true
			notice.text = "Мышка привела тебя к краю леса"
			notice.show()
			notice_time = 3.5
