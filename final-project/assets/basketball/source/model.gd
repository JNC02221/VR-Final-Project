extends Node3D

func _ready():
	print("Size check running on: ", name)
	var meshes = find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		print("No meshes found under this node")
	for m in meshes:
		var size = m.get_aabb().size * m.global_transform.basis.get_scale()
		print(m.name, " size in meters: ", size)
