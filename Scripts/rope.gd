extends MeshInstance3D

@export var end_point: Vector3 = Vector3.ZERO
@export var start_point: Vector3 = Vector3.ZERO
@export var end_rotaion: float = 0
@export var start_rotaion: float = 0
@export var subdivisions: int = 2

var distance_to_end: float = 0
var segment_size: float = 0

var mat = preload("res://Assets/Shaders/rope.tres")

# Called when the node enters the scene tree for the first time.
func _ready():
	# start_point = get_parent().position + Vector3(0, 0.9, 0)
	distance_to_end = start_point.distance_to(end_point)
	segment_size = distance_to_end / float(subdivisions)

	var vertices: PackedVector3Array = _get_points()
	var uvs = PackedVector2Array()
	var indices := PackedInt32Array()
	
	for i in range(subdivisions):
		var index: int = i * 2
		indices.append_array([index, index + 1, index + 2, index + 1, index + 3, index + 2])
		
	for i in range(subdivisions + 1):
		var v: float = 1 - i / float(subdivisions)
		uvs.append(Vector2(1, v))
		uvs.append(Vector2(0, v))

	var array_mesh = ArrayMesh.new()
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	array_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	
	array_mesh.surface_set_material(0, mat)

	mesh = array_mesh

	# transform 3D

func _get_points() -> PackedVector3Array:
	var vertices = PackedVector3Array()
	var direction = end_point - start_point
	var angle = Vector2(direction.x, direction.y).angle() - PI / 2
	var side = Vector3(0.05, 0, 0).rotated(Vector3.BACK, angle)
	var start_side = side.rotated(direction.normalized(), deg_to_rad(start_rotaion))
	var end_side = side.rotated(direction.normalized(), deg_to_rad(end_rotaion))

	for i in range(subdivisions + 1):
		var offset_pos = lerp(start_point, end_point, i / float(subdivisions))
		side = lerp(start_side, end_side, i / float(subdivisions))
		vertices.push_back(offset_pos + side)
		vertices.push_back(offset_pos - side)

	return vertices
