extends StaticBody3D

@onready var sprite: Sprite3D = $Sprite3D

var max_health: int = 100
@onready var health: int = max_health

var fuel: float = 0.0
var fuel_consumption_rate: float = 0.0
var fly_speed: float = 0.0
var wind_offset: float = 0.0

var nearby_logs: Array

# Signals
signal burner_damage
signal burner_destroyed

# Called when the node enters the scene tree for the first time.
func _ready():
	fuel = 140.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	var log_scale = log(fuel * 0.01 + 1) / log(10)
	fuel_consumption_rate = log_scale * 2 + 0.1
	fly_speed = log_scale * 24 + 0.1

	fuel -= fuel_consumption_rate * delta
	wind_offset += fly_speed * delta
	RenderingServer.global_shader_parameter_set("wind_speed", fly_speed)
	RenderingServer.global_shader_parameter_set("wind_offset", wind_offset)

func placement():
	pass

func change_health(amount: int):
	health = min(health + amount, max_health)

	burner_damage.emit()

	if health <= 0:
		sprite.visible = false
		burner_destroyed.emit()