extends Node3D

@onready var platform: AnimatableBody3D = $Platform
@onready var lever: AnimatableBody3D = $Lever
@onready var lever_pivot: Node3D = $Lever/Lever/Pivot
@onready var rope_container = $Platform/Ropes
@onready var player = get_tree().current_scene.get_node("Player")
@onready var main_rope: MeshInstance3D = rope_container.get_child(0)

var is_platform_moving: bool = false
var is_in_sky: bool = true
var lift_height: float = 0.0
var lift_speed: float = 15.0
var velocity: float = 0.0

var flip_lever: bool = false

# sfx
@onready var rope_sound: AudioStreamPlayer3D = $RopeSound

@export var rope_up: AudioStream
@export var rope_down: AudioStream

# signals
signal finished
signal movement_start

# Called when the node enters the scene tree for the first time.
func _ready():
	platform.position = Vector3.ZERO
	lever.position = Vector3.ZERO
	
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

func _process(delta):
	lever_pivot.rotation.z = move_toward(lever_pivot.rotation.z, PI / 3.0, delta * 10.0) if flip_lever else move_toward(lever_pivot.rotation.z, -PI / 3.0, delta * 10.0)

func _physics_process(delta):
	if not is_platform_moving:
		return

	var target := 59.5 if is_in_sky else 0.0
	var acceleration = lift_speed / 2.0
	var remaining := absf(target - lift_height)

	var max_speed := minf(lift_speed, sqrt(2.0 * acceleration * remaining))
	velocity = minf(velocity + acceleration * delta, max_speed)
		
	lift_height = move_toward(lift_height, target, velocity * delta)
	platform.position.y = - lift_height
	lever.position.y = - lift_height
	_update_ropes()

	if lift_height == target:
		velocity = 0.0
		is_in_sky = not is_in_sky
		is_platform_moving = false
		player.can_jump = true
		platform.get_node("PlayerLock").disabled = true
		finished.emit()

func placement():
	_update_ropes()

func _update_ropes() -> void:
	main_rope.end_point = Vector3(0, lift_height + 2.5, 0)
	main_rope.update_rope()

func object_interact() -> void:
	if is_platform_moving:
		return

	if get_tree().current_scene.is_balloon_moving:
		is_in_sky = false
		velocity = 0.0
		is_platform_moving = true
		flip_lever = false
		movement_start.emit()
		return
	
	if is_platform_moving:
		is_in_sky = !is_in_sky
		velocity = - velocity
	is_platform_moving = true
	player.can_jump = false
	flip_lever = !flip_lever
	platform.get_node("PlayerLock").disabled = false
	movement_start.emit()
	play_sound()

func play_sound() -> void:
	if is_in_sky:
		rope_sound.stream = rope_up
	else:
		rope_sound.stream = rope_down
	rope_sound.play()
