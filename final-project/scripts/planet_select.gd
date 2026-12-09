extends Node3D
# Planet menu. Two planets float in front of you. Point the right controller at
# one and pull the trigger to go there.

const SCENES = [
    "res://Final_Project.tscn",
    "res://Planet2.tscn",
    "res://scenes/test-balls-targets.tscn",
]
const RADIUS := 0.42
const DISTANCE := -2.8
const HEIGHT := 1.55

var globes = []
var areas = []
var names = []
var ray: RayCast3D
var beam: MeshInstance3D
var hovered = -1
var loading = false


func _ready():
    var xr = XRServer.find_interface("OpenXR")
    if xr and xr.is_initialized():
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
        get_viewport().use_xr = true
    else:
        print("OpenXR not initialized, please check if your headset is connected")

    _make_space()
    _make_text("CHOOSE A PLANET", 96, Vector3(0, 2.45, DISTANCE), Color(1, 1, 1))
    _make_text("point with the right hand, pull the trigger", 44, Vector3(0, 0.62, DISTANCE), Color(0.70, 0.74, 0.82))
    _make_planet(-1.35, "EARTH", "9.8 - normal shots", Color(0.21, 0.47, 0.72), Color(0.24, 0.55, 0.26))
    _make_planet(0.0, "MARS", "3.71 - the ball floats", Color(0.76, 0.35, 0.20), Color(0.55, 0.24, 0.14))
    _make_planet(1.35, "TEST COURT", "balls and targets", Color(0.42, 0.46, 0.42), Color(0.28, 0.32, 0.29))
    _make_pointer()

    var right = get_node_or_null("XROrigin3D/Right")
    if right:
        right.button_pressed.connect(_on_button)


func _make_space():
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.02, 0.02, 0.05)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.36, 0.38, 0.46)
    var world = WorldEnvironment.new()
    world.environment = env
    add_child(world)

    # Two lights so the planets look round instead of like flat circles.
    var key = DirectionalLight3D.new()
    key.rotation_degrees = Vector3(-18, 35, 0)
    key.light_energy = 1.3
    add_child(key)

    var fill = DirectionalLight3D.new()
    fill.rotation_degrees = Vector3(-10, -130, 0)
    fill.light_energy = 0.25
    fill.light_color = Color(0.7, 0.78, 1.0)
    add_child(fill)

    var star_mat = StandardMaterial3D.new()
    star_mat.albedo_color = Color(1, 1, 1)
    star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    seed(99221)
    for i in 80:
        var up = randf_range(-1.0, 1.0)
        var around = randf_range(0.0, TAU)
        var ring = sqrt(1.0 - up * up)
        var star = MeshInstance3D.new()
        star.mesh = SphereMesh.new()
        star.material_override = star_mat
        star.position = Vector3(ring * cos(around), up, ring * sin(around)) * 60.0
        star.scale = Vector3.ONE * randf_range(0.15, 0.4)
        add_child(star)


func _make_planet(side, title, blurb, base_colour, patch_colour):
    var where = Vector3(side, HEIGHT, DISTANCE)

    var ball = SphereMesh.new()
    ball.radius = RADIUS
    ball.height = RADIUS * 2
    var globe = MeshInstance3D.new()
    globe.mesh = ball
    globe.material_override = _material(base_colour)
    globe.position = where
    add_child(globe)

    # Continents. They are children of the globe, so they turn with it.
    var patch_mat = _material(patch_colour)
    for i in 6:
        var up = randf_range(-0.75, 0.75)
        var around = randf_range(0.0, TAU)
        var ring = sqrt(1.0 - up * up)
        var patch = MeshInstance3D.new()
        patch.mesh = SphereMesh.new()
        patch.material_override = patch_mat
        patch.position = Vector3(ring * cos(around), up, ring * sin(around)) * RADIUS * 0.94
        var size = randf_range(0.3, 0.6) * RADIUS
        patch.scale = Vector3(size, size * 0.7, size)
        globe.add_child(patch)

    var label = _make_text(title, 72, where + Vector3(0, -RADIUS - 0.22, 0), Color(1, 1, 1))
    _make_text(blurb, 38, where + Vector3(0, -RADIUS - 0.40, 0), Color(0.76, 0.79, 0.86))

    # Hit target, a bit bigger than the globe so aiming is forgiving.
    var shape = SphereShape3D.new()
    shape.radius = RADIUS * 1.35
    var collider = CollisionShape3D.new()
    collider.shape = shape
    var area = Area3D.new()
    area.position = where
    area.add_child(collider)
    add_child(area)

    globes.append(globe)
    areas.append(area)
    names.append(label)


func _make_pointer():
    var right = get_node_or_null("XROrigin3D/Right")
    if right == null:
        return

    ray = RayCast3D.new()
    ray.target_position = Vector3(0, 0, -10)
    ray.collide_with_areas = true
    ray.collide_with_bodies = false
    right.add_child(ray)

    var line = CylinderMesh.new()
    line.top_radius = 0.004
    line.bottom_radius = 0.004
    line.height = 1.0
    var beam_mat = StandardMaterial3D.new()
    beam_mat.albedo_color = Color(0.55, 0.78, 1.0)
    beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    beam = MeshInstance3D.new()
    beam.mesh = line
    beam.material_override = beam_mat
    beam.rotation_degrees = Vector3(-90, 0, 0)   # cylinders stand up, the ray points forward
    right.add_child(beam)


func _process(delta):
    for globe in globes:
        globe.rotate_y(delta * 0.3)

    if ray == null:
        return

    var found = -1
    var reach = 10.0
    if ray.is_colliding():
        var hit = ray.get_collider()
        for i in areas.size():
            if areas[i] == hit:
                found = i
        reach = ray.global_position.distance_to(ray.get_collision_point())

    beam.scale = Vector3(1, reach, 1)
    beam.position = Vector3(0, 0, -reach * 0.5)

    if found != hovered:
        hovered = found
        for i in globes.size():
            var on = i == hovered
            globes[i].scale = Vector3.ONE * (1.15 if on else 1.0)
            names[i].modulate = Color(1.0, 0.92, 0.55) if on else Color(1, 1, 1)


func _on_button(button):
    if loading or button != "trigger_click" or hovered < 0:
        return
    loading = true
    get_tree().change_scene_to_file(SCENES[hovered])


func _make_text(words, size, where, colour):
    var label = Label3D.new()
    label.text = words
    label.font_size = size
    label.pixel_size = 0.0022
    label.outline_size = 10
    label.modulate = colour
    label.position = where
    add_child(label)
    return label


func _material(colour):
    var mat = StandardMaterial3D.new()
    mat.albedo_color = colour
    mat.roughness = 0.88
    return mat
