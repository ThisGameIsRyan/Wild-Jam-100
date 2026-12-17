extends Node3D

@export var attack_animation_curve: Curve

@onready var air_balloon: Node3D = get_parent()

var towers: Dictionary = {}

var enemies: Dictionary = {}
var enemy_info: Dictionary = {}

var enemy_scene: PackedScene = preload("res://Scenes/Enemys/enemy.tscn")

# Called when the node enters the scene tree for the first time.
func _ready():
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string("res://Configs/Enemies.json"))

	if error != OK:
		return

	enemy_info = json.data
	
	# for i in range(10):
	# 	spawn_enemy(Vector2(i * 2 - 10, -4), "grunt")


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	for enemy: Node3D in enemies.keys():
		var data: Dictionary = enemies[enemy]

		var target = Vector3(data.target_x, data.fly_height, data.target_y)

		if enemy.position.distance_to(target) >= data.attack_range:
			enemy.position = enemy.position.move_toward(target, data.speed * delta)
			continue

		_enemy_attack_animation(enemy, delta)
		
func _enemy_attack_animation(enemy_node: Node3D, delta: float):
	var data: Dictionary = enemies[enemy_node]
	if !data.has("animation_time"):
		data.animation_time = 0.5
	enemy_node.rotation.x = (attack_animation_curve.sample(data.animation_time) - 0.5) * PI / 4.0
	if data.animation_time >= 1.0:
		var target_pos: Vector3i = Vector3i(data.target_x, 60, data.target_y)
		if air_balloon.objects_positions.has(target_pos) and air_balloon.objects_positions[target_pos].has_method("change_health"):
			air_balloon.objects_positions[target_pos].change_health(-1)
		data.animation_time -= 1.0
	data.animation_time += delta / 3.0

		
func spawn_enemy(spawn_position: Vector2, type: String):
	var enemy = enemy_scene.instantiate()
	enemy.position = Vector3(spawn_position.x, enemy_info[type].fly_height, spawn_position.y)
	add_child(enemy)
	enemies[enemy] = enemy_info[type].duplicate()
