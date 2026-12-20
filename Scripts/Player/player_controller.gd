extends CharacterBody3D

#const SPEED := 3.0
const JUMP_VELOCITY := 4.5

@export var can_jump = true

@export var hit_delay := 0.0 # seconds

@onready var camera: Camera3D = $PlayerCamera
@onready var viewport_size: Vector2 = get_viewport().get_visible_rect().size

var trail_direction := Vector3.ZERO

# replace speed constant with below
# speed can change with # of items being carried
@export var moveSpeed := 3
@export var strength := 10

@export var acceleration := 5
@export var deceleration := 3

@export var jointScene: PackedScene
@onready var area: Area3D = $Area3D

# @onready var line_mesh: MeshInstance3D = $LineMesh
@export var rope_scene: PackedScene
var rope_list: Array[Node3D] = []
var beak_offset: Vector3

@export var spring_strength := 0.35
@export var spring_damping := 8.0
@export var spring_length := 0.75

# list tracking resources
var itemList: Array[RigidBody3D] = []
var jointList: Array[Generic6DOFJoint3D] = []

# audio vars
@export var step_interval := 0.5 # seconds between steps
var _step_timer := 0.0

@onready var floor_type_detector: RayCast3D = $FloorTypeDetector

@onready var grass_step: AudioStreamPlayer3D = $FootstepSounds/grass_step
@onready var wood_step: AudioStreamPlayer3D = $FootstepSounds/wood_step

# Resource hitting
var resources_in_range: Array[Node3D] = []
var can_hit := true
var time_since_last_hit := 0.5
var combo_comp: ComboComponent

# Objects Interaction
var objects_in_range: Array[Node3D] = []

func _ready() -> void:
	combo_comp = get_node("ComboComponent")

	# var material := StandardMaterial3D.new()
	# material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# material.albedo_color = Color.CYAN
	# line_mesh.material_override = material

func _process(_delta: float) -> void:
	if get_viewport().get_visible_rect().size != viewport_size:
		viewport_size = get_viewport().get_visible_rect().size
	
	if (not can_hit):
		time_since_last_hit += _delta
		if (time_since_last_hit > hit_delay):
			can_hit = true
			time_since_last_hit = 0.0

	update_connection_lines()

func _physics_process(delta):
	beak_offset = Vector3(-0.65, 0.13, 0) if AnimationState.is_facing_left != AnimationState.is_pulling else Vector3(0.65, 0.13, 0)

	# Spring physics for carried resources
	var spring_acceleration = spring_strength / 5.0

	var horizontalVelocity := Vector3(velocity.x, 0, velocity.z)
	if horizontalVelocity.length_squared() > 0.1:
		trail_direction = - horizontalVelocity.normalized()

	for item in itemList:
		if not is_instance_valid(item):
			continue

		if item.global_position.distance_to(global_position + beak_offset) < spring_length:
			continue

		# Spring force toward trailing position
		var offset = global_position - item.global_position + beak_offset
		var max_speed := minf(spring_strength, sqrt(2.0 * spring_acceleration * offset.length()))

		# Apply spring force
		item.linear_velocity += item.global_position.direction_to(global_position + beak_offset) * max_speed

		# Apply dampining
		var damping_force = 1.0 - spring_damping * delta
		item.linear_velocity.x *= damping_force
		item.linear_velocity.z *= damping_force

	
	if can_jump and is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y += JUMP_VELOCITY

	if not is_on_floor():
		velocity += get_gravity() * delta

	# Carry multiplier
	var carryMultiplier := 1.0
	if strength > 0:
		carryMultiplier = max(1.0 - float(itemList.size()) / float(strength), 0.0)

	var currentSpeed := moveSpeed * carryMultiplier

	var input_direction = Input.get_vector("left", "right", "up", "down")
	var direction = (transform.basis * Vector3(input_direction.x, 0, input_direction.y)).normalized()
	
	if direction:
		# velocity.x = velocity.move_toward(direction * SPEED, SPEED * delta * 5).x
		# velocity.z = velocity.move_toward(direction * SPEED, SPEED * delta * 5).z
		horizontalVelocity = horizontalVelocity.move_toward(direction * currentSpeed, moveSpeed * delta * acceleration)
	else:
		# velocity.x = velocity.move_toward(Vector3.ZERO, SPEED * delta * 3).x
		# velocity.z = velocity.move_toward(Vector3.ZERO, SPEED * delta * 3).z
		horizontalVelocity = horizontalVelocity.move_toward(Vector3.ZERO, moveSpeed * delta * deceleration)

	velocity.x = horizontalVelocity.x
	velocity.z = horizontalVelocity.z

	move_and_slide()

	if input_direction.x < 0.0:
		AnimationState.is_facing_left = true
	elif input_direction.x > 0.0:
		AnimationState.is_facing_left = false
		

	if input_direction.length_squared() > 0.1 and AnimationState.is_idle:
		AnimationState.is_idle = false
		AnimationState.start_walk.emit()
	elif input_direction.length_squared() <= 0.0 and !AnimationState.is_idle:
		AnimationState.is_idle = true
		AnimationState.start_idle.emit()
	
	# footstep audio
	var moving := is_on_floor() and velocity.length() > 1
	if moving:
		_step_timer -= delta
		if _step_timer <= 0:
			play_step_sounds()
			_step_timer = step_interval
	else:
		_step_timer = 0

func _input(_event):
	if Input.is_action_just_pressed("interact"):
		if (can_hit and !resources_in_range.is_empty()):
			var closest_resource: Node3D
			var closest_dist: float = INF # so much higher than the interact radius will ever be
			for resource_node in resources_in_range:
				if (resource_node.position.distance_squared_to(position) < closest_dist):
					closest_resource = resource_node
					closest_dist = resource_node.position.distance_squared_to(position)
			if (closest_resource != null and closest_resource.has_method("interact")):
				closest_resource.interact(combo_comp.current_combo, self)
				can_hit = false
				get_viewport().set_input_as_handled()
		elif !objects_in_range.is_empty():
			var closest_object: Node3D
			var closest_dist: float = INF
			for object_node in objects_in_range:
				if object_node.position.distance_squared_to(position) < closest_dist:
					closest_object = object_node
					closest_dist = object_node.position.distance_squared_to(position)
			if (closest_object != null and closest_object.has_method("object_interact")):
				closest_object.object_interact()
				can_hit = false
				get_viewport().set_input_as_handled()
	if Input.is_action_just_pressed("drop"):
		RemoveItem()
		get_viewport().set_input_as_handled()

# connecting and releasing resources
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		# print("INTERACT PRESSED!")
		var items := area.get_overlapping_bodies()
		# print("Detected ", items.size())
		
		# print("")
		for item in items:
			# print("Connecting to: ", item.name)
			# print("Class: ", item.get_class())
			# print("Is RigidBody3D: ", item is RigidBody3D)
			# if !itemList.has(item):
			if item is RigidBody3D and not itemList.has(item):
			# if item is StaticBody3D and not itemList.has(item):
				# print("Connecting to: ", item.name)
				ConnectItem(item)
				return

func ConnectItem(item: RigidBody3D) -> void:
	if itemList.size() >= strength:
		return

	if itemList.has(item):
		return

	item.sleeping = false
	itemList.append(item)

	# Play grab animation
	if !AnimationState.is_pulling:
		AnimationState.start_grab.emit()

	var rope = rope_scene.instantiate()

	# Set endpoints before adding to the scene
	rope.start_point = global_position
	rope.end_point = item.global_position
	rope.width = 0.075
	rope.use_world = true

	get_tree().current_scene.add_child(rope)

	rope_list.append(rope)

	# Generate rope after initialization
	rope.update_rope()

func RemoveItem() -> void:
	if itemList.is_empty():
		return

	var furthest_index: int = 0
	var max_distance: float = 0.0
	for i in itemList.size():
		var test_distance = itemList[i].global_position.distance_squared_to(global_position)
		if test_distance > max_distance:
			furthest_index = i
			max_distance = test_distance

	itemList.remove_at(furthest_index)

	if itemList.is_empty():
		AnimationState.is_pulling = false
		AnimationState.stop_grab.emit()

	if not rope_list.is_empty():
		var rope = rope_list.pop_at(furthest_index)

		if is_instance_valid(rope):
			rope.queue_free()

func update_connection_lines():
	for i in range(itemList.size()):
		if i >= rope_list.size():
			continue

		var item = itemList[i]
		var rope = rope_list[i]

		if not is_instance_valid(item) or not is_instance_valid(rope):
			continue

		# Update endpoints
		rope.start_point = global_position + beak_offset
		rope.end_point = item.global_position

		# Regenerate mesh
		rope.update_rope()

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
		elif (parent_ref.has_method("object_interact")):
			objects_in_range.append(parent_ref)


func _on_area_3d_body_exited(body: Node3D) -> void:
	var parent_ref = body.get_parent()
	if (parent_ref):
		if (parent_ref.has_method("interact")):
			if (parent_ref in resources_in_range):
				resources_in_range.erase(parent_ref)
		elif (parent_ref.has_method("object_interact")):
			if objects_in_range.has(parent_ref):
				objects_in_range.erase(parent_ref)

func handle_minigame_end(damage: ResourceMinigame.DamageType):
	combo_comp.process_input(damage)
