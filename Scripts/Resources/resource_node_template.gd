extends Node3D


@export var health: int = 4
var minigame_ref : ResourceMinigame
var hittable := true

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	minigame_ref = get_node("ResourceMinigame")
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func interact() -> void:
	if (not hittable):
		return
	
	if (minigame_ref.charging):
		minigame_ref.Trigger()
	else:
		minigame_ref.StartMinigame()

func _on_resource_minigame_end_minigame(damage: ResourceMinigame.DamageType) -> void:
	match (damage):
		ResourceMinigame.DamageType.WEAK:
			health -= 1
		ResourceMinigame.DamageType.NORMAL:
			health -= 2
		ResourceMinigame.DamageType.CRITICAL:
			health -= 4
	update_health()

func update_health():
	if (health <= 0):
		hittable = false
		var destroy_timer: Timer = get_node("DestoryDelay")
		destroy_timer.start() 

func destory():
	#TODO Signal player to get my resource
	queue_free()
