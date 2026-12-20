extends Node3D


@export var health: int = 4
@export var weak_damage: int = 0
@export var normal_damage: int = 1
@export var critical_damage: int = 3
@export var drop_min: int = 1
@export var drop_max: int = 4
@export var drop_radius := 0.75

var minigame_ref: ResourceMinigame
var hittable := true
var player_ref: CharacterBody3D

var drop_node_scene: PackedScene = preload("res://Scenes/Resources/resource_drop_template.tscn")

var drops: Array # should be set by spawner to be an array of the items this resource drops


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	minigame_ref = get_node("ResourceMinigame")
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func interact(combo: int, player: CharacterBody3D) -> void:
	minigame_ref.current_combo = combo
	player_ref = player
	if (not hittable):
		return
	
	if (minigame_ref.charging):
		minigame_ref.Trigger()
	else:
		minigame_ref.StartMinigame()

func _on_resource_minigame_end_minigame(damage: ResourceMinigame.DamageType) -> void:
	if (player_ref.has_method("handle_minigame_end")):
		player_ref.handle_minigame_end(damage)
	match (damage):
		ResourceMinigame.DamageType.WEAK:
			health -= weak_damage
		ResourceMinigame.DamageType.NORMAL:
			health -= normal_damage
		ResourceMinigame.DamageType.CRITICAL:
			health -= critical_damage
	update_health()

func update_health():
	if (health <= 0):
		hittable = false
		var destroy_timer: Timer = get_node("DestoryDelay")
		destroy_timer.start()

func destory():
	for i in range(randi_range(drop_min, drop_max)):
		var x_step := drop_radius * (int(i % 4 != 0)) * (-1 if int((i / 4) % 2 != 0) else 1)
		var z_step := drop_radius * (int((i + 2) % 4 != 0)) * (-1 if int((i + 1) / 4) % 2 == 0 else 1)
		
		var drop = drop_node_scene.instantiate()
		
		var drop_data = drops[randi_range(0, drops.size() - 1)]
		
		drop.name = drop_data["name"]
		drop.item_name = drop_data["name"]
		drop.get_node("Sprite3D").texture = (load(drop_data["sprite"]))
		get_tree().current_scene.add_child(drop)
		drop.global_position = self.global_position + Vector3(x_step, 0.25, z_step) # take my position move it by an offset
		
	queue_free()
