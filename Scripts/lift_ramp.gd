extends StaticBody3D

@onready var ray: RayCast3D = $RayCast3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

# Called when the node enters the scene tree for the first time.
func _ready():
	_clear()

	var lift = get_parent().get_parent().get_parent()
	lift.movement_start.connect(_clear)
	lift.finished.connect(_get_ground)

func _get_ground():
	if ray.is_colliding() and ray.get_collider().is_in_group("grass"):
		visible = true
		collision_shape.disabled = false

func _clear():
	visible = false
	collision_shape.disabled = true
