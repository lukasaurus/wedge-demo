extends Node3D

## Emitted after any wedge is added or removed
signal wedge_count_changed(count: int)

const WedgeScene := preload("res://scenes/wedge.tscn")

## Number of wedges when no custom scenes are set
@export var initial_count: int = 12
@export var table_radius: float = 4.0
@export var gap_degrees: float = 1.2

## Drag custom wedge .tscn files here (one per wedge slot).
## If non-empty this overrides initial_count and each wedge uses its
## own exported colour/texture/label instead of the auto-generated defaults.
@export var custom_wedge_scenes: Array[PackedScene] = []

var wedges: Array[Node] = []


func _ready() -> void:
	var count := _effective_count()
	_build_table(count)
	_add_rim()
	_add_center_pin()


func _effective_count() -> int:
	return custom_wedge_scenes.size() if not custom_wedge_scenes.is_empty() else initial_count


func _build_table(count: int) -> void:
	var angle_step := 360.0 / count
	for i in range(count):
		_spawn_wedge(i, i * angle_step, (i + 1) * angle_step)


func _spawn_wedge(index: int, start_a: float, end_a: float) -> Node:
	var use_custom := index < custom_wedge_scenes.size() \
			and custom_wedge_scenes[index] != null
	var wedge: Node
	if use_custom:
		wedge = custom_wedge_scenes[index].instantiate()
		wedge._is_custom = true
	else:
		wedge = WedgeScene.instantiate()
	add_child(wedge)
	wedge.setup(start_a, end_a, _roulette_color(index), index, table_radius, gap_degrees)
	wedges.append(wedge)
	return wedge


func on_wedge_removed(wedge_node: Node) -> void:
	var idx := wedges.find(wedge_node)
	if idx < 0:
		return
	wedges.remove_at(idx)
	wedge_node.queue_free()
	_redistribute()
	wedge_count_changed.emit(wedges.size())


func add_wedge() -> void:
	var new_wedge := WedgeScene.instantiate()
	add_child(new_wedge)
	wedges.append(new_wedge)
	_redistribute()
	wedge_count_changed.emit(wedges.size())


func reset() -> void:
	for w in wedges:
		w.queue_free()
	wedges.clear()
	_build_table(_effective_count())
	wedge_count_changed.emit(wedges.size())


func _redistribute() -> void:
	if wedges.is_empty():
		return
	var count      := wedges.size()
	var angle_step := 360.0 / count
	for i in range(count):
		wedges[i].setup(
			i * angle_step,
			(i + 1) * angle_step,
			_roulette_color(i),
			i,
			table_radius,
			gap_degrees
		)


func _add_rim() -> void:
	var rim  := MeshInstance3D.new()
	add_child(rim)
	var mesh := TorusMesh.new()
	mesh.inner_radius    = table_radius + 0.04
	mesh.outer_radius    = table_radius + 0.32
	mesh.rings           = 16
	mesh.ring_segments   = 64
	rim.mesh             = mesh
	var mat              := StandardMaterial3D.new()
	mat.albedo_color     = Color(0.82, 0.68, 0.22)
	mat.roughness        = 0.25
	mat.metallic         = 0.85
	rim.material_override = mat


func _add_center_pin() -> void:
	var pin  := MeshInstance3D.new()
	add_child(pin)
	var mesh := CylinderMesh.new()
	mesh.top_radius      = 0.22
	mesh.bottom_radius   = 0.22
	mesh.height          = 0.12
	mesh.radial_segments = 32
	pin.mesh             = mesh
	pin.position.y       = 0.06
	var mat              := StandardMaterial3D.new()
	mat.albedo_color     = Color(0.82, 0.68, 0.22)
	mat.roughness        = 0.25
	mat.metallic         = 0.85
	pin.material_override = mat


func _roulette_color(index: int) -> Color:
	if index == 0:
		return Color(0.04, 0.48, 0.12)
	return Color(0.78, 0.08, 0.08) if index % 2 == 1 else Color(0.11, 0.11, 0.11)
