extends Node3D

@onready var resource_spawns: Node3D = $ResourceSpawns

var resource_node_scene: PackedScene = preload("res://Scenes/Resources/resource_node_template.tscn")

var resource_info: Array

# Called when the node enters the scene tree for the first time.
func _ready():
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/Resources.json"))

	if error == OK:
		resource_info = json.data
		for point in resource_spawns.get_children():
			var resource_type = resource_info[randi_range(0, (resource_info.size() - 1))]

			var resource = resource_node_scene.instantiate()
			resource.name = resource_type["name"]
			resource.get_node("Sprite3D").texture = load(resource_type["sprite"])
			point.add_child(resource)
	else:
		print("JSON parse error: ", json.get_error_message())


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	pass
