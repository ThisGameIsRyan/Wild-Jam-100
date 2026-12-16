extends Node3D


@export var health: int = 4
@export var weak_damage: int = 0
@export var normal_damage: int = 1
@export var critical_damage: int = 3

var minigame_ref: ResourceMinigame
var hittable := true
var player_ref: CharacterBody3D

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
	#TODO Signal player to get combo
	queue_free()
