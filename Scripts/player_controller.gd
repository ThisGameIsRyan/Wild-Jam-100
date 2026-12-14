extends CharacterBody3D

const SPEED := 3.0
const JUMP_VELOCITY := 4.5
const CAMERA_OFFSET := Vector3(0, 6, 10)
const CAMERA_START_ANGLE_X := -PI / 6
const CAMERA_START_ANGLE_Y := 0
const CAMERA_ANGLE_RANGE := -PI / 128

@export var can_jump = true

@onready var camera: Camera3D = $Camera3D
@onready var viewport_size: Vector2 = get_viewport().get_visible_rect().size

# audio vars
@export var step_interval := 0.5  # seconds between steps
var _step_timer := 0.0

@onready var floor_type: RayCast3D = $"Floor Type"

@onready var grass_step: AudioStreamPlayer3D = $Node3D/grass_step
@onready var wood_step: AudioStreamPlayer3D = $Node3D/wood_step

func _ready() -> void:
	camera.position = CAMERA_OFFSET
	camera.rotation.x = CAMERA_START_ANGLE_X

func _process(_delta: float) -> void:
	viewport_size = get_viewport().get_visible_rect().size

func _physics_process(delta):
	if can_jump and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y += JUMP_VELOCITY

	if not is_on_floor():
		velocity += get_gravity() * delta

	var input_direction = Input.get_vector("left", "right", "up", "down")
	var direction = (transform.basis * Vector3(input_direction.x, 0, input_direction.y)).normalized()
	if direction:
		velocity.x = velocity.move_toward(direction * SPEED, SPEED * delta * 5).x
		velocity.z = velocity.move_toward(direction * SPEED, SPEED * delta * 5).z
	else:
		velocity.x = velocity.move_toward(Vector3.ZERO, SPEED * delta * 3).x
		velocity.z = velocity.move_toward(Vector3.ZERO, SPEED * delta * 3).z

	move_and_slide()
	
	# footstep audio
	var moving := is_on_floor() and velocity.length() > 1
	if moving:
		_step_timer -= delta
		if _step_timer <= 0:
			play_step_sounds()
			_step_timer = step_interval
	else:
		_step_timer = 0


func _input(event):
	if event is InputEventMouseMotion:
		var relatve_mouse_position: Vector2 = event.position / viewport_size
		camera.rotation.x = lerp(CAMERA_START_ANGLE_X - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_X + CAMERA_ANGLE_RANGE, relatve_mouse_position.y)
		camera.rotation.y = lerp(CAMERA_START_ANGLE_Y - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_Y + CAMERA_ANGLE_RANGE, relatve_mouse_position.x)
		
		# print("Mouse Motion at: ", event.position / viewport_size)

func play_step_sounds():
	if floor_type.is_colliding():
		var collider = floor_type.get_collider()
		if collider.is_in_group("grass"):
			grass_step.play()
		if collider.is_in_group("wood"):
			wood_step.play()	
	
