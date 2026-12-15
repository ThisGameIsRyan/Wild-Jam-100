extends Node3D

@onready var platform: AnimatableBody3D = $Platform
@onready var rope_container = $Platform/Ropes
var main_rope: MeshInstance3D

var is_platform_moving: bool = false
var lift_height: float = 0.0
var lift_speed: float = 0.5
var velocity: Vector3 = Vector3.ZERO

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


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	if Input.is_action_just_pressed("interact"):
		is_platform_moving = true
		platform.get_node("PlayerLock").disabled = false
	if is_platform_moving:
		velocity = velocity.move_toward(Vector3.DOWN * lift_speed, lift_speed * delta / 5.0)
		platform.position += velocity
		lift_height = - platform.position.y
		_update_ropes()


func _update_ropes() -> void:
	main_rope.end_point = Vector3(0, lift_height + 2.5, 0)
	main_rope.update_rope()

func play_sound():
	is_up = not is_up
