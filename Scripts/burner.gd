extends StaticBody3D

@onready var sprite: Sprite3D = $Sprite3D
@onready var current_scene = get_tree().current_scene

var max_health: int = 100
@onready var health: int = max_health

var fuel: float = 0.0
var fuel_consumption_rate: float = 0.0
var fly_speed: float = 0.0
var wind_offset: float = 0.0
var velocity := 0.0

var island_loaded: Node3D
var next_island_distance: float = 0.0
var island_scenes: Array[PackedScene] = [
	preload("res://Scenes/Islands/island_1.tscn"),
	preload("res://Scenes/Islands/island_2.tscn")
]

var nearby_logs: Array

# Signals
signal burner_damage
signal burner_destroyed

# Called when the node enters the scene tree for the first time.
func _ready():
	fuel = 300.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var log_scale = log(fuel * 0.01 + 1) / log(10)
	fuel_consumption_rate = log_scale * 2 + 0.1
	fly_speed = log_scale * 24 + 0.1

	var acceleration = fly_speed / 6.0

	if next_island_distance < 350.0 and current_scene.is_balloon_moving:
		if island_loaded == null:
			load_island()
		island_loaded.position.z = - next_island_distance
	
	if next_island_distance <= 0.0:
		current_scene.is_balloon_moving = false
		return
	
	var max_speed := minf(fly_speed, sqrt(2.0 * acceleration * next_island_distance))
	velocity = minf(velocity + acceleration * delta, max_speed)

	fuel -= fuel_consumption_rate * delta
	wind_offset += velocity * delta
	next_island_distance -= velocity * delta
	RenderingServer.global_shader_parameter_set("wind_speed", velocity)
	RenderingServer.global_shader_parameter_set("wind_offset", wind_offset)

func load_island() -> void:
	var current_scene = get_tree().current_scene

	island_loaded = island_scenes.pick_random().instantiate()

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