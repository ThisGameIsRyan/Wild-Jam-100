extends Node3D

@export var shadow_size: float = 0.4

@onready var raycast: RayCast3D = $RayCast3D
@onready var decal: Decal = $Decal

@onready var start_modulate: Color = decal.modulate

# Called when the node enters the scene tree for the first time.
func _ready():
	decal.size.x = shadow_size
	decal.size.z = shadow_size


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	if raycast.is_colliding():
		var ray_distance: float = raycast.global_position.distance_to(raycast.get_collision_point())
		decal.global_position = raycast.get_collision_point()
		
		var relative_ray_distance = ray_distance / raycast.target_position.length()

		decal.modulate = lerp(start_modulate, Color(1.0, 1.0, 1.0, 0.2), relative_ray_distance)

		var new_shadow_size = lerp(shadow_size, 0.0, relative_ray_distance)
		decal.size.x = new_shadow_size
		decal.size.z = new_shadow_size
