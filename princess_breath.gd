extends Node3D

const POOL_SIZE = 8
const PUFF_LIFE = 1.25 * 0.85
const VAPOR_INTENSITY = 0.85
const PEAK_OPACITY = 0.28
const FIRST_BREATH_DELAY = 0.7
const BREATH_PERIOD = 3.5
const PUFF_INTERVAL = 0.105
var puffs: Array[MeshInstance3D] = []
var materials: Array[StandardMaterial3D] = []
var origins: Array[Vector3] = []
var directions: Array[Vector3] = []
var drift: Array[float] = []
var age: Array[float] = []
var next_slot = 0
var breath_timer = FIRST_BREATH_DELAY
var next_puff = 0.0
var puffs_left = 0
var emitted_count = 0

func prepare():
	# One feathered, irregular vapor texture shared by all eight billboards.
	var img = Image.create(64,64,false,Image.FORMAT_RGBA8)
	var noise = FastNoiseLite.new()
	noise.seed = 5617
	noise.frequency = 0.11
	for y in 64:
		for x in 64:
			var p = Vector2((x+0.5)/32.0-1.0,(y+0.5)/32.0-1.0)
			var r = p.length()
			var wisps = 0.68+noise.get_noise_2d(x,y)*0.48
			var alpha = exp(-4.7*r*r)*(1.0-smoothstep(0.62,1.0,r))*wisps
			img.set_pixel(x,y,Color(1,1,1,clampf(alpha,0,1)))
	img.generate_mipmaps()
	var texture = ImageTexture.create_from_image(img)
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE
	for i in POOL_SIZE:
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = texture
		mat.albedo_color = Color(0.88,0.94,1.0,0.0)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var puff = MeshInstance3D.new()
		puff.name = "Vapor%d" % i
		puff.mesh = quad
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visible = false
		puff.top_level = true
		add_child(puff)
		puffs.append(puff)
		materials.append(mat)
		origins.append(Vector3.ZERO)
		directions.append(Vector3.BACK)
		drift.append(0.0)
		age.append(PUFF_LIFE)

func emit_puff(mouth: Vector3, forward: Vector3):
	var i = next_slot
	next_slot = (next_slot+1)%POOL_SIZE
	origins[i] = mouth
	directions[i] = forward
	drift[i] = sin(float(emitted_count)*2.39996)
	age[i] = 0.0
	puffs[i].global_position = mouth
	puffs[i].scale = Vector3.ONE*0.045
	materials[i].albedo_color.a = 0.0
	puffs[i].visible = true
	emitted_count += 1

func advance(dt: float, still: bool, mouth: Vector3, forward: Vector3):
	for i in POOL_SIZE:
		if age[i]>=PUFF_LIFE:
			continue
		age[i] = minf(PUFF_LIFE,age[i]+dt)
		if age[i]>=PUFF_LIFE:
			puffs[i].visible = false
			continue
		var t = age[i]/PUFF_LIFE
		var side = directions[i].cross(Vector3.UP)
		puffs[i].global_position = origins[i]+directions[i]*(0.36*t-0.09*t*t)*VAPOR_INTENSITY+Vector3.UP*(0.075*t+0.03*t*t)+side*drift[i]*0.048*t
		puffs[i].scale = Vector3.ONE*lerpf(0.045,0.24*VAPOR_INTENSITY,pow(t,0.74))
		var opacity = PEAK_OPACITY*smoothstep(0.0,0.10,t)*(1.0-smoothstep(0.14,1.0,t))
		materials[i].albedo_color = Color(0.88,0.94,1.0,opacity)
	if not still:
		breath_timer = FIRST_BREATH_DELAY
		puffs_left = 0
		next_puff = 0.0
		return
	breath_timer -= dt
	if breath_timer<=0.0:
		breath_timer += BREATH_PERIOD
		puffs_left = 5
		next_puff = 0.0
	if puffs_left>0:
		next_puff -= dt
		if next_puff<=0.0:
			emit_puff(mouth,forward)
			puffs_left -= 1
			next_puff += PUFF_INTERVAL
