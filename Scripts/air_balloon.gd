extends Node3D

@export var ambience: AmbienceProfile

@onready var player: CharacterBody3D = $Player
@onready var player_camera: Camera3D = $Player/PlayerCamera
@onready var blueprint_raycast: RayCast3D = $Player/PlayerCamera/RayCast3D

const adjacent_directions: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var placeables_info: Array

var placeables_scenes: Array[PackedScene]
var placeables_proxy_scenes: Dictionary
var tile_materials: Dictionary = {
	"wood" = preload("res://Assets/Shaders/wood.tres")
}

var floor_tiles: Dictionary
var blocked_tiles: Array
var pole_node_positions: Array

var tile_container: Node3D
var object_container: Node3D

var bluprint_mode: bool = true
var bluprint_is_tile: bool = true
var bluprint_shader: ShaderMaterial = preload("res://Assets/Shaders/blueprint.tres")

var bluprint_spawn_location: Vector3i = Vector3i.ZERO
var bluprint_node: Node3D = null
var bluprint_spawn_index: int = 0

# Called when the node enters the scene tree for the first time.
func _ready():
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/Placeables.json"))

	if error != OK:
		return

	placeables_info = json.data

	for placeable: Dictionary in placeables_info:
		var main_path: String = "res://Scenes/Objects/" if placeable.type == "object" else "res://Scenes/Tiles/"
		if placeable.has_proxy:
			placeables_proxy_scenes[placeable.name] = (load(str(main_path, "proxy_", placeable.scene_file)))
		placeables_scenes.append(load(str(main_path, placeable.scene_file)))

	tile_container = Node3D.new()
	tile_container.name = "TileContainer"
	add_child(tile_container)

	object_container = Node3D.new()
	object_container.name = "ObjectContainer"
	add_child(object_container)

	bluprint_spawn_index = 0
	for i in range(5):
		for j in range(5):
			bluprint_spawn_location = Vector3i(i - 2, 60, j - 2)
			_add_placeable()
	
	for i in range(2):
		for j in range(3):
			bluprint_spawn_location = Vector3i(i * 4 - 2, 60, j + 3)
			_add_placeable()
	
	for i in range(2):
		for j in range(2):
			var spawn_position: Vector3i = Vector3i(i * 4 - 2, 60, j * 4 - 2)
			pole_node_positions.append(spawn_position)
			
			var new_pole = placeables_scenes[1].instantiate()
			new_pole.position = spawn_position

			var new_rope = new_pole.get_node("Rope")
			new_rope.end_point = Vector3(2.181, 63.784, 2.181) * Vector3(sign(new_pole.position.x), 1, sign(new_pole.position.z))
			new_rope.start_point = new_pole.position + Vector3(0, 0.9, 0)
			new_rope.end_rotation = 45 * sign(new_pole.position.x) * sign(new_pole.position.z)
			new_rope.start_rotation = -45 * sign(new_pole.position.x) * sign(new_pole.position.z)

			object_container.add_child(new_pole)

	bluprint_spawn_location = Vector3i(0, 60, 4)
	bluprint_spawn_index = 2
	_add_placeable()
	bluprint_spawn_index = 2
	
	_recalculate_stability()
	
	GlobalAudioPlayer.apply_profile(ambience)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and bluprint_mode and blueprint_raycast.is_colliding():
		bluprint_spawn_location = Vector3i(snapped(blueprint_raycast.get_collision_point(), Vector3(1.0, 1.0, 1.0)))

		var placeable = placeables_info[bluprint_spawn_index]

		if floor_tiles.has(bluprint_spawn_location) and placeable.type == "tile":
			if bluprint_node != null:
				bluprint_node.queue_free()
			return

		if bluprint_node == null:
			bluprint_node = placeables_proxy_scenes[placeable.name].instantiate() if placeable.has_proxy else placeables_scenes[bluprint_spawn_index].instantiate()
			if bluprint_node is MeshInstance3D:
				bluprint_node.material_overlay = bluprint_shader
				bluprint_node.material_overlay.set_shader_parameter("is_active", true)
			if placeable.type == "object":
				object_container.add_child(bluprint_node)
			else:
				tile_container.add_child(bluprint_node)

		bluprint_node.position = Vector3(bluprint_spawn_location)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and !event.pressed:
		_add_placeable()
		if placeables_info[bluprint_spawn_index].type == "tile":
			_recalculate_stability()

func _add_placeable(stability: int = -1):
	var placeable = placeables_info[bluprint_spawn_index]
	var can_place = true

	var tiles_to_add: Dictionary = {}

	if placeable.has("blocked_tiles"):
		for i in range(placeable.blocked_tiles.size() / placeable.blocked_size_x):
			for j in range(placeable.blocked_size_x):
				var test_pos = Vector3i(j, 0, i) + bluprint_spawn_location + Vector3i(placeable.offset[0], 0, placeable.offset[1])
				blocked_tiles.append(test_pos)
				var needs_tile = placeable.blocked_tiles[i * placeable.blocked_size_x + j]
				can_place = can_place and floor_tiles.has(test_pos) != needs_tile
				if needs_tile:
					continue
				tiles_to_add[test_pos] = null
				
	if !can_place:
		return

	_clear_blueprint()

	var placeable_node: Node3D = placeables_scenes[bluprint_spawn_index].instantiate()
	placeable_node.position = bluprint_spawn_location
	
	if placeable.type == "object":
		object_container.add_child(placeable_node)
		floor_tiles.merge(tiles_to_add)
		return
	
	stability = _get_stability(stability)
	
	tile_container.add_child(placeable_node)
	placeable_node.material_overlay = null
	tiles_to_add[bluprint_spawn_location] = {"stability": stability, "node": placeable_node}
	floor_tiles.merge(tiles_to_add)


func _get_stability(stability: int = -1) -> int:
	if stability < 0:
		var max_stability = -1
		for direction in adjacent_directions:
			var test_pos = bluprint_spawn_location - direction
			if floor_tiles.has(test_pos) and floor_tiles[test_pos]["stability"] > max_stability:
				max_stability = floor_tiles[test_pos]["stability"]
		stability = max_stability
	
	return stability - 1

func _recalculate_stability() -> void:
	for pos in floor_tiles.keys():
		if floor_tiles[pos] == null:
			continue
		floor_tiles[pos]["stability"] = -1

	for pos in pole_node_positions:
		var recalculated_tiles: Dictionary = {}
		var tiles_to_recalculate: Dictionary = {pos: 6} # 6 is how many tiles away a pole can support

		while tiles_to_recalculate.size() > 0:
			var test_pos: Vector3i = tiles_to_recalculate.keys()[0]
			var remaining_support: int = tiles_to_recalculate[test_pos]
			tiles_to_recalculate.erase(test_pos)

			if !floor_tiles.has(test_pos) or floor_tiles[test_pos] == null:
				continue

			recalculated_tiles[test_pos] = true
			if remaining_support > floor_tiles[test_pos]["stability"]:
				floor_tiles[test_pos]["stability"] = remaining_support

			for direction in adjacent_directions:
				var new_pos: Vector3i = test_pos + direction
				if floor_tiles.has(new_pos) and !recalculated_tiles.has(new_pos):
					var new_support: int = remaining_support - 1
					if !tiles_to_recalculate.has(new_pos) or new_support > tiles_to_recalculate[new_pos]:
						tiles_to_recalculate[new_pos] = new_support

	for pos in floor_tiles.keys():
		if floor_tiles[pos] == null:
			continue
		
		if floor_tiles[pos]["stability"] <= 0:
			floor_tiles[pos]["node"].queue_free()
			floor_tiles.erase(pos)


func _clear_blueprint():
	if bluprint_node != null:
		bluprint_node.queue_free()
		bluprint_node = null

func _select(placeable_index: int):
	_clear_blueprint()
	bluprint_spawn_index = placeable_index
