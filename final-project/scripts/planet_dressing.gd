extends Node3D
# Builds the sky, light and scenery for a planet when the scene starts.
# Set "planet" on this node in the inspector: Earth or Mars.
# Press B on the right controller to go back to the planet menu.

@export_enum("Earth", "Mars") var planet: int = 0

const CLEAR_RADIUS := 18.0   # nothing is placed inside this, so the court stays open
const EDGE_RADIUS := 46.0    # the floor slab is 100 x 100, so stay inside it


func _ready():
    var mars = planet == 1
    _make_sky(mars)
    _make_sun(mars)
    _paint_floor(mars)
    _make_scenery(mars)
    _make_sign(mars)

    var right = get_node_or_null("../XROrigin3D/Right")
    if right:
        right.button_pressed.connect(_on_button)


func _on_button(button):
    if button == "by_button":
        get_tree().change_scene_to_file("res://scenes/PlanetSelect.tscn")


func _make_sky(mars):
    var sky_mat = ProceduralSkyMaterial.new()
    if mars:
        sky_mat.sky_top_color = Color(0.40, 0.27, 0.22)
        sky_mat.sky_horizon_color = Color(0.86, 0.63, 0.44)
        sky_mat.ground_horizon_color = Color(0.72, 0.46, 0.31)
        sky_mat.ground_bottom_color = Color(0.30, 0.15, 0.10)
    else:
        sky_mat.sky_top_color = Color(0.20, 0.40, 0.78)
        sky_mat.sky_horizon_color = Color(0.70, 0.82, 0.93)
        sky_mat.ground_horizon_color = Color(0.56, 0.62, 0.50)
        sky_mat.ground_bottom_color = Color(0.18, 0.26, 0.16)

    var sky = Sky.new()
    sky.sky_material = sky_mat

    var env = Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY

    var world = get_node_or_null("../WorldEnvironment")
    if world:
        world.environment = env


func _make_sun(mars):
    # Planet2 already has a light. Re-colour that one instead of adding a second.
    var sun = get_node_or_null("../WorldEnvironment/DirectionalLight3D")
    if sun == null:
        sun = DirectionalLight3D.new()
        add_child(sun)
    sun.shadow_enabled = true
    if mars:
        sun.light_color = Color(1.0, 0.88, 0.78)
        sun.light_energy = 0.8
        sun.rotation_degrees = Vector3(-28, 40, 0)
    else:
        sun.light_color = Color(1.0, 0.97, 0.90)
        sun.light_energy = 1.1
        sun.rotation_degrees = Vector3(-45, -30, 0)


func _paint_floor(mars):
    # Set at run time so the shared green.tres file is left alone.
    var ground = get_node_or_null("../WorldEnvironment/Ground/Floor")
    if ground:
        ground.material = _material(Color(0.52, 0.26, 0.16) if mars else Color(0.29, 0.44, 0.20))


func _make_scenery(mars):
    seed(20261209)
    var rock = _material(Color(0.46, 0.24, 0.17) if mars else Color(0.42, 0.42, 0.40))
    var hill = _material(Color(0.56, 0.31, 0.21) if mars else Color(0.30, 0.42, 0.38))

    # Hills around the horizon, so the edge of the floor is not the last thing you see.
    for i in 20:
        var angle = TAU * i / 20.0
        var dist = randf_range(62.0, 86.0)
        var wide = randf_range(18.0, 32.0)
        var tall = randf_range(6.0, 18.0)
        _add(SphereMesh.new(), hill, Vector3(cos(angle) * dist, 0, sin(angle) * dist), Vector3(wide, tall * 2, wide))

    for i in 30:
        var spot = _spot()
        var size = randf_range(0.3, 1.2)
        _add(SphereMesh.new(), rock, spot + Vector3(0, size * 0.3, 0), Vector3(size, size * 0.6, size))

    if mars:
        var dust = _material(Color(0.38, 0.18, 0.12))
        for i in 12:
            var spot = _spot()
            var wide = randf_range(2.0, 5.0)
            var crater = CylinderMesh.new()
            crater.top_radius = wide
            crater.bottom_radius = wide
            crater.height = 0.04
            _add(crater, dust, spot + Vector3(0, 0.02, 0), Vector3.ONE)

        var moon = _material(Color(0.68, 0.64, 0.60))
        moon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        _add(SphereMesh.new(), moon, Vector3(-70, 58, -95), Vector3(5, 4.4, 5.2))
        _add(SphereMesh.new(), moon, Vector3(88, 74, -40), Vector3(2.4, 2.2, 2.5))
    else:
        var bark = _material(Color(0.29, 0.20, 0.12))
        var leaves = _material(Color(0.16, 0.37, 0.14))
        for i in 14:
            var spot = _spot()
            var tall = randf_range(2.5, 4.5)
            var trunk = CylinderMesh.new()
            trunk.top_radius = 0.15
            trunk.bottom_radius = 0.2
            trunk.height = tall
            _add(trunk, bark, spot + Vector3(0, tall * 0.5, 0), Vector3.ONE)
            var crown = randf_range(1.2, 1.8)
            _add(SphereMesh.new(), leaves, spot + Vector3(0, tall + crown * 0.3, 0), Vector3(crown, crown * 1.1, crown))


func _make_sign(mars):
    var sign_text = Label3D.new()
    if mars:
        sign_text.text = "MARS\ngravity 3.71\npress B for the menu"
    else:
        sign_text.text = "EARTH\ngravity 9.8\npress B for the menu"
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


func _add(mesh, mat, pos, scale_to):
    var piece = MeshInstance3D.new()
    piece.mesh = mesh
    piece.material_override = mat
    piece.position = pos
    piece.scale = scale_to
    add_child(piece)
