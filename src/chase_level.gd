class_name ChaseLevel
extends Node3D

## Greybox pursuit area: a long road, flanking buildings, roadblocks and two
## simple box cars (red robber car, blue police car). All procedural BoxMesh.

var mesh_count: int = 0


func _ready() -> void:
	_build()


func _build() -> void:
	_box("Road", Vector3(12, 0.2, 120), Vector3(0, 0.1, 0), Color(0.2, 0.2, 0.22))
	_box("GroundLeft", Vector3(20, 0.2, 120), Vector3(-16, 0.1, 0), Color(0.3, 0.35, 0.3))
	_box("GroundRight", Vector3(20, 0.2, 120), Vector3(16, 0.1, 0), Color(0.3, 0.35, 0.3))
	for i in range(5):
		var z := -50.0 + float(i) * 25.0
		_box("BuildingL%d" % i, Vector3(8, 10, 12), Vector3(-12, 5, z), Color(0.5, 0.45, 0.4))
		_box("BuildingR%d" % i, Vector3(8, 10, 12), Vector3(12, 5, z), Color(0.45, 0.5, 0.45))
	_box("Roadblock", Vector3(10, 1.2, 1), Vector3(0, 0.6, -40), Color(0.8, 0.5, 0.1))
	_box("RobberCar", Vector3(2, 1, 4.5), Vector3(-2, 0.8, 20), Color(0.8, 0.15, 0.15))
	_box("CopCar", Vector3(2, 1, 4.5), Vector3(2, 0.8, 32), Color(0.15, 0.3, 0.8))


func _box(box_name: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mi.set_surface_override_material(0, mat)
	mi.position = pos
	add_child(mi)
	mesh_count += 1
	return mi
