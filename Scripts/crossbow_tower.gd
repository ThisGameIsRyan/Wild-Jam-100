extends StaticBody3D

@onready var current_scene = get_tree().current_scene
@onready var air_balloon_defense = current_scene.get_node("AirBalloonDefense")
@onready var crossbow = $Crossbow

var tower_range := 10.0
var recharge := 0.5
var time = 0.5

# Called when the node enters the scene tree for the first time.
func _ready():
	air_balloon_defense.towers.append(self)

func look_at_enemy(enemy: Node3D):
	var target_position := Vector3(enemy.global_position.x, crossbow.global_position.y, enemy.global_position.z)
	crossbow.look_at(target_position, Vector3.UP)
