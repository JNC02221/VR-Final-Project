extends StaticBody3D

@export var rim_radius := 0.237   # center of hoop to center of the metal tube
@export var tube_radius := 0.008  # thickness of the metal
@export var segments := 24

func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = tube_radius
	shape.height = 2.0 * rim_radius * tan(PI / segments) + 2.0 * tube_radius

	for i in segments:
		var angle := TAU * i / segments
		var radial := Vector3(cos(angle), 0, sin(angle))
		var tangent := Vector3(-sin(angle), 0, cos(angle))

		var col := CollisionShape3D.new()
		col.shape = shape
		# Capsules point along Y, so aim Y along the rim
		col.transform = Transform3D(
			Basis(radial, tangent, Vector3.DOWN),
			radial * rim_radius
		)
		add_child(col)

	var mat := PhysicsMaterial.new()
	mat.bounce = 0.4
	mat.friction = 0.5
	physics_material_override = mat
