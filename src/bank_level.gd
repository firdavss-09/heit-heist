class_name BankLevel
extends Node3D

## Greybox bank level. All geometry is procedural BoxMesh (no external assets):
## floor, walls, vault, counter, entrance, and the 3 casing weak-point markers
## (SewerMarker, VentMarker, GuardShiftMarker) carrying "weak_point" metadata.

var mesh_count: int = 0


func _ready() -> void:
	_build()


func _build() -> void:
	_box("Floor", Vector3(30, 1, 20), Vector3(0, -0.5, 0), Color(0.45, 0.45, 0.5))
	_box("WallNorth", Vector3(30, 5, 1), Vector3(0, 2.5, -10), Color(0.6, 0.58, 0.5))
	_box("WallSouth", Vector3(30, 5, 1), Vector3(0, 2.5, 10), Color(0.6, 0.58, 0.5))
	_box("WallWest", Vector3(1, 5, 20), Vector3(-15, 2.5, 0), Color(0.6, 0.58, 0.5))
	_box("WallEast", Vector3(1, 5, 20), Vector3(15, 2.5, 0), Color(0.6, 0.58, 0.5))
	_box("Vault", Vector3(8, 4, 6), Vector3(10, 2, -6), Color(0.35, 0.38, 0.45))
	_box("VaultDoor", Vector3(0.4, 3, 2), Vector3(5.8, 1.5, -6), Color(0.2, 0.2, 0.25))
	_box("Counter", Vector3(12, 1.2, 1.5), Vector3(-5, 0.6, 2), Color(0.55, 0.4, 0.25))
	_box("Entrance", Vector3(4, 3.5, 0.5), Vector3(0, 1.75, 10), Color(0.25, 0.45, 0.6))
	_box("Roof", Vector3(30, 0.5, 20), Vector3(0, 5.25, 0), Color(0.4, 0.4, 0.45))
	var sewer := _box("SewerMarker", Vector3(1.5, 0.3, 1.5), Vector3(-13, 0.15, 8), Color(0.2, 0.8, 0.3))
	sewer.set_meta("weak_point", "sewer")
	var vent := _box("VentMarker", Vector3(1.5, 0.3, 1.5), Vector3(10, 5.6, -6), Color(0.2, 0.8, 0.3))
	vent.set_meta("weak_point", "ventilation")
	var shift := _box("GuardShiftMarker", Vector3(1.5, 0.3, 1.5), Vector3(-13, 0.15, -8), Color(0.2, 0.8, 0.3))
	shift.set_meta("weak_point", "guard_shift")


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
