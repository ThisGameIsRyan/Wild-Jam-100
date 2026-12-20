extends StaticBody3D

@onready var sprite: Sprite3D = $Sprite3D
@onready var suck_range: Area3D = $Area3D
@onready var current_scene = get_tree().current_scene
@onready var player = current_scene.get_node("Player")
@onready var air_balloon_defense = current_scene.get_node("AirBalloonDefense")
@onready var distance_progress_bar = current_scene.get_node("UI/DistanceProgressBar")


var max_health: int = 100
@onready var health: int = max_health

var fuel: float = 0.0
var fuel_consumption_rate: float = 0.0
var fly_speed: float = 0.0
var wind_offset: float = 0.0
var velocity := 0.0

var island_loaded: Node3D
var next_island_distance: float = 0.0
var tutorial_island: PackedScene = preload("res://Scenes/Islands/tutorial_island.tscn")
var island_scenes: Array[PackedScene] = [
	preload("res://Scenes/Islands/island_1.tscn"),
	preload("res://Scenes/Islands/island_2.tscn"),
	preload("res://Scenes/Islands/island_3.tscn"),
	preload("res://Scenes/Islands/island_4.tscn"),
]

var wave_info: Dictionary
var distance_to_wave: float = -1.0
var wave_strength: int = -1

var nearby_logs: Array

# Signals
signal burner_damage
signal burner_destroyed

# Called when the node enters the scene tree for the first time.
func _ready():
	island_loaded = tutorial_island.instantiate()
	island_loaded.position.x = -5
	current_scene.add_child(island_loaded)

	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/EnemyWaves.json"))

	if error != OK:
		return
	
	wave_info = json.data

	fuel = 300.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	_suck_in_fuel()

	_process_fuel(delta)

func _suck_in_fuel():
	for item: RigidBody3D in suck_range.get_overlapping_bodies():
		if item.item_name != "wood":
			continue
		
		var target_pos = Vector3(global_position.x, item.global_position.y, global_position.z)
		item.apply_central_force((item.global_position - target_pos) * -5.0)

		if item.global_position.distance_to(target_pos) < 0.5:
			var item_index = player.itemList.find(item)
			if item_index < 0:
				item.queue_free()
				continue

			player.itemList.remove_at(item_index)
			player.rope_list.pop_at(item_index).queue_free()
			item.queue_free()

			if player.itemList.is_empty():
				AnimationState.is_pulling = false
				AnimationState.stop_grab.emit()

			fuel += 25

func _process_fuel(delta) -> void:
	var log_scale = log(fuel * 0.01 + 1) / log(10)
	fuel_consumption_rate = log_scale * 2 + 0.1
	fly_speed = log_scale * 24 + 0.1

	var acceleration = fly_speed / 6.0

	if distance_to_wave >= next_island_distance:
		distance_to_wave = -1
		var enemy_wave = wave_info[str(wave_strength)].pick_random()
		
		for pos_string: String in enemy_wave.keys():
			var pos: Array = pos_string.split(',')
			air_balloon_defense.spawn_enemy(Vector2(pos[0].to_float(), pos[1].to_float()), enemy_wave[pos_string])

	if next_island_distance < 350.0 and current_scene.is_balloon_moving:
		if island_loaded == null:
			_load_island()
		island_loaded.position.z = - next_island_distance
	
	if next_island_distance <= 0.0:
		if current_scene.is_balloon_moving:
			distance_progress_bar.value += 1
		current_scene.is_balloon_moving = false
		return
	
	var max_speed := minf(fly_speed, sqrt(2.0 * acceleration * next_island_distance))
	velocity = minf(velocity + acceleration * delta, max_speed)

	fuel -= fuel_consumption_rate * delta
	var delta_velocity = velocity * delta
	wind_offset += delta_velocity
	next_island_distance -= delta_velocity
	RenderingServer.global_shader_parameter_set("wind_speed", velocity)
	RenderingServer.global_shader_parameter_set("wind_offset", wind_offset)

func _load_island() -> void:
	island_loaded = island_scenes.pick_random().duplicate().instantiate()

	island_loaded.position = current_scene.get_node("ObjectContainer/Lift").position - Vector3(0.0, 60.0, next_island_distance)
	
	current_scene.add_child(island_loaded)

func placement():
	pass

func change_health(amount: int):
	health = min(health + amount, max_health)

	burner_damage.emit()

	if health <= 0:
		sprite.visible = false
		burner_destroyed.emit()
