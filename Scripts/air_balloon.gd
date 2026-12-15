extends Node3D

@export var ambience: AmbienceProfile

const adjacent_directions: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]

var tile_scenes: Array[PackedScene] = [
	preload("res://Scenes/Tiles/floor_wood.tscn")
]
var pole_scene: PackedScene = preload("res://Scenes/Objects/pole.tscn")
var lift_scene: PackedScene = preload("res://Scenes/Objects/lift.tscn")

var floor_tiles: Dictionary
var pole_node_positions: Array

var tile_container: Node3D
var object_container: Node3D

# Called when the node enters the scene tree for the first time.
func _ready():
	tile_container = Node3D.new()
	tile_container.name = "TileContainer"
	add_child(tile_container)

	object_container = Node3D.new()
	object_container.name = "ObjectContainer"
	add_child(object_container)

	for i in range(5):
		for j in range(5):
			_add_tile(0, Vector3i(i - 2, 60, j - 2))
	
	for i in range(2):
		for j in range(3):
			_add_tile(0, Vector3i(i * 4 - 2, 60, j + 3))
	
	for i in range(2):
		for j in range(2):
			var spawn_position: Vector3i = Vector3i(i * 4 - 2, 60, j * 4 - 2)
			pole_node_positions.append(spawn_position)
			
			var new_pole = pole_scene.instantiate()
			new_pole.position = spawn_position

			var new_rope = new_pole.get_node("Rope")
			new_rope.end_point = Vector3(2.181, 63.784, 2.181) * Vector3(sign(new_pole.position.x), 1, sign(new_pole.position.z))
			new_rope.start_point = new_pole.position + Vector3(0, 0.9, 0)
			new_rope.end_rotation = 45 * sign(new_pole.position.x) * sign(new_pole.position.z)
			new_rope.start_rotation = -45 * sign(new_pole.position.x) * sign(new_pole.position.z)

			object_container.add_child(new_pole)

	var lift: Node3D = lift_scene.instantiate()
	lift.position = Vector3(0.0, 60.0, 4.0)
	object_container.add_child(lift)
	
	_recalculate_stability()
	
	# for pos in floor_tiles.keys():
	# 	print(str(pos, ", ", floor_tiles[pos]["stability"]))
	GlobalAudioPlayer.apply_profile(ambience)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass

func _add_tile(index: int, spawn_position: Vector3i, stability: int = -1) -> Node3D:
	if floor_tiles.has(spawn_position):
		return null

	if stability < 0:
		var max_stability = -1
		for direction in adjacent_directions:
			var test_pos = spawn_position - direction
			if floor_tiles.has(test_pos) and floor_tiles[test_pos]["stability"] > max_stability:
				max_stability = floor_tiles[test_pos]["stability"]
		stability = max_stability

	var new_tile: Node3D = tile_scenes[index].instantiate()
	new_tile.position = Vector3(spawn_position)
	new_tile.rotation.y = PI
	tile_container.add_child(new_tile)

	floor_tiles[spawn_position] = {"stability": stability, "node": new_tile}

	return

func _recalculate_stability() -> void:
	for pos in floor_tiles.keys():
		floor_tiles[pos]["stability"] = -1

	for pos in pole_node_positions:
		var recalculated_tiles: Dictionary = {}
		var tiles_to_recalculate: Dictionary = {pos: 6} # 6 is how many tiles away a pole can support

		while tiles_to_recalculate.size() > 0:
			var test_pos: Vector3i = tiles_to_recalculate.keys()[0]
			var remaining_support: int = tiles_to_recalculate[test_pos]
			tiles_to_recalculate.erase(test_pos)

			if !floor_tiles.has(test_pos):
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
		if floor_tiles[pos]["stability"] <= 0:
			floor_tiles[pos]["node"].queue_free()
