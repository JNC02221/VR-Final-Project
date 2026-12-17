extends Node3D
# Builds the sky, light and scenery for a planet when the scene starts.
# Set "planet" on this node in the inspector.
# Press B on the right controller to go back to the planet menu.

@export_enum("Earth", "Mars", "Jupiter", "Moon") var planet: int = 0

const CLEAR_RADIUS := 18.0   # nothing is placed inside this, so the court stays open
const EDGE_RADIUS := 46.0    # the floor slab is 100 x 100, so stay inside it

var look = {}


func _ready():
	look = _look_of(planet)
	seed(20261216)
	_make_sky()
	_make_sun()
	_paint_floor()
	_make_mountains()
	_make_rocks()
	_make_extras()
	_make_sign()

	var right = get_node_or_null("../XROrigin3D/Right")
	if right:
		right.button_pressed.connect(_on_button)
		
	await get_tree().process_frame
	XRServer.center_on_hmd(XRServer.RESET_BUT_KEEP_TILT, true)


func _on_button(button):
	if button == "by_button":
		get_tree().change_scene_to_file("res://scenes/PlanetSelect.tscn")


# Everything that makes one planet look different from the others.
func _look_of(which):
	if which == 1:
		return {
			"name": "MARS", "gravity": "3.73",
			"sky_top": Color(0.40, 0.27, 0.22), "sky_low": Color(0.86, 0.63, 0.44),
			"haze": Color(0.72, 0.46, 0.31), "deep": Color(0.30, 0.15, 0.10),
			"sun": Color(1.0, 0.88, 0.78), "sun_power": 0.8, "sun_angle": Vector3(-28, 40, 0),
			"floor": Color(0.52, 0.26, 0.16), "rock": Color(0.46, 0.24, 0.17),
			"peak": Color(0.56, 0.31, 0.21), "cap": Color(0.86, 0.74, 0.62),
			"peaks": "rock", "snowy": false,
			"trees": 0, "craters": 14, "clouds": 0, "stars": 0,
		}
	if which == 2:
		return {
			"name": "JUPITER", "gravity": "24.79",
			"sky_top": Color(0.52, 0.36, 0.26), "sky_low": Color(0.94, 0.80, 0.62),
			"haze": Color(0.80, 0.62, 0.42), "deep": Color(0.44, 0.28, 0.20),
			"sun": Color(1.0, 0.92, 0.80), "sun_power": 0.7, "sun_angle": Vector3(-34, 20, 0),
			"floor": Color(0.62, 0.50, 0.38), "rock": Color(0.70, 0.58, 0.44),
			"peak": Color(0.90, 0.82, 0.70), "cap": Color(0.78, 0.44, 0.30),
			"peaks": "cloud", "snowy": false,
			"trees": 0, "craters": 0, "clouds": 16, "stars": 0,
		}
	if which == 3:
		return {
			"name": "THE MOON", "gravity": "1.62",
			"sky_top": Color(0.01, 0.01, 0.02), "sky_low": Color(0.04, 0.04, 0.06),
			"haze": Color(0.10, 0.10, 0.11), "deep": Color(0.02, 0.02, 0.03),
			"sun": Color(1.0, 1.0, 0.98), "sun_power": 1.5, "sun_angle": Vector3(-20, -55, 0),
			"floor": Color(0.40, 0.39, 0.37), "rock": Color(0.46, 0.45, 0.43),
			"peak": Color(0.38, 0.37, 0.35), "cap": Color(0.62, 0.61, 0.59),
			"peaks": "rock", "snowy": false,
			"trees": 0, "craters": 22, "clouds": 0, "stars": 60,
		}
	return {
		"name": "EARTH", "gravity": "9.8",
		"sky_top": Color(0.20, 0.40, 0.78), "sky_low": Color(0.70, 0.82, 0.93),
		"haze": Color(0.56, 0.62, 0.50), "deep": Color(0.18, 0.26, 0.16),
		"sun": Color(1.0, 0.97, 0.90), "sun_power": 1.1, "sun_angle": Vector3(-45, -30, 0),
		"floor": Color(0.29, 0.44, 0.20), "rock": Color(0.42, 0.42, 0.40),
		"peak": Color(0.30, 0.42, 0.38), "cap": Color(0.95, 0.96, 0.98),
		"peaks": "rock", "snowy": true,
		"trees": 16, "craters": 0, "clouds": 10, "stars": 0,
	}


func _make_sky():
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = look["sky_top"]
	sky_mat.sky_horizon_color = look["sky_low"]
	sky_mat.ground_horizon_color = look["haze"]
	sky_mat.ground_bottom_color = look["deep"]

	var sky = Sky.new()
	sky.sky_material = sky_mat

	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY

	var world = get_node_or_null("../WorldEnvironment")
	if world:
		world.environment = env


func _make_sun():
	# The scenes already have a light. Re-colour that one instead of adding a second.
	var sun = get_node_or_null("../WorldEnvironment/DirectionalLight3D")
	if sun == null:
		sun = DirectionalLight3D.new()
		add_child(sun)
	sun.shadow_enabled = true
	sun.light_color = look["sun"]
	sun.light_energy = look["sun_power"]
	sun.rotation_degrees = look["sun_angle"]


func _paint_floor():
	# Set at run time so the shared material files are left alone.
	var ground = get_node_or_null("../WorldEnvironment/Ground/Floor")
	if ground:
		ground.material = _material(look["floor"])


# A ring of mountains around the court. Cones on the rocky worlds, piled-up
# cloud banks on Jupiter.
func _make_mountains():
	var stone = _material(look["peak"])
	var snow = _material(look["cap"])
	var cloudy = look["peaks"] == "cloud"

	for i in 26:
		var angle = TAU * i / 26.0 + randf_range(-0.07, 0.07)
		var dist = randf_range(58.0, 88.0)
		var tall = randf_range(14.0, 38.0)
		var wide = randf_range(14.0, 28.0)
		var here = Vector3(cos(angle) * dist, 0, sin(angle) * dist)

		if cloudy:
			# Three fat blobs stacked up, so it reads as a tower of cloud.
			for step in 3:
				var lift = tall * (0.18 + 0.28 * step)
				var puff = wide * (1.0 - 0.22 * step)
				_add(SphereMesh.new(), stone, here + Vector3(0, lift, 0), Vector3(puff, puff * 0.55, puff))
			continue

		var cone = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = wide * 0.5
		cone.height = tall
		_add(cone, stone, here + Vector3(0, tall * 0.5 - 1.0, 0), Vector3.ONE)

		# Snow on the tall ones only, so the range does not look uniform.
		if look["snowy"] and tall > 26.0:
			var cap = CylinderMesh.new()
			cap.top_radius = 0.0
			cap.bottom_radius = wide * 0.14
			cap.height = tall * 0.26
			_add(cap, snow, here + Vector3(0, tall * 0.87 - 1.0, 0), Vector3.ONE)

	# Lower hills in front of the peaks, so the horizon has two layers.
	var hill = _material(look["peak"].lightened(0.08))
	for i in 18:
		var angle = TAU * i / 18.0 + randf_range(-0.1, 0.1)
		var dist = randf_range(48.0, 58.0)
		var wide = randf_range(14.0, 26.0)
		var tall = randf_range(4.0, 11.0)
		_add(SphereMesh.new(), hill, Vector3(cos(angle) * dist, 0, sin(angle) * dist), Vector3(wide, tall * 2, wide))


func _make_rocks():
	var rock = _material(look["rock"])
	for i in 34:
		var spot = _spot()
		var size = randf_range(0.3, 1.4)
		_add(SphereMesh.new(), rock, spot + Vector3(0, size * 0.3, 0), Vector3(size, size * 0.6, size))


func _make_extras():
	if look["craters"] > 0:
		var dust = _material(look["floor"].darkened(0.3))
		for i in look["craters"]:
			var spot = _spot()
			var wide = randf_range(2.0, 5.5)
			var dish = CylinderMesh.new()
			dish.top_radius = wide
			dish.bottom_radius = wide
			dish.height = 0.04
			_add(dish, dust, spot + Vector3(0, 0.02, 0), Vector3.ONE)

	if look["trees"] > 0:
		var bark = _material(Color(0.29, 0.20, 0.12))
		var leaves = _material(Color(0.16, 0.37, 0.14))
		for i in look["trees"]:
			var spot = _spot()
			var tall = randf_range(2.5, 4.5)
			var trunk = CylinderMesh.new()
			trunk.top_radius = 0.15
			trunk.bottom_radius = 0.2
			trunk.height = tall
			_add(trunk, bark, spot + Vector3(0, tall * 0.5, 0), Vector3.ONE)
			var crown = randf_range(1.2, 1.8)
			_add(SphereMesh.new(), leaves, spot + Vector3(0, tall + crown * 0.3, 0), Vector3(crown, crown * 1.1, crown))

	if look["clouds"] > 0:
		var puff = _glow(Color(1, 1, 1) if planet == 0 else Color(0.96, 0.88, 0.74))
		for i in look["clouds"]:
			var angle = randf_range(0.0, TAU)
			var dist = randf_range(40.0, 90.0)
			var high = randf_range(26.0, 44.0)
			_add(SphereMesh.new(), puff, Vector3(cos(angle) * dist, high, sin(angle) * dist),
				Vector3(randf_range(8.0, 16.0), 2.4, randf_range(6.0, 12.0)))

	if look["stars"] > 0:
		var spark = _glow(Color(1, 1, 1))
		for i in look["stars"]:
			var up = randf_range(0.15, 1.0)
			var around = randf_range(0.0, TAU)
			var ring = sqrt(1.0 - up * up)
			_add(SphereMesh.new(), spark,
				Vector3(ring * cos(around), up, ring * sin(around)) * 200.0,
				Vector3.ONE * randf_range(0.9, 2.2))

	# Something to look at in the sky, different on each world.
	if planet == 1:
		var moon = _glow(Color(0.68, 0.64, 0.60))
		_add(SphereMesh.new(), moon, Vector3(-70, 58, -95), Vector3(5, 4.4, 5.2))
		_add(SphereMesh.new(), moon, Vector3(88, 74, -40), Vector3(2.4, 2.2, 2.5))
	elif planet == 2:
		# The Great Red Spot, turning slowly on the horizon.
		var spot_mat = _glow(Color(0.74, 0.33, 0.22))
		_add(SphereMesh.new(), spot_mat, Vector3(-40, 52, -120), Vector3(34, 16, 34))
	elif planet == 3:
		# Earth, hanging still in the sky the way it does from the Moon.
		var home = _glow(Color(0.24, 0.45, 0.72))
		_add(SphereMesh.new(), home, Vector3(-62, 66, -110), Vector3(16, 16, 16))
		var land = _glow(Color(0.26, 0.52, 0.28))
		_add(SphereMesh.new(), land, Vector3(-58, 68, -103), Vector3(7, 5, 3))


func _make_sign():
	var sign_text = Label3D.new()
	sign_text.text = look["name"] + "\ngravity " + look["gravity"] + "\npress B on the right controller for the menu"
	sign_text.font_size = 90
	sign_text.pixel_size = 0.004
	sign_text.outline_size = 16
	sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_text.position = Vector3(0, 4.0, -14)
	add_child(sign_text)


# A random spot on the ground, outside the court but still on the floor.
func _spot():
	var angle = randf_range(0.0, TAU)
	var dist = randf_range(CLEAR_RADIUS, EDGE_RADIUS)
	return Vector3(cos(angle) * dist, 0, sin(angle) * dist)


func _material(colour):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	return mat


# For things in the sky, which should not be shaded by the sun.
func _glow(colour):
	var mat = _material(colour)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _add(mesh, mat, pos, scale_to):
	var piece = MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = mat
	piece.position = pos
	piece.scale = scale_to
	add_child(piece)
