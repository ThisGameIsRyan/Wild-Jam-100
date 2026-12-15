extends Node3D

@onready var platform: AnimatableBody3D = $Platform
@onready var rope_container = $Platform/Ropes
@onready var player = get_tree().current_scene.get_node("Player")
var main_rope: MeshInstance3D

var is_platform_moving: bool = false
var is_in_sky: bool = true
var lift_height: float = 0.0
var lift_speed: float = 15.0
var velocity: float = 0.0

# sfx
@onready var rope_sound: AudioStreamPlayer3D = $RopeSound

@export var rope_up: AudioStream
@export var rope_down: AudioStream

var is_up := false

# Called when the node enters the scene tree for the first time.
func _ready():
	main_rope = rope_container.get_child(0)
	main_rope.start_point = Vector3(0, 2.0, 0)
	main_rope.subdivisions = 1
	
	for i in range(1, rope_container.get_child_count()):
		var rope = rope_container.get_child(i)
		rope.subdivisions = 1

		rope.end_point = Vector3(0, lift_height + 2, 0)

		var offset = Vector3(1.4, 0, 1.4).rotated(Vector3.UP, PI / 2 * (i - 1))

		rope.start_point = offset
		
		var rope_rotation = 90 * i - 45
		rope.start_rotation = rope_rotation
		rope.end_rotation = rope_rotation
		rope.update_rope()

	_update_ropes()


func _physics_process(delta):
	if Input.is_action_just_pressed("interact"):
		is_platform_moving = true
		# TODO: Make player not jump
		platform.get_node("PlayerLock").disabled = false
	
	if not is_platform_moving:
		return

	var target := 59.5 if is_in_sky else 0.0
	var acceleration = lift_speed / 2.0
	var remaining := absf(target - lift_height)

	var max_speed := minf(lift_speed, sqrt(2.0 * acceleration * remaining))
	velocity = minf(velocity + acceleration * delta, max_speed)
		
	lift_height = move_toward(lift_height, target, velocity * delta)
	platform.position.y = - lift_height
	_update_ropes()

	if lift_height == target:
		velocity = 0.0
		is_in_sky = not is_in_sky
		is_platform_moving = false
<<<<<<< Updated upstream
=======
		player.can_jump = true
>>>>>>> Stashed changes
		platform.get_node("PlayerLock").disabled = true


func _update_ropes() -> void:
	main_rope.end_point = Vector3(0, lift_height + 2.5, 0)
	main_rope.update_rope()

<<<<<<< Updated upstream
=======
func interact() -> void:
	if is_platform_moving:
		is_in_sky = !is_in_sky
		velocity = - velocity
	is_platform_moving = true
	player.can_jump = false
	platform.get_node("PlayerLock").disabled = false

>>>>>>> Stashed changes
func play_sound():
	is_up = not is_up
