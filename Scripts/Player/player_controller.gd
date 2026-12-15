extends CharacterBody3D

const SPEED := 3.0
const JUMP_VELOCITY := 4.5
const CAMERA_OFFSET := Vector3(0, 6, 10)
const CAMERA_START_ANGLE_X := -PI / 6
const CAMERA_START_ANGLE_Y := 0
const CAMERA_ANGLE_RANGE := -PI / 128

@export var can_jump = true

@export var hit_delay := 0.0 # seconds

@onready var camera: Camera3D = $PlayerCamera
@onready var viewport_size: Vector2 = get_viewport().get_visible_rect().size

# audio vars
@export var step_interval := 0.5 # seconds between steps
var _step_timer := 0.0

@onready var floor_type_detector: RayCast3D = $FloorTypeDetector

@onready var grass_step: AudioStreamPlayer3D = $FootstepSounds/grass_step
@onready var wood_step: AudioStreamPlayer3D = $FootstepSounds/wood_step

#Resource hitting
var resources_in_range: Array[Node3D] = []
var can_hit := true
var time_since_last_hit := 0.5
var combo_comp : ComboComponent

func _ready() -> void:
	camera.position = CAMERA_OFFSET
	camera.rotation.x = CAMERA_START_ANGLE_X

	combo_comp = get_node("ComboComponent")

func _process(_delta: float) -> void:
	if get_viewport().get_visible_rect().size != viewport_size:
		viewport_size = get_viewport().get_visible_rect().size
	
	if (not can_hit):
		time_since_last_hit += _delta
		if (time_since_last_hit > hit_delay):
			can_hit = true
			time_since_last_hit = 0.0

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
	
	if Input.is_action_just_pressed("interact"):
		if (can_hit and !resources_in_range.is_empty()):
			var closest_resource: Node3D
			var closest_dist: float = INF # so much higher than the interact radius will ever be
			for resource_node in resources_in_range:
				if (resource_node.position.distance_to(position) < closest_dist):
					closest_resource = resource_node
					closest_dist = resource_node.position.distance_to(position)
			if (closest_resource != null and closest_resource.has_method("interact")):
				closest_resource.interact(combo_comp.current_combo, self)
				can_hit = false

func play_step_sounds():
	if floor_type_detector.is_colliding():
		var collider = floor_type_detector.get_collider()
		if collider.is_in_group("grass"):
			grass_step.play()
		if collider.is_in_group("wood"):
			wood_step.play()

func _on_area_3d_body_entered(body: Node3D) -> void:
	var parent_ref = body.get_parent()
	if (parent_ref):
		if (parent_ref.has_method("interact")):
			resources_in_range.append(parent_ref)


func _on_area_3d_body_exited(body: Node3D) -> void:
	var parent_ref = body.get_parent()
	if (parent_ref):
		if (parent_ref.has_method("interact")):
			if (parent_ref in resources_in_range):
				resources_in_range.erase(parent_ref)

func handle_minigame_end(damage: ResourceMinigame.DamageType):
	combo_comp.process_input(damage)
