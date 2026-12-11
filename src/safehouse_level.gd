class_name SafehouseLevel
extends Node3D

## Greybox safehouse: the planning hub. Planning table, wall map board,
## bunks and stash crates. All geometry is procedural BoxMesh.

var mesh_count: int = 0


func _ready() -> void:
	_build()


func _build() -> void:
	_box("Floor", Vector3(16, 1, 12), Vector3(0, -0.5, 0), Color(0.4, 0.35, 0.28))
	_box("WallNorth", Vector3(16, 4, 1), Vector3(0, 2, -6), Color(0.5, 0.45, 0.38))
	_box("WallSouth", Vector3(16, 4, 1), Vector3(0, 2, 6), Color(0.5, 0.45, 0.38))
	_box("WallWest", Vector3(1, 4, 12), Vector3(-8, 2, 0), Color(0.5, 0.45, 0.38))
	_box("WallEast", Vector3(1, 4, 12), Vector3(8, 2, 0), Color(0.5, 0.45, 0.38))
	_box("PlanningTable", Vector3(4, 1, 2.5), Vector3(0, 0.5, -2), Color(0.45, 0.3, 0.18))
	_box("MapBoard", Vector3(5, 3, 0.2), Vector3(0, 2.2, -5.4), Color(0.2, 0.45, 0.35))
	_box("BunkA", Vector3(3, 0.8, 1.2), Vector3(-6, 0.4, 3), Color(0.3, 0.35, 0.5))
	_box("BunkB", Vector3(3, 0.8, 1.2), Vector3(6, 0.4, 3), Color(0.3, 0.35, 0.5))
	_box("StashCrate", Vector3(1.5, 1.5, 1.5), Vector3(6.5, 0.75, -4), Color(0.6, 0.5, 0.2))
	_box("StashCrate2", Vector3(1.5, 1.5, 1.5), Vector3(6.5, 0.75, -2), Color(0.6, 0.5, 0.2))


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
