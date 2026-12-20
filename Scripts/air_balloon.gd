extends Node3D

@export var ambience: AmbienceProfile

@onready var player: CharacterBody3D = $Player
@onready var player_camera: Camera3D = $Player/PlayerCamera
@onready var blueprint_raycast: RayCast3D = $Player/PlayerCamera/RayCast3D
@onready var blueprint_item_range: Area3D = $BlueprintItemRange
@onready var bluprint_ui: TextureRect = $UI/Blueprint

const adjacent_directions: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var placeables_info: Dictionary

var placeables_scenes: Dictionary
var placeables_proxy_scenes: Dictionary
var tile_materials: Dictionary = {
	"wood" = preload("res://Assets/Shaders/wood.tres")
}

var floor_tiles: Dictionary
var objects_positions: Dictionary
var blocked_tiles: Array
var pole_node_positions: Array

var tile_container: Node3D
var object_container: Node3D

var bluprint_mode: bool = false
var bluprint_shader: ShaderMaterial = preload("res://Assets/Shaders/blueprint.tres")

var bluprint_spawn_location: Vector3i = Vector3i.ZERO
var bluprint_spawn_rotation: float = 0.0
var bluprint_node: Node3D = null
var bluprint_spawn_name: String = ""

var is_balloon_moving = false

# Called when the node enters the scene tree for the first time.
func _ready():
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/Placeables.json"))

	if error != OK:
		return

	placeables_info = json.data

	for placeable_name: String in placeables_info:
		var placeable: Dictionary = placeables_info[placeable_name]

		var main_path: String = "res://Scenes/Objects/" if placeable.type == "object" else "res://Scenes/Tiles/"
		if placeable.has_proxy:
			placeables_proxy_scenes[placeable_name] = load(str(main_path, "proxy_", placeable.scene_file))
		placeables_scenes[placeable_name] = load(str(main_path, placeable.scene_file))

		if !placeable.has("categoty") or placeable.categoty == "":
			continue

		var button_path = str("UI/Blueprint/HBoxContainer/", placeable.categoty, "Button/", placeable.categoty, "Categoty/VBoxContainer/ScrollContainer/MarginContainer/GridContainer")
		var button_Container = get_node(button_path)

		var placeable_button := TextureButton.new()
		placeable_button.ignore_texture_size = true
		placeable_button.stretch_mode = TextureButton.STRETCH_SCALE
		placeable_button.custom_minimum_size = Vector2(40.0, 40.0)
		placeable_button.pressed.connect(_select.bind(placeable_name))

		if !placeable.has("icon_file") or placeable.icon_file == "":
			placeable_button.texture_normal = load("res://Assets/GUI/placeholder.png")
		
		button_Container.add_child(placeable_button)

	tile_container = Node3D.new()
	tile_container.name = "TileContainer"
	add_child(tile_container)

	object_container = Node3D.new()
	object_container.name = "ObjectContainer"
	add_child(object_container)

	bluprint_spawn_name = "wood"
	for i in range(7):
		for j in range(7):
			bluprint_spawn_location = Vector3i(i - 3, 60, j - 3)
			_add_placeable(true)
	
	for i in range(3):
		for j in range(2):
			bluprint_spawn_location = Vector3i(i - 6, 60, j * 4 - 2)
			_add_placeable(true)

	for j in range(5):
		bluprint_spawn_location = Vector3i(-7, 60, j - 2)
		_add_placeable(true)

	for i in range(4):
		for j in range(5):
			bluprint_spawn_location = Vector3i(i + 4, 60, j - 2)
			_add_placeable(true)

	bluprint_spawn_location = Vector3i(0, 60, 0)
	bluprint_spawn_name = "burner"
	_add_placeable(true)
	
	bluprint_spawn_name = "pole"
	for i in range(2):
		for j in range(2):
			bluprint_spawn_location = Vector3i(i * 6 - 3, 60, j * 6 - 3)
			_add_placeable(true)
	
	bluprint_spawn_name = "crossbow_tower"
	for i in range(2):
		bluprint_spawn_location = Vector3i(i * 4 - 2, 60, -2)
		_add_placeable(true)

	bluprint_spawn_location = Vector3i(-5, 60, 0)
	bluprint_spawn_name = "lift"
	_add_placeable(true).object_interact()

	bluprint_spawn_location = Vector3i(5, 60, 0)
	bluprint_spawn_name = "navigation_table"
	_add_placeable(true)
	
	bluprint_spawn_name = ""

	_recalculate_stability()
	
	GlobalAudioPlayer.apply_profile(ambience)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(_delta: float) -> void:
	pass

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and bluprint_mode and blueprint_raycast.is_colliding():
		if !placeables_info.has(bluprint_spawn_name):
			return
		
		bluprint_spawn_location = Vector3i(snapped(blueprint_raycast.get_collision_point(), Vector3(1.0, 1.0, 1.0)))

		var placeable: Dictionary = placeables_info[bluprint_spawn_name]

		if floor_tiles.has(bluprint_spawn_location) and placeable.type == "tile":
			clear_blueprint()
			return

		if bluprint_node == null:
			var scenes: Dictionary = placeables_proxy_scenes if placeable.has_proxy else placeables_scenes
			bluprint_node = scenes[bluprint_spawn_name].instantiate()
			if bluprint_node is MeshInstance3D:
				bluprint_node.material_overlay = bluprint_shader
				bluprint_node.material_overlay.set_shader_parameter("is_active", true)
			if placeable.type == "object":
				object_container.add_child(bluprint_node)
			else:
				tile_container.add_child(bluprint_node)

		bluprint_node.position = Vector3(bluprint_spawn_location)

func _unhandled_input(event: InputEvent) -> void:
	if bluprint_spawn_name == "" or !bluprint_mode:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and !event.pressed:
		_add_placeable()
		# if placeables_info[bluprint_spawn_name].type == "tile":
		# 	_recalculate_stability()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and !event.pressed:
		clear_blueprint()
		bluprint_spawn_name = ""
		bluprint_spawn_location = Vector3.ZERO

func _add_placeable(no_resource_req: bool = false, stability: int = -1) -> Node3D:
	if !placeables_info.has(bluprint_spawn_name):
		return null

	var placeable: Dictionary = placeables_info[bluprint_spawn_name]
	var can_place = placeable.type == "object" or !floor_tiles.has(bluprint_spawn_location)

	var tiles_to_add: Dictionary = {}
	var tiles_to_occupy: Array = []

	if !placeable.has("blocked_tiles") and placeable.type == "object":
		placeable.offset = [0, 0]
		placeable.blocked_size_x = 1
		placeable.blocked_tiles = [false]

	if placeable.has("blocked_tiles"):
		for i in range(placeable.blocked_tiles.size() / placeable.blocked_size_x):
			for j in range(placeable.blocked_size_x):
				var local_pos: Vector3 = Vector3(j + placeable.offset[0], 0, i + placeable.offset[1]).rotated(Vector3.UP, bluprint_spawn_rotation).round()
				var test_pos = bluprint_spawn_location + Vector3i(local_pos)
				tiles_to_occupy.append(test_pos)
				var needs_tile = placeable.blocked_tiles[i * placeable.blocked_size_x + j]
				can_place = can_place and floor_tiles.has(test_pos) != needs_tile
				if !needs_tile:
					continue
				tiles_to_add[test_pos] = null
	elif placeable.type == "object":
		tiles_to_occupy.append(bluprint_spawn_location)

	if placeable.type == "object":
		for tile in tiles_to_occupy:
			can_place = can_place and !blocked_tiles.has(tile)

	if !can_place:
		return null

	if !no_resource_req:
		blueprint_item_range.position = bluprint_spawn_location

		var item_nodes: Array[Node3D] = blueprint_item_range.get_overlapping_bodies()

		var item_counts: Dictionary = {}
		for item in item_nodes:
			if !item_counts.has(item.item_name):
				item_counts[item.item_name] = 1
				continue
			item_counts[item.item_name] += 1
		
		var has_enough_resources = true
		for resource in placeable.resources_req.keys():
			has_enough_resources = has_enough_resources and item_counts.has(resource) and item_counts[resource] >= placeable.resources_req[resource]
			
		if !has_enough_resources:
			return
		
		var amounts_left = placeable.resources_req.duplicate()
		for item in item_nodes:
			var resource_type = item.item_name

			if !amounts_left.has(resource_type) or amounts_left[resource_type] <= 0:
				continue
			
			amounts_left[resource_type] -= 1
			item.queue_free()


	clear_blueprint()

	if bluprint_spawn_name == "pole":
		pole_node_positions.append(bluprint_spawn_location)

	var placeable_node: Node3D = placeables_scenes[bluprint_spawn_name].instantiate()
	placeable_node.position = bluprint_spawn_location
	placeable_node.rotation.y = bluprint_spawn_rotation

	if placeable.type == "object":
		object_container.add_child(placeable_node)
		objects_positions[bluprint_spawn_location] = placeable_node
		blocked_tiles.append_array(tiles_to_occupy)
		floor_tiles.merge(tiles_to_add)

		if placeable_node.has_method("placement"):
			placeable_node.placement()
		
		return placeable_node
	
	stability = _get_stability(stability)
	
	tile_container.add_child(placeable_node)
	tiles_to_add[bluprint_spawn_location] = {"stability": stability, "node": placeable_node}
	floor_tiles.merge(tiles_to_add)

	if placeable_node.has_method("placement"):
		placeable_node.placement()
		
	return placeable_node


func _get_stability(stability: int = -1) -> int:
	if stability < 0:
		var max_stability = -1
		for direction in adjacent_directions:
			var test_pos = bluprint_spawn_location - direction
			if floor_tiles.get(test_pos) != null and floor_tiles[test_pos]["stability"] > max_stability:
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
		var tiles_to_recalculate: Dictionary = {pos: 8} # 8 is how many tiles away a pole can support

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


func clear_blueprint():
	if bluprint_node != null:
		bluprint_node.queue_free()
		bluprint_node = null

func _select(placeable_name: String):
	assert(placeables_info.has(placeable_name), "Unknown placeable: " + placeable_name)
	clear_blueprint()
	bluprint_spawn_name = placeable_name
