@tool
extends Area3D

@export_group("Appearance")

## Base colour for this wedge (multiplied with texture if set)
@export var wedge_color: Color = Color(0.78, 0.08, 0.08):
	set(v):
		wedge_color = v
		_rebuild_if_ready()

## Optional texture. Drag any Texture2D here from the FileSystem dock.
@export var wedge_texture: Texture2D = null:
	set(v):
		wedge_texture = v
		_rebuild_if_ready()

## Text shown at the wedge's midpoint
@export var label_text: String = "0":
	set(v):
		label_text = v
		if is_node_ready():
			_update_label()

@export_group("Geometry")

## Start of the wedge arc in degrees
@export var start_angle_deg: float = -15.0:
	set(v):
		start_angle_deg = v
		_rebuild_if_ready()

## End of the wedge arc in degrees
@export var end_angle_deg: float = 15.0:
	set(v):
		end_angle_deg = v
		_rebuild_if_ready()

## Distance from centre to the outer edge
@export var outer_radius: float = 4.0:
	set(v):
		outer_radius = v
		_rebuild_if_ready()

## Gap between adjacent wedges (degrees, split evenly on each side)
@export var gap_deg: float = 1.2:
	set(v):
		gap_deg = v
		_rebuild_if_ready()

# Set by RouletteTable; prevents setup() from overwriting hand-crafted appearance
var _is_custom: bool = false
var _rebuilding: bool = false
var _label: Label3D = null
var wedge_index: int = 0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

const WEDGE_SHADER := preload("res://shaders/wedge.gdshader")


func _rebuild_if_ready() -> void:
	if _rebuilding or not is_node_ready():
		return
	_rebuild()


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	_build_mesh()
	_build_collision()
	_update_label()


# Called by RouletteTable to position and (optionally) colour this wedge.
func setup(p_start: float, p_end: float, p_color: Color, p_index: int,
		p_radius: float, p_gap: float) -> void:
	_rebuilding = true
	start_angle_deg = p_start
	end_angle_deg   = p_end
	outer_radius    = p_radius
	gap_deg         = p_gap
	wedge_index     = p_index
	if not _is_custom:
		wedge_color = p_color
		label_text  = str(p_index)
	_rebuilding = false
	_rebuild_if_ready()


func _build_mesh() -> void:
	const ARC_SEGMENTS := 48
	var half_gap := gap_deg * 0.5
	var a_start  := start_angle_deg + half_gap
	var a_end    := end_angle_deg   - half_gap

	var verts   := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs     := PackedVector2Array()
	var indices := PackedInt32Array()

	# Centre vertex; UV maps the whole disc to [0,1]² so textures tile naturally
	verts.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	uvs.append(Vector2(0.5, 0.5))

	for i in range(ARC_SEGMENTS + 1):
		var t     := float(i) / ARC_SEGMENTS
		var angle := deg_to_rad(lerpf(a_start, a_end, t))
		var x     := cos(angle) * outer_radius
		var z     := sin(angle) * outer_radius
		verts.append(Vector3(x, 0.0, z))
		normals.append(Vector3.UP)
		uvs.append(Vector2(x / (outer_radius * 2.0) + 0.5,
						   z / (outer_radius * 2.0) + 0.5))

	for i in range(ARC_SEGMENTS):
		indices.append(0)
		indices.append(i + 1)
		indices.append(i + 2)

	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX]  = indices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh_instance.mesh = mesh

	var mat := ShaderMaterial.new()
	mat.shader = WEDGE_SHADER
	mat.set_shader_parameter("base_color",      wedge_color)
	mat.set_shader_parameter("hover_amount",    0.0)
	mat.set_shader_parameter("albedo_texture",  wedge_texture)
	mesh_instance.material_override = mat


func _build_collision() -> void:
	const ARC_SEGMENTS := 16
	var half_gap := gap_deg * 0.5
	var a_start  := start_angle_deg + half_gap
	var a_end    := end_angle_deg   - half_gap

	var points := PackedVector3Array()
	points.append(Vector3.ZERO)
	for i in range(ARC_SEGMENTS + 1):
		var t     := float(i) / ARC_SEGMENTS
		var angle := deg_to_rad(lerpf(a_start, a_end, t))
		points.append(Vector3(cos(angle) * outer_radius, 0.0, sin(angle) * outer_radius))

	var shape   := ConvexPolygonShape3D.new()
	shape.points = points
	collision_shape.shape    = shape
	collision_shape.disabled = false


func _update_label() -> void:
	if _label:
		remove_child(_label)
		_label.free()

	_label = Label3D.new()
	var mid_angle := deg_to_rad((start_angle_deg + end_angle_deg) * 0.5)
	var dist      := outer_radius * 0.65
	_label.position      = Vector3(cos(mid_angle) * dist, 0.06, sin(mid_angle) * dist)
	_label.text          = label_text
	_label.font_size     = 64
	_label.pixel_size    = 0.006
	_label.billboard     = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.modulate      = Color(1.0, 1.0, 0.85)
	add_child(_label)


func _on_mouse_entered() -> void:
	if Engine.is_editor_hint() or not mesh_instance.material_override:
		return
	mesh_instance.material_override.set_shader_parameter("hover_amount", 1.0)


func _on_mouse_exited() -> void:
	if Engine.is_editor_hint() or not mesh_instance.material_override:
		return
	mesh_instance.material_override.set_shader_parameter("hover_amount", 0.0)


func _on_input_event(_camera: Node, event: InputEvent,
		_pos: Vector3, _normal: Vector3, _idx: int) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.pressed:
		_animate_removal()


func _animate_removal() -> void:
	collision_shape.disabled = true
	set_process_input(false)
	var tween := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector3.ZERO, 0.28)
	await tween.finished
	get_parent().on_wedge_removed(self)
