extends Node3D

@onready var rope_container = $Ropes
var main_rope: MeshInstance3D

var is_platform_moving: bool = true
var lift_height: float = 0.0


# Called when the node enters the scene tree for the first time.
func _ready():
	main_rope = rope_container.get_child(0)
	main_rope.end_point = Vector3(0, 2.5, 0)
	main_rope.subdivisions = 1
	
	for i in range(1, rope_container.get_child_count()):
		var rope = rope_container.get_child(i)
		rope.subdivisions = 1

		rope.end_point = Vector3(0, lift_height + 2, 0)
		print(rope.end_point)

		var offset = Vector3(1.4, 0, 1.4).rotated(Vector3.UP, PI / 2 * (i - 1))

		rope.start_point = offset
		
		var rope_rotation = 90 * i - 45
		rope.start_rotation = rope_rotation
		rope.end_rotation = rope_rotation
		rope.update_rope()

	_update_ropes()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if is_platform_moving:
		_update_ropes()


func _update_ropes() -> void:
	main_rope.start_point = Vector3(0, lift_height + 2, 0)
	main_rope.update_rope()
