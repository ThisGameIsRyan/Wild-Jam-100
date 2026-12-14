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

func _ready() -> void:
	camera.position = CAMERA_OFFSET
	camera.rotation.x = CAMERA_START_ANGLE_X

func _process(_delta: float) -> void:
	if get_viewport().get_visible_rect().size != viewport_size:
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


func _input(event):
	if event is InputEventMouseMotion:
		var relatve_mouse_position: Vector2 = event.position / viewport_size
		camera.rotation.x = lerp(CAMERA_START_ANGLE_X - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_X + CAMERA_ANGLE_RANGE, relatve_mouse_position.y)
		camera.rotation.y = lerp(CAMERA_START_ANGLE_Y - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_Y + CAMERA_ANGLE_RANGE, relatve_mouse_position.x)
		
		# print("Mouse Motion at: ", event.position / viewport_size)
