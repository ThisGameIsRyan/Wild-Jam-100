extends Node3D

@onready var resource_spawns: Node3D = $ResourceSpawns
@export var ambience: AmbienceProfile

var resource_node_scene: PackedScene = preload("res://Scenes/Resources/resource_node_template.tscn")

var resource_info: Array
var drop_info: Array

# Called when the node enters the scene tree for the first time.
func _ready():
	var json := JSON.new()
	var drop_json = JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/Resources.json"))
	var drop_error = drop_json.parse(FileAccess.get_file_as_string("res://Configs/Drops.json"))

	if error == OK and drop_error == OK:
		resource_info = json.data
		drop_info = drop_json.data
		
		var name_drops: Dictionary = {} #dictionary of "drop_name" to drop JSON dictionary to speed up lookup during resource init
		for drop in drop_info:
			name_drops[drop["name"]] = drop
		
		for point in resource_spawns.get_children():
			var resource_type = resource_info[randi_range(0, (resource_info.size() - 1))]

			var resource = resource_node_scene.instantiate()
			resource.name = resource_type["name"]
			resource.get_node("Sprite3D").texture = load(resource_type["sprite"])
			point.add_child(resource)
			
			var item_names = resource_type["item_type"].split(",\\s*") #comma followed by any amt of whitespace				
			var resource_drops: Array = []
			for item_name in item_names:
				if name_drops.has(item_name):
					resource_drops.append(name_drops[item_name])
			resource.drops = resource_drops
	else:
		print("JSON parse error: ", json.get_error_message())
	GlobalAudioPlayer.apply_profile(ambience)
	
# day/night cycle code
var current_day: int = 1
@onready var day_label: Label = $"../CanvasLayer/DayLabel"

func advance_day():
	current_day += 1
	day_label.text = "Day " + str(current_day)

# clock code
var current_hour: int = 12
@onready var clock_label: Label = $"../CanvasLayer/ClockLabel"

func advance_hour():
	current_hour += 1

	# Midnight rollover
	if current_hour >= 24:
		current_hour = 0

	var display_hour = current_hour % 12
	if display_hour == 0:
		display_hour = 12

	var am_pm = "AM"
	if current_hour >= 12:
		am_pm = "PM"

	var time_string = "%02d:00 %s" % [display_hour, am_pm]
	clock_label.text = time_string
