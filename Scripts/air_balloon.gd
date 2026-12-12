extends Node3D

var tile_scenes: Array[PackedScene] = [
	preload("res://Scenes/Tiles/floor_wood.tscn")
]

var floor_tile_locations: Array

var tile_container: Node3D


# Called when the node enters the scene tree for the first time.
func _ready():
	tile_container = Node3D.new()
	tile_container.name = "TileContainer"
	add_child(tile_container)

	for i in range(5):
		for j in range(5):
			_add_tile(0, Vector3i(i - 2, 0, j - 2))


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass

func _add_tile(index: int, spawn_position: Vector3i) -> Node3D:
	if floor_tile_locations.has(spawn_position):
		return null

	floor_tile_locations.append(spawn_position)

	var new_tile: Node3D = tile_scenes[index].instantiate()
	new_tile.position = spawn_position
	new_tile.rotation.y = PI
	tile_container.add_child(new_tile)

	return