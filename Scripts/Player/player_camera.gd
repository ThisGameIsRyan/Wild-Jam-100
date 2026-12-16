extends Camera3D

const CAMERA_OFFSET := Vector3(0, 6, 10)
const CAMERA_START_ANGLE_X := -PI / 6
const CAMERA_START_ANGLE_Y := 0
const CAMERA_ANGLE_RANGE := -PI / 128

@onready var current_scene = get_tree().current_scene
@onready var player = get_tree().current_scene.get_node("Player")
@onready var blueprint_raycast = $RayCast3D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	position = CAMERA_OFFSET
	rotation.x = CAMERA_START_ANGLE_X

	if current_scene.name == "AirBalloon":
		current_scene.get_node("UI/Blueprint").visible = current_scene.bluprint_mode
		if !current_scene.bluprint_mode:
			current_scene.clear_blueprint()
		blueprint_raycast.enabled = current_scene.bluprint_mode

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta) -> void:
	pass

func _physics_process(_delta: float) -> void:
	blueprint_raycast.global_position = global_position

func _input(event) -> void:
	if event is InputEventMouseMotion:
		var relatve_mouse_position: Vector2 = event.position / player.viewport_size
		rotation.x = lerp(CAMERA_START_ANGLE_X - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_X + CAMERA_ANGLE_RANGE, relatve_mouse_position.y)
		rotation.y = lerp(CAMERA_START_ANGLE_Y - CAMERA_ANGLE_RANGE, CAMERA_START_ANGLE_Y + CAMERA_ANGLE_RANGE, relatve_mouse_position.x)

		blueprint_raycast.target_position = project_ray_normal(event.position) * 150.0

	if current_scene.name == "AirBalloon" and Input.is_action_just_pressed("bluprint_mode") and current_scene.name == "AirBalloon":
		current_scene.bluprint_mode = !current_scene.bluprint_mode;
		current_scene.bluprint_ui.visible = current_scene.bluprint_mode
		if !current_scene.bluprint_mode:
			current_scene.clear_blueprint()
		blueprint_raycast.enabled = current_scene.bluprint_mode
