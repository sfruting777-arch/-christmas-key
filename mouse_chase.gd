extends Node

const END_Z = -42.0
const SAMPLE = .25
const LEAD = 4.40
const MAX_DISTANCE = 6.8
const MAX_SPEED = 1.60
var world
var mouse
var tracks
var route = PackedVector3Array()
var distances = PackedFloat32Array()
var progress = 0.0
var segment = 0
var previous_player = Vector3.ZERO
var previous_progress = 0.0
var start_segment = 0
var active = false
var arrived = false
var wait_time = 0.0
var glance = 0.0
var final_sprint = false
var hidden_in_forest = false

func setup(w,actor,footprints):
	world = w
	mouse = actor
	tracks = footprints

func build_route(start: Vector3):
	route.clear()
	distances.clear()
	# The princess approaches from +Z. The mouse now goes around the east
	# side of the Christmas tree and continues into the unvisited -Z forest.
	var approach = world.princess.position
	route.append(approach)
	distances.append(0.0)
	var bypass = world.point(4.84,5.88)
	for end in [bypass,start]:
		var from = route[-1]
		var steps = maxi(1,ceili(Vector2(end.x-from.x,end.z-from.z).length()/SAMPLE))
		for i in range(1,steps+1):
			var p = from.lerp(end,float(i)/steps)
			append_point(world.point(p.x,p.z))
	start_segment = route.size()-1
	var guides = PackedVector3Array([
		bypass,start,world.point(5.12,3.4),world.point(4.25,2.8),
		world.point(2.25,1.05),world.point(world.path_x(-1.0),-1.0),
		world.point(world.path_x(-3.0),-3.0)
	])
	# Smooth the corners around the tree and merge into the existing path.
	for i in range(1,guides.size()-2):
		var a = guides[i-1]
		var b = guides[i]
		var c = guides[i+1]
		var d = guides[i+2]
		var count = maxi(4,ceili(b.distance_to(c)/SAMPLE))
		for j in range(1,count+1):
			var t = float(j)/count
			var p = b.cubic_interpolate(c,a,d,t)
			append_point(world.point(p.x,p.z))
	var z = -1.0-SAMPLE
	while z>END_Z:
		append_point(world.point(world.path_x(z),z))
		z-=SAMPLE
	append_point(world.point(world.path_x(END_Z),END_Z))
	# The last metres veer into the forest instead of stopping on the trail.
	append_point(world.point(world.path_x(END_Z-1.0)+2.8,END_Z-1.0))

func append_point(p: Vector3):
	var last = route[route.size()-1]
	var length_m = Vector2(p.x-last.x,p.z-last.z).length()
	distances.append(distances[distances.size()-1]+length_m)
	route.append(p)

func begin():
	build_route(mouse.position)
	segment = start_segment
	progress = distances[segment]
	previous_player = world.princess.position
	previous_progress = player_projection(previous_player).x
	active = true
	arrived = false
	wait_time = 0.0
	glance = 0.0
	final_sprint = false
	hidden_in_forest = false
	mouse.show()
	mouse.rotation.y = heading()
	mouse.set_running(false)

func heading() -> float:
	var a = route[segment]
	var b = route[mini(segment+1,route.size()-1)]
	return atan2(b.x-a.x,b.z-a.z)

func player_projection(p: Vector3) -> Vector2:
	# Project onto nearby route segments, including the diagonal bypass.
	var best = INF
	var at = previous_progress
	var q = Vector2(p.x,p.z)
	for i in route.size()-1:
		if absf(p.z-route[i].z)>5.0:
			continue
		var a = Vector2(route[i].x,route[i].z)
		var b = Vector2(route[i+1].x,route[i+1].z)
		var d = b-a
		var t = clampf((q-a).dot(d)/maxf(d.length_squared(),.000001),0,1)
		var error = q.distance_squared_to(a+d*t)
		if error<best:
			best = error
			at = lerpf(distances[i],distances[i+1],t)
	return Vector2(at,sqrt(best))

func advance(dt: float):
	if not active:
		return
	var p: Vector3 = world.princess.position
	var projection = player_projection(p)
	var current_progress = projection.x
	var player_step = current_progress-previous_progress
	previous_progress = current_progress
	var travelled = Vector2(p.x-previous_player.x,p.z-previous_player.z).length()
	previous_player = p
	var gap = progress-current_progress
	var distance = Vector2(mouse.position.x-p.x,mouse.position.z-p.z).length()
	var on_path = projection.y<2.55
	var speed = travelled/maxf(dt,.001)
	var forward_speed = player_step/maxf(dt,.001)
	var target = minf(distances[distances.size()-1],current_progress+LEAD)
	var move = 0.0
	var remaining = distances[distances.size()-1]-progress
	# Once the princess is close to the final trees, the mouse breaks away.
	# The sprint continues even if the player pauses, then waits out of sight.
	if not final_sprint and remaining < 7.0 and distance < 6.8 and on_path and speed > .045:
		final_sprint = true
	if final_sprint and not hidden_in_forest:
		move = minf(3.6*maxf(1.0,world.speed_multiplier)*dt,remaining)
	elif on_path and distance<MAX_DISTANCE*maxf(1.0,world.speed_multiplier) and speed>.045 and forward_speed>.035 and progress<target:
		var pace = clampf(forward_speed+maxf(0.0,LEAD-gap)*1.8,.24,MAX_SPEED*maxf(1.0,world.speed_multiplier))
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
		if not hidden_in_forest:
			hidden_in_forest = true
			mouse.hide()
		var goal = world.point(world.path_x(END_Z),END_Z)
		if Vector2(p.x-goal.x,p.z-goal.z).length()<2.5:
			active = false
			arrived = true
